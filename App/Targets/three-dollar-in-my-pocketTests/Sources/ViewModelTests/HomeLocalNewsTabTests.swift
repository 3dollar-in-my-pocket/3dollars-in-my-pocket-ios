import Combine
import CoreLocation
import XCTest

import Common
import Log
import Model
@testable import Home

@MainActor
final class HomeLocalNewsTabTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()
    private let location = CLLocation(latitude: 37.4979, longitude: 127.0276)
    private let newsTabIndex = 2

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    func test_TH1426_TC1_NEWS를포함한3탭이오면_서버순서로노출하고_서버기본탭을선택한다() throws {
        let viewModel = makeViewModel()

        viewModel.input.setTabSection.send(try makeTabSection())

        let tabs = viewModel.output.tabs.value
        XCTAssertEqual(tabs.map(\.tab.tabId), ["DEFAULT", "CURATION", "NEWS"])
        XCTAssertEqual(tabs.map(\.tab.viewType), [.storeList, .curation, .news])
        XCTAssertEqual(tabs.map(\.isSelected), [true, false, false])
        XCTAssertEqual(viewModel.output.selectedViewType.value, .storeList)
    }

    func test_TH1426_TC2_동네소식탭을누르면_탭클릭로그후_지도좌표로소식을불러온다() throws {
        let logManager = MockLogManager()
        let viewModel = makeViewModel(logManager: logManager)
        viewModel.input.setTabSection.send(try makeTabSection())
        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))
        var loadedRequests: [HomeListViewModel.NewsSectionRequest] = []
        viewModel.output.loadNews
            .sink { loadedRequests.append($0) }
            .store(in: &cancellables)

        viewModel.input.didTapTab.send(newsTabIndex)

        XCTAssertEqual(viewModel.output.selectedViewType.value, .news)
        XCTAssertEqual(logManager.sentEvents.filter { $0.name == .click }.last?.parameters["value"] as? String, "NEWS")
        XCTAssertEqual(loadedRequests.map(\.tabId), ["NEWS"])
        XCTAssertEqual(loadedRequests.map(\.searchArea.latitude), [location.coordinate.latitude])
        XCTAssertEqual(loadedRequests.map(\.searchArea.longitude), [location.coordinate.longitude])
    }

    func test_TH1426_TC4_동네소식탭에서지도좌표가바뀌면_새좌표로소식을다시불러온다() throws {
        let viewModel = makeViewModel()
        viewModel.input.setTabSection.send(try makeTabSection())
        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))
        viewModel.input.didTapTab.send(newsTabIndex)
        var loadedLatitudes: [Double] = []
        viewModel.output.loadNews
            .sink { loadedLatitudes.append($0.searchArea.latitude) }
            .store(in: &cancellables)

        viewModel.input.setSearchArea.send(HomeSearchArea(location: CLLocation(latitude: 37.5665, longitude: 126.9780), maxDistance: nil))

        XCTAssertEqual(loadedLatitudes, [37.5665])
    }

    func test_TH1426_TC4_다른탭을보는동안에는_지도좌표가바뀌어도_소식을불러오지않는다() throws {
        let viewModel = makeViewModel()
        viewModel.input.setTabSection.send(try makeTabSection())
        var loadCount = 0
        viewModel.output.loadNews
            .sink { _ in loadCount += 1 }
            .store(in: &cancellables)

        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))

        XCTAssertEqual(loadCount, 0)
    }

    func test_TH1426_TC10_마지막으로본소식보다새소식이있으면_동네소식탭에빨간점이보인다() async throws {
        let preference = makePreference(lastSeenFeedId: "6ad390b8279bd19eba6157f5")
        let viewModel = makeViewModel(feedRepository: try makeFeedRepository(), preference: preference)
        viewModel.input.setTabSection.send(try makeTabSection())

        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))

        await waitForNewsBadge(viewModel, equals: true)
        XCTAssertEqual(viewModel.output.tabs.value.map(\.hasNewBadge), [false, false, true])
    }

    func test_TH1426_TC11_동네소식탭을열면_빨간점이사라지고_최신소식을본것으로저장한다() async throws {
        let preference = makePreference(lastSeenFeedId: "6ad390b8279bd19eba6157f5")
        let viewModel = makeViewModel(feedRepository: try makeFeedRepository(), preference: preference)
        viewModel.input.setTabSection.send(try makeTabSection())
        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))
        await waitForNewsBadge(viewModel, equals: true)

        viewModel.input.didTapTab.send(newsTabIndex)

        XCTAssertEqual(viewModel.output.tabs.value.map(\.hasNewBadge), [false, false, false])
        XCTAssertEqual(preference.lastSeenLocalNewsFeedId, "6ad7645103e011c1ebc9ffd5")
    }

    func test_TH1426_TC11_동네소식탭이선택된동안새소식을받아도_빨간점을보이지않는다() async throws {
        let preference = makePreference(lastSeenFeedId: "6ad390b8279bd19eba6157f5")
        let feedRepository = try makeFeedRepository()
        let viewModel = makeViewModel(feedRepository: feedRepository, preference: preference)
        viewModel.input.setTabSection.send(try makeTabSection())
        viewModel.input.didTapTab.send(newsTabIndex)
        let updated = expectTabsUpdate(viewModel)

        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))

        await fulfillment(of: [updated], timeout: 1)
        XCTAssertEqual(viewModel.output.tabs.value.map(\.hasNewBadge), [false, false, false])
        XCTAssertEqual(preference.lastSeenLocalNewsFeedId, "6ad7645103e011c1ebc9ffd5")
    }

    func test_TH1426_TC12_최신소식을이미봤으면_빨간점을보이지않는다() async throws {
        let preference = makePreference(lastSeenFeedId: "6ad7645103e011c1ebc9ffd5")
        let feedRepository = try makeFeedRepository()
        let viewModel = makeViewModel(feedRepository: feedRepository, preference: preference)
        viewModel.input.setTabSection.send(try makeTabSection())
        let updated = expectTabsUpdate(viewModel)

        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))

        await fulfillment(of: [updated], timeout: 1)
        XCTAssertEqual(viewModel.output.tabs.value.map(\.hasNewBadge), [false, false, false])
        XCTAssertEqual(feedRepository.requestedInputs.first?.size, 1)
    }

    func test_TH1426_TC13_동네소식을한번도열지않았고_소식이있으면_빨간점이보인다() async throws {
        let viewModel = makeViewModel(feedRepository: try makeFeedRepository(), preference: makePreference(lastSeenFeedId: nil))
        viewModel.input.setTabSection.send(try makeTabSection())

        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))

        await waitForNewsBadge(viewModel, equals: true)
    }

    func test_TH1426_TC13_지도영역에소식이없으면_빨간점을보이지않는다() async throws {
        let feedRepository = MockFeedRepository()
        feedRepository.fetchFeedResults = [.success(try makeFeeds(contents: []))]
        let viewModel = makeViewModel(feedRepository: feedRepository, preference: makePreference(lastSeenFeedId: nil))
        viewModel.input.setTabSection.send(try makeTabSection())
        let updated = expectTabsUpdate(viewModel)

        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))

        await fulfillment(of: [updated], timeout: 1)
        XCTAssertEqual(viewModel.output.tabs.value.map(\.hasNewBadge), [false, false, false])
    }

    func test_TH1426_TC19_서버가모르는viewType탭은_숨기고나머지탭은보여준다() throws {
        let viewModel = makeViewModel()

        viewModel.input.setTabSection.send(try makeTabSection(appendingViewType: "RANKING"))

        XCTAssertEqual(viewModel.output.tabs.value.map(\.tab.tabId), ["DEFAULT", "CURATION", "NEWS"])
    }

    func test_TH1593_TC5_새소식확인용최신피드조회에_지도반경이담긴다() async throws {
        let feedRepository = try makeFeedRepository()
        let viewModel = makeViewModel(feedRepository: feedRepository, preference: makePreference(lastSeenFeedId: nil))
        viewModel.input.setTabSection.send(try makeTabSection())
        let updated = expectTabsUpdate(viewModel)

        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: 4200))

        await fulfillment(of: [updated], timeout: 1)
        XCTAssertEqual(feedRepository.requestedInputs.first?.size, 1)
        XCTAssertEqual(feedRepository.requestedInputs.first?.maxDistanceM, 4200)
    }

    func test_TH1593_TC4_동네소식탭을열면_지도반경과함께소식을불러온다() throws {
        let viewModel = makeViewModel()
        viewModel.input.setTabSection.send(try makeTabSection())
        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: 4200))
        var loaded: [HomeListViewModel.NewsSectionRequest] = []
        viewModel.output.loadNews
            .sink { loaded.append($0) }
            .store(in: &cancellables)

        viewModel.input.didTapTab.send(newsTabIndex)

        XCTAssertEqual(loaded.map(\.searchArea.maxDistance), [4200])
    }

    func test_TH1613_TC1_동네소식탭을누르면_소식탭ID로소식을불러오고_받은섹션노출로그를보낸다() throws {
        let logManager = MockLogManager()
        let viewModel = makeViewModel(logManager: logManager)
        viewModel.input.setTabSection.send(try makeTabSection())
        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))
        var loadedTabIds: [String] = []
        viewModel.output.loadNews
            .sink { loadedTabIds.append($0.tabId) }
            .store(in: &cancellables)

        viewModel.input.didTapTab.send(newsTabIndex)
        viewModel.input.receiveNewsImpressionLog.send(try newsImpressionLog())

        XCTAssertEqual(loadedTabIds, ["NEWS"])
        let event = try XCTUnwrap(newsImpressions(logManager).first)
        XCTAssertEqual(newsImpressions(logManager).count, 1)
        XCTAssertEqual(event.screen.rawValue, "home")
        XCTAssertEqual(event.parameters["object_type"] as? String, "section")
        XCTAssertEqual(event.parameters["tabId"] as? String, "NEWS")
    }

    func test_TH1613_TC2_같은지도영역에서동네소식탭에다시들어와도_다시불러오지않고_노출로그도다시보내지않는다() throws {
        let logManager = MockLogManager()
        let viewModel = makeViewModel(logManager: logManager)
        viewModel.input.setTabSection.send(try makeTabSection())
        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))
        var loadCount = 0
        viewModel.output.loadNews
            .sink { _ in loadCount += 1 }
            .store(in: &cancellables)
        viewModel.input.didTapTab.send(newsTabIndex)
        viewModel.input.receiveNewsImpressionLog.send(try newsImpressionLog())

        viewModel.input.didTapTab.send(0)
        viewModel.input.didTapTab.send(newsTabIndex)

        XCTAssertEqual(loadCount, 1)
        XCTAssertEqual(newsImpressions(logManager).count, 1)
    }

    func test_TH1613_TC3_동네소식탭에서지도영역이바뀌면_다시불러오고_새섹션노출로그를보낸다() throws {
        let logManager = MockLogManager()
        let viewModel = makeViewModel(logManager: logManager)
        viewModel.input.setTabSection.send(try makeTabSection())
        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))
        var loadCount = 0
        viewModel.output.loadNews
            .sink { _ in loadCount += 1 }
            .store(in: &cancellables)
        viewModel.input.didTapTab.send(newsTabIndex)
        viewModel.input.receiveNewsImpressionLog.send(try newsImpressionLog())

        viewModel.input.setSearchArea.send(HomeSearchArea(location: CLLocation(latitude: 37.5665, longitude: 126.9780), maxDistance: nil))
        viewModel.input.receiveNewsImpressionLog.send(try newsImpressionLog())

        XCTAssertEqual(loadCount, 2)
        XCTAssertEqual(newsImpressions(logManager).count, 2)
    }

    func test_TH1613_TC4_다른탭을보는동안에는_소식을불러오지않고_노출로그도보내지않는다() throws {
        let logManager = MockLogManager()
        let viewModel = makeViewModel(logManager: logManager)
        viewModel.input.setTabSection.send(try makeTabSection())
        var loadCount = 0
        viewModel.output.loadNews
            .sink { _ in loadCount += 1 }
            .store(in: &cancellables)

        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))
        viewModel.input.receiveNewsImpressionLog.send(try newsImpressionLog())

        XCTAssertEqual(loadCount, 0)
        XCTAssertTrue(newsImpressions(logManager).isEmpty)
    }

    func test_TH1613_TC5_응답전에다른탭으로가면_노출로그를보류했다가_소식탭에돌아올때한번보낸다() throws {
        let logManager = MockLogManager()
        let viewModel = makeViewModel(logManager: logManager)
        viewModel.input.setTabSection.send(try makeTabSection())
        viewModel.input.setSearchArea.send(HomeSearchArea(location: location, maxDistance: nil))
        viewModel.input.didTapTab.send(newsTabIndex)
        viewModel.input.didTapTab.send(0)

        viewModel.input.receiveNewsImpressionLog.send(try newsImpressionLog())
        let impressionsWhileAway = newsImpressions(logManager).count
        viewModel.input.didTapTab.send(newsTabIndex)
        viewModel.input.didTapTab.send(0)
        viewModel.input.didTapTab.send(newsTabIndex)

        XCTAssertEqual(impressionsWhileAway, 0)
        XCTAssertEqual(newsImpressions(logManager).count, 1)
    }

    private func makeViewModel(
        screenRepository: MockScreenRepository = MockScreenRepository(),
        feedRepository: MockFeedRepository = MockFeedRepository(),
        logManager: MockLogManager = MockLogManager(),
        preference: Preference = Preference(name: "HomeLocalNewsTabTests")
    ) -> HomeListViewModel {
        HomeListViewModel(dependency: .init(
            screenRepository: screenRepository,
            feedRepository: feedRepository,
            logManager: logManager,
            preference: preference
        ))
    }

    private func newsImpressionLog() throws -> SDImpressionLog {
        try XCTUnwrap(FixtureLoader.decode(HomeNewsSectionResponse.self, from: "HomeNewsSection").impressionLog)
    }

    private func newsImpressions(_ logManager: MockLogManager) -> [any LogEventType] {
        logManager.sentEvents.filter {
            $0.name.rawValue == EventName.impression.rawValue && $0.parameters["object_id"] as? String == "home_news"
        }
    }

    private func makePreference(lastSeenFeedId: String?) -> Preference {
        let preference = Preference(name: "HomeLocalNewsTabTests")
        preference.lastSeenLocalNewsFeedId = lastSeenFeedId
        return preference
    }

    private func makeTabSection(appendingViewType viewType: String? = nil) throws -> HomeBottomSheetTabSection {
        var data = try fixtureData("HomeFilterScreenWithNewsTab")
        if let viewType {
            var json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
            var sections = try XCTUnwrap(json["sections"] as? [[String: Any]])
            let index = try XCTUnwrap(sections.firstIndex { $0["type"] as? String == "HOME_BOTTOM_SHEET_TAB" })
            var tabs = try XCTUnwrap(sections[index]["tabs"] as? [[String: Any]])
            var unknownTab = try XCTUnwrap(tabs.last)
            unknownTab["tabId"] = viewType
            unknownTab["viewType"] = viewType
            tabs.append(unknownTab)
            sections[index]["tabs"] = tabs
            json["sections"] = sections
            data = try JSONSerialization.data(withJSONObject: json)
        }
        let response = try JSONDecoder().decode(HomeFilterScreenResponse.self, from: data)
        return try XCTUnwrap(response.sections.compactMap { $0 as? HomeBottomSheetTabSection }.first)
    }

    private func makeFeedRepository() throws -> MockFeedRepository {
        let repository = MockFeedRepository()
        repository.fetchFeedResults = [.success(try FixtureLoader.decode(ContentsWithCursorResponse<FeedResponse>.self, from: "LocalNewsFeeds"))]
        return repository
    }

    private func makeFeeds(contents: [[String: Any]]) throws -> ContentsWithCursorResponse<FeedResponse> {
        let json: [String: Any] = ["contents": contents, "cursor": ["hasMore": false]]
        return try JSONDecoder().decode(
            ContentsWithCursorResponse<FeedResponse>.self,
            from: JSONSerialization.data(withJSONObject: json)
        )
    }

    private func fixtureData(_ fileName: String) throws -> Data {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: fileName, withExtension: "json"))
        return try Data(contentsOf: url)
    }

    private func waitForNewsBadge(_ viewModel: HomeListViewModel, equals expected: Bool) async {
        let badge = expectation(description: "news badge")
        badge.assertForOverFulfill = false
        viewModel.output.tabs
            .filter { $0.contains { $0.tab.viewType == .news && $0.hasNewBadge == expected } }
            .sink { _ in badge.fulfill() }
            .store(in: &cancellables)
        await fulfillment(of: [badge], timeout: 3)
    }

    private func expectTabsUpdate(_ viewModel: HomeListViewModel) -> XCTestExpectation {
        let updated = expectation(description: "tabs updated")
        updated.assertForOverFulfill = false
        viewModel.output.tabs
            .dropFirst()
            .sink { _ in updated.fulfill() }
            .store(in: &cancellables)
        return updated
    }
}
