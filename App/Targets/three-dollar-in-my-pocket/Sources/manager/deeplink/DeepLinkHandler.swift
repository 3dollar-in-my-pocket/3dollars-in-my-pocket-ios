import UIKit
import OSLog

import Common
import AppInterface
import Model
import Store
import StoreInterface
import MembershipInterface
import MyPage

import PanModal

final class DeepLinkHandler: DeepLinkHandlerProtocol {
    static let shared = DeepLinkHandler()

    private let canHandleDeepLinkOverride: (() -> Bool)?

    init(canHandleDeepLinkOverride: (() -> Bool)? = nil) {
        self.canHandleDeepLinkOverride = canHandleDeepLinkOverride
    }

    private var canHandleDeepLink: Bool {
        if let canHandleDeepLinkOverride {
            return canHandleDeepLinkOverride()
        }
        guard let navigationViewController = SceneDelegate.shared?.window?.rootViewController as? UINavigationController,
              navigationViewController.viewControllers.first is MainTabBarViewController else { return false }

        return navigationViewController.topViewController is MainTabBarViewController
            || navigationViewController.topViewController is BaseViewController
    }

    private enum LinkSource {
        case inApp
        case external
    }

    private var reservedDeepLink: (urlString: String, source: LinkSource)?

    private var mainTabBarViewController: MainTabBarViewController? {
        let rootViewController = SceneDelegate.shared?.window?.rootViewController
        let navigationViewController = rootViewController as? UINavigationController

        return navigationViewController?.topViewController as? MainTabBarViewController
    }

    func reservedDeepLinkExisted() -> Bool {
        return reservedDeepLink.isNotNil
    }

    var reservedDeepLinkURLString: String? {
        reservedDeepLink?.urlString
    }

    func handleAdvertisementLink(_ advertisementLink: AdvertisementLinkResponse) {
        switch advertisementLink.type {
        case .appScheme:
            let urlString = "\(Bundle.deeplinkScheme):/\(advertisementLink.url)"
            handle(urlString)
        case .web:
            let urlString = "\(Bundle.deeplinkScheme)://browser?url=\(advertisementLink.url)"
            handle(urlString)
        case .unknown:
            return
        }
    }

    func handleLinkResponse(_ linkResponse: SDLink) {
        switch linkResponse.type {
        case .appScheme:
            let urlString = "\(Bundle.deeplinkScheme):/\(linkResponse.link)"
            handle(urlString)
        case .web:
            let urlString = "\(Bundle.deeplinkScheme)://browser?url=\(linkResponse.link)"
            handle(urlString)
        case .store:
            let urlString = "\(Bundle.deeplinkScheme):/\(linkResponse.link)"
            handle(urlString)
        case .unknown:
            return
        }
    }

    func handle(_ urlString: String) {
        handle(urlString, source: .inApp)
    }

    func handleExternal(_ urlString: String) {
        handle(urlString, source: .external)
    }

    private func handle(_ urlString: String, source: LinkSource) {
        guard let url = URL(string: urlString), isAppLink(url: url) else { return }

        guard canHandleDeepLink else {
            reservedDeepLink = (urlString, source)
            return
        }

        var path: String?

        if isUniversalLinkHost(url: url) {
            path = DeeplinkPath.universalLinkPath(of: url)
        }

        if isAppScheme(url: url) {
            path = (url.host ?? "") + url.path
        }

        guard let path else { return }

        if handleStoreSectionLinkIfNeeded(path: path, url: url) { return }

        let deepLinkPath = DeeplinkPath(value: path)

        switch deepLinkPath {
        case .bookmark:
            guard let params = url.params(),
                  let folderId = params["folderId"] as? String else { return }
            let viewController = Environment.myPageInterface.getBookmarkViewerViewController(folderId: folderId)
            let navigationController = UINavigationController(rootViewController: viewController)
            navigationController.isNavigationBarHidden = true
            navigationController.modalPresentationStyle = .overCurrentContext
            route(navigationController)
        case .store:
            handleStoreLink(url: url, source: source)
        case .home:
            let params = url.params()
            let preset = params?["preset"] as? String
            let tabId = (params?["tabId"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            if preset.isNotNil || tabId.isNotNil {
                mainTabBarViewController?.applyHomeDeepLink(preset: preset, tabId: tabId)
            }

            moveTab(.home)
        case .medal:
            route(Environment.myPageInterface.getMyMedalViewController())
        case .community:
            moveTab(.community)
        case .tab:
            handleTabLink(url: url)
        case .pollDetail:
            guard let params = url.params(),
                  let pollId = params["pollId"] as? String else { return }

            let viewController = Environment.communityInterface.getPollDetailViewController(pollId: pollId)
            route(viewController)
        case .postList:
            guard let params = url.params(),
                  let storeId = intParam(params, key: "storeId") else { return }

            if isStoreDetailVisible(storeId: storeId).isNot {
                let storeDetailViewController = Environment.storeInterface.getStoreDetailFullScreenViewController(storeId: storeId)
                route(storeDetailViewController)
            }

            let config = BossStorePostListViewModel.Config(storeId: String(storeId))
            let viewModel = BossStorePostListViewModel(config: config)
            let viewController = BossStorePostListViewController(viewModel: viewModel)
            route(viewController)
        case .browser:
            guard let params = url.params(),
                  let urlString = params["url"] as? String else { return }
            let title = params["title"] as? String

            let onClose: (() -> Void)? = source == .external ? { [weak self] in self?.landOnHome() } : nil
            let webViewController = WebViewController(title: title, url: urlString, onClose: onClose)
            route(webViewController)
        case .accountInfo:
            let config = AccountInfoViewModelConfig(shouldPush: false)
            let viewModel = Environment.membershipInterface.createAccountInfoViewModel(config: config)
            let viewController = Environment.membershipInterface.createAccountInfoViewController(viewModel: viewModel)

            guard let viewController else { return }
            route(viewController)
        case .reviewList:
            guard let params = url.params(),
                  let storeId = intParam(params, key: "storeId") else { return }

            if findStoreSectionScrollable(storeId: storeId) == nil {
                route(Environment.storeInterface.getStoreDetailFullScreenViewController(storeId: storeId))
            }
            let storeType = (params["storeType"] as? String).map { StoreType(value: $0) } ?? .userStore
            let config = ReviewListViewModel.Config(storeId: storeId, isBossStore: storeType == .bossStore)
            let viewModel = ReviewListViewModel(config: config)
            let viewController = ReviewListViewControlelr.instance(viewModel: viewModel)
            route(viewController)
        case .visit:
            guard let params = url.params(),
                  let storeId = params["storeId"] as? String else { return }

            let config = VisitViewModel.Config(storeId: storeId)
            let viewModel = VisitViewModel(config: config)
            let viewController = VisitViewController(viewModel: viewModel)
            route(viewController, forcePresent: true)
        case .myCoupons:
            route(Environment.storeInterface.getCouponListViewController(onReload: {}))
        case .storeImages:
            guard let params = url.params(),
                  let storeId = intParam(params, key: "storeId") else { return }

            route(Environment.storeInterface.getPhotoListViewController(storeId: storeId))
        case .storeContributors:
            guard let params = url.params(),
                  let storeId = intParam(params, key: "storeId") else { return }

            presentModally(Environment.storeInterface.getContributorsViewController(storeId: storeId))
        case .unknown:
            os_log(.debug, "🔴알 수 없는 형태의 딥링크입니다. %{PUBLIC}@", urlString)
        }
    }

    func handleReservedDeepLink() {
        guard let reservedDeepLink, canHandleDeepLink else { return }

        let rootViewController = SceneDelegate.shared?.window?.rootViewController
        if let transitionCoordinator = rootViewController?.transitionCoordinator {
            transitionCoordinator.animate(alongsideTransition: nil) { [weak self] _ in
                self?.handleReservedDeepLink()
            }
            return
        }

        self.reservedDeepLink = nil
        handle(reservedDeepLink.urlString, source: reservedDeepLink.source)
    }

    private func handleStoreSectionLinkIfNeeded(path: String, url: URL) -> Bool {
        let pathComponents = path.split(separator: "/").map(String.init)
        guard pathComponents.count == 2,
              pathComponents[0] == "stores",
              let storeId = Int(pathComponents[1]) else { return false }

        if let scrollable = findStoreSectionScrollable(storeId: storeId) {
            if let fragment = url.fragment {
                scrollable.scrollToSection(fragment: fragment)
            }
            return true
        }

        let viewController = Environment.storeInterface.getStoreDetailFullScreenViewController(storeId: storeId)
        route(viewController)
        if let fragment = url.fragment {
            (viewController as? StoreSectionScrollable)?.scrollToSection(fragment: fragment)
        }
        return true
    }

    private func findStoreSectionScrollable(storeId: Int) -> StoreSectionScrollable? {
        guard let rootViewController = SceneDelegate.shared?.window?.rootViewController else { return nil }
        let topViewController = UIUtils.getTopViewController(rootViewController)

        return findStoreSectionScrollable(in: topViewController, storeId: storeId)
    }

    private func isStoreDetailVisible(storeId: Int) -> Bool {
        guard let viewController = findStoreSectionScrollable(storeId: storeId) as? UIViewController,
              let view = viewController.viewIfLoaded,
              view.window != nil else { return false }

        var current: UIView? = view
        while let candidate = current {
            if candidate.isHidden || candidate.alpha == 0 { return false }
            current = candidate.superview
        }
        return true
    }

    private func findStoreSectionScrollable(in viewController: UIViewController, storeId: Int) -> StoreSectionScrollable? {
        if let scrollable = viewController as? StoreSectionScrollable, scrollable.scrollableStoreId == storeId {
            return scrollable
        }
        for child in viewController.children {
            if let scrollable = findStoreSectionScrollable(in: child, storeId: storeId) {
                return scrollable
            }
        }
        return nil
    }

    private func handleStoreLink(url: URL, source: LinkSource) {
        guard let params = url.params(),
              let storeId = intParam(params, key: "storeId") else { return }

        let viewParam = params["view"] as? String

        switch StoreLinkDestination(isExternal: source == .external, viewParam: viewParam) {
        case .homePreview:
            let rootNavigationController = SceneDelegate.shared?.window?.rootViewController as? UINavigationController
            guard rootNavigationController?.viewControllers.first is MainTabBarViewController else {
                reservedDeepLink = (url.absoluteString, source)
                return
            }
            let sheet = StoreLandingSheet(param: viewParam)
            landStoreOnHome(storeId: storeId, isExpanded: sheet == .expanded)
        case .storeDetail:
            route(Environment.storeInterface.getStoreDetailFullScreenViewController(storeId: storeId))
        }
    }

    private func landStoreOnHome(storeId: Int, isExpanded: Bool) {
        landOnHome { mainTabBarViewController in
            mainTabBarViewController?.landStoreOnHome(storeId: storeId, isExpanded: isExpanded)
        }
    }

    private func landOnHome(then afterLanding: ((MainTabBarViewController?) -> Void)? = nil) {
        guard let navigationController = SceneDelegate.shared?.window?.rootViewController as? UINavigationController else { return }

        navigationController.popToRootViewController(animated: false)
        let mainTabBarViewController = mainTabBarViewController
        mainTabBarViewController?.popHomeToRoot()

        let land = {
            mainTabBarViewController?.selectTab(tab: .home)
            afterLanding?(mainTabBarViewController)
        }

        let presentingViewController = [navigationController, mainTabBarViewController]
            .compactMap { $0 }
            .first { $0.presentedViewController.isNotNil }

        if let presentingViewController {
            presentingViewController.dismiss(animated: true, completion: land)
        } else {
            land()
        }
    }

    private func moveTab(_ tab: TabBarTag) {
        dismissPanModalIfPresented()
        mainTabBarViewController?.selectTab(tab: tab)
    }

    private func handleTabLink(url: URL) {
        guard let params = url.params(),
              let tabId = params["id"] as? String,
              tabId.isNotEmpty else { return }

        dismissPanModalIfPresented()
        mainTabBarViewController?.selectTab(id: tabId)
    }

    private func dismissPanModalIfPresented() {
        guard let rootViewController = SceneDelegate.shared?.window?.rootViewController else { return }

        let topViewController = UIUtils.getTopViewController(rootViewController)
        if topViewController.isPanModalPresented == true {
            topViewController.dismiss(animated: true)
        }
    }

    private func intParam(_ params: [String: Any], key: String) -> Int? {
        if let value = params[key] as? Int { return value }
        if let value = params[key] as? String { return Int(value) }
        return nil
    }

    private func isAppScheme(url: URL) -> Bool {
        return url.scheme == Bundle.deeplinkScheme && url.host.isNotNil
    }

    private func presentModally(_ viewController: UIViewController) {
        guard let rootViewController = SceneDelegate.shared?.window?.rootViewController else { return }
        let topViewController = UIUtils.getTopViewController(rootViewController)

        if topViewController is PanModalPresentable {
            topViewController.dismiss(animated: true) { [weak self] in
                self?.presentModally(viewController)
            }
        } else {
            topViewController.present(viewController, animated: true)
        }
    }

    private func route(_ viewController: UIViewController, forcePresent: Bool = false) {
        guard let rootViewController = SceneDelegate.shared?.window?.rootViewController else { return }
        let topViewController = UIUtils.getTopViewController(rootViewController)

        if forcePresent {
            if topViewController is PanModalPresentable {
                topViewController.dismiss(animated: true) { [weak self] in
                    self?.route(viewController, forcePresent: true)
                }
            } else {
                topViewController.present(viewController, animated: true)
            }
            return
        }

        if viewController is UINavigationController {
            topViewController.present(viewController, animated: true)
        } else if let navigationController = topViewController as? UINavigationController {
            navigationController.pushViewController(viewController, animated: true)
        } else if let tabBarController = topViewController as? UITabBarController,
                  let navigationController = tabBarController.selectedViewController as? UINavigationController {
            navigationController.pushViewController(viewController, animated: true)
        } else if topViewController is PanModalPresentable {
            topViewController.dismiss(animated: true) { [weak self] in
                self?.route(viewController)
            }
        } else {
            let navigationController = UINavigationController(rootViewController: viewController)
            navigationController.isNavigationBarHidden = true
            navigationController.modalPresentationStyle = .overCurrentContext
            topViewController.present(navigationController, animated: true)
        }
    }

    private func isAppLink(url: URL) -> Bool {
        return isAppScheme(url: url) || isUniversalLinkHost(url: url)
    }

    private func isUniversalLinkHost(url: URL) -> Bool {
        guard let host = url.host else { return false }
        return host == URL(string: Bundle.universialLinkHost)?.host
    }
}
