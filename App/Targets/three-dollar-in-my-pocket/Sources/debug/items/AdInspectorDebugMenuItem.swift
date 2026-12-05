import UIKit

import GoogleMobileAds

struct AdInspectorDebugMenuItem: DebugMenuItem {
    let title = "AdMob Ad Inspector"

    func perform(from viewController: UIViewController) {
        MobileAds.shared.presentAdInspector(from: viewController) { error in
            guard let error else { return }
            let alert = UIAlertController(
                title: "Ad Inspector 실행 실패",
                message: error.localizedDescription,
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "확인", style: .default))
            viewController.present(alert, animated: true)
        }
    }
}
