import Combine
import Photos
import UIKit

import AppInterface
import Model

final class MockAppModuleInterface: AppModuleInterface {
    var fcmToken = "mock-fcm-token"
    private(set) var getFCMTokenCallCount = 0

    let remoteConfigService: RemoteConfigProtocol = StubRemoteConfig()
    let kakaoSigninManager: SigninManagerProtocol = StubSigninManager()
    let appleSigninManager: SigninManagerProtocol = StubSigninManager()
    let deepLinkHandler: DeepLinkHandlerProtocol = StubDeepLinkHandler()
    let photoManager: PhotoManagerProtocol = StubPhotoManager()
    let onClearSession: (() -> Void) = { }
    let globalEventBus: GlobalEventBusProtocol = MockGlobalEventBus()
    let kakaoChannelUrl = ""

    func getFCMToken(completion: @escaping ((String) -> Void)) {
        getFCMTokenCallCount += 1
        completion(fcmToken)
    }

    func createWebViewController(title: String, url: String) -> UIViewController { UIViewController() }
    func goToMain() { }
    func goToSignin() { }
    func createWebViewController(webviewType: WebViewType) -> UIViewController { UIViewController() }
    func shareKakao(storeId: Int, storeName: String, latitude: Double, longitude: Double) { }
    func createBookmarkURL(folderId: String) -> String { "" }
    func sendPageView(screenName: String, type: AnyObject.Type) { }
    func sendPageView(screenName: String, type: AnyObject.Type, parameters: [String: Any]?) { }
    func sendEvent(name: String, parameters: [String: Any]?) { }
    func createAdBannerView(adType: AdType) -> AdBannerViewProtocol { StubAdBannerView() }
    func showFrontAdmob(adType: AdType, viewController: UIViewController) { }
}

private struct StubRemoteConfig: RemoteConfigProtocol {
    let experimentContext = ""

    func fetchRemoteConfig() async { }
    func refreshRemoteConfig() { }
    func stringValue(forKey key: String) -> String? { nil }
    func intValue(forKey key: String) -> Int? { nil }
}

private struct StubSigninManager: SigninManagerProtocol {
    func signin() -> PassthroughSubject<String, Error> { PassthroughSubject() }
    func signout() -> Future<Void, Error> { Future { $0(.success(())) } }
    func logout() -> Future<Void, Error> { Future { $0(.success(())) } }
}

private final class StubDeepLinkHandler: DeepLinkHandlerProtocol {
    func handle(_ urlString: String) { }
    func handleAdvertisementLink(_ advertisementLink: AdvertisementLinkResponse) { }
    func handleReservedDeepLink() { }
    func handleLinkResponse(_ linkResponse: SDLink) { }
}

private final class StubPhotoManager: PhotoManagerProtocol {
    func getPhotoAuthorizationStatus() -> PHAuthorizationStatus { .notDetermined }
    func requestPhotosPermission() -> Future<PHAuthorizationStatus, Never> { Future { $0(.success(.notDetermined)) } }
    func fetchAssets() -> [PHAsset] { [] }
}

private final class StubAdBannerView: UIView, AdBannerViewProtocol {
    var isLoaded = false
    var onClick: (() -> Void)?
    var onLoadFailed: (() -> Void)?

    func setServerAdUnitId(_ adUnitId: String?) { }
    func load(in rootViewController: UIViewController) { }
    func load(in rootViewController: UIViewController, size: CGSize) { }
}
