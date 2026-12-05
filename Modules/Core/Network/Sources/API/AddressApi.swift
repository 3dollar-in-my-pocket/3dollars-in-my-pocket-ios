import Foundation

import Model

enum AddressApi {
    case getAddressByLocation(input: AddressByLocationInput)
    case searchAddressesByKeyword(input: AddressKeywordSearchInput)
}

extension AddressApi: RequestType {
    var param: Encodable? {
        switch self {
        case .getAddressByLocation(let input):
            return input
        case .searchAddressesByKeyword(let input):
            return input
        }
    }

    var method: RequestMethod {
        switch self {
        case .getAddressByLocation:
            return .get
        case .searchAddressesByKeyword:
            return .get
        }
    }

    var header: HTTPHeaderType {
        switch self {
        case .getAddressByLocation:
            return .json
        case .searchAddressesByKeyword:
            return .json
        }
    }

    var path: String {
        switch self {
        case .getAddressByLocation:
            return "/api/v1/addresses/by-location"
        case .searchAddressesByKeyword:
            return "/api/v1/addresses/search-by-keyword"
        }
    }
}
