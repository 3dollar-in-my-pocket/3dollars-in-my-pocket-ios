import UIKit

import AppInterface
import Common
import Model

final class HomeListAdmobCell: BaseCollectionViewCell {
    enum Layout {
        static let minimumHeight: CGFloat = 50
        static let defaultHeight: CGFloat = 172

        static func height(_ card: HomeListAdmobCardResponse) -> CGFloat {
            guard let height = card.height else { return defaultHeight }
            return max(minimumHeight, CGFloat(height))
        }
    }

    var onClickAd: (() -> Void)?

    private var adBannerView: AdBannerViewProtocol?
    private var adType: AdType?

    func bind(
        _ card: HomeListAdmobCardResponse,
        adType: AdType,
        width: CGFloat,
        rootViewController: UIViewController
    ) {
        let adBannerView = bannerView(adType: adType)
        adBannerView.isLoaded = false
        adBannerView.setServerAdUnitId(card.adUnitId)
        let size = CGSize(width: width, height: Layout.height(card))
        adBannerView.load(in: rootViewController, size: size)
    }

    private func bannerView(adType: AdType) -> AdBannerViewProtocol {
        if let adBannerView, self.adType == adType {
            return adBannerView
        }
        adBannerView?.removeFromSuperview()
        let adBannerView = Environment.appModuleInterface.createAdBannerView(adType: adType)
        adBannerView.onClick = { [weak self] in
            self?.onClickAd?()
        }
        contentView.addSubview(adBannerView)
        adBannerView.snp.makeConstraints {
            $0.edges.equalToSuperview()
        }
        self.adBannerView = adBannerView
        self.adType = adType
        return adBannerView
    }
}
