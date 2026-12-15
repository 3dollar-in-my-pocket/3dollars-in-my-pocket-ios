import XCTest

import Common
import Log
@testable import Store

final class AppReviewPromptManagerTests: XCTestCase {
    private var suiteName: String!
    private var preference: Preference!
    private var remoteConfig: MockRemoteConfig!
    private var logManager: MockLogManager!
    private var requestCount = 0
    private var isForegroundSceneAvailable = true
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    override func setUp() {
        super.setUp()
        suiteName = "AppReviewPromptManagerTests-\(UUID().uuidString)"
        preference = Preference(name: suiteName)
        remoteConfig = MockRemoteConfig()
        logManager = MockLogManager()
        requestCount = 0
        isForegroundSceneAvailable = true
    }

    override func tearDown() {
        UserDefaults().removePersistentDomain(forName: suiteName)
        preference = nil
        remoteConfig = nil
        logManager = nil
        suiteName = nil
        super.tearDown()
    }

    func test_TH1741_TC1_RC값이없으면_요청하지않는다() async {
        let manager = makeManager()

        await manager.requestIfNeeded(trigger: .visit, screen: .visitStore)
        await manager.requestIfNeeded(trigger: .review, screen: .reviewBottomSheet)

        XCTAssertEqual(requestCount, 0)
        XCTAssertNil(preference.lastAppReviewRequestDate)
        XCTAssertTrue(logManager.sentEvents.isEmpty)
    }

    func test_TH1741_TC1_RC가control이면_요청하지않는다() async {
        remoteConfig.values = ["abtest_store_review_prompt": "control"]
        let manager = makeManager()

        await manager.requestIfNeeded(trigger: .visit, screen: .visitStore)
        await manager.requestIfNeeded(trigger: .review, screen: .reviewBottomSheet)

        XCTAssertEqual(requestCount, 0)
        XCTAssertTrue(logManager.sentEvents.isEmpty)
    }

    func test_TH1741_TC2_RC가test이고처음이면_한번요청하고요청시각을저장한다() async {
        remoteConfig.values = ["abtest_store_review_prompt": "test"]
        let manager = makeManager()

        await manager.requestIfNeeded(trigger: .visit, screen: .visitStore)

        XCTAssertEqual(requestCount, 1)
        XCTAssertEqual(preference.lastAppReviewRequestDate, now)
    }

    func test_TH1741_TC4_기본간격90일안에다시성공하면_요청하지않는다() async {
        remoteConfig.values = ["abtest_store_review_prompt": "test"]
        preference.lastAppReviewRequestDate = now.addingTimeInterval(-days(89))
        let manager = makeManager()

        await manager.requestIfNeeded(trigger: .visit, screen: .visitStore)

        XCTAssertEqual(requestCount, 0)
        XCTAssertTrue(logManager.sentEvents.isEmpty)
    }

    func test_TH1741_TC4_한번요청한직후다시성공하면_요청하지않는다() async {
        remoteConfig.values = ["abtest_store_review_prompt": "test"]
        let manager = makeManager()

        await manager.requestIfNeeded(trigger: .visit, screen: .visitStore)
        await manager.requestIfNeeded(trigger: .review, screen: .reviewBottomSheet)

        XCTAssertEqual(requestCount, 1)
    }

    func test_TH1741_TC4_기본간격90일이지나면_다시요청한다() async {
        remoteConfig.values = ["abtest_store_review_prompt": "test"]
        preference.lastAppReviewRequestDate = now.addingTimeInterval(-days(90))
        let manager = makeManager()

        await manager.requestIfNeeded(trigger: .visit, screen: .visitStore)

        XCTAssertEqual(requestCount, 1)
    }

    func test_TH1741_TC4_RC간격일수가있으면_그값으로간격을판단한다() async {
        remoteConfig.values = [
            "abtest_store_review_prompt": "test",
            "store_review_prompt_interval_days": "7"
        ]
        preference.lastAppReviewRequestDate = now.addingTimeInterval(-days(8))
        let manager = makeManager()

        await manager.requestIfNeeded(trigger: .visit, screen: .visitStore)

        XCTAssertEqual(requestCount, 1)
    }

    func test_TH1741_TC5_요청하면_트리거가담긴로그를한건보낸다() async throws {
        remoteConfig.values = ["abtest_store_review_prompt": "test"]
        let manager = makeManager()

        await manager.requestIfNeeded(trigger: .review, screen: .reviewBottomSheet)

        XCTAssertEqual(logManager.sentEvents.count, 1)
        let event = try XCTUnwrap(logManager.sentEvents.first)
        XCTAssertEqual(event.name, .appReviewRequest)
        XCTAssertEqual(event.screen, .reviewBottomSheet)
        XCTAssertEqual(event.parameters["trigger"] as? String, "review")
    }

    func test_TH1741_TC5_방문트리거로그는_방문화면과visit으로보낸다() async throws {
        remoteConfig.values = ["abtest_store_review_prompt": "test"]
        let manager = makeManager()

        await manager.requestIfNeeded(trigger: .visit, screen: .visitStore)

        let event = try XCTUnwrap(logManager.sentEvents.first)
        XCTAssertEqual(event.screen, .visitStore)
        XCTAssertEqual(event.parameters["trigger"] as? String, "visit")
    }

    func test_TH1741_TC6_유도모달트리거로그는_가게상세화면과visit으로보낸다() async throws {
        remoteConfig.values = ["abtest_store_review_prompt": "test"]
        let manager = makeManager()

        await manager.requestIfNeeded(trigger: .visit, screen: .storeDetail)

        let event = try XCTUnwrap(logManager.sentEvents.first)
        XCTAssertEqual(event.screen, .storeDetail)
        XCTAssertEqual(event.parameters["trigger"] as? String, "visit")
    }

    func test_TH1741_TC5_떠있는화면이없어요청못하면_시각과로그를남기지않는다() async {
        remoteConfig.values = ["abtest_store_review_prompt": "test"]
        isForegroundSceneAvailable = false
        let manager = makeManager()

        await manager.requestIfNeeded(trigger: .visit, screen: .visitStore)

        XCTAssertNil(preference.lastAppReviewRequestDate)
        XCTAssertTrue(logManager.sentEvents.isEmpty)
    }

    private func makeManager() -> AppReviewPromptManager {
        AppReviewPromptManager(dependency: .init(
            remoteConfig: { [unowned self] in remoteConfig },
            preference: preference,
            logManager: logManager,
            now: { [now] in now },
            waitForDismiss: { },
            requestReview: { [unowned self] in
                guard isForegroundSceneAvailable else { return false }
                requestCount += 1
                return true
            }
        ))
    }

    private func days(_ count: Int) -> TimeInterval {
        TimeInterval(count * 24 * 60 * 60)
    }
}
