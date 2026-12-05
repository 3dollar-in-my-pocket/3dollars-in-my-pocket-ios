import UIKit
import Combine

import Common
import DesignSystem
import Model
import Log

import SnapKit

/// 홈 바텀시트의 컨텐츠 VC. 시트 동작(드래그/스냅/스크롤 동기화) 은
/// FloatingPanelController 가 담당하고, 이 VC 는 컨텐츠와 viewModel 바인딩만 관리한다.
final class HomeListViewController: BaseViewController {
    override var screenName: ScreenName {
        return viewModel.output.screenName
    }

    let homeListView = HomeListView()
    private let viewModel: HomeListViewModel
    private lazy var dataSource = HomeSectionDataSource(
        collectionView: homeListView.collectionView,
        adType: .homeCard,
        rootViewController: self
    )
    private lazy var curationDataSource = HomeSectionDataSource(
        collectionView: homeListView.curationView.collectionView,
        adType: .homeCard,
        rootViewController: self
    )
    private lazy var newsViewController = HomeNewsViewController(viewModel: viewModel.newsViewModel)
    private var favoriteSyncCancellable: AnyCancellable?

    var onChangeTrackingScrollView: ((UIScrollView) -> Void)?
    var onChangeCollapsedVisibleHeight: ((CGFloat) -> Void)?

    /// FloatingPanelController.track(scrollView:) 에 넘길 스크롤 뷰.
    var trackingScrollView: UIScrollView {
        switch viewModel.output.selectedViewType.value {
        case .curation:
            return homeListView.curationView.collectionView
        case .news:
            return newsViewController.scrollView
        case .storeList, .unknown:
            return homeListView.collectionView
        }
    }

    init(viewModel: HomeListViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        view = homeListView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        _ = dataSource
        _ = curationDataSource
        embedNewsViewController()
    }

    private func embedNewsViewController() {
        addChild(newsViewController)
        homeListView.newsContainerView.addSubview(newsViewController.view)
        newsViewController.view.snp.makeConstraints {
            $0.edges.equalToSuperview()
        }
        newsViewController.didMove(toParent: self)
    }

    override func bindViewModelInput() {
        homeListView.mapViewButton.controlPublisher(for: .touchUpInside)
            .map { _ in () }
            .subscribe(viewModel.input.didTapMapView)
            .store(in: &cancellables)

        homeListView.tabView.didTapTab
            .subscribe(viewModel.input.didTapTab)
            .store(in: &cancellables)

        dataSource.renderer.action
            .subscribe(viewModel.sectionViewModel.input.action)
            .store(in: &cancellables)

        dataSource.willDisplayIndex
            .subscribe(viewModel.input.willDisplay)
            .store(in: &cancellables)

        curationDataSource.renderer.action
            .subscribe(viewModel.curationViewModel.sectionViewModel.input.action)
            .store(in: &cancellables)
    }

    override func bindViewModelOutput() {
        viewModel.sectionViewModel.output.items
            .main
            .withUnretained(self)
            .sink { (owner: HomeListViewController, items: [HomeSectionItemViewData]) in
                owner.dataSource.reload(items)
            }
            .store(in: &cancellables)

        viewModel.output.resetList
            .main
            .withUnretained(self)
            .sink { (owner: HomeListViewController, _) in
                owner.dataSource.reloadAdmobCards()
                owner.resetScroll(owner.homeListView.collectionView)
            }
            .store(in: &cancellables)

        viewModel.output.route
            .main
            .withUnretained(self)
            .sink { (owner: HomeListViewController, route: HomeListViewModel.Route) in
                owner.handleRoute(route)
            }
            .store(in: &cancellables)

        viewModel.output.toast
            .main
            .sink { message in
                ToastManager.shared.show(message: message)
            }
            .store(in: &cancellables)

        bindTabOutput()
        bindCurationOutput()
    }

    private func bindTabOutput() {
        viewModel.output.tabs
            .main
            .withUnretained(self)
            .sink { (owner: HomeListViewController, tabs: [HomeBottomSheetTabItem]) in
                owner.homeListView.bindTabs(tabs)
                owner.onChangeCollapsedVisibleHeight?(
                    HomeListView.Layout.collapsedVisibleHeight(hasTabs: tabs.isNotEmpty)
                )
            }
            .store(in: &cancellables)

        viewModel.output.selectedViewType
            .main
            .withUnretained(self)
            .sink { (owner: HomeListViewController, viewType: HomeBottomTabViewType) in
                owner.homeListView.showPage(viewType: viewType)
                owner.onChangeTrackingScrollView?(owner.trackingScrollView)
            }
            .store(in: &cancellables)

        viewModel.output.loadNews
            .main
            .withUnretained(self)
            .sink { (owner: HomeListViewController, request: HomeListViewModel.NewsSectionRequest) in
                owner.resetScroll(owner.newsViewController.scrollView)
                owner.newsViewController.load(
                    newsTabId: request.tabId,
                    mapLatitude: request.searchArea.latitude,
                    mapLongitude: request.searchArea.longitude,
                    maxDistanceM: request.searchArea.maxDistance
                )
            }
            .store(in: &cancellables)
    }

    private func bindCurationOutput() {
        viewModel.curationViewModel.sectionViewModel.output.items
            .main
            .withUnretained(self)
            .sink { (owner: HomeListViewController, items: [HomeSectionItemViewData]) in
                owner.curationDataSource.reload(items)
            }
            .store(in: &cancellables)

        viewModel.curationViewModel.output.isEmpty
            .main
            .withUnretained(self)
            .sink { (owner: HomeListViewController, isEmpty: Bool) in
                owner.homeListView.curationView.setEmpty(isEmpty)
            }
            .store(in: &cancellables)

        viewModel.curationViewModel.output.resetScroll
            .main
            .withUnretained(self)
            .sink { (owner: HomeListViewController, _) in
                owner.resetScroll(owner.homeListView.curationView.collectionView)
            }
            .store(in: &cancellables)

        viewModel.curationViewModel.output.route
            .main
            .withUnretained(self)
            .sink { (owner: HomeListViewController, route: HomeCurationViewModel.Route) in
                owner.handleCurationRoute(route)
            }
            .store(in: &cancellables)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        homeListView.updateBottomBarCoveringHeight(bottomBarCoveringHeight)
    }

    func updateMapButton(progress: CGFloat) {
        homeListView.updateMapButton(progress: progress, bottomBarCoveringHeight: bottomBarCoveringHeight)
    }

    private var bottomBarCoveringHeight: CGFloat {
        guard let tabBar = tabBarController?.tabBar, tabBar.isHidden.isNot else {
            return view.window?.safeAreaInsets.bottom ?? 0
        }
        return tabBar.frame.height
    }

    func updateTabSection(_ section: HomeBottomSheetTabSection?) {
        viewModel.input.setTabSection.send(section)
    }

    func resetTabSelection() {
        viewModel.input.resetTabSelection.send(())
    }

    func updateSearchArea(_ searchArea: HomeSearchArea) {
        viewModel.input.setSearchArea.send(searchArea)
    }

    func updateCards(_ cards: [HomeSectionItem]) {
        viewModel.input.updateCards.send(cards)
    }

    func updateListSectionImpressionLog(_ impressionLog: SDImpressionLog) {
        viewModel.input.receiveSectionImpressionLog.send(impressionLog)
    }

    func didReplaceCards(searchArea: HomeSearchArea?) {
        viewModel.input.didReplaceCards.send(searchArea)
    }

    func syncFavorite(storeId: String, with isFavorited: some Publisher<Bool, Never>) {
        favoriteSyncCancellable = isFavorited
            .main
            .map { (storeId: storeId, isFavorited: $0) }
            .subscribe(viewModel.input.updateFavorite)
    }

    private func resetScroll(_ scrollView: UIScrollView) {
        scrollView.setContentOffset(
            CGPoint(x: scrollView.contentOffset.x, y: -scrollView.adjustedContentInset.top),
            animated: false
        )
        guard scrollView === trackingScrollView else { return }
        onChangeTrackingScrollView?(scrollView)
    }

    func scrollToCard(at index: Int) {
        guard homeListView.collectionView.numberOfSections > 0 else { return }
        let itemCount = homeListView.collectionView.numberOfItems(inSection: 0)
        guard itemCount > index, index >= 0 else { return }
        let indexPath = IndexPath(item: index, section: 0)
        homeListView.collectionView.scrollToItem(at: indexPath, at: .top, animated: true)
    }
}

// MARK: Route
extension HomeListViewController {
    private func handleRoute(_ route: HomeListViewModel.Route) {
        switch route {
        case .deepLink(let link):
            Environment.appModuleInterface.deepLinkHandler.handleLinkResponse(link)
        }
    }

    private func handleCurationRoute(_ route: HomeCurationViewModel.Route) {
        switch route {
        case .showErrorAlert(let error):
            showErrorAlert(error: error)
        }
    }
}
