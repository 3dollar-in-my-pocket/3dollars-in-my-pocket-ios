import UIKit

import FloatingPanel

final class StorePreviewLayout: FloatingPanelLayout {
    enum Layout {
        static let worstCaseVisibleHeightWhenMeasureFails: CGFloat = 400
    }

    let position: FloatingPanelPosition = .bottom
    let initialState: FloatingPanelState = .tip

    private let visibleHeight: CGFloat
    private let isPeekingNextSection: Bool

    var anchors: [FloatingPanelState: any FloatingPanelLayoutAnchoring] {
        [
            .tip: FloatingPanelLayoutAnchor(
                absoluteInset: visibleHeight,
                edge: .bottom,
                referenceGuide: isPeekingNextSection ? .superview : .safeArea
            ),
            .full: FloatingPanelLayoutAnchor(
                absoluteInset: 0,
                edge: .top,
                referenceGuide: .superview
            )
        ]
    }

    init(visibleHeight: CGFloat = Layout.worstCaseVisibleHeightWhenMeasureFails, isPeekingNextSection: Bool = false) {
        self.visibleHeight = visibleHeight
        self.isPeekingNextSection = isPeekingNextSection
    }
}
