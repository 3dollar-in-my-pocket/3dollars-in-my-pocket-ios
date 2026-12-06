import Foundation

public struct AddressKeywordSearchResponse: Decodable, Hashable {
    public let placeName: String
    public let roadAddress: String?
    public let jibunAddress: String?
    public let location: LocationResponse?

    public init(
        placeName: String,
        roadAddress: String?,
        jibunAddress: String?,
        location: LocationResponse?
    ) {
        self.placeName = placeName
        self.roadAddress = roadAddress
        self.jibunAddress = jibunAddress
        self.location = location
    }
}
