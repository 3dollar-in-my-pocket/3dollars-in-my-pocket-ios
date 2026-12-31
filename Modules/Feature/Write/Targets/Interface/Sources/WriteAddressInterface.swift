import Model
import Combine
import CoreLocation

public enum WriteAddressPurpose {
    case writeStore
    case selectLocation
}

public struct WriteAddressViewModelConfig {
    public let address: String
    public let location: CLLocation
    public let shouldSkipCheckingAround: Bool
    public let purpose: WriteAddressPurpose
    
    public init(
        address: String,
        location: CLLocation,
        shouldSkipCheckingAround: Bool,
        purpose: WriteAddressPurpose = .writeStore
    ) {
        self.address = address
        self.location = location
        self.shouldSkipCheckingAround = shouldSkipCheckingAround
        self.purpose = purpose
    }
}

public protocol WriteAddressViewModelInterface {
    var onFinishWriteAddress: PassthroughSubject<(address: String, location: CLLocation), Never> { get }
    
    init(config: WriteAddressViewModelConfig)
}
