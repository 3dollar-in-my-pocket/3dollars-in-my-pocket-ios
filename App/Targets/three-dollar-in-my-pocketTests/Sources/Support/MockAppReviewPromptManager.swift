import Foundation

@testable import Store

final class MockAppReviewPromptManager: AppReviewPromptManagerProtocol {
    private(set) var requestedTriggers: [AppReviewPromptTrigger] = []
    var onRequest: ((AppReviewPromptTrigger) -> Void)?

    func requestIfNeeded(trigger: AppReviewPromptTrigger) async {
        requestedTriggers.append(trigger)
        onRequest?(trigger)
    }
}
