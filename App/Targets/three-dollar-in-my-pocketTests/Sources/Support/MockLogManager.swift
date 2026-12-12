import Foundation

import Log

final class MockLogManager: LogManagerProtocol {
    private(set) var pageViews: [(screen: ScreenName, parameters: [ParameterName: Any]?)] = []
    private(set) var sentEvents: [any LogEventType] = []

    func sendPageView(screen: ScreenName, type: AnyObject.Type) {
        pageViews.append((screen, nil))
    }

    func sendPageView(screen: ScreenName, type: AnyObject.Type, extraParameters: [ParameterName: Any]?) {
        pageViews.append((screen, extraParameters))
    }

    func sendEvent(event: any LogEventType) {
        sentEvents.append(event)
    }
}
