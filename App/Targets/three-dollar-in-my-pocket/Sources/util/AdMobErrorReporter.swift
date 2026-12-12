import UIKit

import Model

import FirebaseCrashlytics
import SwiftyBeaver

enum AdMobErrorReporter {
    private static let errorDomain = "AdMobLoadError"

    static func report(
        adType: AdType,
        unitId: String,
        from viewController: UIViewController?,
        error: Error
    ) {
        let screenName = viewController.map { String(describing: type(of: $0)) } ?? "unknown"
        let nsError = error as NSError
        let message = "screen=\(screenName) unitId=\(unitId) "
            + "error=\(nsError.domain)(\(nsError.code)) \(nsError.localizedDescription)"

        Log.error("AdMob load failed [\(adType)] \(message)")

        let reportedError = NSError(
            domain: errorDomain,
            code: nsError.code,
            userInfo: [
                NSLocalizedDescriptionKey: message,
                "screen": screenName,
                "ad_type": String(describing: adType),
                "ad_unit_id": unitId,
                NSUnderlyingErrorKey: nsError
            ]
        )
        Crashlytics.crashlytics().record(error: reportedError)
    }
}
