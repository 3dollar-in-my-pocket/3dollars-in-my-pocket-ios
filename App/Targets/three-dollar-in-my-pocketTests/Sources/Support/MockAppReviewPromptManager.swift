import Foundation

import Log
@testable import Store

final class MockAppReviewPromptManager: AppReviewPromptManagerProtocol {
    private(set) var requestedTriggers: [AppReviewPromptTrigger] = []
    private(set) var requestedScreens: [ScreenName] = []
    var onRequest: ((AppReviewPromptTrigger) -> Void)?

    func requestIfNeeded(trigger: AppReviewPromptTrigger, screen: ScreenName) async {
        requestedTriggers.append(trigger)
        requestedScreens.append(screen)
        onRequest?(trigger)
    }
}
