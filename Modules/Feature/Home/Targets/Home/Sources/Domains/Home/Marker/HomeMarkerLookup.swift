import Model

enum HomeMarkerLookup {
    static let sameLocationTolerance: Double = 0.000001

    static func index(
        at location: LocationResponse,
        in locations: [Int: LocationResponse],
        preferring preferredIndex: Int?
    ) -> Int? {
        let indices = locations
            .filter { _, candidate in isSameLocation(candidate, location) }
            .keys
        if let preferredIndex, indices.contains(preferredIndex) {
            return preferredIndex
        }
        return indices.min()
    }

    private static func isSameLocation(_ lhs: LocationResponse, _ rhs: LocationResponse) -> Bool {
        abs(lhs.latitude - rhs.latitude) < sameLocationTolerance
            && abs(lhs.longitude - rhs.longitude) < sameLocationTolerance
    }
}
