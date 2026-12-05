import XCTest

@testable import dollar_in_my_pocket

final class DeepLinkReservationTests: XCTestCase {
    private var appLink: String { "\(Bundle.deeplinkScheme)://medal" }

    func test_TH1047_TC2_로그인전에저장한링크는_카카오로그인콜백URL이들어와도_바뀌지않는다() {
        let handler = DeepLinkHandler(canHandleDeepLinkOverride: { false })
        handler.handleExternal(appLink)

        handler.handleExternal("kakao0123456789abcdef://oauth?code=test")

        XCTAssertEqual(handler.reservedDeepLinkURLString, appLink)
    }

    func test_TH1047_TC3_로그인전에저장한링크는_앱이처리할수없는URL이들어와도_바뀌지않는다() {
        let handler = DeepLinkHandler(canHandleDeepLinkOverride: { false })
        handler.handleExternal(appLink)

        handler.handleExternal("naverlogin://thirdPartyLoginResult?code=0")

        XCTAssertEqual(handler.reservedDeepLinkURLString, appLink)
    }
}
