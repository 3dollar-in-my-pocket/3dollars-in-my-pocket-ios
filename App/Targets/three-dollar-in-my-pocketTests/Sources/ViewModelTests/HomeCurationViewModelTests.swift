import Combine
import CoreLocation
import XCTest

import Log
import Model
@testable import Home

@MainActor
final class HomeCurationViewModelTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()
    private let location = CLLocation(latitude: 37.497941, longitude: 127.027616)

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    // MARK: TH-1402 TC4

    func test_TH1402_TC4_탭과위치가정해지면_섹션을조회해_아이템을서버순서대로전달한다() async throws {
        // Given
        let repository = MockScreenRepository()
        repository.fetchHomeCurationSectionResult = .success(try makeSection())
        let viewModel = makeViewModel(repository: repository)
        let items = expectItems(viewModel, count: 1)

        // When
        viewModel.input.setTabId.send("CURATION")
        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))

        // Then
        await fulfillment(of: [items.expectation], timeout: 5)
        let received = try items.last.unwrapped()
        let admobItemId = try Self.firstAdmobItemId(try makeSection()).unwrapped()
        XCTAssertEqual(received.map(\.id), ["POPULAR_SNACKS", admobItemId, "TASTE_SNACKS"])
        XCTAssertEqual(repository.fetchHomeCurationSectionCalls.map(\.curationTabId), ["CURATION"])
        XCTAssertEqual(repository.fetchHomeCurationSectionCalls.first?.input.mapLatitude, 37.497941)
        XCTAssertEqual(repository.fetchHomeCurationSectionCalls.first?.input.mapLongitude, 127.027616)
    }

    func test_TH1402_TC4_각캐러셀은_기본카테고리칩만선택되고_응답카드를그대로보여준다() async throws {
        // Given
        let section = try makeSection()
        let repository = MockScreenRepository()
        repository.fetchHomeCurationSectionResult = .success(section)
        let viewModel = makeViewModel(repository: repository)
        let items = expectItems(viewModel, count: 1)

        // When
        viewModel.input.setTabId.send("CURATION")
        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))

        // Then
        await fulfillment(of: [items.expectation], timeout: 5)
        let received = try items.last.unwrapped()
        let carousels = received.compactMap(Self.carousel)
        let responseCarousels = section.items.compactMap(Self.responseCarousel)
        XCTAssertEqual(carousels.count, 2)
        for (carousel, response) in zip(carousels, responseCarousels) {
            XCTAssertEqual(carousel.categories.filter(\.isSelected).map(\.filter.categoryId), [response.defaultCategoryId])
            XCTAssertEqual(carousel.cards, response.cards)
        }
    }

    func test_TH1402_TC4_위치가없으면_섹션을조회하지않는다() async {
        // Given
        let repository = MockScreenRepository()
        let viewModel = makeViewModel(repository: repository)

        // When
        viewModel.input.setTabId.send("CURATION")
        await Task.yield()

        // Then
        XCTAssertTrue(repository.fetchHomeCurationSectionCalls.isEmpty)
    }

    // MARK: TH-1402 TC5

    func test_TH1402_TC5_다른칩을누르면_클릭로그를보내고_해당캐러셀카드만교체한다() async throws {
        // Given
        let logManager = MockLogManager()
        let repository = MockScreenRepository()
        repository.fetchHomeCurationSectionResult = .success(try makeSection())
        let newCards = try FixtureLoader.decode(HomeCurationCarouselCardsResponse.self, from: "HomeCurationCarouselCards")
        repository.fetchHomeCurationCarouselCardsResult = .success(newCards)
        let viewModel = makeViewModel(repository: repository, logManager: logManager)
        let loaded = expectItems(viewModel, count: 1)
        viewModel.input.setTabId.send("CURATION")
        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))
        await fulfillment(of: [loaded.expectation], timeout: 5)
        let before = try loaded.last.unwrapped()
        let replaced = expectItems(viewModel, count: 2)

        // When
        viewModel.sectionViewModel.input.action.send(.didTapCarouselCategory(carouselId: "POPULAR_SNACKS", categoryId: "FRUIT_SANDO"))

        // Then
        await fulfillment(of: [replaced.expectation], timeout: 5)
        let after = try replaced.last.unwrapped()
        let popular = try Self.carousel(after[0]).unwrapped()
        XCTAssertEqual(popular.selectedCategoryId, "FRUIT_SANDO")
        XCTAssertEqual(popular.categories.filter(\.isSelected).map(\.filter.categoryId), ["FRUIT_SANDO"])
        XCTAssertEqual(popular.cards.map(\.cardId), ["S:12805610", "S:12805286"])
        XCTAssertEqual(Self.carousel(after[2]), Self.carousel(before[2]))

        let call = try repository.fetchHomeCurationCarouselCardsCalls.first.unwrapped()
        XCTAssertEqual(call.curationTabId, "CURATION")
        XCTAssertEqual(call.carouselId, "POPULAR_SNACKS")
        XCTAssertEqual(call.input.categoryId, "FRUIT_SANDO")

        XCTAssertEqual(logManager.sentEvents.count, 1)
        let log = try logManager.sentEvents.first.unwrapped()
        XCTAssertEqual(log.name.rawValue, EventName.click.rawValue)
        XCTAssertEqual(log.parameters["object_type"] as? String, "button")
        XCTAssertEqual(log.parameters["object_id"] as? String, "category_filter")
        XCTAssertEqual(log.parameters["categoryId"] as? String, "FRUIT_SANDO")
        XCTAssertEqual(log.parameters["carouselId"] as? String, "POPULAR_SNACKS")
    }

    // MARK: TH-1402 TC6

    func test_TH1402_TC6_가게카드를누르면_가게정보가담긴클릭로그후_가게위치와함께가게선택을전달한다() async throws {
        // Given
        let logManager = MockLogManager()
        let repository = MockScreenRepository()
        repository.fetchHomeCurationSectionResult = .success(try makeSection())
        let storeRepository = MockStoreRepository()
        storeRepository.fetchStoreResult = .success(
            try FixtureLoader.decode(StoreDetailResponse.self, from: "StoreDetailUserStore")
        )
        let viewModel = makeViewModel(repository: repository, storeRepository: storeRepository, logManager: logManager)
        let loaded = expectItems(viewModel, count: 1)
        viewModel.input.setTabId.send("CURATION")
        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))
        await fulfillment(of: [loaded.expectation], timeout: 5)
        let selected = expectation(description: "didSelectStore")
        var selectedStore: HomeCurationSelectedStore?
        var routedLink: SDLink?
        viewModel.sectionViewModel.output.route
            .sink { route in
                switch route {
                case .selectStore(let store):
                    selectedStore = store
                    selected.fulfill()
                case .deepLink(let link):
                    routedLink = link
                case .presentPhotoViewer:
                    break
                }
            }
            .store(in: &cancellables)

        // When
        viewModel.sectionViewModel.input.action.send(.didTapCarouselCard(carouselId: "POPULAR_SNACKS", cardId: "S:116"))

        // Then
        await fulfillment(of: [selected], timeout: 5)
        let store = try selectedStore.unwrapped()
        XCTAssertEqual(store.storeId, 116)
        XCTAssertEqual(store.latitude, 37.4983268205018, accuracy: 0.000001)
        XCTAssertEqual(store.longitude, 127.0256096087437, accuracy: 0.000001)
        XCTAssertEqual(storeRepository.fetchStoreInputs.map(\.storeId), ["116"])
        XCTAssertNil(routedLink)
        let log = try logManager.sentEvents.first.unwrapped()
        XCTAssertEqual(log.parameters["object_type"] as? String, "card")
        XCTAssertEqual(log.parameters["object_id"] as? String, "store")
        XCTAssertEqual(log.parameters["store_id"] as? String, "116")
        XCTAssertEqual(log.parameters["store_type"] as? String, "USER_STORE")
    }

    func test_TH1402_TC6_가게위치조회에실패하면_가게상세링크로이동한다() async throws {
        // Given
        let repository = MockScreenRepository()
        repository.fetchHomeCurationSectionResult = .success(try makeSection())
        let storeRepository = MockStoreRepository()
        let viewModel = makeViewModel(repository: repository, storeRepository: storeRepository)
        let loaded = expectItems(viewModel, count: 1)
        viewModel.input.setTabId.send("CURATION")
        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))
        await fulfillment(of: [loaded.expectation], timeout: 5)
        let routed = expectation(description: "deepLink")
        var routedLink: SDLink?
        var didSelect = false
        viewModel.sectionViewModel.output.route
            .sink { route in
                switch route {
                case .deepLink(let link):
                    routedLink = link
                    routed.fulfill()
                case .selectStore:
                    didSelect = true
                case .presentPhotoViewer:
                    break
                }
            }
            .store(in: &cancellables)

        // When
        viewModel.sectionViewModel.input.action.send(.didTapCarouselCard(carouselId: "POPULAR_SNACKS", cardId: "S:116"))

        // Then
        await fulfillment(of: [routed], timeout: 5)
        XCTAssertEqual(routedLink?.link, "/store?storeId=116&storeType=USER_STORE")
        XCTAssertFalse(didSelect)
    }

    // MARK: TH-1402 TC7

    func test_TH1402_TC7_캐러셀광고카드는_여러번보여도_노출로그를한번만보내고_클릭로그를보낸다() async throws {
        // Given
        let logManager = MockLogManager()
        let section = try makeSection()
        let repository = MockScreenRepository()
        repository.fetchHomeCurationSectionResult = .success(section)
        let viewModel = makeViewModel(repository: repository, logManager: logManager)
        let loaded = expectItems(viewModel, count: 1)
        viewModel.input.setTabId.send("CURATION")
        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))
        await fulfillment(of: [loaded.expectation], timeout: 5)
        let admobCardId = try Self.firstCarouselAdmobCardId(section).unwrapped()

        // When
        viewModel.sectionViewModel.input.action.send(.willDisplayCarouselCard(carouselId: "POPULAR_SNACKS", cardId: admobCardId))
        viewModel.sectionViewModel.input.action.send(.willDisplayCarouselCard(carouselId: "POPULAR_SNACKS", cardId: admobCardId))
        viewModel.sectionViewModel.input.action.send(.didTapCarouselCard(carouselId: "POPULAR_SNACKS", cardId: admobCardId))

        // Then
        XCTAssertEqual(logManager.sentEvents.map(\.name.rawValue), [EventName.impression.rawValue, EventName.click.rawValue])
        XCTAssertEqual(logManager.sentEvents.map { $0.parameters["object_id"] as? String }, ["admob", "admob"])
    }

    func test_TH1402_TC7_캐러셀사이광고는_여러번보여도_노출로그를한번만보내고_클릭로그를보낸다() async throws {
        // Given
        let logManager = MockLogManager()
        let section = try makeSection()
        let repository = MockScreenRepository()
        repository.fetchHomeCurationSectionResult = .success(section)
        let viewModel = makeViewModel(repository: repository, logManager: logManager)
        let loaded = expectItems(viewModel, count: 1)
        viewModel.input.setTabId.send("CURATION")
        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))
        await fulfillment(of: [loaded.expectation], timeout: 5)
        let admobItemId = try Self.firstAdmobItemId(section).unwrapped()

        // When
        viewModel.sectionViewModel.input.action.send(.willDisplayItem(id: admobItemId))
        viewModel.sectionViewModel.input.action.send(.willDisplayItem(id: admobItemId))
        viewModel.sectionViewModel.input.action.send(.didTapItem(id: admobItemId))

        // Then
        XCTAssertEqual(logManager.sentEvents.map(\.name.rawValue), [EventName.impression.rawValue, EventName.click.rawValue])
        XCTAssertEqual(logManager.sentEvents.first?.parameters["tabId"] as? String, "CURATION")
    }

    // MARK: TH-1466 TC1

    func test_TH1466_TC1_큐레이션섹션을받으면_서버섹션노출로그를한번보낸다() async throws {
        // Given
        let logManager = MockLogManager()
        let repository = MockScreenRepository()
        repository.fetchHomeCurationSectionResult = .success(try makeSection(from: "HomeCurationSectionWithLogs"))
        let viewModel = makeViewModel(repository: repository, logManager: logManager)
        let loaded = expectItems(viewModel, count: 1)

        // When
        viewModel.input.setTabId.send("CURATION")
        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))

        // Then
        await fulfillment(of: [loaded.expectation], timeout: 5)
        XCTAssertEqual(logManager.sentEvents.count, 1)
        let event = try XCTUnwrap(logManager.sentEvents.first)
        XCTAssertEqual(event.name.rawValue, EventName.impression.rawValue)
        XCTAssertEqual(event.screen.rawValue, "home")
        XCTAssertEqual(event.parameters["object_type"] as? String, "section")
        XCTAssertEqual(event.parameters["object_id"] as? String, "home_curation")
        XCTAssertEqual(event.parameters["tabId"] as? String, "CURATION")
    }

    // MARK: TH-1466 TC3

    func test_TH1466_TC3_캐러셀가게카드는_여러번보여도_서버노출로그를한번만보낸다() async throws {
        // Given
        let logManager = MockLogManager()
        let repository = MockScreenRepository()
        repository.fetchHomeCurationSectionResult = .success(try makeSection(from: "HomeCurationSectionWithLogs"))
        let viewModel = makeViewModel(repository: repository, logManager: logManager)
        let loaded = expectItems(viewModel, count: 1)
        viewModel.input.setTabId.send("CURATION")
        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))
        await fulfillment(of: [loaded.expectation], timeout: 5)
        let sentCount = logManager.sentEvents.count

        // When
        viewModel.sectionViewModel.input.action.send(.willDisplayCarouselCard(carouselId: "POPULAR_SNACKS", cardId: "S:47"))
        viewModel.sectionViewModel.input.action.send(.willDisplayCarouselCard(carouselId: "POPULAR_SNACKS", cardId: "S:47"))
        viewModel.sectionViewModel.input.action.send(.willDisplayCarouselCard(carouselId: "POPULAR_SNACKS", cardId: "S:525011"))

        // Then
        let events = Array(logManager.sentEvents.dropFirst(sentCount))
        XCTAssertEqual(events.map(\.name.rawValue), [EventName.impression.rawValue, EventName.impression.rawValue])
        XCTAssertEqual(events.map { $0.parameters["object_type"] as? String }, ["card", "card"])
        XCTAssertEqual(events.map { $0.parameters["store_id"] as? String }, ["47", "525011"])
        XCTAssertEqual(events.first?.parameters["position"] as? String, "1")
    }

    func test_TH1466_TC3_카테고리를바꿔새로받은카드는_노출로그를다시보낸다() async throws {
        // Given
        let logManager = MockLogManager()
        let repository = MockScreenRepository()
        repository.fetchHomeCurationSectionResult = .success(try makeSection(from: "HomeCurationSectionWithLogs"))
        repository.fetchHomeCurationCarouselCardsResult = .success(
            try FixtureLoader.decode(HomeCurationCarouselCardsResponse.self, from: "HomeCurationCarouselCardsWithLogs")
        )
        let viewModel = makeViewModel(repository: repository, logManager: logManager)
        let items = expectItems(viewModel, count: 3)
        viewModel.input.setTabId.send("CURATION")
        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))
        let loaded = expectItems(viewModel, count: 1)
        await fulfillment(of: [loaded.expectation], timeout: 5)

        // When
        viewModel.sectionViewModel.input.action.send(.didTapCarouselCategory(carouselId: "POPULAR_SNACKS", categoryId: "FRUIT_SANDO"))
        await fulfillment(of: [items.expectation], timeout: 5)
        let sentCount = logManager.sentEvents.count
        viewModel.sectionViewModel.input.action.send(.willDisplayCarouselCard(carouselId: "POPULAR_SNACKS", cardId: "S:12805812"))

        // Then
        let events = Array(logManager.sentEvents.dropFirst(sentCount))
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events.first?.parameters["categoryId"] as? String, "FRUIT_SANDO")
        XCTAssertEqual(events.first?.parameters["store_id"] as? String, "12805812")
    }

    func test_TH1466_TC3_노출로그가없는가게카드는_로그를보내지않는다() async throws {
        // Given
        let logManager = MockLogManager()
        let repository = MockScreenRepository()
        repository.fetchHomeCurationSectionResult = .success(try makeSection())
        let viewModel = makeViewModel(repository: repository, logManager: logManager)
        let loaded = expectItems(viewModel, count: 1)
        viewModel.input.setTabId.send("CURATION")
        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))
        await fulfillment(of: [loaded.expectation], timeout: 5)

        // When
        viewModel.sectionViewModel.input.action.send(.willDisplayCarouselCard(carouselId: "POPULAR_SNACKS", cardId: "S:116"))

        // Then
        XCTAssertTrue(logManager.sentEvents.isEmpty)
    }
}

extension HomeCurationViewModelTests {
    private func makeViewModel(
        repository: MockScreenRepository,
        storeRepository: MockStoreRepository = MockStoreRepository(),
        logManager: MockLogManager = MockLogManager()
    ) -> HomeCurationViewModel {
        HomeCurationViewModel(dependency: .init(
            screenRepository: repository,
            storeRepository: storeRepository,
            logManager: logManager
        ))
    }

    private func makeSection(from fileName: String = "HomeCurationSection") throws -> HomeCurationSectionResponse {
        try FixtureLoader.decode(HomeCurationSectionResponse.self, from: fileName)
    }

    private func expectItems(_ viewModel: HomeCurationViewModel, count: Int) -> ItemsRecorder {
        let recorder = ItemsRecorder(expectation: expectation(description: "items"))
        recorder.expectation.expectedFulfillmentCount = count
        recorder.expectation.assertForOverFulfill = false
        viewModel.sectionViewModel.output.items
            .dropFirst()
            .sink { [recorder] items in
                recorder.values.append(items)
                recorder.expectation.fulfill()
            }
            .store(in: &cancellables)
        return recorder
    }

    private static func carousel(_ item: HomeSectionItemViewData) -> HomeCurationCarouselViewData? {
        guard case .carousel(let carousel) = item else { return nil }
        return carousel
    }

    private static func responseCarousel(_ item: HomeSectionItem) -> HomeCurationCarousel? {
        guard case .carousel(let carousel) = item else { return nil }
        return carousel
    }

    private static func firstCarouselAdmobCardId(_ section: HomeCurationSectionResponse) -> String? {
        guard case .carousel(let carousel) = section.items.first else { return nil }
        for case .admobCard(let admob) in carousel.cards {
            return admob.cardId
        }
        return nil
    }

    private static func firstAdmobItemId(_ section: HomeCurationSectionResponse) -> String? {
        for case .admobCard(let admob) in section.items {
            return admob.cardId
        }
        return nil
    }
}

private final class ItemsRecorder {
    let expectation: XCTestExpectation
    var values: [[HomeSectionItemViewData]] = []

    var last: [HomeSectionItemViewData]? {
        values.last
    }

    init(expectation: XCTestExpectation) {
        self.expectation = expectation
    }
}

private extension Optional {
    func unwrapped(file: StaticString = #filePath, line: UInt = #line) throws -> Wrapped {
        try XCTUnwrap(self, file: file, line: line)
    }
}
