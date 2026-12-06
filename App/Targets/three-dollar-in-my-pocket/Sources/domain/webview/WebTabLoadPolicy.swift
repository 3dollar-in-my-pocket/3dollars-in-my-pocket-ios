import Foundation

struct WebTabLoadPolicy {
    enum Action: Equatable {
        case loadInitialPage
        case reloadCurrentPage
        case keep
    }

    struct LoadRecord: Equatable {
        let authToken: String
        let loadedAt: Date
    }

    static let staleInterval: TimeInterval = 10 * 60

    static func actionOnAppear(lastLoad: LoadRecord?, currentAuthToken: String, now: Date) -> Action {
        guard let lastLoad else { return .loadInitialPage }
        guard lastLoad.authToken == currentAuthToken else { return .loadInitialPage }
        guard now.timeIntervalSince(lastLoad.loadedAt) < staleInterval else { return .reloadCurrentPage }
        return .keep
    }
}
