import UIKit

import FloatingPanel

extension FloatingPanelState {
    static let collapsed = FloatingPanelState(rawValue: "collapsed", order: 50)
}

final class HomeListLayout: FloatingPanelLayout {
    enum Layout {
        static let tipVisibleHeight: CGFloat = 267
        static let fullTopInset: CGFloat = 95
    }

    let position: FloatingPanelPosition = .bottom
    let initialState: FloatingPanelState
    let collapsedVisibleHeight: CGFloat
    let anchors: [FloatingPanelState: any FloatingPanelLayoutAnchoring]

    init(
        initialState: FloatingPanelState = .tip,
        collapsedVisibleHeight: CGFloat = HomeListView.Layout.collapsedVisibleHeight(hasTabs: false)
    ) {
        self.initialState = initialState
        self.collapsedVisibleHeight = collapsedVisibleHeight
        self.anchors = [
            .full: FloatingPanelLayoutAnchor(
                absoluteInset: Layout.fullTopInset,
                edge: .top,
                referenceGuide: .safeArea
            ),
            .tip: FloatingPanelLayoutAnchor(
                absoluteInset: Layout.tipVisibleHeight,
                edge: .bottom,
                referenceGuide: .safeArea
            ),
            .collapsed: FloatingPanelLayoutAnchor(
                absoluteInset: collapsedVisibleHeight,
                edge: .bottom,
                referenceGuide: .safeArea
            )
        ]
    }
}
