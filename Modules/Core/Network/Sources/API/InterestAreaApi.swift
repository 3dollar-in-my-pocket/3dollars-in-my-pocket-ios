import Foundation

import Model

enum InterestAreaApi {
    case saveInterestArea(input: SaveInterestAreaInput)
    case fetchInterestAreas(input: FetchInterestAreasInput)
    case deleteInterestArea(interestAreaId: String)
}

extension InterestAreaApi: RequestType {
    var param: Encodable? {
        switch self {
        case .saveInterestArea(let input):
            return input
        case .fetchInterestAreas(let input):
            return input
        case .deleteInterestArea:
            return nil
        }
    }

    var method: RequestMethod {
        switch self {
        case .saveInterestArea:
            return .put
        case .fetchInterestAreas:
            return .get
        case .deleteInterestArea:
            return .delete
        }
    }

    var header: HTTPHeaderType {
        return .json
    }

    var path: String {
        switch self {
        case .saveInterestArea:
            return "/api/v1/my/interest-area"
        case .fetchInterestAreas:
            return "/api/v1/my/interest-areas"
        case .deleteInterestArea(let interestAreaId):
            return "/api/v1/my/interest-area/\(interestAreaId)"
        }
    }
}
