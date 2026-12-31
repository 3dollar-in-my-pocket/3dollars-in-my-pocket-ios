import Foundation

import Model
import Networking

final class MockInterestAreaRepository: InterestAreaRepository {
    var saveInterestAreaResults: [Result<InterestAreaResponse, Error>] = []
    var fetchInterestAreasResults: [Result<ContentsWithCursorResponse<InterestAreaResponse>, Error>] = []
    var deleteInterestAreaResult: Result<String, Error> = .failure(MockError.notStubbed())
    private(set) var saveInterestAreaInputs: [SaveInterestAreaInput] = []
    private(set) var fetchInterestAreasInputs: [FetchInterestAreasInput] = []
    private(set) var deletedInterestAreaIds: [String] = []

    func saveInterestArea(input: SaveInterestAreaInput) async -> Result<InterestAreaResponse, Error> {
        saveInterestAreaInputs.append(input)
        guard saveInterestAreaResults.isEmpty == false else { return .failure(MockError.notStubbed()) }
        return saveInterestAreaResults.removeFirst()
    }

    func fetchInterestAreas(input: FetchInterestAreasInput) async -> Result<ContentsWithCursorResponse<InterestAreaResponse>, Error> {
        fetchInterestAreasInputs.append(input)
        guard fetchInterestAreasResults.isEmpty == false else { return .failure(MockError.notStubbed()) }
        return fetchInterestAreasResults.removeFirst()
    }

    func deleteInterestArea(interestAreaId: String) async -> Result<String, Error> {
        deletedInterestAreaIds.append(interestAreaId)
        return deleteInterestAreaResult
    }
}
