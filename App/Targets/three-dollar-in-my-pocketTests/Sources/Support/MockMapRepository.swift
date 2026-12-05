import Foundation

import Model
import Networking

final class MockMapRepository: MapRepository {
    var getAddressFromLocationResult: Result<String, Error> = .failure(MockError.notStubbed())
    var searchAddressesByKeywordResults: [Result<ContentsWithCursorResponse<AddressKeywordSearchResponse>, Error>] = []
    private(set) var searchAddressesByKeywordInputs: [AddressKeywordSearchInput] = []

    func getAddressFromLocation(latitude: Double, longitude: Double) async -> Result<String, Error> { getAddressFromLocationResult }

    func searchAddressesByKeyword(input: AddressKeywordSearchInput) async -> Result<ContentsWithCursorResponse<AddressKeywordSearchResponse>, Error> {
        searchAddressesByKeywordInputs.append(input)
        guard searchAddressesByKeywordResults.isEmpty == false else { return .failure(MockError.notStubbed()) }

        return searchAddressesByKeywordResults.removeFirst()
    }
}
