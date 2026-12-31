import UIKit
import Combine

import DependencyInjection
import MyPageInterface
import Model

public final class MyPageInterfaceImpl: MyPageInterface {
    public func getMyPageViewController() -> UIViewController {
        return MyPageViewController.instance()
    }
    
    public func getMyMedalViewController() -> UIViewController {
        return MyMedalViewController()
    }
    
    public func getBookmarkViewerViewController(folderId: String) -> UIViewController {
        return BookmarkViewerViewController(folderId: folderId)
    }

    public func createInterestAreaAlertViewController(
        latitude: Double,
        longitude: Double,
        onSignin: @escaping (() -> Void),
        onSaved: @escaping (() -> Void)
    ) -> UIViewController {
        let location = LocationResponse(latitude: latitude, longitude: longitude)
        let viewModel = InterestAreaAlertViewModel(config: .init(mode: .create(location)))

        viewModel.output.didSignin
            .main
            .sink { onSignin() }
            .store(in: &viewModel.cancellables)
        viewModel.output.saved
            .main
            .sink { _ in onSaved() }
            .store(in: &viewModel.cancellables)
        return InterestAreaAlertViewController(viewModel: viewModel)
    }
}

public extension MyPageInterfaceImpl {
    static func registerMyPageInterface() {
        DIContainer.shared.container.register(MyPageInterface.self) { _ in
            return MyPageInterfaceImpl()
        }
    }
}
