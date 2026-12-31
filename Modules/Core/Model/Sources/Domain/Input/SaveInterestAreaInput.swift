import Foundation

public struct SaveInterestAreaInput: Encodable, Equatable {
    public let name: String?
    public let location: Location
    public let radiusMeters: Int
    public let targets: [Target]

    public init(name: String?, location: Location, radiusMeters: Int, targets: [Target]) {
        self.name = name
        self.location = location
        self.radiusMeters = radiusMeters
        self.targets = targets
    }

    public struct Location: Encodable, Equatable {
        public let latitude: Double
        public let longitude: Double

        public init(latitude: Double, longitude: Double) {
            self.latitude = latitude
            self.longitude = longitude
        }
    }

    public struct Target: Encodable, Equatable {
        public let type: String
        public let categoryIds: [String]

        public static func store(categoryIds: [String]) -> Target {
            Target(type: InterestTargetType.store.rawValue, categoryIds: categoryIds)
        }
    }
}
