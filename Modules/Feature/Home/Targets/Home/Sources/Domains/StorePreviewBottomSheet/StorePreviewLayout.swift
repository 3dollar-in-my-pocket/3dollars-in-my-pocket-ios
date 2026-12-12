import UIKit

import FloatingPanel

final class StorePreviewLayout: FloatingPanelLayout {
    enum Layout {
        static let worstCaseVisibleHeightWhenMeasureFails: CGFloat = 400
        static let minimumGapBetweenCollapsedAndTip: CGFloat = 40
    }

    let position: FloatingPanelPosition = .bottom
    let initialState: FloatingPanelState = .tip

    private let visibleHeight: CGFloat
    private let isPeekingNextSection: Bool
    private let collapsedVisibleHeight: CGFloat?

    var anchors: [FloatingPanelState: any FloatingPanelLayoutAnchoring] {
        var anchors: [FloatingPanelState: any FloatingPanelLayoutAnchoring] = [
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
        if let collapsedVisibleHeight = validCollapsedVisibleHeight {
            anchors[.collapsed] = FloatingPanelLayoutAnchor(
                absoluteInset: collapsedVisibleHeight,
                edge: .bottom,
                referenceGuide: .safeArea
            )
        }
        return anchors
    }

    var hasCollapsedState: Bool {
        validCollapsedVisibleHeight != nil
    }

    private var validCollapsedVisibleHeight: CGFloat? {
        guard let collapsedVisibleHeight,
              collapsedVisibleHeight > 0,
              collapsedVisibleHeight + Layout.minimumGapBetweenCollapsedAndTip <= visibleHeight else { return nil }
        return collapsedVisibleHeight
    }

    init(
        visibleHeight: CGFloat = Layout.worstCaseVisibleHeightWhenMeasureFails,
        isPeekingNextSection: Bool = false,
        collapsedVisibleHeight: CGFloat? = nil
    ) {
        self.visibleHeight = visibleHeight
        self.isPeekingNextSection = isPeekingNextSection
        self.collapsedVisibleHeight = collapsedVisibleHeight
    }
}
