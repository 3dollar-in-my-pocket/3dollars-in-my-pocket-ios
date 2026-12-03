import Foundation
import Combine

import Common
import Model
import Networking
import Log

extension HomeCurationViewModel {
    struct Input {
        let setTabId = PassthroughSubject<String?, Never>()
        let setSearchArea = PassthroughSubject<HomeSearchArea, Never>()
    }

    struct Output {
        let screenName: ScreenName = .home
        let isEmpty = CurrentValueSubject<Bool, Never>(false)
        let route = PassthroughSubject<Route, Never>()
        let resetScroll = PassthroughSubject<Void, Never>()
    }

    enum Route {
        case showErrorAlert(Error)
    }

    struct State {
        var tabId: String?
        var searchArea: HomeSearchArea?
        var loadedRequest: LoadedRequest?
        var hasLoadedSection = false
        var pendingSectionImpressionLog: SDImpressionLog?
    }

    struct LoadedRequest: Equatable {
        let tabId: String
        let searchArea: HomeSearchArea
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

final class HomeCurationViewModel: BaseViewModel {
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
        input.setTabId
            .withUnretained(self)
            .sink { (owner: HomeCurationViewModel, tabId: String?) in
                owner.state.tabId = tabId
                owner.fetchSectionIfNeeded()
                owner.sendSectionImpressionLogIfVisible()
            }
            .store(in: &cancellables)

        input.setSearchArea
            .withUnretained(self)
            .sink { (owner: HomeCurationViewModel, searchArea: HomeSearchArea) in
                owner.state.searchArea = searchArea
                owner.fetchSectionIfNeeded()
            }
            .store(in: &cancellables)

        sectionViewModel.output.items
            .withUnretained(self)
            .sink { (owner: HomeCurationViewModel, items: [HomeSectionItemViewData]) in
                let isEmpty = owner.state.hasLoadedSection && items.isEmpty
                if owner.output.isEmpty.value != isEmpty {
                    owner.output.isEmpty.send(isEmpty)
                }
            }
            .store(in: &cancellables)
    }

    private func fetchSectionIfNeeded() {
        guard let tabId = state.tabId, let searchArea = state.searchArea else { return }
        let request = LoadedRequest(tabId: tabId, searchArea: searchArea)
        guard request != state.loadedRequest else { return }
        state.loadedRequest = request
        state.pendingSectionImpressionLog = nil
        output.resetScroll.send(())

        loadTask?.cancel()
        loadTask = Task { @MainActor [weak self] in
            guard let self else { return }
            let input = FetchHomeCurationSectionInput(
                mapLatitude: request.searchArea.latitude,
                mapLongitude: request.searchArea.longitude,
                maxDistanceM: request.searchArea.maxDistance
            )
            let result = await dependency.screenRepository.fetchHomeCurationSection(
                curationTabId: request.tabId,
                input: input
            )
            guard !Task.isCancelled else { return }

            switch result {
            case .success(let response):
                state.hasLoadedSection = true
                sectionViewModel.input.setContext.send(.init(tabId: request.tabId, searchArea: request.searchArea))
                sectionViewModel.input.replaceItems.send(response.items)
                state.pendingSectionImpressionLog = response.impressionLog
                sendSectionImpressionLogIfVisible()
            case .failure(let error):
                state.loadedRequest = nil
                guard state.tabId == request.tabId else { return }
                output.route.send(.showErrorAlert(error))
            }
        }
    }

    private func sendSectionImpressionLogIfVisible() {
        guard let tabId = state.tabId,
              tabId == state.loadedRequest?.tabId,
              let impressionLog = state.pendingSectionImpressionLog else { return }
        state.pendingSectionImpressionLog = nil
        dependency.logManager.sendEvent(event: ImpressionEvent(impressionLog: impressionLog))
    }
}
