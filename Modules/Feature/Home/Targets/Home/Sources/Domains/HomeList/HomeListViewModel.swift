import Foundation
import Combine

import Common
import Model
import Networking
import Log

extension HomeListViewModel {
    struct Input {
        let updateCards = PassthroughSubject<[HomeSectionItem], Never>()
        let didReplaceCards = PassthroughSubject<HomeSearchArea?, Never>()
        let willDisplay = PassthroughSubject<Int, Never>()
        let updateFavorite = PassthroughSubject<(storeId: String, isFavorited: Bool), Never>()
        let didTapMapView = PassthroughSubject<Void, Never>()
        let setTabSection = PassthroughSubject<HomeBottomSheetTabSection?, Never>()
        let resetTabSelection = PassthroughSubject<Void, Never>()
        let didTapTab = PassthroughSubject<Int, Never>()
        let setSearchArea = PassthroughSubject<HomeSearchArea, Never>()
        let receiveSectionImpressionLog = PassthroughSubject<SDImpressionLog, Never>()
        let receiveNewsImpressionLog = PassthroughSubject<SDImpressionLog, Never>()
    }

    struct Output {
        let screenName: ScreenName = .home
        let resetList = PassthroughSubject<Void, Never>()
        let willLoadMore = PassthroughSubject<Void, Never>()
        let presentPhotoViewer = PassthroughSubject<(imageUrls: [String], index: Int), Never>()
        let toast = PassthroughSubject<String, Never>()
        let didTapMapView = PassthroughSubject<Void, Never>()
        let tabs = CurrentValueSubject<[HomeBottomSheetTabItem], Never>([])
        let selectedViewType = CurrentValueSubject<HomeBottomTabViewType, Never>(.storeList)
        let didSelectStore = PassthroughSubject<HomeCurationSelectedStore, Never>()
        let loadNews = PassthroughSubject<NewsSectionRequest, Never>()
        let openInterestAreaAlert = PassthroughSubject<HomeSearchArea, Never>()
        let openStoreCreate = PassthroughSubject<Void, Never>()
        let route = PassthroughSubject<Route, Never>()
    }

    enum Route {
        case deepLink(SDLink)
    }

    struct State {
        var cards: [HomeSectionItem] = []
        var tabs: [HomeBottomTab] = []
        var selectedTabId: String?
        var pendingSectionImpressionLog: SDImpressionLog?
        var searchArea: HomeSearchArea?
        var listSearchArea: HomeSearchArea?
        var newsLoadedRequest: NewsSectionRequest?
        var pendingNewsImpressionLog: SDImpressionLog?
        var latestNewsFeedId: String?
    }

    struct NewsSectionRequest: Equatable {
        let tabId: String
        let searchArea: HomeSearchArea
    }

    public struct Config {
        public init() { }
    }

    struct Dependency {
        let screenRepository: ScreenRepository
        let storeRepository: StoreRepository
        let feedRepository: FeedRepository
        let logManager: LogManagerProtocol
        let preference: Preference

        init(
            screenRepository: ScreenRepository = ScreenRepositoryImpl(),
            storeRepository: StoreRepository = StoreRepositoryImpl(),
            feedRepository: FeedRepository = FeedRepositoryImpl(),
            logManager: LogManagerProtocol = LogManager.shared,
            preference: Preference = .shared
        ) {
            self.screenRepository = screenRepository
            self.storeRepository = storeRepository
            self.feedRepository = feedRepository
            self.logManager = logManager
            self.preference = preference
        }
    }
}

final class HomeListViewModel: BaseViewModel {
    let input = Input()
    let output = Output()
    private var state = State()
    private let dependency: Dependency
    let sectionViewModel: HomeSectionViewModel
    let curationViewModel: HomeCurationViewModel
    let newsViewModel: HomeNewsViewModel

    init(config: Config = Config(), dependency: Dependency = Dependency()) {
        self.dependency = dependency
        self.sectionViewModel = HomeSectionViewModel(
            config: .init(impressionPolicy: .everyDisplay),
            dependency: .init(
                screenRepository: dependency.screenRepository,
                storeRepository: dependency.storeRepository,
                logManager: dependency.logManager
            )
        )
        self.curationViewModel = HomeCurationViewModel(dependency: .init(
            screenRepository: dependency.screenRepository,
            storeRepository: dependency.storeRepository,
            logManager: dependency.logManager
        ))
        self.newsViewModel = HomeNewsViewModel(dependency: .init(
            screenRepository: dependency.screenRepository,
            storeRepository: dependency.storeRepository,
            logManager: dependency.logManager
        ))
        super.init()
    }

    private var sectionViewModels: [HomeSectionViewModel] {
        [sectionViewModel, curationViewModel.sectionViewModel, newsViewModel.sectionViewModel]
    }

    override func bind() {
        input.updateCards
            .withUnretained(self)
            .sink { (owner: HomeListViewModel, cards: [HomeSectionItem]) in
                owner.state.cards = cards
                owner.sectionViewModel.input.setItems.send(cards)
            }
            .store(in: &cancellables)

        input.didReplaceCards
            .withUnretained(self)
            .sink { (owner: HomeListViewModel, searchArea: HomeSearchArea?) in
                owner.state.listSearchArea = searchArea ?? owner.state.searchArea
                owner.updateStoreListContext()
                owner.sectionViewModel.input.replaceItems.send(owner.state.cards)
                owner.output.resetList.send(())
            }
            .store(in: &cancellables)

        input.updateFavorite
            .withUnretained(self)
            .sink { (owner: HomeListViewModel, favorite: (storeId: String, isFavorited: Bool)) in
                owner.sectionViewModels.forEach { $0.input.updateFavorite.send(favorite) }
            }
            .store(in: &cancellables)

        input.willDisplay
            .withUnretained(self)
            .sink { (owner: HomeListViewModel, index: Int) in
                guard index >= owner.state.cards.count - 1 else { return }
                owner.output.willLoadMore.send(())
            }
            .store(in: &cancellables)

        input.receiveSectionImpressionLog
            .withUnretained(self)
            .sink { (owner: HomeListViewModel, impressionLog: SDImpressionLog) in
                owner.state.pendingSectionImpressionLog = impressionLog
                owner.sendSectionImpressionLogIfVisible()
            }
            .store(in: &cancellables)

        input.receiveNewsImpressionLog
            .withUnretained(self)
            .sink { (owner: HomeListViewModel, impressionLog: SDImpressionLog) in
                owner.state.pendingNewsImpressionLog = impressionLog
                owner.sendNewsImpressionLogIfVisible()
            }
            .store(in: &cancellables)

        input.didTapMapView
            .withUnretained(self)
            .handleEvents(receiveOutput: { (owner: HomeListViewModel, _) in
                owner.sendClickMapViewLog()
            })
            .map { _ in () }
            .subscribe(output.didTapMapView)
            .store(in: &cancellables)

        bindTabs()
        bindSections()
    }

    private func bindSections() {
        for child in sectionViewModels {
            child.output.route
                .withUnretained(self)
                .sink { (owner: HomeListViewModel, route: HomeSectionViewModel.Route) in
                    owner.handleSectionRoute(route)
                }
                .store(in: &cancellables)

            child.output.toast
                .subscribe(output.toast)
                .store(in: &cancellables)

            child.output.favoriteChanged
                .withUnretained(self)
                .sink { [weak child] (owner: HomeListViewModel, favorite: (storeId: String, isFavorited: Bool)) in
                    owner.sectionViewModels
                        .filter { $0 !== child }
                        .forEach { $0.input.updateFavorite.send(favorite) }
                }
                .store(in: &cancellables)
        }

        newsViewModel.output.sectionImpressionLog
            .subscribe(input.receiveNewsImpressionLog)
            .store(in: &cancellables)
    }

    private func handleSectionRoute(_ route: HomeSectionViewModel.Route) {
        switch route {
        case .deepLink(let link):
            output.route.send(.deepLink(link))
        case .selectStore(let store):
            output.didSelectStore.send(store)
        case .presentPhotoViewer(let imageUrls, let selectedIndex):
            output.presentPhotoViewer.send((imageUrls: imageUrls, index: selectedIndex))
        case .openInterestAreaAlert(let searchArea):
            output.openInterestAreaAlert.send(searchArea)
        case .openStoreCreate:
            output.openStoreCreate.send(())
        }
    }

    private func bindTabs() {
        input.setTabSection
            .withUnretained(self)
            .sink { (owner: HomeListViewModel, section: HomeBottomSheetTabSection?) in
                owner.applyTabSection(section)
            }
            .store(in: &cancellables)

        input.resetTabSelection
            .withUnretained(self)
            .sink { (owner: HomeListViewModel, _) in
                owner.state.selectedTabId = nil
            }
            .store(in: &cancellables)

        input.didTapTab
            .withUnretained(self)
            .sink { (owner: HomeListViewModel, index: Int) in
                owner.selectTab(at: index)
            }
            .store(in: &cancellables)

        input.setSearchArea
            .withUnretained(self)
            .sink { (owner: HomeListViewModel, searchArea: HomeSearchArea) in
                owner.curationViewModel.input.setSearchArea.send(searchArea)
                owner.state.searchArea = searchArea
                owner.state.latestNewsFeedId = nil
                owner.loadNewsIfVisible()
                owner.fetchLatestNewsFeedIdIfNeeded()
            }
            .store(in: &cancellables)

    }

    private func applyTabSection(_ section: HomeBottomSheetTabSection?) {
        let tabs = (section?.tabs ?? []).filter { $0.viewType != .unknown }
        state.tabs = tabs
        updateStoreListContext()

        if let selectedTabId = state.selectedTabId, tabs.contains(where: { $0.tabId == selectedTabId }) {
            emitTabs()
            return
        }
        let defaultTab = tabs.first(where: \.defaultSelected) ?? tabs.first
        state.selectedTabId = defaultTab?.tabId
        emitTabs()
        fetchLatestNewsFeedIdIfNeeded()
    }

    private func selectTab(at index: Int) {
        guard let tab = state.tabs[safe: index], tab.tabId != state.selectedTabId else { return }
        dependency.logManager.sendEvent(event: ClickEvent(clickLog: tab.clickLog))
        state.selectedTabId = tab.tabId
        emitTabs()
    }

    private func emitTabs() {
        let selectedTab = state.tabs.first { $0.tabId == state.selectedTabId }
        let curationTabId = selectedTab?.viewType == .curation ? selectedTab?.tabId : nil
        curationViewModel.input.setTabId.send(curationTabId)

        let viewType = selectedTab?.viewType ?? .storeList
        if output.selectedViewType.value != viewType {
            output.selectedViewType.send(viewType)
        }
        markNewsSeenIfVisible()
        emitTabItems()
        loadNewsIfVisible()
        sendSectionImpressionLogIfVisible()
        sendNewsImpressionLogIfVisible()
    }

    private func emitTabItems() {
        output.tabs.send(state.tabs.map {
            HomeBottomSheetTabItem(
                tab: $0,
                isSelected: $0.tabId == state.selectedTabId,
                hasNewBadge: $0.viewType == .news && $0.tabId != state.selectedTabId && hasUnseenNews
            )
        })
    }

    private var hasUnseenNews: Bool {
        guard let latestNewsFeedId = state.latestNewsFeedId else { return false }
        guard let lastSeenFeedId = dependency.preference.lastSeenLocalNewsFeedId else { return true }
        return latestNewsFeedId > lastSeenFeedId
    }

    private var hasNewsTab: Bool {
        state.tabs.contains { $0.viewType == .news }
    }

    private func markNewsSeenIfVisible() {
        guard output.selectedViewType.value == .news, hasUnseenNews else { return }
        dependency.preference.lastSeenLocalNewsFeedId = state.latestNewsFeedId
    }

    private func loadNewsIfVisible() {
        guard output.selectedViewType.value == .news,
              let tabId = state.selectedTabId,
              let searchArea = state.searchArea else { return }
        let request = NewsSectionRequest(tabId: tabId, searchArea: searchArea)
        guard request != state.newsLoadedRequest else { return }
        state.newsLoadedRequest = request
        state.pendingNewsImpressionLog = nil
        output.loadNews.send(request)
    }

    private func sendNewsImpressionLogIfVisible() {
        guard output.selectedViewType.value == .news,
              let impressionLog = state.pendingNewsImpressionLog else { return }
        state.pendingNewsImpressionLog = nil
        dependency.logManager.sendEvent(event: ImpressionEvent(impressionLog: impressionLog))
    }

    private func fetchLatestNewsFeedIdIfNeeded() {
        guard hasNewsTab, state.latestNewsFeedId == nil, let searchArea = state.searchArea else { return }

        Task { @MainActor [weak self] in
            guard let self else { return }
            let input = FetchFeedInput(
                size: 1,
                mapLatitude: searchArea.latitude,
                mapLongitude: searchArea.longitude,
                maxDistanceM: searchArea.maxDistance
            )
            let result = await dependency.feedRepository.fetchFeed(input: input)
            guard state.searchArea == searchArea,
                  case .success(let response) = result else { return }
            state.latestNewsFeedId = response.contents.first?.feedId
            markNewsSeenIfVisible()
            emitTabItems()
        }
    }

    private func sendSectionImpressionLogIfVisible() {
        guard output.selectedViewType.value == .storeList,
              let impressionLog = state.pendingSectionImpressionLog else { return }
        state.pendingSectionImpressionLog = nil
        dependency.logManager.sendEvent(event: ImpressionEvent(impressionLog: impressionLog))
    }

    private func updateStoreListContext() {
        let storeListTabId = state.tabs.first { $0.viewType == .storeList }?.tabId
        sectionViewModel.input.setContext.send(.init(tabId: storeListTabId, searchArea: state.listSearchArea))
    }
}

extension HomeListViewModel {
    private func sendClickMapViewLog() {
        dependency.logManager.sendEvent(event: ClickEvent(
            screen: output.screenName,
            objectType: .button,
            objectId: .mapView
        ))
    }
}
