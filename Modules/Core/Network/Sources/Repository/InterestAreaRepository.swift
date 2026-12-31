import Foundation

import Model

public protocol InterestAreaRepository {
    func saveInterestArea(input: SaveInterestAreaInput) async -> Result<InterestAreaResponse, Error>
    func fetchInterestAreas(input: FetchInterestAreasInput) async -> Result<ContentsWithCursorResponse<InterestAreaResponse>, Error>
    func deleteInterestArea(interestAreaId: String) async -> Result<String, Error>
}

public struct InterestAreaRepositoryImpl: InterestAreaRepository {
    public init() { }

    public func saveInterestArea(input: SaveInterestAreaInput) async -> Result<InterestAreaResponse, Error> {
        let request = InterestAreaApi.saveInterestArea(input: input)

        return await NetworkManager.shared.request(requestType: request)
    }

    public func fetchInterestAreas(input: FetchInterestAreasInput) async -> Result<ContentsWithCursorResponse<InterestAreaResponse>, Error> {
        let request = InterestAreaApi.fetchInterestAreas(input: input)

        return await NetworkManager.shared.request(requestType: request)
    }

    public func deleteInterestArea(interestAreaId: String) async -> Result<String, Error> {
        let request = InterestAreaApi.deleteInterestArea(interestAreaId: interestAreaId)

        return await NetworkManager.shared.request(requestType: request)
    }
}
