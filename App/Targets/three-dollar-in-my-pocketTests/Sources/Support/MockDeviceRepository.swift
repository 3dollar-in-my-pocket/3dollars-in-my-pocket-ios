import Foundation

import Model
import Networking

final class MockDeviceRepository: DeviceRepository {
    func updateDevice(input: UserDeviceUpsertRequest) async -> Result<String, Error> { .failure(MockError.notStubbed()) }
}
