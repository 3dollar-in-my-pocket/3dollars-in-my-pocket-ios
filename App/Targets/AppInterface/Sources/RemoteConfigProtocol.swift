public protocol RemoteConfigProtocol {
    var experimentContext: String { get }
    func fetchRemoteConfig() async
    func refreshRemoteConfig()
    func stringValue(forKey key: String) -> String?
    func intValue(forKey key: String) -> Int?
}
