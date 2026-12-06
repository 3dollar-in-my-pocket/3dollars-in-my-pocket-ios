import XCTest

@testable import dollar_in_my_pocket

final class StoreLinkRoutingTests: XCTestCase {
    func test_TH1683_TC10_앱안링크에view가있으면_홈미리보기시트로랜딩한다() {
        XCTAssertEqual(StoreLinkDestination(isExternal: false, viewParam: "collapsed"), .homePreview)
        XCTAssertEqual(StoreLinkDestination(isExternal: false, viewParam: "expanded"), .homePreview)
    }

    func test_TH1683_TC10_앱안링크에view가없으면_가게상세로간다() {
        XCTAssertEqual(StoreLinkDestination(isExternal: false, viewParam: nil), .storeDetail)
        XCTAssertEqual(StoreLinkDestination(isExternal: false, viewParam: ""), .storeDetail)
    }

    func test_TH1683_TC10_외부링크는_view와관계없이_홈미리보기시트로랜딩한다() {
        XCTAssertEqual(StoreLinkDestination(isExternal: true, viewParam: nil), .homePreview)
        XCTAssertEqual(StoreLinkDestination(isExternal: true, viewParam: "expanded"), .homePreview)
    }

    func test_TH1683_TC11_유니버설링크경로의_중간슬래시를유지한다() throws {
        let storeImages = try XCTUnwrap(URL(string: "https://app.threedollars.co.kr/store/images?storeId=1"))
        let storeSection = try XCTUnwrap(URL(string: "https://app.threedollars.co.kr/stores/12806182#review"))
        let store = try XCTUnwrap(URL(string: "https://app.threedollars.co.kr/store?storeId=1"))

        XCTAssertEqual(DeeplinkPath.universalLinkPath(of: storeImages), "store/images")
        XCTAssertEqual(DeeplinkPath(value: DeeplinkPath.universalLinkPath(of: storeImages)), .storeImages)
        XCTAssertEqual(DeeplinkPath.universalLinkPath(of: storeSection), "stores/12806182")
        XCTAssertEqual(DeeplinkPath(value: DeeplinkPath.universalLinkPath(of: store)), .store)
    }
}
