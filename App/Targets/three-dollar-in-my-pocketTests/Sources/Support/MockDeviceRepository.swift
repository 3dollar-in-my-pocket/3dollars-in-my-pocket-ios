import Foundation

import Model
import Networking

final class MockDeviceRepository: DeviceRepository {
    var updateDeviceResult: Result<String, Error> = .failure(MockError.notStubbed())

    func updateDevice(input: UserDeviceUpsertRequest) async -> Result<String, Error> { updateDeviceResult }
}
