import Foundation

import AppInterface

final class MockRemoteConfigService: RemoteConfigProtocol {
    var experimentContext: String {
        return ""
    }

    func fetchRemoteConfig() async { }

    func refreshRemoteConfig() { }

    func stringValue(forKey key: String) -> String? {
        return nil
    }

    func intValue(forKey key: String) -> Int? {
        return nil
    }
}
