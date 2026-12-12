import UIKit
import WebKit
import Combine

import Common
import DesignSystem
import Model

final class WebView: BaseView {
    private enum NavigationError {
        static let webKitErrorDomain = "WebKitErrorDomain"
        static let frameLoadInterruptedByPolicyChange = 102
    }

    let backButton: UIButton = {
        let button = UIButton()
        
        button.setImage(Assets.icBackWhite.image, for: .normal)
        return button
    }()
    
    private let titleLabel: UILabel = {
        let label = UILabel()
        
        label.textColor = Colors.systemWhite.color
        label.font = Fonts.semiBold.font(size: 16)
        return label
    }()
    
    private let topLineView: UIView = {
        let view = UIView()
        
        view.backgroundColor = Colors.gray80.color
        return view
    }()
    
    private let webView = WKWebView()
    private var lastRequestedURL: URL?
    private var showsLoadingIndicator = true
    private var analyticsRuleList: WKContentRuleList?

    let didFinishLoading = PassthroughSubject<Void, Never>()

    var scrollView: UIScrollView {
        webView.scrollView
    }

    var canGoBackPublisher: AnyPublisher<Bool, Never> {
        webView.publisher(for: \.canGoBack)
            .removeDuplicates()
            .eraseToAnyPublisher()
    }

    var allowsBackForwardNavigationGestures: Bool {
        get { webView.allowsBackForwardNavigationGestures }
        set { webView.allowsBackForwardNavigationGestures = newValue }
    }

    private var requestBuilder: WebViewRequestBuilder {
        WebViewRequestBuilder()
    }
    private let isNavigationBarHidden: Bool
    
    private let loadingIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .large)
        indicator.color = Colors.gray50.color
        indicator.hidesWhenStopped = true
        return indicator
    }()
    
    init(isNavigationBarHidden: Bool = false) {
        self.isNavigationBarHidden = isNavigationBarHidden
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func setup() {
        backgroundColor = isNavigationBarHidden ? Colors.systemWhite.color : Colors.gray90.color
        addSubViews([
            backButton,
            titleLabel,
            topLineView,
            webView,
            loadingIndicator
        ])
        webView.uiDelegate = self
        webView.navigationDelegate = self
        [backButton, titleLabel, topLineView].forEach { $0.isHidden = isNavigationBarHidden }
    }
    
    override func bindConstraints() {
        backButton.snp.makeConstraints {
            $0.leading.equalToSuperview().offset(24)
            $0.top.equalTo(safeAreaLayoutGuide).offset(15)
        }
        
        titleLabel.snp.makeConstraints {
            $0.centerX.equalToSuperview()
            $0.centerY.equalTo(backButton)
        }
        
        topLineView.snp.makeConstraints {
            $0.leading.trailing.equalToSuperview()
            $0.height.equalTo(1)
            $0.top.equalTo(backButton.snp.bottom).offset(10)
        }
        
        webView.snp.makeConstraints {
            $0.leading.trailing.equalToSuperview()
            if isNavigationBarHidden {
                $0.top.bottom.equalTo(safeAreaLayoutGuide)
            } else {
                $0.bottom.equalToSuperview()
                $0.top.equalTo(topLineView.snp.bottom)
            }
        }
        
        loadingIndicator.snp.makeConstraints {
            $0.center.equalTo(webView)
        }
    }
    
    func bind(title: String?, url: String) {
        titleLabel.text = title
        
        guard let url = URL(string: url) else { return }
        load(URLRequest(url: url))
    }
    
    func bind(url: URL) {
        load(URLRequest(url: url))
    }

    func bind(webviewType: WebViewType) {
        titleLabel.text = webviewType.title

        guard let url = URL(string: webviewType.url) else { return }
        load(URLRequest(url: url))
    }

    func goBackIfPossible() -> Bool {
        guard webView.canGoBack else { return false }
        webView.goBack()
        return true
    }

    func goBack() {
        webView.goBack()
    }

    func reloadCurrentPage(showsLoadingIndicator: Bool) {
        guard let url = webView.url ?? lastRequestedURL else { return }
        load(URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData), showsLoadingIndicator: showsLoadingIndicator)
    }

    func holdAnalytics(with ruleList: WKContentRuleList) {
        let userContentController = webView.configuration.userContentController
        userContentController.addUserScript(WebPreloadAnalyticsGate.blockedScriptRecorder)
        userContentController.add(ruleList)
        analyticsRuleList = ruleList
    }

    func releaseAnalytics(sendsHeldPageView: Bool) {
        guard let ruleList = analyticsRuleList else { return }
        analyticsRuleList = nil
        webView.configuration.userContentController.remove(ruleList)
        guard sendsHeldPageView else { return }
        webView.evaluateJavaScript(WebPreloadAnalyticsGate.releaseSource)
    }

    private func load(_ request: URLRequest, showsLoadingIndicator: Bool = true) {
        self.showsLoadingIndicator = showsLoadingIndicator
        lastRequestedURL = request.url
        if showsLoadingIndicator {
            loadingIndicator.startAnimating()
        }
        webView.customUserAgent = requestBuilder.customUserAgent(for: request.url)
        webView.load(requestBuilder.build(request: request))
    }
}

extension WebView: WKUIDelegate {
    func webView(
        _ webView: WKWebView,
        createWebViewWith _: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures _: WKWindowFeatures
    ) -> WKWebView? {
        if navigationAction.targetFrame.isNil {
            load(navigationAction.request)
        }
        return nil
    }
}

extension WebView: WKNavigationDelegate {
    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        let request = navigationAction.request
        guard navigationAction.targetFrame?.isMainFrame == true,
              requestBuilder.needsReload(request: request, currentUserAgent: webView.customUserAgent) else {
            decisionHandler(.allow)
            return
        }

        decisionHandler(.cancel)
        load(request, showsLoadingIndicator: showsLoadingIndicator)
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        guard showsLoadingIndicator else { return }
        loadingIndicator.startAnimating()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        finishLoading()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        guard !Self.isReplacedByAnotherNavigation(error) else { return }
        finishLoading()
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        guard !Self.isReplacedByAnotherNavigation(error) else { return }
        finishLoading()
    }

    private static func isReplacedByAnotherNavigation(_ error: Error) -> Bool {
        let error = error as NSError
        let isCancelled = error.domain == NSURLErrorDomain && error.code == NSURLErrorCancelled
        let isInterruptedByPolicy = error.domain == NavigationError.webKitErrorDomain
            && error.code == NavigationError.frameLoadInterruptedByPolicyChange
        return isCancelled || isInterruptedByPolicy
    }

    private func finishLoading() {
        loadingIndicator.stopAnimating()
        showsLoadingIndicator = true
        didFinishLoading.send(())
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }
}
