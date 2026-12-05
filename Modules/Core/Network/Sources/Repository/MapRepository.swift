import Foundation

import Model

public protocol MapRepository {
    func getAddressFromLocation(latitude: Double, longitude: Double) async -> Result<String, Error>

    func searchAddressesByKeyword(input: AddressKeywordSearchInput) async -> Result<ContentsWithCursorResponse<AddressKeywordSearchResponse>, Error>
}

public final class MapRepositoryImpl: MapRepository {
    public init() { }

    public func getAddressFromLocation(latitude: Double, longitude: Double) async -> Result<String, Error> {
        let request = AddressApi.getAddressByLocation(input: AddressByLocationInput(latitude: latitude, longitude: longitude))
        let result: Result<AddressResponse, Error> = await NetworkManager.shared.request(requestType: request)

        return result.map(\.displayAddress)
    }

    public func searchAddressesByKeyword(input: AddressKeywordSearchInput) async -> Result<ContentsWithCursorResponse<AddressKeywordSearchResponse>, Error> {
        let request = AddressApi.searchAddressesByKeyword(input: input)

        return await NetworkManager.shared.request(requestType: request)
    }
}
