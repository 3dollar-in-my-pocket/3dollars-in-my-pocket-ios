import Foundation

import Model

enum HomeSectionItemViewData: Hashable {
    case basicCard(HomeListBasicCardResponse, isFavorited: Bool)
    case carousel(HomeCurationCarouselViewData)
    case contentCard(HomeNewsContentCard)
    case admobCard(HomeListAdmobCardResponse)
    case adCard(SDAdCard)
    case emptyCard(HomeListEmptyCardResponse)
    case actionCard(HomeListActionCardResponse, placement: HomeListActionCardCell.Placement)

    var id: String {
        switch self {
        case .basicCard(let card, _):
            return card.cardId
        case .carousel(let carousel):
            return carousel.carouselId
        case .contentCard(let card):
            return card.cardId
        case .admobCard(let card):
            return card.cardId
        case .adCard(let card):
            return card.cardId
        case .emptyCard(let card):
            return card.cardId
        case .actionCard(let card, _):
            return card.cardId
        }
    }
}

enum HomeSectionAction {
    case didTapItem(id: String)
    case willDisplayItem(id: String)
    case didTapFavorite(cardId: String)
    case didTapActionButton(cardId: String)
    case didTapStoreImage(images: [SDImage], index: Int)
    case didTapContentImage(cardId: String, blockIndex: Int, imageIndex: Int)
    case didTapCarouselCategory(carouselId: String, categoryId: String)
    case didTapCarouselCard(carouselId: String, cardId: String)
    case willDisplayCarouselCard(carouselId: String, cardId: String)
}

struct HomeCurationCarouselViewData: Hashable {
    let carouselId: String
    let header: SDHeader
    let categories: [HomeCurationCategoryViewData]
    let selectedCategoryId: String
    let cards: [HomeCurationCard]
}

struct HomeCurationCategoryViewData: Hashable {
    let filter: HomeCurationCategoryFilter
    let isSelected: Bool

    var chip: SDChip {
        isSelected ? filter.selected : filter.unselected
    }
}

struct HomeCurationSelectedStore: Equatable {
    let storeId: Int
    let latitude: Double
    let longitude: Double
}
