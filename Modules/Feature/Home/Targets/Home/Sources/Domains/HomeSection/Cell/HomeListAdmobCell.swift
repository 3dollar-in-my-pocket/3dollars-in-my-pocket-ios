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

        static func height(_ card: HomeListAdmobCardResponse, style: Style) -> CGFloat {
            return height(card) + style.insets.top + style.insets.bottom
        }
    }

    struct Style {
        let insets: UIEdgeInsets
        let reusesLoadedAd: Bool

        static let fullWidth = Style(insets: .zero, reusesLoadedAd: false)
        static let card = Style(
            insets: UIEdgeInsets(top: 0, left: 20, bottom: 16, right: 20),
            reusesLoadedAd: true
        )
    }

    private struct AdRequest: Equatable {
        let cardId: String
        let width: CGFloat
    }

    var onClickAd: (() -> Void)?

    private var adBannerView: AdBannerViewProtocol?
    private var adType: AdType?
    private var insets: UIEdgeInsets = .zero
    private var requestedAd: AdRequest?

    func bind(
        _ card: HomeListAdmobCardResponse,
        adType: AdType,
        style: Style,
        width: CGFloat,
        rootViewController: UIViewController
    ) {
        let adBannerView = bannerView(adType: adType)
        updateInsets(style.insets, of: adBannerView)

        let adWidth = width - style.insets.left - style.insets.right
        let request = AdRequest(cardId: card.cardId, width: adWidth)
        if style.reusesLoadedAd, requestedAd == request { return }
        requestedAd = request

        adBannerView.isLoaded = false
        adBannerView.setServerAdUnitId(card.adUnitId)
        adBannerView.load(in: rootViewController, size: CGSize(width: adWidth, height: Layout.height(card)))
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
        adBannerView.onLoadFailed = { [weak self] in
            self?.requestedAd = nil
        }
        contentView.addSubview(adBannerView)
        adBannerView.snp.makeConstraints {
            $0.edges.equalToSuperview().inset(insets)
        }
        self.adBannerView = adBannerView
        self.adType = adType
        requestedAd = nil
        return adBannerView
    }

    private func updateInsets(_ insets: UIEdgeInsets, of adBannerView: AdBannerViewProtocol) {
        guard self.insets != insets else { return }
        self.insets = insets
        adBannerView.snp.remakeConstraints {
            $0.edges.equalToSuperview().inset(insets)
        }
    }
}
