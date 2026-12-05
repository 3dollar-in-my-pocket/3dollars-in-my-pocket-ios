import Combine
import CoreLocation
import XCTest

import Common
import Log
import Model
@testable import Home

@MainActor
final class HomeListCarouselTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()
    private let carouselId = "NEW_STORES"
    private let searchArea = HomeSearchArea(location: CLLocation(latitude: 37.4979, longitude: 127.0276), maxDistance: 3000)

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    // MARK: TH-1642 TC3

    func test_TH1642_TC3_주변가게캐러셀이보이면_캐러셀impressionLog를전송한다() throws {
        // Given
        let logManager = MockLogManager()
        let viewModel = makeViewModel(logManager: logManager)
        viewModel.input.updateCards.send(try makeListResponse().cards)

        // When
        viewModel.sectionViewModel.input.action.send(.willDisplayItem(id: carouselId))

        // Then
        XCTAssertEqual(logManager.sentEvents.count, 1)
        let event = try XCTUnwrap(logManager.sentEvents.first)
        XCTAssertEqual(event.name, .impression)
        XCTAssertEqual(event.parameters["object_type"] as? String, "carousel")
        XCTAssertEqual(event.parameters["object_id"] as? String, "curation_carousel")
        XCTAssertEqual(event.parameters["tabId"] as? String, "DEFAULT")
        XCTAssertEqual(event.parameters["carouselId"] as? String, carouselId)
    }

    // MARK: TH-1642 TC4

    func test_TH1642_TC4_주변가게캐러셀칩을누르면_주변가게탭id로카드를다시불러와_그캐러셀만교체한다() async throws {
        // Given
        let screenRepository = MockScreenRepository()
        screenRepository.fetchHomeCurationCarouselCardsResult = .success(
            try FixtureLoader.decode(HomeCurationCarouselCardsResponse.self, from: "HomeCurationCarouselCards")
        )
        let viewModel = makeViewModel(screenRepository: screenRepository)
        viewModel.input.setTabSection.send(try makeTabSection())
        viewModel.input.updateCards.send(try makeListResponse(withCategoryFilters: true).cards)
        viewModel.input.didReplaceCards.send(searchArea)
        let replaced = expectation(description: "replaced")
        replaced.assertForOverFulfill = false
        viewModel.sectionViewModel.output.items
            .compactMap { [carouselId] items in items.compactMap { item -> HomeCurationCarouselViewData? in
                guard case .carousel(let carousel) = item, carousel.carouselId == carouselId else { return nil }
                return carousel
            }.first }
            .filter { $0.cards.map(\.cardId) == ["S:12805610", "S:12805286"] }
            .sink { _ in replaced.fulfill() }
            .store(in: &cancellables)

        // When
        viewModel.sectionViewModel.input.action.send(.didTapCarouselCategory(carouselId: carouselId, categoryId: "FRUIT_SANDO"))

        // Then
        await fulfillment(of: [replaced], timeout: 5)
        let call = try XCTUnwrap(screenRepository.fetchHomeCurationCarouselCardsCalls.first)
        XCTAssertEqual(screenRepository.fetchHomeCurationCarouselCardsCalls.count, 1)
        XCTAssertEqual(call.curationTabId, "DEFAULT")
        XCTAssertEqual(call.carouselId, carouselId)
        XCTAssertEqual(call.input.categoryId, "FRUIT_SANDO")
        XCTAssertEqual(call.input.mapLatitude, 37.4979)
        XCTAssertEqual(call.input.maxDistanceM, 3000)
        let basicCardIds = viewModel.sectionViewModel.output.items.value.compactMap { item -> String? in
            guard case .basicCard(let card, _) = item else { return nil }
            return card.cardId
        }
        XCTAssertEqual(basicCardIds, ["S:12806244", "S:12804906", "S:12804902", "S:12804901"])
    }

    func test_TH1642_TC4_재검색응답이오기전에칩을누르면_지금보이는목록을불러온위치로재조회한다() async throws {
        // Given
        let screenRepository = MockScreenRepository()
        screenRepository.fetchHomeCurationCarouselCardsResult = .success(
            try FixtureLoader.decode(HomeCurationCarouselCardsResponse.self, from: "HomeCurationCarouselCards")
        )
        let viewModel = makeViewModel(screenRepository: screenRepository)
        viewModel.input.setTabSection.send(try makeTabSection())
        viewModel.input.updateCards.send(try makeListResponse(withCategoryFilters: true).cards)
        viewModel.input.didReplaceCards.send(searchArea)
        viewModel.input.setSearchArea.send(HomeSearchArea(location: CLLocation(latitude: 37.5665, longitude: 126.9780), maxDistance: 1000))

        // When
        viewModel.sectionViewModel.input.action.send(.didTapCarouselCategory(carouselId: carouselId, categoryId: "FRUIT_SANDO"))
        await waitUntil { screenRepository.fetchHomeCurationCarouselCardsCalls.isNotEmpty }

        // Then
        let call = try XCTUnwrap(screenRepository.fetchHomeCurationCarouselCardsCalls.first)
        XCTAssertEqual(call.input.mapLatitude, 37.4979)
        XCTAssertEqual(call.input.maxDistanceM, 3000)
    }

    func test_TH1642_TC4_서버가주변가게탭을주지않으면_탭id를지어내지않고_칩재조회를하지않는다() async throws {
        // Given
        let screenRepository = MockScreenRepository()
        let viewModel = makeViewModel(screenRepository: screenRepository)
        viewModel.input.updateCards.send(try makeListResponse(withCategoryFilters: true).cards)
        viewModel.input.didReplaceCards.send(searchArea)

        // When
        viewModel.sectionViewModel.input.action.send(.didTapCarouselCategory(carouselId: carouselId, categoryId: "FRUIT_SANDO"))
        try await Task.sleep(nanoseconds: 100_000_000)

        // Then
        XCTAssertTrue(screenRepository.fetchHomeCurationCarouselCardsCalls.isEmpty)
    }

    // MARK: TH-1642 TC5

    func test_TH1642_TC5_주변가게캐러셀가게카드를누르면_클릭로그후_요즘뜨는과같이가게위치로가게선택을전달한다() async throws {
        // Given
        let logManager = MockLogManager()
        let storeRepository = MockStoreRepository()
        storeRepository.fetchStoreResult = .success(
            try FixtureLoader.decode(StoreDetailResponse.self, from: "StoreDetailUserStore")
        )
        let viewModel = makeViewModel(storeRepository: storeRepository, logManager: logManager)
        viewModel.input.updateCards.send(try makeListResponse().cards)
        let selected = expectation(description: "didSelectStore")
        var selectedStore: HomeCurationSelectedStore?
        var routeCount = 0
        viewModel.output.didSelectStore
            .sink { selectedStore = $0; selected.fulfill() }
            .store(in: &cancellables)
        viewModel.output.route
            .sink { _ in routeCount += 1 }
            .store(in: &cancellables)

        // When
        viewModel.sectionViewModel.input.action.send(.didTapCarouselCard(carouselId: carouselId, cardId: "S:12806286"))

        // Then
        await fulfillment(of: [selected], timeout: 5)
        let store = try XCTUnwrap(selectedStore)
        XCTAssertEqual(store.storeId, 12806286)
        XCTAssertEqual(store.latitude, 37.4983268205018, accuracy: 0.000001)
        XCTAssertEqual(storeRepository.fetchStoreInputs.map(\.storeId), ["12806286"])
        XCTAssertEqual(routeCount, 0)
        let clicks = logManager.sentEvents.filter { $0.name == .click }
        XCTAssertEqual(clicks.count, 1)
        XCTAssertEqual(clicks.first?.parameters["object_id"] as? String, "store")
        XCTAssertEqual(clicks.first?.parameters["store_id"] as? String, "12806286")
        XCTAssertEqual(clicks.first?.parameters["tabId"] as? String, "DEFAULT")
    }

    // MARK: - Helpers

    private func makeViewModel(
        screenRepository: MockScreenRepository = MockScreenRepository(),
        storeRepository: MockStoreRepository = MockStoreRepository(),
        logManager: MockLogManager = MockLogManager()
    ) -> HomeListViewModel {
        HomeListViewModel(dependency: .init(
            screenRepository: screenRepository,
            storeRepository: storeRepository,
            logManager: logManager
        ))
    }

    private func waitUntil(_ condition: () -> Bool) async {
        var attempts = 0
        while condition() == false, attempts < 100 {
            attempts += 1
            try? await Task.sleep(nanoseconds: 20_000_000)
        }
    }

    private func makeTabSection() throws -> HomeBottomSheetTabSection {
        let response = try FixtureLoader.decode(HomeFilterScreenResponse.self, from: "HomeFilterScreenWithBottomSheetTab")
        return try XCTUnwrap(response.sections.compactMap { $0 as? HomeBottomSheetTabSection }.first)
    }

    private func makeListResponse(withCategoryFilters: Bool = false) throws -> HomeListSectionResponse {
        var list = try fixtureObject("HomeListSectionWithCarousel")
        if withCategoryFilters {
            let curationItems = try fixtureObject("HomeCurationSection")["items"] as? [[String: Any]] ?? []
            let curationCarousel = try XCTUnwrap(curationItems.first { $0["type"] as? String == "CAROUSEL" })
            var cards = try XCTUnwrap(list["cards"] as? [[String: Any]])
            let index = try XCTUnwrap(cards.firstIndex { $0["type"] as? String == "CAROUSEL" })
            cards[index]["categoryFilters"] = curationCarousel["categoryFilters"]
            cards[index]["defaultCategoryId"] = curationCarousel["defaultCategoryId"]
            list["cards"] = cards
        }
        return try JSONDecoder().decode(HomeListSectionResponse.self, from: JSONSerialization.data(withJSONObject: list))
    }

    private func fixtureObject(_ name: String) throws -> [String: Any] {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: name, withExtension: "json"))
        return try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
    }
}
