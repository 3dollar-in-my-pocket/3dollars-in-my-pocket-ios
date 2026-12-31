import Model

struct InterestAreaAlertViewData: Equatable {
    let description: String
    let location: LocationResponse
    let radiusMeters: Int
    let locationText: String
    let snackChips: [SnackChip]
    let radiusChips: [RadiusChip]
    let notices: [Notice]
    let buttonTitle: String
    let isButtonEnabled: Bool
    let isEditable: Bool

    struct SnackChip: Equatable {
        let kind: InterestAreaSnackChipKind
        let title: String
        let isSelected: Bool
    }

    struct RadiusChip: Equatable {
        let meters: Int
        let title: String
        let isSelected: Bool
    }

    enum Notice: Equatable {
        case signin
        case pushDenied
        case sameArea(neighborhood: String)
    }
}

enum InterestAreaSnackChipKind: Equatable {
    case all
    case category(id: String)
    case more
}
