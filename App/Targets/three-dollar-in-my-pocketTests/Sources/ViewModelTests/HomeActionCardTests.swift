import Combine
import CoreLocation
import XCTest

import Common
import Log
import Model
import Networking
@testable import Home

@MainActor
final class HomeActionCardTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()
    private let location = CLLocation(latitude: 37.4979, longitude: 127.0276)

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    func test_TH1781_TC3_알림받기를누르면_홈리스트조회위치로모달을열고_서버clickLog를그대로보낸다() throws {
        let logManager = MockLogManager()
        let viewModel = try makeListViewModel(logManager: logManager)
        var searchAreas: [HomeSearchArea] = []
        viewModel.output.openInterestAreaAlert.sink { searchAreas.append($0) }.store(in: &cancellables)

        viewModel.sectionViewModel.input.action.send(.didTapActionButton(cardId: "NEW_STORE_ALERT"))

        XCTAssertEqual(searchAreas, [HomeSearchArea(location: location, maxDistance: 1000)])
        let event = try XCTUnwrap(logManager.sentEvents.first)
        XCTAssertEqual(logManager.sentEvents.count, 1)
        XCTAssertEqual(event.parameters["object_id"] as? String, "new_store_alert")
        XCTAssertEqual(event.parameters["object_type"] as? String, "button")
    }

    func test_TH1781_TC4_제보하기를누르면_제보화면을열고_서버clickLog를그대로보낸다() throws {
        let logManager = MockLogManager()
        let viewModel = try makeListViewModel(logManager: logManager)
        var openCount = 0
        viewModel.output.openStoreCreate.sink { openCount += 1 }.store(in: &cancellables)

        viewModel.sectionViewModel.input.action.send(.didTapActionButton(cardId: "STORE_REPORT"))

        XCTAssertEqual(openCount, 1)
        XCTAssertEqual(logManager.sentEvents.first?.parameters["object_id"] as? String, "store_report")
    }

    func test_TH1781_TC5_카드가보이면_impressionLog를보내고_카드자체를누르면아무일도없다() throws {
        let logManager = MockLogManager()
        let viewModel = try makeListViewModel(logManager: logManager)
        var openCount = 0
        viewModel.output.openInterestAreaAlert.sink { _ in openCount += 1 }.store(in: &cancellables)

        viewModel.sectionViewModel.input.action.send(.willDisplayItem(id: "NEW_STORE_ALERT"))
        viewModel.sectionViewModel.input.action.send(.didTapItem(id: "NEW_STORE_ALERT"))

        XCTAssertEqual(logManager.sentEvents.count, 1)
        XCTAssertEqual(logManager.sentEvents.first?.parameters["object_type"] as? String, "card")
        XCTAssertEqual(openCount, 0)
    }

    func test_TH1781_TC6_저장하면_홈을다시조회하지않고_알림카드만지우고토스트를띄운다() async throws {
        let screenRepository = try makeScreenRepository()
        let viewModel = makeHomeViewModel(screenRepository: screenRepository)
        await loadCards(of: viewModel) { viewModel.input.didSigninForInterestArea.send(()) }
        var cards: [HomeSectionItem] = []
        var toasts: [String] = []
        viewModel.output.bottomSheetCards.sink { cards = $0 }.store(in: &cancellables)
        viewModel.output.route.sink { route in
            guard case .toast(let message) = route else { return }
            toasts.append(message)
        }
        .store(in: &cancellables)

        viewModel.input.didSaveInterestArea.send(())

        XCTAssertEqual(cards.map(\.id), ["EMPTY:1", "STORE_REPORT"])
        XCTAssertEqual(toasts, [HomeStrings.HomeList.Toast.saveInterestArea])
        XCTAssertEqual(screenRepository.fetchHomeSectionListInputs.count, 1)
    }

    func test_TH1781_TC6_조회중에저장하면_늦게온응답의알림카드도지운다() async throws {
        let viewModel = makeHomeViewModel(screenRepository: try makeScreenRepository())
        var cards: [HomeSectionItem] = []
        viewModel.output.bottomSheetCards.sink { cards = $0 }.store(in: &cancellables)

        await loadCards(of: viewModel) {
            viewModel.input.didSigninForInterestArea.send(())
            viewModel.input.didSaveInterestArea.send(())
        }

        XCTAssertEqual(cards.map(\.id), ["EMPTY:1", "STORE_REPORT"])
    }

    func test_TH1781_TC7_모달에서로그인하면_홈리스트를다시조회한다() async throws {
        let screenRepository = try makeScreenRepository()
        let viewModel = makeHomeViewModel(screenRepository: screenRepository)

        await loadCards(of: viewModel) { viewModel.input.didSigninForInterestArea.send(()) }

        XCTAssertEqual(screenRepository.fetchHomeSectionListInputs.count, 1)
    }

    private func makeListViewModel(logManager: MockLogManager) throws -> HomeListViewModel {
        let response = try FixtureLoader.decode(HomeListSectionResponse.self, from: "HomeListSectionWithActionCard")
        let viewModel = HomeListViewModel(dependency: .init(
            screenRepository: MockScreenRepository(),
            storeRepository: MockStoreRepository(),
            logManager: logManager
        ))
        viewModel.input.updateCards.send(response.cards)
        viewModel.input.didReplaceCards.send(HomeSearchArea(location: location, maxDistance: 1000))
        return viewModel
    }

    private func makeScreenRepository() throws -> MockScreenRepository {
        let response = try FixtureLoader.decode(HomeListSectionResponse.self, from: "HomeListSectionWithActionCard")
        return MockScreenRepository(fetchHomeSectionListResult: .success(response))
    }

    private func makeHomeViewModel(screenRepository: MockScreenRepository) -> HomeViewModel {
        HomeViewModel(dependency: .init(
            screenRepository: screenRepository,
            advertisementRepository: MockAdvertisementRepository(),
            userRepository: MockUserRepository(),
            mapRepository: MockMapRepository(),
            locationManager: MockLocationManager(),
            preference: Preference(name: "HomeActionCardTests"),
            logManager: MockLogManager()
        ))
    }

    private func loadCards(of viewModel: HomeViewModel, trigger: () -> Void) async {
        let loaded = expectation(description: "cards")
        viewModel.output.bottomSheetCardsReplaced.first().sink { _ in loaded.fulfill() }.store(in: &cancellables)
        trigger()
        await fulfillment(of: [loaded], timeout: 5)
    }
}
