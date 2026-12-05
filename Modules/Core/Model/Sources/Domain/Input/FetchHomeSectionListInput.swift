import Foundation

public struct FetchHomeSectionListInput: Encodable {
    public let distanceM: Double?
    public let cursor: String?
    public let mapLatitude: Double
    public let mapLongitude: Double
    public let dynamicParams: [String: String]

    public init(
        distanceM: Double? = nil,
        cursor: String? = nil,
        mapLatitude: Double,
        mapLongitude: Double,
        dynamicParams: [String: String] = [:]
    ) {
        self.distanceM = distanceM
        self.cursor = cursor
        self.mapLatitude = mapLatitude
        self.mapLongitude = mapLongitude
        self.dynamicParams = dynamicParams
    }

    private struct DynamicCodingKey: CodingKey {
        let stringValue: String
        var intValue: Int? { nil }

        init(stringValue: String) {
            self.stringValue = stringValue
        }

        init?(intValue: Int) { nil }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: DynamicCodingKey.self)
        try container.encodeIfPresent(distanceM, forKey: DynamicCodingKey(stringValue: "distanceM"))
        try container.encodeIfPresent(cursor, forKey: DynamicCodingKey(stringValue: "cursor"))
        try container.encode(mapLatitude, forKey: DynamicCodingKey(stringValue: "mapLatitude"))
        try container.encode(mapLongitude, forKey: DynamicCodingKey(stringValue: "mapLongitude"))

        let staticKeysTakingPrecedence: Set<String> = ["distanceM", "cursor", "mapLatitude", "mapLongitude"]
        for (key, value) in dynamicParams where staticKeysTakingPrecedence.contains(key) == false {
            try container.encode(value, forKey: DynamicCodingKey(stringValue: key))
        }
    }
}
