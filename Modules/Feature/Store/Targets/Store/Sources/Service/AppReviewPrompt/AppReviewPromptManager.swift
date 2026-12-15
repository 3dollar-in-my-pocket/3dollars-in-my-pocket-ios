import Foundation
import StoreKit
import UIKit

import AppInterface
import Common
import Log

enum AppReviewPromptTrigger: String {
    case visit
    case review

    var screenName: ScreenName {
        switch self {
        case .visit:
            return .visitStore
        case .review:
            return .reviewBottomSheet
        }
    }
}

protocol AppReviewPromptManagerProtocol {
    func requestIfNeeded(trigger: AppReviewPromptTrigger) async
}

final class AppReviewPromptManager: AppReviewPromptManagerProtocol {
    enum Constant {
        static let experimentKey = "abtest_store_review_prompt"
        static let intervalDaysKey = "store_review_prompt_interval_days"
        static let testVariant = "test"
        static let defaultIntervalDays = 90
        static let delayAfterDismiss: Duration = .milliseconds(800)
    }

    struct Dependency {
        let remoteConfig: () -> RemoteConfigProtocol
        let preference: Preference
        let logManager: LogManagerProtocol
        let now: () -> Date
        let waitForDismiss: () async -> Void
        let requestReview: @MainActor () -> Bool

        init(
            remoteConfig: @escaping () -> RemoteConfigProtocol = { Environment.appModuleInterface.remoteConfigService },
            preference: Preference = .shared,
            logManager: LogManagerProtocol = LogManager.shared,
            now: @escaping () -> Date = Date.init,
            waitForDismiss: @escaping () async -> Void = { try? await Task.sleep(for: Constant.delayAfterDismiss) },
            requestReview: @escaping @MainActor () -> Bool = AppReviewPromptManager.requestReviewInForegroundScene
        ) {
            self.remoteConfig = remoteConfig
            self.preference = preference
            self.logManager = logManager
            self.now = now
            self.waitForDismiss = waitForDismiss
            self.requestReview = requestReview
        }
    }

    private let dependency: Dependency

    init(dependency: Dependency = Dependency()) {
        self.dependency = dependency
    }

    func requestIfNeeded(trigger: AppReviewPromptTrigger) async {
        guard isTestGroup(), isIntervalElapsed() else { return }

        await dependency.waitForDismiss()
        guard isIntervalElapsed() else { return }

        let didRequest = await dependency.requestReview()
        guard didRequest else { return }

        dependency.preference.lastAppReviewRequestDate = dependency.now()
        sendRequestLog(trigger: trigger)
    }

    private func isTestGroup() -> Bool {
        let variant = dependency.remoteConfig().stringValue(forKey: Constant.experimentKey)
        return variant == Constant.testVariant
    }

    private func isIntervalElapsed() -> Bool {
        guard let lastRequestDate = dependency.preference.lastAppReviewRequestDate else { return true }

        let intervalDays = dependency.remoteConfig().intValue(forKey: Constant.intervalDaysKey) ?? Constant.defaultIntervalDays
        guard let nextAvailableDate = Calendar.current.date(
            byAdding: .day,
            value: max(intervalDays, 0),
            to: lastRequestDate
        ) else { return false }

        return dependency.now() >= nextAvailableDate
    }

    private func sendRequestLog(trigger: AppReviewPromptTrigger) {
        dependency.logManager.sendEvent(event: CustomEvent(
            screen: trigger.screenName,
            name: .appReviewRequest,
            extraParameters: [.trigger: trigger.rawValue]
        ))
    }

    @MainActor
    private static func requestReviewInForegroundScene() -> Bool {
        let foregroundScene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        guard let foregroundScene else { return false }

        AppStore.requestReview(in: foregroundScene)
        return true
    }
}
