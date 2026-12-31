import UIKit
import Combine

import Common
import Model

@MainActor
final class HomeSectionCellRenderer {
    let action = PassthroughSubject<HomeSectionAction, Never>()

    private let adType: AdType
    private let admobStyle: HomeListAdmobCell.Style
    private weak var rootViewController: UIViewController?
    private var contentCardHeights: [ContentCardHeightKey: CGFloat] = [:]

    init(
        collectionView: UICollectionView,
        adType: AdType,
        admobStyle: HomeListAdmobCell.Style = .fullWidth,
        rootViewController: UIViewController
    ) {
        self.adType = adType
        self.admobStyle = admobStyle
        self.rootViewController = rootViewController

        collectionView.register([
            HomeListStoreCell.self,
            HomeCurationCarouselCell.self,
            HomeNewsContentCardCell.self,
            HomeListAdmobCell.self,
            HomeListAdCell.self,
            HomeListEmptyCell.self,
            HomeListActionCardCell.self
        ])
    }

    func cell(
        collectionView: UICollectionView,
        indexPath: IndexPath,
        item: HomeSectionItemViewData
    ) -> UICollectionViewCell {
        let action = action
        switch item {
        case .basicCard(let card, let isFavorited):
            let cell: HomeListStoreCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(card, isFavorited: isFavorited)
            cell.onTapFavorite = {
                action.send(.didTapFavorite(cardId: card.cardId))
            }
            cell.onTapImage = { images, index in
                action.send(.didTapStoreImage(images: images, index: index))
            }
            cell.onTapBody = {
                action.send(.didTapItem(id: card.cardId))
            }
            return cell
        case .carousel(let carousel):
            let cell: HomeCurationCarouselCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            if let rootViewController {
                cell.bind(carousel, rootViewController: rootViewController)
            }
            let carouselId = carousel.carouselId
            cell.onTapCategory = { categoryId in
                action.send(.didTapCarouselCategory(carouselId: carouselId, categoryId: categoryId))
            }
            cell.onTapCard = { cardId in
                action.send(.didTapCarouselCard(carouselId: carouselId, cardId: cardId))
            }
            cell.onWillDisplayCard = { cardId in
                action.send(.willDisplayCarouselCard(carouselId: carouselId, cardId: cardId))
            }
            return cell
        case .contentCard(let card):
            let cell: HomeNewsContentCardCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(card: card)
            cell.onTapImage = { blockIndex, imageIndex in
                action.send(.didTapContentImage(cardId: card.cardId, blockIndex: blockIndex, imageIndex: imageIndex))
            }
            return cell
        case .admobCard(let card):
            let cell: HomeListAdmobCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            if let rootViewController {
                cell.bind(
                    card,
                    adType: adType,
                    style: admobStyle,
                    width: collectionView.bounds.width,
                    rootViewController: rootViewController
                )
            }
            cell.onClickAd = {
                action.send(.didTapItem(id: card.cardId))
            }
            return cell
        case .adCard(let card):
            let cell: HomeListAdCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(card)
            return cell
        case .emptyCard:
            let cell: HomeListEmptyCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            return cell
        case .actionCard(let card, let placement):
            let cell: HomeListActionCardCell = collectionView.dequeueReusableCell(indexPath: indexPath)
            cell.bind(card, placement: placement)
            cell.onTapButton = {
                action.send(.didTapActionButton(cardId: card.cardId))
            }
            return cell
        }
    }

    func size(for item: HomeSectionItemViewData, width: CGFloat) -> CGSize {
        let height: CGFloat
        switch item {
        case .basicCard(let card, _):
            height = HomeListStoreCell.Layout.height(response: card, cellWidth: width)
        case .carousel(let carousel):
            height = HomeCurationCarouselCell.Layout.height(carousel)
        case .contentCard(let card):
            height = contentCardHeight(card, width: width)
        case .admobCard(let card):
            height = HomeListAdmobCell.Layout.height(card, style: admobStyle)
        case .adCard(let card):
            height = HomeListAdCell.Layout.height(card)
        case .emptyCard:
            height = HomeListEmptyCell.Layout.height
        case .actionCard(_, let placement):
            height = HomeListActionCardCell.Layout.height(placement: placement)
        }
        return CGSize(width: width, height: height)
    }

    func didSelect(_ item: HomeSectionItemViewData) {
        switch item {
        case .basicCard, .contentCard, .adCard, .emptyCard:
            action.send(.didTapItem(id: item.id))
        case .carousel, .admobCard, .actionCard:
            break
        }
    }

    func willDisplay(_ item: HomeSectionItemViewData) {
        action.send(.willDisplayItem(id: item.id))
    }

    private func contentCardHeight(_ card: HomeNewsContentCard, width: CGFloat) -> CGFloat {
        let key = ContentCardHeightKey(card: card, width: width)
        if let height = contentCardHeights[key] {
            return height
        }
        let height = HomeNewsContentCardCell.Layout.height(card: card, cellWidth: width)
        contentCardHeights[key] = height
        return height
    }
}

private struct ContentCardHeightKey: Hashable {
    let card: HomeNewsContentCard
    let width: CGFloat
}
