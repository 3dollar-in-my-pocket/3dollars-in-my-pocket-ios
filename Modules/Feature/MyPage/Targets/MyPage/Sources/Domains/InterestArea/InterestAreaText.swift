import Foundation

enum InterestAreaText {
    private static let wideRegionSuffixes = ["시", "도", "군", "구"]

    static func neighborhood(of address: String) -> String {
        let components = address.split(separator: " ").map(String.init)
        let neighborhood = components.drop { component in
            wideRegionSuffixes.contains { component.hasSuffix($0) }
        }
        return neighborhood.isEmpty ? address : neighborhood.joined(separator: " ")
    }

    static func near(address: String) -> String {
        Strings.InterestArea.near(neighborhood(of: address))
    }

    static func radius(meters: Int) -> String {
        guard meters >= 1000 else { return "\(meters)m" }
        let kilometers = Double(meters) / 1000
        return "\(kilometers.formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "ko_KR"))))km"
    }
}
