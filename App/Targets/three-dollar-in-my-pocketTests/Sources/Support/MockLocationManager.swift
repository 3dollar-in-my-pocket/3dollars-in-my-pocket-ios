import Foundation
import CoreLocation

import Common

final class MockLocationManager: LocationManagerProtocol {
    var getCurrentLocationResult: Result<CLLocation, Error>
    private(set) var getCurrentLocationCallCount = 0

    init(getCurrentLocationResult: Result<CLLocation, Error> = .failure(MockError.notStubbed())) {
        self.getCurrentLocationResult = getCurrentLocationResult
    }

    func getCurrentLocationPublisher() -> LocationManager.LocationPublisher {
        LocationManager.shared.getCurrentLocationPublisher()
    }

    func getCurrentLocation() async throws -> CLLocation {
        getCurrentLocationCallCount += 1
        return try getCurrentLocationResult.get()
    }
}
