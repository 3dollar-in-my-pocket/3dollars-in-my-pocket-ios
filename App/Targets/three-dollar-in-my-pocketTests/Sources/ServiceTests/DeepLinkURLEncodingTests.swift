import XCTest

import Model

@testable import dollar_in_my_pocket

final class DeepLinkURLEncodingTests: XCTestCase {
    private let webURLWithQueryAndFragment = "https://echo.dev.threedollars.co.kr/events/point?x=1&y=2#top"

    private func reservedBrowserURLParameter(after action: (DeepLinkHandler) -> Void) throws -> String? {
        let handler = DeepLinkHandler(canHandleDeepLinkOverride: { false })
        action(handler)

        let reserved = try XCTUnwrap(handler.reservedDeepLinkURLString)
        let components = try XCTUnwrap(URLComponents(string: reserved))
        XCTAssertEqual(components.host, "browser")
        return components.queryItems?.first { $0.name == "url" }?.value
    }

    private func decode<T: Decodable>(_ type: T.Type, json: String) throws -> T {
        return try JSONDecoder().decode(type, from: Data(json.utf8))
    }

    func test_TH1665_TC1_SDUI_WEB링크는_쿼리와_샵이_잘리지않고_브라우저url로_전달된다() throws {
        let link = try decode(SDLink.self, json: #"{"type":"WEB","link":"\#(webURLWithQueryAndFragment)"}"#)

        let browserURL = try reservedBrowserURLParameter { $0.handleLinkResponse(link) }

        XCTAssertEqual(browserURL, webURLWithQueryAndFragment)
    }

    func test_TH1665_TC2_광고_WEB링크는_쿼리와_샵이_잘리지않고_브라우저url로_전달된다() throws {
        let link = try decode(
            AdvertisementLinkResponse.self,
            json: #"{"type":"WEB","url":"\#(webURLWithQueryAndFragment)"}"#
        )

        let browserURL = try reservedBrowserURLParameter { $0.handleAdvertisementLink(link) }

        XCTAssertEqual(browserURL, webURLWithQueryAndFragment)
    }

    func test_TH1665_TC3_WEB링크에_이미_퍼센트인코딩된_값이_있어도_이중인코딩없이_원문그대로_전달된다() throws {
        let encodedWebURL = "https://echo.dev.threedollars.co.kr/search?q=%ED%95%9C%EA%B8%80&utm_source=ad"
        let link = try decode(SDLink.self, json: #"{"type":"WEB","link":"\#(encodedWebURL)"}"#)

        let browserURL = try reservedBrowserURLParameter { $0.handleLinkResponse(link) }

        XCTAssertEqual(browserURL, encodedWebURL)
    }

    func test_TH1665_TC4_APP_SCHEME으로_인코딩된_browser링크는_기존처럼_한번만_디코딩된다() throws {
        let encodedLink = "/browser?url=https%3A%2F%2Fecho.dev.threedollars.co.kr%2Fevents%2Fpoint%3Fx%3D1%26y%3D2%23top"
        let link = try decode(SDLink.self, json: #"{"type":"APP_SCHEME","link":"\#(encodedLink)"}"#)

        let browserURL = try reservedBrowserURLParameter { $0.handleLinkResponse(link) }

        XCTAssertEqual(browserURL, webURLWithQueryAndFragment)
    }

    func test_TH1665_TC5_값없는_쿼리파라미터가_있는_딥링크를_처리해도_크래시나지않는다() {
        let handler = DeepLinkHandler(canHandleDeepLinkOverride: { true })

        handler.handle("\(Bundle.deeplinkScheme)://tab?debug")
        handler.handle("\(Bundle.deeplinkScheme)://bookmark?debug&folderId")

        XCTAssertNil(handler.reservedDeepLinkURLString)
    }

    func test_TH1665_TC6_값없는_쿼리파라미터는_건너뛰고_나머지값은_그대로_읽는다() throws {
        let url = try XCTUnwrap(URL(string: "\(Bundle.deeplinkScheme)://store?storeId=1&debug&view="))

        XCTAssertEqual(url.queryParameters, ["storeId": "1", "view": ""])
    }
}
