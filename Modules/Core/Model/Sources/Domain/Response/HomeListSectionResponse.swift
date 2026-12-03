import Foundation

public struct HomeListSectionResponse: Decodable {
    public let cards: [HomeSectionItem]
    public let cursor: CursorString?
    public let focusBounds: LocationBoundsResponse?
    public let impressionLog: SDImpressionLog?

    public enum CodingKeys: String, CodingKey {
        case cards
        case cursor
        case focusBounds
        case impressionLog
    }

    public init(
        cards: [HomeSectionItem],
        cursor: CursorString?,
        focusBounds: LocationBoundsResponse? = nil,
        impressionLog: SDImpressionLog? = nil
    ) {
        self.cards = cards
        self.cursor = cursor
        self.focusBounds = focusBounds
        self.impressionLog = impressionLog
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.cursor = try container.decodeIfPresent(CursorString.self, forKey: .cursor)
        self.focusBounds = try container.decodeIfPresent(LocationBoundsResponse.self, forKey: .focusBounds)
        self.impressionLog = try container.decodeIfPresent(SDImpressionLog.self, forKey: .impressionLog)
        self.cards = try container.decode([LossyHomeSectionItem].self, forKey: .cards).compactMap(\.item)
    }
}
