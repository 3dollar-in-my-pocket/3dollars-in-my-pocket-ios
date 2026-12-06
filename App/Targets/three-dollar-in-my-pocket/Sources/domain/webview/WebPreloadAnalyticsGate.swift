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
    (function () {
        function reinject(src) {
            if (window.__threeDollarsGtagReinjected || window.google_tag_manager) { return; }
            window.__threeDollarsGtagReinjected = true;
            var script = document.createElement('script');
            script.async = true;
            script.src = src;
            document.head.appendChild(script);
        }
        window.__threeDollarsReleaseAnalytics = function () {
            window.__threeDollarsAnalyticsReleased = true;
            if (window.__threeDollarsBlockedGtagSrc) { reinject(window.__threeDollarsBlockedGtagSrc); }
        };
        window.addEventListener('error', function (event) {
            var target = event.target;
            if (!target || target.tagName !== 'SCRIPT' || String(target.src).indexOf('googletagmanager.com/gtag/js') === -1) { return; }
            window.__threeDollarsBlockedGtagSrc = target.src;
            if (window.__threeDollarsAnalyticsReleased) { reinject(target.src); }
        }, true);
    })();
    """

    static let releaseSource = "if (window.__threeDollarsReleaseAnalytics) { window.__threeDollarsReleaseAnalytics(); }"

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
