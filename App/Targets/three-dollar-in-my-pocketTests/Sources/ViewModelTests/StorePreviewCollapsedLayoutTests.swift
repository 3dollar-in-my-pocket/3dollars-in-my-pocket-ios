import XCTest

import FloatingPanel
@testable import Home

final class StorePreviewCollapsedLayoutTests: XCTestCase {
    func test_TH1683_TC8_접힘높이가있으면_미리보기아래에접힘단계가생긴다() {
        let layout = StorePreviewLayout(visibleHeight: 420, collapsedVisibleHeight: 150)

        XCTAssertTrue(layout.hasCollapsedState)
        XCTAssertNotNil(layout.anchors[.collapsed])
        XCTAssertNotNil(layout.anchors[.tip])
        XCTAssertEqual(layout.initialState, .tip)
    }

    func test_TH1683_TC8_접힘높이를모르면_접힘단계없이_기존처럼미리보기와전체만있다() {
        let layout = StorePreviewLayout(visibleHeight: 420, collapsedVisibleHeight: nil)

        XCTAssertFalse(layout.hasCollapsedState)
        XCTAssertNil(layout.anchors[.collapsed])
        XCTAssertEqual(Set(layout.anchors.keys), [.tip, .full])
    }

    func test_TH1683_TC8_접힘높이가미리보기와거의같으면_접힘단계를만들지않는다() {
        let layout = StorePreviewLayout(visibleHeight: 180, collapsedVisibleHeight: 160)

        XCTAssertFalse(layout.hasCollapsedState)
    }
}
