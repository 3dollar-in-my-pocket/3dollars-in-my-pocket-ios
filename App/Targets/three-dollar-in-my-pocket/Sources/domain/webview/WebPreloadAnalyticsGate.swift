import WebKit

enum WebPreloadAnalyticsGate {
    static let ruleListIdentifier = "web-preload-analytics-gate"

    static let encodedRuleList = #"""
    [
        {
            "trigger": { "url-filter": "^https?://[^/]*googletagmanager\\.com/gtag/js" },
            "action": { "type": "block" }
        },
        {
            "trigger": { "url-filter": "^https?://[^/]*google-analytics\\.com/" },
            "action": { "type": "block" }
        }
    ]
    """#

    static let blockedScriptRecorderSource = """
    window.addEventListener('error', function (event) {
        var target = event.target;
        if (target && target.tagName === 'SCRIPT' && String(target.src).indexOf('googletagmanager.com/gtag/js') !== -1) {
            window.__threeDollarsBlockedGtagSrc = target.src;
        }
    }, true);
    """

    static let releaseSource = """
    (function () {
        var src = window.__threeDollarsBlockedGtagSrc;
        if (!src || window.google_tag_manager) { return false; }
        window.__threeDollarsBlockedGtagSrc = null;
        var script = document.createElement('script');
        script.async = true;
        script.src = src;
        document.head.appendChild(script);
        return true;
    })();
    """

    static var blockedScriptRecorder: WKUserScript {
        WKUserScript(source: blockedScriptRecorderSource, injectionTime: .atDocumentStart, forMainFrameOnly: true)
    }

    @MainActor
    static func compileRuleList() async -> WKContentRuleList? {
        try? await WKContentRuleListStore.default().compileContentRuleList(
            forIdentifier: ruleListIdentifier,
            encodedContentRuleList: encodedRuleList
        )
    }
}
