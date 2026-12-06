import UIKit

import Common

final class LeftEdgeSwipeCloseGesture: UIPanGestureRecognizer {
    private enum Layout {
        static let startWidth: CGFloat = 24
        static let closeTranslation: CGFloat = 80
        static let closeVelocity: CGFloat = 500
    }

    var canBegin: () -> Bool = { true }
    var onClose: (() -> Void)?

    init() {
        super.init(target: nil, action: nil)
        addTarget(self, action: #selector(didPan))
        delegate = self
    }

    @objc private func didPan() {
        guard state == .ended, let view else { return }
        let translation = translation(in: view).x
        let velocity = velocity(in: view).x
        guard translation > Layout.closeTranslation || velocity > Layout.closeVelocity else { return }
        onClose?()
    }

    private func isRightwardSwipeFromLeftEdge() -> Bool {
        guard let view else { return false }
        let startX = location(in: view).x - translation(in: view).x
        let velocity = velocity(in: view)
        let isHorizontal = abs(velocity.x) > abs(velocity.y)
        return startX <= Layout.startWidth && isHorizontal && velocity.x > 0
    }
}

extension LeftEdgeSwipeCloseGesture: UIGestureRecognizerDelegate {
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        canBegin() && isRightwardSwipeFromLeftEdge()
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldBeRequiredToFailBy otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        otherGestureRecognizer is UIPanGestureRecognizer
            && otherGestureRecognizer !== self
            && (otherGestureRecognizer is UIScreenEdgePanGestureRecognizer).isNot
    }
}
