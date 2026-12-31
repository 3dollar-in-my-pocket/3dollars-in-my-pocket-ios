import UIKit

public protocol MyPageInterface {
    func getMyPageViewController() -> UIViewController
    func getMyMedalViewController() -> UIViewController
    func getBookmarkViewerViewController(folderId: String) -> UIViewController
    func createInterestAreaAlertViewController(
        latitude: Double,
        longitude: Double,
        onSignin: @escaping (() -> Void),
        onSaved: @escaping (() -> Void)
    ) -> UIViewController
}
