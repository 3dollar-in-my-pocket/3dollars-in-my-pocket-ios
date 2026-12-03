import Foundation
import Combine

import Common
import Model
import Networking
import Log

extension HomeNewsViewModel {
    struct Input {
        let load = PassthroughSubject<LoadRequest, Never>()
        let retry = PassthroughSubject<Void, Never>()
        let willDisplayCell = PassthroughSubject<Int, Never>()
    }

    struct LoadRequest: Equatable {
        let newsTabId: String
        let latitude: Double
        let longitude: Double
        let maxDistanceM: Double?
    }

    struct Output {
        let screenName: ScreenName = .feedList
        let datasource = CurrentValueSubject<[HomeNewsSection], Never>([])
        let scrollToTop = PassthroughSubject<Void, Never>()
        let sectionImpressionLog = PassthroughSubject<SDImpressionLog, Never>()
    }

    enum ContentState: Equatable {
        case loading
        case loaded
        case failed
    }

    struct State {
        var request: LoadRequest?
        var header: SDHeader?
        var items: [HomeSectionItem] = []
        var itemViewData: [HomeSectionItemViewData] = []
        var cursor = HomeNewsCursor()
        var contentState: ContentState = .loading
        var isLoadingMore = false
    }

    struct Dependency {
        let screenRepository: ScreenRepository
        let storeRepository: StoreRepository
        let logManager: LogManagerProtocol

        init(
            screenRepository: ScreenRepository = ScreenRepositoryImpl(),
            storeRepository: StoreRepository = StoreRepositoryImpl(),
            logManager: LogManagerProtocol = LogManager.shared
        ) {
            self.screenRepository = screenRepository
            self.storeRepository = storeRepository
            self.logManager = logManager
        }
    }
}

final class HomeNewsViewModel: BaseViewModel {
    static let skeletonCount = 3

    let input = Input()
    let output = Output()
    let sectionViewModel: HomeSectionViewModel
    private var state = State()
    private let dependency: Dependency
    private var loadTask: Task<Void, Never>?

    init(dependency: Dependency = Dependency()) {
        self.dependency = dependency
        self.sectionViewModel = HomeSectionViewModel(
            config: .init(impressionPolicy: .once),
            dependency: .init(
                screenRepository: dependency.screenRepository,
                storeRepository: dependency.storeRepository,
                logManager: dependency.logManager
            )
        )
        super.init()
    }

    override func bind() {
        input.load
            .withUnretained(self)
            .sink { (owner: HomeNewsViewModel, request: LoadRequest) in
                owner.state.request = request
                owner.loadFirstPage()
                owner.output.scrollToTop.send(())
            }
            .store(in: &cancellables)

        input.retry
            .withUnretained(self)
            .sink { (owner: HomeNewsViewModel, _) in
                owner.loadFirstPage()
            }
            .store(in: &cancellables)

        input.willDisplayCell
            .withUnretained(self)
            .sink { (owner: HomeNewsViewModel, index: Int) in
                guard owner.canLoadMore(index: index) else { return }
                owner.loadNextPage()
            }
            .store(in: &cancellables)

        sectionViewModel.output.items
            .withUnretained(self)
            .sink { (owner: HomeNewsViewModel, items: [HomeSectionItemViewData]) in
                owner.state.itemViewData = items
                owner.refreshDatasource()
            }
            .store(in: &cancellables)
    }

    private func loadFirstPage() {
        guard let request = state.request else { return }
        state.items = []
        state.cursor = HomeNewsCursor()
        state.isLoadingMore = false
        state.contentState = .loading
        sectionViewModel.input.setContext.send(.init(
            tabId: request.newsTabId,
            searchArea: HomeSearchArea(
                latitude: request.latitude,
                longitude: request.longitude,
                maxDistance: request.maxDistanceM
            )
        ))
        sectionViewModel.input.replaceItems.send([])

        loadTask?.cancel()
        loadTask = Task { @MainActor [weak self] in
            guard let self else { return }
            let result = await fetchSection(request: request, cursor: nil)
            guard Task.isCancelled.isNot else { return }

            switch result {
            case .success(let response):
                state.header = response.header ?? state.header
                state.items = response.items
                state.cursor = response.cursor
                state.contentState = .loaded
                if let impressionLog = response.impressionLog {
                    output.sectionImpressionLog.send(impressionLog)
                }
            case .failure:
                state.contentState = .failed
            }
            sectionViewModel.input.replaceItems.send(state.items)
        }
    }

    private func loadNextPage() {
        guard let request = state.request else { return }
        state.isLoadingMore = true
        let cursor = state.cursor.nextCursor

        loadTask = Task { @MainActor [weak self] in
            guard let self else { return }
            let result = await fetchSection(request: request, cursor: cursor)
            guard Task.isCancelled.isNot else { return }
            state.isLoadingMore = false

            guard case .success(let response) = result else { return }
            state.cursor = response.cursor
            state.items += response.items
            sectionViewModel.input.setItems.send(state.items)
        }
    }

    @MainActor
    private func fetchSection(request: LoadRequest, cursor: String?) async -> Result<HomeNewsSectionResponse, Error> {
        let input = FetchHomeNewsSectionInput(
            mapLatitude: request.latitude,
            mapLongitude: request.longitude,
            maxDistanceM: request.maxDistanceM,
            cursor: cursor
        )
        return await dependency.screenRepository.fetchHomeNewsSection(newsTabId: request.newsTabId, input: input)
    }

    private func refreshDatasource() {
        var sections: [HomeNewsSection] = []
        var statusItems: [HomeNewsSectionItem] = state.header.map { [.header($0)] } ?? []

        switch state.contentState {
        case .loading:
            statusItems += (0..<Self.skeletonCount).map { HomeNewsSectionItem.skeleton($0) }
        case .failed:
            statusItems.append(.error)
        case .loaded where state.itemViewData.isEmpty:
            statusItems.append(.empty)
        case .loaded:
            break
        }

        if statusItems.isNotEmpty {
            sections.append(.init(kind: .status, items: statusItems))
        }
        if state.contentState == .loaded, state.itemViewData.isNotEmpty {
            sections.append(.init(kind: .items, items: state.itemViewData.map { .item($0) }))
        }
        output.datasource.send(sections)
    }

    private func canLoadMore(index: Int) -> Bool {
        let itemCount = state.itemViewData.count
        return index >= itemCount - 1
        && state.contentState == .loaded
        && state.isLoadingMore.isNot
        && state.cursor.hasMore
        && state.cursor.nextCursor != nil
    }
}
