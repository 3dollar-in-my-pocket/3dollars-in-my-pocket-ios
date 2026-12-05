import Foundation

public struct HomeCurationSectionResponse: Decodable {
    public let items: [HomeSectionItem]
    public let impressionLog: SDImpressionLog?

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.items = try container.decode([LossyHomeSectionItem].self, forKey: .items).compactMap(\.item)
        self.impressionLog = try container.decodeIfPresent(SDImpressionLog.self, forKey: .impressionLog)
    }

    private enum CodingKeys: String, CodingKey {
        case items
        case impressionLog
    }
}
