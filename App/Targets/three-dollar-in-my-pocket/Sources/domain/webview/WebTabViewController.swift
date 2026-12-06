import UIKit
import Combine

import Common
import DesignSystem

final class WebTabViewController: BaseViewController {
    private let topBar = Top(theme: .light)
    private let stackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        return stackView
    }()
    private var webView = WebView(isNavigationBarHidden: true)
    private var webViewCancellables = Set<AnyCancellable>()

    private let url: URL
    private let authTokenProvider: () -> String
    private let now: () -> Date
    private var lastLoad: WebTabLoadPolicy.LoadRecord?
    private var isPreloadRequested = false

    init(
        url: URL,
        authTokenProvider: @escaping () -> String = { Preference.shared.authToken },
        now: @escaping () -> Date = Date.init
    ) {
        self.url = url
        self.authTokenProvider = authTokenProvider
        self.now = now
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        setupUI()
        bindTopBar()
        attach(webView)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        additionalSafeAreaInsets = .zero
        applyLoadPolicy()
    }

    func preload(in frame: CGRect, safeAreaInsets: UIEdgeInsets) {
        guard !isPreloadRequested, lastLoad == nil else { return }
        isPreloadRequested = true

        Task { @MainActor [weak self] in
            guard let ruleList = await WebPreloadAnalyticsGate.compileRuleList(),
                  let self,
                  self.lastLoad == nil,
                  self.viewIfLoaded?.window == nil else { return }

            self.view.frame = frame
            self.additionalSafeAreaInsets = safeAreaInsets
            self.view.layoutIfNeeded()
            self.webView.holdAnalytics(with: ruleList)
            self.loadInitialPage()
        }
    }

    func scrollToTopAndRefresh() {
        guard isViewLoaded else { return }
        webView.scrollView.setContentOffset(
            CGPoint(x: 0, y: -webView.scrollView.adjustedContentInset.top),
            animated: true
        )
        refresh(showsLoadingIndicator: true)
    }

    private func setupUI() {
        view.backgroundColor = Colors.systemWhite.color
        topBar.isHidden = true

        view.addSubview(stackView)
        stackView.addArrangedSubview(topBar)
        stackView.snp.makeConstraints {
            $0.top.equalTo(view.safeAreaLayoutGuide)
            $0.leading.trailing.bottom.equalToSuperview()
        }
    }

    private func bindTopBar() {
        topBar.backButton.addAction(UIAction { [weak self] _ in
            self?.webView.goBack()
        }, for: .touchUpInside)
    }

    private func attach(_ webView: WebView) {
        let refreshControl = UIRefreshControl()
        refreshControl.addAction(UIAction { [weak self] _ in
            self?.refresh(showsLoadingIndicator: false)
        }, for: .valueChanged)
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.refreshControl = refreshControl
        stackView.addArrangedSubview(webView)

        webView.canGoBackPublisher
            .main
            .withUnretained(self)
            .sink { (owner: WebTabViewController, canGoBack: Bool) in
                owner.topBar.isHidden = !canGoBack
            }
            .store(in: &webViewCancellables)

        webView.didFinishLoading
            .main
            .sink { [weak refreshControl] _ in
                refreshControl?.endRefreshing()
            }
            .store(in: &webViewCancellables)
    }

    private func replaceWebView() {
        webViewCancellables.removeAll()
        webView.removeFromSuperview()
        webView = WebView(isNavigationBarHidden: true)
        attach(webView)
    }

    private func applyLoadPolicy() {
        let action = WebTabLoadPolicy.actionOnAppear(
            lastLoad: lastLoad,
            currentAuthToken: authTokenProvider(),
            now: now()
        )
        webView.releaseAnalytics(sendsHeldPageView: action == .keep)

        switch action {
        case .loadInitialPage:
            if lastLoad != nil {
                replaceWebView()
            }
            loadInitialPage()
        case .reloadCurrentPage:
            refresh(showsLoadingIndicator: true)
        case .keep:
            break
        }
    }

    private func loadInitialPage() {
        recordLoad()
        webView.bind(url: url)
    }

    private func refresh(showsLoadingIndicator: Bool) {
        recordLoad()
        webView.reloadCurrentPage(showsLoadingIndicator: showsLoadingIndicator)
    }

    private func recordLoad() {
        lastLoad = WebTabLoadPolicy.LoadRecord(authToken: authTokenProvider(), loadedAt: now())
    }
}
