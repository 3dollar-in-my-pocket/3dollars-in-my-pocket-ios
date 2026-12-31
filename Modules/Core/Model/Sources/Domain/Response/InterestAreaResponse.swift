import Foundation

public struct InterestAreaResponse: Decodable, Hashable {
    public let interestAreaId: String
    public let name: String?
    public let address: String
    public let location: LocationResponse
    public let radiusMeters: Int
    public let targets: [InterestTarget]

    public init(
        interestAreaId: String,
        name: String?,
        address: String,
        location: LocationResponse,
        radiusMeters: Int,
        targets: [InterestTarget]
    ) {
        self.interestAreaId = interestAreaId
        self.name = name
        self.address = address
        self.location = location
        self.radiusMeters = radiusMeters
        self.targets = targets
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.interestAreaId = try container.decode(String.self, forKey: .interestAreaId)
        self.name = try container.decodeIfPresent(String.self, forKey: .name)
        self.address = try container.decode(String.self, forKey: .address)
        self.location = try container.decode(LocationResponse.self, forKey: .location)
        self.radiusMeters = try container.decode(Int.self, forKey: .radiusMeters)
        self.targets = try container.decode([LossyInterestTarget].self, forKey: .targets).compactMap(\.target)
    }

    private enum CodingKeys: String, CodingKey {
        case interestAreaId
        case name
        case address
        case location
        case radiusMeters
        case targets
    }
}

public enum InterestTarget: Hashable {
    case store(categoryIds: [String])
}

private struct LossyInterestTarget: Decodable {
    let target: InterestTarget?

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(InterestTargetType.self, forKey: .type) {
        case .store:
            target = .store(categoryIds: try container.decodeIfPresent([String].self, forKey: .categoryIds) ?? [])
        case .unknown:
            target = nil
        }
    }

    private enum CodingKeys: String, CodingKey {
        case type
        case categoryIds
    }
}

enum InterestTargetType: String, Decodable {
    case store = "STORE"
    case unknown

    init(from decoder: any Decoder) throws {
        self = try InterestTargetType(rawValue: decoder.singleValueContainer().decode(RawValue.self)) ?? .unknown
    }
}

public extension InterestAreaResponse {
    var storeCategoryIds: [String]? {
        for case .store(let categoryIds) in targets {
            return categoryIds
        }
        return nil
    }
}
