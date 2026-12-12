import UIKit
import Combine

import Model

public struct UploadPhotoConfig {
    public let storeId: Int
    public let shouldDeferUpload: Bool
    public let onSelectedPhotos: ((([Data]) -> Void))?
    public let limitOfPhoto: Int?
    public let onSuccessUpload: (() -> Void)?

    public init(
        storeId: Int,
        shouldDeferUpload: Bool = false,
        onSelectedPhotos: (([Data]) -> Void)? = nil,
        onSuccessUpload: (() -> Void)? = nil,
        limitOfPhoto: Int? = nil
    ) {
        self.storeId = storeId
        self.shouldDeferUpload = shouldDeferUpload
        self.onSelectedPhotos = onSelectedPhotos
        self.onSuccessUpload = onSuccessUpload
        self.limitOfPhoto = limitOfPhoto
    }
}

public protocol StoreSectionScrollable: AnyObject {
    var scrollableStoreId: Int { get }
    func scrollToSection(fragment: String)
}

public protocol StoreDetailSectionsLoadable: AnyObject {
    var sectionsScrollView: UIScrollView { get }
    var onRequestClose: (() -> Void)? { get set }
    func loadSectionsIfNeeded()
    func reloadSections()
    func updatePlaceholderPreview(_ preview: StoreScreenPreviewSection)
    func markSectionsDisplayed()
}

public enum StorePreviewSectionsEvent {
    case tapActionBar(index: Int)
    case tapImage(index: Int)
    case tapAddPhoto
    case tapBody
    case tapSave
    case tapClose
    case clickAd(SDClickLog?)
    case impression(SDImpressionLog?)
}

public protocol StorePreviewSectionsViewProtocol: AnyObject where Self: UIView {
    var onEvent: ((StorePreviewSectionsEvent) -> Void)? { get set }
    var onContentHeightChanged: ((CGFloat) -> Void)? { get set }
    var isPeekingNextSection: Bool { get }
    var collapsedContentHeight: CGFloat? { get }
    func apply(_ sections: [any StoreSectionComponent])
    func setFavorited(_ isFavorited: Bool)
}

public protocol StoreInterface {
    func getStoreDetailFullScreenViewController(storeId: Int) -> UIViewController

    func getStoreDetailSectionsViewController(
        storeId: Int,
        latitude: Double,
        longitude: Double,
        placeholderPreview: StoreScreenPreviewSection?,
        onScrollOffsetChanged: @escaping (CGFloat) -> Void,
        onSectionsLoaded: @escaping () -> Void
    ) -> UIViewController

    func createStorePreviewSectionsView(rootViewController: UIViewController) -> any StorePreviewSectionsViewProtocol

    func getContributorsViewController(storeId: Int) -> UIViewController

    func getVisitViewController(storeId: Int, onSuccessVisit: @escaping (() -> Void)) -> UIViewController

    func getReviewBottomSheetViewController(
        storeId: Int,
        storeName: String?,
        onSuccessWriteReview: @escaping (() -> Void)
    ) -> UIViewController

    func getMapDetailViewController(location: LocationResponse, storeName: String) -> UIViewController

    func getCouponListViewController(onReload: @escaping (() -> Void)) -> UIViewController

    func getUploadPhotoViewController(config: UploadPhotoConfig) -> UIViewController

    func getPhotoListViewController(storeId: Int) -> UIViewController

    func getPhotoViewerViewController(imageUrls: [String], selectedIndex: Int) -> UIViewController

    @discardableResult
    func presentStoreDisplayItemModal(
        from viewController: UIViewController,
        storeId: Int,
        itemType: StoreDisplayItemType,
        trigger: StoreDisplayTrigger?,
        onDisplayed: @escaping () -> Void
    ) -> UIView?
}
