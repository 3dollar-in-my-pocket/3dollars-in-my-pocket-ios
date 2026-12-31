import Model

extension HomeSectionItem {
    var testType: HomeSectionItemType {
        switch self {
        case .basicCard:
            return .basicCard
        case .carousel:
            return .carousel
        case .contentCard:
            return .contentCard
        case .admobCard:
            return .admobCard
        case .adCard:
            return .adCard
        case .emptyCard:
            return .emptyCard
        case .actionCard:
            return .actionCard
        }
    }

    var testActionCard: HomeListActionCardResponse? {
        guard case .actionCard(let card) = self else { return nil }
        return card
    }

    var testAdmobCard: HomeListAdmobCardResponse? {
        guard case .admobCard(let card) = self else { return nil }
        return card
    }

    var testAdCard: SDAdCard? {
        guard case .adCard(let card) = self else { return nil }
        return card
    }

    var testCarousel: HomeCurationCarousel? {
        guard case .carousel(let carousel) = self else { return nil }
        return carousel
    }
}
