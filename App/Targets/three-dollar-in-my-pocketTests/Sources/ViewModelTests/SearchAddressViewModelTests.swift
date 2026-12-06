import Combine
import XCTest

import Model
import Networking
@testable import Home

final class SearchAddressViewModelTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    func test_TH1685_TC4_location이없는항목은_목록에서뺀다() throws {
        let mapRepository = MockMapRepository()
        mapRepository.searchAddressesByKeywordResults = [.success(try page("AddressKeywordSearchWithoutLocation"))]
        let viewModel = SearchAddressViewModel(mapRepository: mapRepository, userRepository: MockUserRepository(), logManager: MockLogManager())

        let places = search(viewModel, keyword: "구글코리아")

        XCTAssertEqual(places.map(\.placeName), ["구글페이먼트코리아"])
    }

    func test_TH1685_TC4_첫페이지가모두location없이와도_hasMore면_다음페이지를이어서부른다() throws {
        let mapRepository = MockMapRepository()
        let emptyPage = try page("AddressKeywordSearchFirstPageWithoutLocation")
        mapRepository.searchAddressesByKeywordResults = [
            .success(emptyPage),
            .success(try page("AddressKeywordSearchSecondPage"))
        ]
        let viewModel = SearchAddressViewModel(mapRepository: mapRepository, userRepository: MockUserRepository(), logManager: MockLogManager())
        let loaded = expectAddressItems(viewModel) { $0.isEmpty == false }

        viewModel.input.inputKeyword.send("강남역")

        wait(for: [loaded], timeout: 2)
        XCTAssertEqual(mapRepository.searchAddressesByKeywordInputs.map(\.cursor), [nil, emptyPage.cursor.nextCursor])
    }

    func test_TH1685_TC5_도로명이없으면_지번을부제목으로쓴다() throws {
        let mapRepository = MockMapRepository()
        mapRepository.searchAddressesByKeywordResults = [.success(try page("AddressKeywordSearchFirstPage"))]
        let viewModel = SearchAddressViewModel(mapRepository: mapRepository, userRepository: MockUserRepository(), logManager: MockLogManager())

        let places = search(viewModel, keyword: "강남역")

        let station = try XCTUnwrap(places.first { $0.placeName == "강남역 2호선" })
        let crossroad = try XCTUnwrap(places.first { $0.placeName == "강남역사거리" })
        XCTAssertEqual(station.displayAddress, "서울 강남구 강남대로 지하 396")
        XCTAssertEqual(crossroad.displayAddress, "서울 강남구 역삼동")
    }

    func test_TH1685_TC6_hasMore면_마지막행노출시_다음커서로_이어붙인다() throws {
        let mapRepository = MockMapRepository()
        let firstPage = try page("AddressKeywordSearchFirstPage")
        mapRepository.searchAddressesByKeywordResults = [
            .success(firstPage),
            .success(try page("AddressKeywordSearchSecondPage"))
        ]
        let viewModel = SearchAddressViewModel(mapRepository: mapRepository, userRepository: MockUserRepository(), logManager: MockLogManager())
        let firstPlaces = search(viewModel, keyword: "강남역")
        let nextPage = expectAddressItems(viewModel) { $0.count > firstPlaces.count }
        var places: [SearchedPlace] = []
        viewModel.output.sections
            .sink { places = Self.addressItems(in: $0) ?? places }
            .store(in: &cancellables)

        viewModel.input.willDisplayAddressCell.send(firstPlaces.count - 1)

        wait(for: [nextPage], timeout: 2)
        XCTAssertEqual(mapRepository.searchAddressesByKeywordInputs, [
            AddressKeywordSearchInput(query: "강남역", cursor: nil, size: 10),
            AddressKeywordSearchInput(query: "강남역", cursor: firstPage.cursor.nextCursor, size: 10)
        ])
        XCTAssertEqual(places.prefix(firstPlaces.count).map(\.placeName), firstPlaces.map(\.placeName))
        XCTAssertEqual(places.last?.placeName, "강남역와이즈플레이스오피스텔")
    }

    func test_TH1685_TC6_hasMore가false면_다음페이지를부르지않는다() throws {
        let mapRepository = MockMapRepository()
        mapRepository.searchAddressesByKeywordResults = [.success(try page("AddressKeywordSearchLastPage"))]
        let viewModel = SearchAddressViewModel(mapRepository: mapRepository, userRepository: MockUserRepository(), logManager: MockLogManager())
        let places = search(viewModel, keyword: "구글코리아")

        viewModel.input.willDisplayAddressCell.send(places.count - 1)

        XCTAssertEqual(mapRepository.searchAddressesByKeywordInputs.count, 1)
    }

    func test_TH1685_TC7_새키워드를입력하면_커서없이첫페이지로_결과를대체한다() throws {
        let mapRepository = MockMapRepository()
        mapRepository.searchAddressesByKeywordResults = [
            .success(try page("AddressKeywordSearchFirstPage")),
            .success(try page("AddressKeywordSearchLastPage"))
        ]
        let viewModel = SearchAddressViewModel(mapRepository: mapRepository, userRepository: MockUserRepository(), logManager: MockLogManager())
        _ = search(viewModel, keyword: "강남역")

        let places = search(viewModel, keyword: "구글코리아")

        XCTAssertEqual(mapRepository.searchAddressesByKeywordInputs.last, AddressKeywordSearchInput(query: "구글코리아", cursor: nil, size: 10))
        XCTAssertEqual(places.map(\.placeName), ["구글코리아", "구글페이먼트코리아"])
    }

    func test_TH1685_TC7_새키워드검색이실패해도_보이는이전결과를선택할수있다() throws {
        let mapRepository = MockMapRepository()
        mapRepository.searchAddressesByKeywordResults = [
            .success(try page("AddressKeywordSearchLastPage")),
            .failure(MockError.notStubbed())
        ]
        let viewModel = SearchAddressViewModel(mapRepository: mapRepository, userRepository: MockUserRepository(), logManager: MockLogManager())
        _ = search(viewModel, keyword: "구글코리아")
        let failed = expectation(description: "error")
        viewModel.output.showErrorAlert
            .sink { _ in failed.fulfill() }
            .store(in: &cancellables)
        var selectedPlace: SearchedPlace?
        viewModel.output.selectAddress
            .sink { selectedPlace = $0 }
            .store(in: &cancellables)
        viewModel.input.inputKeyword.send("구글")
        wait(for: [failed], timeout: 2)

        viewModel.input.didTapAddress.send(0)

        XCTAssertEqual(selectedPlace?.placeName, "구글코리아")
    }

    func test_TH1685_TC11_검색어를지우면_대기중이거나진행중인검색결과가_최근검색목록을덮지않는다() throws {
        let mapRepository = MockMapRepository()
        mapRepository.searchAddressesByKeywordResults = [
            .success(try page("AddressKeywordSearchFirstPage")),
            .success(try page("AddressKeywordSearchLastPage"))
        ]
        let viewModel = SearchAddressViewModel(mapRepository: mapRepository, userRepository: MockUserRepository(), logManager: MockLogManager())
        let addressShown = expectAddressItems(viewModel) { _ in true }
        addressShown.isInverted = true

        viewModel.input.inputKeyword.send("강남역")
        viewModel.input.inputKeyword.send("구글코리아")
        viewModel.input.inputKeyword.send("")

        wait(for: [addressShown], timeout: 1)
        XCTAssertLessThanOrEqual(mapRepository.searchAddressesByKeywordInputs.count, 1)
    }

    func test_TH1685_TC8_결과를선택하면_장소를전달하고_최근검색에저장한다() throws {
        let mapRepository = MockMapRepository()
        mapRepository.searchAddressesByKeywordResults = [.success(try page("AddressKeywordSearchLastPage"))]
        let userRepository = MockUserRepository()
        let viewModel = SearchAddressViewModel(mapRepository: mapRepository, userRepository: userRepository, logManager: MockLogManager())
        _ = search(viewModel, keyword: "구글코리아")
        var selectedPlace: SearchedPlace?
        viewModel.output.selectAddress
            .sink { selectedPlace = $0 }
            .store(in: &cancellables)
        let saved = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in userRepository.savedMyPlaces.isEmpty == false },
            object: nil
        )

        viewModel.input.didTapAddress.send(0)

        wait(for: [saved], timeout: 2)
        XCTAssertEqual(selectedPlace?.placeName, "구글코리아")
        XCTAssertEqual(selectedPlace?.location, LocationResponse(latitude: 37.50006543525817, longitude: 127.03615478288279))
        let savedPlace = try XCTUnwrap(userRepository.savedMyPlaces.first)
        XCTAssertEqual(savedPlace.placeType, .recentSearch)
        XCTAssertEqual(savedPlace.input.placeName, "구글코리아")
        XCTAssertEqual(savedPlace.input.roadAddressName, "서울 강남구 테헤란로 152")
        XCTAssertEqual(savedPlace.input.addressName, "서울 강남구 역삼동 737")
        XCTAssertEqual(savedPlace.input.location.latitude, "37.50006543525817")
        XCTAssertEqual(savedPlace.input.location.longitude, "127.03615478288279")
    }

    private func page(_ fixture: String) throws -> ContentsWithCursorResponse<AddressKeywordSearchResponse> {
        try FixtureLoader.decode(ContentsWithCursorResponse<AddressKeywordSearchResponse>.self, from: fixture)
    }

    private func search(_ viewModel: SearchAddressViewModel, keyword: String) -> [SearchedPlace] {
        var places: [SearchedPlace] = []
        let loaded = expectation(description: "search \(keyword)")
        loaded.assertForOverFulfill = false
        let cancellable = viewModel.output.sections
            .compactMap(Self.addressItems(in:))
            .sink {
                places = $0
                loaded.fulfill()
            }

        viewModel.input.inputKeyword.send(keyword)

        wait(for: [loaded], timeout: 2)
        cancellable.cancel()
        return places
    }

    private func expectAddressItems(
        _ viewModel: SearchAddressViewModel,
        where predicate: @escaping ([SearchedPlace]) -> Bool
    ) -> XCTestExpectation {
        let matched = expectation(description: "address items")
        matched.assertForOverFulfill = false
        viewModel.output.sections
            .compactMap(Self.addressItems(in:))
            .filter(predicate)
            .sink { _ in matched.fulfill() }
            .store(in: &cancellables)
        return matched
    }

    private static func addressItems(in sections: [SearchAddressSection]) -> [SearchedPlace]? {
        guard let section = sections.first(where: { $0.type == .address }) else { return nil }

        return section.items.compactMap {
            guard case .address(let place) = $0 else { return nil }

            return place
        }
    }
}
