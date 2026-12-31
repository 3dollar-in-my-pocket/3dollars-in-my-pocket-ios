import Foundation

public enum HomeSectionItemType: String, Decodable {
    case basicCard = "BASIC_CARD"
    case carousel = "CAROUSEL"
    case contentCard = "CONTENT_CARD"
    case admobCard = "ADMOB_CARD"
    case adCard = "AD_CARD"
    case emptyCard = "EMPTY_CARD"
    case actionCard = "ACTION_CARD"
    case unknown

    public init(from decoder: Decoder) throws {
        self = try HomeSectionItemType(rawValue: decoder.singleValueContainer().decode(RawValue.self)) ?? .unknown
    }
}

public enum HomeSectionItem: Hashable {
    case basicCard(HomeListBasicCardResponse)
    case carousel(HomeCurationCarousel)
    case contentCard(HomeNewsContentCard)
    case admobCard(HomeListAdmobCardResponse)
    case adCard(SDAdCard)
    case emptyCard(HomeListEmptyCardResponse)
    case actionCard(HomeListActionCardResponse)

    public var id: String {
        switch self {
        case .basicCard(let card):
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
        case .actionCard(let card):
            return card.cardId
        }
    }

    public var impressionLog: SDImpressionLog? {
        switch self {
        case .basicCard(let card):
            return card.impressionLog
        case .carousel(let carousel):
            return carousel.impressionLog
        case .contentCard(let card):
            return card.impressionLog
        case .admobCard(let card):
            return card.impressionLog
        case .adCard(let card):
            return card.impressionLog
        case .emptyCard(let card):
            return card.impressionLog
        case .actionCard(let card):
            return card.impressionLog
        }
    }

    public var basicCard: HomeListBasicCardResponse? {
        guard case .basicCard(let card) = self else { return nil }
        return card
    }
}

struct LossyHomeSectionItem: Decodable {
    let item: HomeSectionItem?

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: TypeCodingKeys.self)
        switch try container.decode(HomeSectionItemType.self, forKey: .type) {
        case .basicCard:
            item = (try? HomeListBasicCardResponse(from: decoder)).map { .basicCard($0) }
        case .carousel:
            item = (try? HomeCurationCarousel(from: decoder)).map { .carousel($0) }
        case .contentCard:
            item = (try? HomeNewsContentCard(from: decoder)).map { .contentCard($0) }
        case .admobCard:
            item = (try? HomeListAdmobCardResponse(from: decoder)).map { .admobCard($0) }
        case .adCard:
            item = (try? SDAdCard(from: decoder)).map { .adCard($0) }
        case .emptyCard:
            item = (try? HomeListEmptyCardResponse(from: decoder)).map { .emptyCard($0) }
        case .actionCard:
            item = (try? HomeListActionCardResponse(from: decoder)).map { .actionCard($0) }
        case .unknown:
            item = nil
        }
    }

    private enum TypeCodingKeys: String, CodingKey {
        case type
    }
}
