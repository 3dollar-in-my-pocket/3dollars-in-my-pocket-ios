import Foundation

public struct AddressResponse: Decodable {
    public var fullAddress: String?
}

public extension AddressResponse {
    static let unknownLocationAddress = "주소를 알 수 없는 위치입니다."

    var displayAddress: String {
        guard let fullAddress, !fullAddress.isEmpty else {
            return Self.unknownLocationAddress
        }

        return fullAddress
    }
}
