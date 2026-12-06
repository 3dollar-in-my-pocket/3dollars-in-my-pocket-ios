import UIKit

final class MapTouchPointRecorder: NSObject, UIGestureRecognizerDelegate {
    private(set) var lastTouchPoint: CGPoint?
    private weak var targetView: UIView?

    private lazy var recognizer: UITapGestureRecognizer = {
        let recognizer = UITapGestureRecognizer()
        recognizer.cancelsTouchesInView = false
        recognizer.delegate = self
        return recognizer
    }()

    func attach(to view: UIView) {
        targetView = view
        view.addGestureRecognizer(recognizer)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        lastTouchPoint = touch.location(in: targetView)
        return false
    }
}
