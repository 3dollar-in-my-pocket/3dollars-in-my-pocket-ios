import UIKit

public extension UIViewController {
    var canPopFromNavigation: Bool {
        guard let navigationController else { return false }
        return navigationController.viewControllers.count > 1
            && navigationController.viewControllers.first !== self
    }

    func popOrDismiss(animated: Bool = true, completion: (() -> Void)? = nil) {
        if canPopFromNavigation {
            navigationController?.popViewController(animated: animated)
            completion?()
            return
        }

        let presentedContainer = navigationController ?? self
        guard presentedContainer.presentingViewController != nil else {
            completion?()
            return
        }
        presentedContainer.dismiss(animated: animated, completion: completion)
    }
}
