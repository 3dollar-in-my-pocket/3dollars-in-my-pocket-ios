import XCTest

@testable import dollar_in_my_pocket

final class WebTabLoadPolicyTests: XCTestCase {
    private let token = "token-a"
    private let loadedAt = Date(timeIntervalSince1970: 1_000_000)

    private func action(lastLoad: WebTabLoadPolicy.LoadRecord?, token: String, secondsLater: TimeInterval) -> WebTabLoadPolicy.Action {
        WebTabLoadPolicy.actionOnAppear(
            lastLoad: lastLoad,
            currentAuthToken: token,
            now: loadedAt.addingTimeInterval(secondsLater)
        )
    }

    func test_TH1660_TC1_로드한적없으면_첫페이지를_로드한다() {
        let result = action(lastLoad: nil, token: token, secondsLater: 0)

        XCTAssertEqual(result, .loadInitialPage)
    }

    func test_TH1660_TC2_토큰이같고_10분안이면_다시로드하지않는다() {
        let lastLoad = WebTabLoadPolicy.LoadRecord(authToken: token, loadedAt: loadedAt)

        let result = action(lastLoad: lastLoad, token: token, secondsLater: 3)

        XCTAssertEqual(result, .keep)
    }

    func test_TH1660_TC3_로그인토큰이바뀌면_첫페이지를_다시로드한다() {
        let lastLoad = WebTabLoadPolicy.LoadRecord(authToken: token, loadedAt: loadedAt)

        let loggedOut = action(lastLoad: lastLoad, token: "", secondsLater: 3)
        let otherAccount = action(lastLoad: lastLoad, token: "token-b", secondsLater: 3)

        XCTAssertEqual(loggedOut, .loadInitialPage)
        XCTAssertEqual(otherAccount, .loadInitialPage)
    }

    func test_TH1660_TC4_마지막로드후_10분이지나면_현재페이지를_새로고침한다() {
        let lastLoad = WebTabLoadPolicy.LoadRecord(authToken: token, loadedAt: loadedAt)

        let justBefore = action(lastLoad: lastLoad, token: token, secondsLater: WebTabLoadPolicy.staleInterval - 1)
        let atLimit = action(lastLoad: lastLoad, token: token, secondsLater: WebTabLoadPolicy.staleInterval)

        XCTAssertEqual(justBefore, .keep)
        XCTAssertEqual(atLimit, .reloadCurrentPage)
    }
}
