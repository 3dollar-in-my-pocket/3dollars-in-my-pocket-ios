import Foundation

import AppInterface

final class MockRemoteConfig: RemoteConfigProtocol {
    var values: [String: String] = [:]
    let experimentContext = ""

    func fetchRemoteConfig() async { }
    func refreshRemoteConfig() { }

    func stringValue(forKey key: String) -> String? {
        values[key]
    }

    func intValue(forKey key: String) -> Int? {
        values[key].flatMap { Int($0) }
    }
}
