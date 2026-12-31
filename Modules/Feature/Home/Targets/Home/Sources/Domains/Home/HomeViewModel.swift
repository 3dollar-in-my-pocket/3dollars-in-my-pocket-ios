// swiftlint:disable file_length - HomeViewModel 한 타입의 Input/Output/State 정의와 로그·SDUI 필터 extension 이 같은 파일에 있어야 흐름을 따라갈 수 있다
import Foundation
import Combine
import CoreLocation

import Networking
import Model
import Common
import Log
import AppInterface
import MembershipInterface

import Kingfisher

extension HomeViewModel {
    enum Constant {
        static let gangnamStationLocation = CLLocation(latitude: 37.497941, longitude: 127.027616)
        static let pageSize = 10
    }

    struct Input {
        let viewDidLoad = PassthroughSubject<Void, Never>()
        let onLoadFilter = PassthroughSubject<Void, Never>()
        let onMapLoad = PassthroughSubject<Void, Never>()
        let onInitialMapDistanceReady = PassthroughSubject<Double, Never>()
        let changeMaxDistance = PassthroughSubject<Double, Never>()
        let changeMapLocation = PassthroughSubject<CLLocation, Never>()
        let didFitFocusBounds = PassthroughSubject<(location: CLLocation, maxDistance: Double), Never>()
        let onTapCategoryFilter = PassthroughSubject<Void, Never>()
        let selectCategory = PassthroughSubject<StoreFoodCategoryResponse?, Never>()
        let onTapOnlyRecentActivity = PassthroughSubject<Void, Never>()
        let onToggleSort = PassthroughSubject<StoreSortType, Never>()
        let onTapOnlyBoss = PassthroughSubject<Void, Never>()
        let onTapRadioOption = PassthroughSubject<(paramKey: String, optionIndex: Int), Never>()
        let onTapActionLink = PassthroughSubject<SDLink, Never>()
        let onTapCloseSelectedCategory = PassthroughSubject<Void, Never>()
        let onTapSearchAddress = PassthroughSubject<Void, Never>()
        let searchByAddress = PassthroughSubject<SearchedPlace, Never>()
        let onTapResearch = PassthroughSubject<Void, Never>()
        let onTapListView = PassthroughSubject<Void, Never>()
        let onTapMarker = PassthroughSubject<Int, Never>()
        let onTapCurrentMarker = PassthroughSubject<Void, Never>()
        let didTapWriteButton = PassthroughSubject<Void, Never>()
        let applyDeepLink = PassthroughSubject<DeepLinkParams, Never>()
        let landStoreFromDeepLink = PassthroughSubject<(storeId: Int, isExpanded: Bool), Never>()

        let bottomSheetWillLoadMore = PassthroughSubject<Void, Never>()
        let bottomSheetDidTapImage = PassthroughSubject<(imageUrls: [String], index: Int), Never>()
        let bottomSheetDidSelectCurationStore = PassthroughSubject<HomeCurationSelectedStore, Never>()
        let bottomSheetDidTapInterestAreaAlert = PassthroughSubject<HomeSearchArea, Never>()
        let bottomSheetDidTapStoreCreate = PassthroughSubject<Void, Never>()
        let didSaveInterestArea = PassthroughSubject<Void, Never>()
        let didSigninForInterestArea = PassthroughSubject<Void, Never>()
    }

    struct Output {
        let screenName: ScreenName = .home
        let address = PassthroughSubject<String, Never>()
        let filterDatasource = CurrentValueSubject<[HomeFilterCollectionView.CellType], Never>([])
        let isHiddenResearchButton = PassthroughSubject<Bool, Never>()
        let cameraPosition = PassthroughSubject<(CLLocation, Double?), Never>()
        let initialCameraPosition = PassthroughSubject<(CLLocation, Double?), Never>()
        let currentLocationCameraPosition = PassthroughSubject<(CLLocation, Double?), Never>()
        let focusBounds = PassthroughSubject<LocationBoundsResponse, Never>()
        let advertisementMarker = PassthroughSubject<AdvertisementResponse, Never>()
        let bottomSheetCards = CurrentValueSubject<[HomeSectionItem], Never>([])
        let bottomSheetCardsReplaced = PassthroughSubject<HomeSearchArea?, Never>()
        let listSectionImpressionLog = PassthroughSubject<SDImpressionLog, Never>()
        let bottomSheetTabSection = CurrentValueSubject<HomeBottomSheetTabSection?, Never>(nil)
        let resetBottomSheetTabSelection = PassthroughSubject<Void, Never>()
        let searchArea = PassthroughSubject<HomeSearchArea, Never>()
        let markerCards = CurrentValueSubject<[HomeListBasicCardResponse], Never>([])
        let scrollBottomSheetToIndex = PassthroughSubject<Int, Never>()
        let focusMarkerAt = PassthroughSubject<Int, Never>()
        let isShowFilterTooltip = PassthroughSubject<Bool, Never>()
        let showLoading = PassthroughSubject<Bool, Never>()
        let preset = CurrentValueSubject<String?, Never>(nil)
        let route = PassthroughSubject<Route, Never>()
    }

    struct State {
        var address = ""
        var categoryFilter: StoreFoodCategoryResponse?
        var cards: [HomeSectionItem] = []
        var sortType: StoreSortType = .distanceAsc
        var isOnlyBossStore = false
        var isOnlyRecentActivity = true
        var openStatuses: [FilterOpenStatuses]?
        var filterSections: [any HomeScreenSection] = []
        var radioSelection: [String: Int] = [:]
        var hasLoadedFilterScreen = false
        var initialMapZoomLevel: Double?
        var mapMaxDistance: Double?
        var newCameraPosition: CLLocation?
        var newMapMaxDistance: Double?
        var resultCameraPosition: CLLocation?
        var currentLocation: CLLocation?
        var advertisementMarker: AdvertisementResponse?
        var hasMore: Bool = false
        var nextCursor: String?
        var isLoading: Bool = false
        var user: UserDetailResponse?
        var hasMovedInitialCamera = false
        var pendingLandingStore: LandingStore?
        var skipsFocusBoundsFitForNextFetch = false
        var savedInterestAreaAfterFetch = false
    }

    struct DeepLinkParams {
        let preset: String?
        let tabId: String?
    }

    struct LandingStore {
        let storeId: Int
        let location: CLLocation
        let isExpanded: Bool
    }

    enum Route {
        case presentCategoryFilter(CategoryFilterViewModel)
        case presentVisit(StoreResponse)
        case presentPolicy
        case presentMarkerAdvertisement
        case presentStorePreview(storeId: Int, latitude: Double, longitude: Double)
        case presentLandingStorePreview(storeId: Int, location: CLLocation, isExpanded: Bool)
        case pushStoreDetail(storeId: Int)
        case dismissStorePreview
        case presentSearchAddress(SearchAddressViewModel)
        case showErrorAlert(Error)
        case deepLink(SDLink)
        case presentAccountInfo(BaseViewModel)
        case presentWriteStore(address: String, location: CLLocation)
        case presentSigninDialog
        case presentInterestAreaAlert(HomeSearchArea)
        case toast(String)
        case presentPhotoViewer(imageUrls: [String], selectedIndex: Int)
    }

    struct Dependency {
        let screenRepository: ScreenRepository
        let storeRepository: StoreRepository
        let advertisementRepository: AdvertisementRepository
        let userRepository: UserRepository
        let mapRepository: MapRepository
        let locationManager: LocationManagerProtocol
        var preference: Preference
        let logManager: LogManagerProtocol
        let appModuleInterface: AppModuleInterface

        init(
            screenRepository: ScreenRepository = ScreenRepositoryImpl(),
            storeRepository: StoreRepository = StoreRepositoryImpl(),
            advertisementRepository: AdvertisementRepository = AdvertisementRepositoryImpl(),
            userRepository: UserRepository = UserRepositoryImpl(),
            mapRepository: MapRepository = MapRepositoryImpl(),
            locationManager: LocationManagerProtocol = LocationManager.shared,
            preference: Preference = .shared,
            logManager: LogManagerProtocol = LogManager.shared,
            appModuleInterface: AppModuleInterface = Environment.appModuleInterface
        ) {
            self.screenRepository = screenRepository
            self.storeRepository = storeRepository
            self.advertisementRepository = advertisementRepository
            self.userRepository = userRepository
            self.mapRepository = mapRepository
            self.locationManager = locationManager
            self.preference = preference
            self.logManager = logManager
            self.appModuleInterface = appModuleInterface
        }
    }
}

// swiftlint:disable:next type_body_length - 홈 지도·필터·카드 조회를 한 흐름으로 묶는 화면 ViewModel. 지도 컨트롤은 HomeMapControlViewModel 로 분리했고 이번 변경으로 519→506줄
final class HomeViewModel: BaseViewModel {
    let input = Input()
    let output = Output()

    var currentAddress: String {
        state.address
    }

    var focusedPosition: CLLocation? {
        state.newCameraPosition
    }

    private var state = State()
    private var dependency: Dependency
    let mapControlViewModel: HomeMapControlViewModel
    private let firstFetchGateOpenedByFilterResponse = PassthroughSubject<Void, Never>()
    private var loadTask: Task<Void, Never>?
    private var loadMoreTask: Task<Void, Never>?
    private var landingTask: Task<Void, Never>?
    private var bottomSheetTabTask: Task<Void, Never>?

    private var allBars: [any HomeFilterBar] {
        state.filterSections
            .compactMap { $0 as? HomeFilterSection }
            .flatMap(\.bars)
    }

    init(dependency: Dependency = Dependency()) {
        self.dependency = dependency
        self.mapControlViewModel = HomeMapControlViewModel(dependency: .init(
            locationManager: dependency.locationManager,
            preference: dependency.preference,
            logManager: dependency.logManager
        ))

        super.init()
    }

    // swiftlint:disable:next function_body_length - Input 별 구독을 한 곳에 나열하는 bind. 지도 컨트롤·글로벌 이벤트는 별도 메서드로 분리
    override func bind() {
        bindMapControl()
        input.onMapLoad
            .sink { [weak self] _ in
                self?.fetchAdvertisementMarker()
            }
            .store(in: &cancellables)

        bindGlobalEvent()
        bindActionCard()
        let getCurrentLocation = input.onMapLoad
            .withUnretained(self)
            .handleEvents(receiveOutput: { owner, _ in
                owner.output.showLoading.send(true)
            })
            .flatMap { owner, _  in
                owner.dependency.locationManager.getCurrentLocationPublisher()
                    .catch { error -> AnyPublisher<CLLocation, Never> in
                        owner.output.showLoading.send(false)
                        owner.output.route.send(.showErrorAlert(error))

                        return Just(Constant.gangnamStationLocation).eraseToAnyPublisher()
                    }
            }
            .share()

        getCurrentLocation
            .withUnretained(self)
            .sink(receiveValue: { (owner: HomeViewModel, location: CLLocation) in
                owner.dependency.preference.userCurrentLocation = location
                owner.fetchAddress(location: location)
            })
            .store(in: &cancellables)

        Publishers.CombineLatest(getCurrentLocation, firstFetchGateOpenedByFilterResponse)
            .first()
            .withUnretained(self)
            .sink(receiveValue: { (owner: HomeViewModel, values) in
                let location = values.0
                owner.state.currentLocation = location
                if owner.applyPendingLandingStoreIfNeeded() { return }
                owner.state.resultCameraPosition = location
                owner.state.newCameraPosition = location
                owner.output.initialCameraPosition.send((location, owner.state.initialMapZoomLevel))
            })
            .store(in: &cancellables)

        input.onInitialMapDistanceReady
            .withUnretained(self)
            .sink(receiveValue: { (owner: HomeViewModel, distance: Double) in
                owner.state.hasMovedInitialCamera = true
                if owner.applyPendingLandingStoreIfNeeded() { return }
                owner.state.mapMaxDistance = distance
                owner.state.newMapMaxDistance = distance
                owner.fetchInitialCards()
                owner.sendSearchArea()
            })
            .store(in: &cancellables)

        input.viewDidLoad
            .sink(receiveValue: { [weak self] in
                self?.presentPolicyIfNeeded()
                self?.fetchFilterScreen()
            })
            .store(in: &cancellables)

        input.applyDeepLink
            .withUnretained(self)
            .sink(receiveValue: { (owner: HomeViewModel, params: DeepLinkParams) in
                owner.applyDeepLink(params)
            })
            .store(in: &cancellables)

        input.landStoreFromDeepLink
            .withUnretained(self)
            .sink { (owner: HomeViewModel, value: (storeId: Int, isExpanded: Bool)) in
                owner.landingTask?.cancel()
                owner.state.pendingLandingStore = nil
                let task = Task<Void, Never> { [weak owner] in
                    await owner?.fetchLandingStore(storeId: value.storeId, isExpanded: value.isExpanded)
                }
                task.store(in: owner.taskBag)
                owner.landingTask = task
            }
            .store(in: &cancellables)

        input.changeMaxDistance
            .sink { [weak self] distance in
                self?.state.newMapMaxDistance = distance
                self?.showResearchButtonIfAvailable()
            }
            .store(in: &cancellables)

        input.changeMapLocation
            .sink { [weak self] location in
                self?.state.newCameraPosition = location
                self?.showResearchButtonIfAvailable()
            }
            .store(in: &cancellables)

        input.didFitFocusBounds
            .withUnretained(self)
            .sink { (owner: HomeViewModel, fitted) in
                owner.state.newCameraPosition = fitted.location
                owner.state.resultCameraPosition = fitted.location
                owner.state.newMapMaxDistance = fitted.maxDistance
                owner.state.mapMaxDistance = fitted.maxDistance
            }
            .store(in: &cancellables)

        input.onTapCategoryFilter
            .sink(receiveValue: { [weak self] _ in
                self?.hiddenTooltip()
                self?.sendClickCategoryFilterLog()
                self?.presentCategoryFilter()
            })
            .store(in: &cancellables)

        input.selectCategory
            .withUnretained(self)
            .sink(receiveValue: { (owner: HomeViewModel, category: StoreFoodCategoryResponse?) in
                owner.state.categoryFilter = category
                owner.fetchInitialCards()
                owner.hiddenTooltip()
                owner.updateFilterDatasource()
            })
            .store(in: &cancellables)

        input.onTapOnlyRecentActivity
            .withUnretained(self)
            .sink(receiveValue: { (owner: HomeViewModel, _) in
                owner.hiddenTooltip()
                owner.state.isOnlyRecentActivity.toggle()
                owner.sendClickRecentActivityFilter(isOn: owner.state.isOnlyRecentActivity)
                owner.syncRadioSelectionFromLegacy()
                owner.fetchInitialCards()
                owner.updateFilterDatasource()
            })
            .store(in: &cancellables)

        input.onToggleSort
            .withUnretained(self)
            .sink(receiveValue: { (owner: HomeViewModel, sortType: StoreSortType) in
                owner.hiddenTooltip()
                owner.state.sortType = owner.state.sortType.toggled()
                owner.sendClickSortingFilterLog(sortType: sortType)
                owner.syncRadioSelectionFromLegacy()
                owner.fetchInitialCards()
                owner.updateFilterDatasource()
            })
            .store(in: &cancellables)

        input.onTapOnlyBoss
            .withUnretained(self)
            .sink(receiveValue: { (owner: HomeViewModel, _) in
                owner.hiddenTooltip()
                owner.state.isOnlyBossStore.toggle()
                owner.sendClickOnlyBossFilterLog(isOn: owner.state.isOnlyBossStore)
                owner.syncRadioSelectionFromLegacy()
                owner.fetchInitialCards()
                owner.updateFilterDatasource()
            })
            .store(in: &cancellables)

        input.onTapRadioOption
            .withUnretained(self)
            .sink(receiveValue: { (owner: HomeViewModel, payload: (paramKey: String, optionIndex: Int)) in
                owner.hiddenTooltip()
                owner.applyRadioSelection(paramKey: payload.paramKey, optionIndex: payload.optionIndex)
                owner.fetchInitialCards()
                owner.updateFilterDatasource()
            })
            .store(in: &cancellables)

        input.onTapActionLink
            .withUnretained(self)
            .sink(receiveValue: { (owner: HomeViewModel, link: SDLink) in
                owner.sendActionBarClickLog(for: link)
                owner.output.route.send(.deepLink(link))
            })
            .store(in: &cancellables)

        input.onTapCloseSelectedCategory
            .withUnretained(self)
            .sink(receiveValue: { (owner: HomeViewModel, _) in
                owner.sendCurrentCategoryCloseLog()
                owner.input.selectCategory.send(nil)
            })
            .store(in: &cancellables)

        input.onTapSearchAddress
            .withUnretained(self)
            .sink { (owner: HomeViewModel, _) in
                owner.sendClickAddressLog()
                owner.presentSearchAddress()
            }
            .store(in: &cancellables)

        input.searchByAddress
            .withUnretained(self)
            .sink(receiveValue: { (owner: HomeViewModel, place: SearchedPlace) in
                owner.state.address = place.placeName
                owner.output.address.send(place.placeName)

                let location = place.location.toCLLocation
                owner.state.newCameraPosition = location
                owner.state.resultCameraPosition = location
                owner.output.isHiddenResearchButton.send(true)
                owner.output.initialCameraPosition.send((location, owner.state.initialMapZoomLevel))
            })
            .store(in: &cancellables)

        input.onTapResearch
            .withUnretained(self)
            .sink(receiveValue: { (owner: HomeViewModel, _) in
                owner.output.route.send(.dismissStorePreview)
                owner.output.showLoading.send(true)
                owner.state.mapMaxDistance = owner.state.newMapMaxDistance
                owner.state.resultCameraPosition = owner.state.newCameraPosition
                owner.fetchInitialCards()
                owner.sendSearchArea()
                owner.output.isHiddenResearchButton.send(true)
            })
            .store(in: &cancellables)

        input.onTapResearch
            .withUnretained(self)
            .asyncMap { owner, _ in
                let latitude = owner.state.newCameraPosition?.coordinate.latitude ?? Constant.gangnamStationLocation.coordinate.latitude
                let longitude = owner.state.newCameraPosition?.coordinate.longitude ?? Constant.gangnamStationLocation.coordinate.longitude

                return await owner.dependency.mapRepository.getAddressFromLocation(
                    latitude: latitude,
                    longitude: longitude
                )
            }
            .withUnretained(self)
            .sink { owner, result in
                switch result {
                case .success(let address):
                    owner.state.address = address
                    owner.output.address.send(address)

                case .failure(let error):
                    owner.output.route.send(.showErrorAlert(error))
                }
            }
            .store(in: &cancellables)

        input.onTapMarker
            .withUnretained(self)
            .sink(receiveValue: { (owner: HomeViewModel, index: Int) in
                owner.handleMarkerTap(at: index)
            })
            .store(in: &cancellables)

        input.onTapCurrentMarker
            .filter { [weak self] in
                return self?.state.advertisementMarker != nil
            }
            .map { Route.presentMarkerAdvertisement }
            .handleEvents(receiveOutput: { [weak self] _ in
                guard let self = self,
                      let advertisement = state.advertisementMarker else { return }
                sendClickAdMarker(advertisement: advertisement)
            })
            .subscribe(output.route)
            .store(in: &cancellables)

        input.onLoadFilter
            .sink { [weak self] _ in
                self?.showFilterTooltipIfNeeded()
            }
            .store(in: &cancellables)

        input.didTapWriteButton
            .withUnretained(self)
            .sink { (owner: HomeViewModel, _) in
                owner.sendClickWriteButtonLog()
                owner.presentWriteStore()
            }
            .store(in: &cancellables)

        input.bottomSheetWillLoadMore
            .withUnretained(self)
            .sink { (owner: HomeViewModel, _) in
                owner.fetchMoreCards()
            }
            .store(in: &cancellables)

        input.bottomSheetDidSelectCurationStore
            .withUnretained(self)
            .sink { (owner: HomeViewModel, store: HomeCurationSelectedStore) in
                owner.handleCurationStoreSelection(store)
            }
            .store(in: &cancellables)

        input.bottomSheetDidTapImage
            .withUnretained(self)
            .sink { (owner: HomeViewModel, payload) in
                owner.output.route.send(.presentPhotoViewer(imageUrls: payload.imageUrls, selectedIndex: payload.index))
            }
            .store(in: &cancellables)
    }

    private var state_markerCards: [HomeListBasicCardResponse] {
        return state.cards.compactMap(\.basicCard).filter { $0.marker != nil }
    }

    private func fetchInitialCards() {
        state.savedInterestAreaAfterFetch = false
        loadMoreTask?.cancel()
        loadTask?.cancel()
        loadTask = Task { @MainActor [weak self] in
            guard let self else { return }
            output.showLoading.send(true)
            state.isLoading = true
            state.nextCursor = nil
            state.hasMore = false

            let request = createFetchInput(cursor: nil)
            let fitsFocusBounds = state.skipsFocusBoundsFitForNextFetch.isNot
            state.skipsFocusBoundsFitForNextFetch = false
            let searchArea = state.resultCameraPosition.map {
                HomeSearchArea(location: $0, maxDistance: state.mapMaxDistance)
            }
            let result = await dependency.screenRepository.fetchHomeSectionList(input: request)

            guard !Task.isCancelled else { return }

            state.isLoading = false
            output.showLoading.send(false)

            switch result {
            case .success(let response):
                state.cards = excludingSavedInterestAreaAlertCard(response.cards)
                state.nextCursor = response.cursor?.nextCursor
                state.hasMore = response.cursor?.hasMore ?? false
                prefetchCardImages(response.cards)
                emitCards()
                output.bottomSheetCardsReplaced.send(searchArea)
                sendListSectionImpressionLog(response.impressionLog)

                if fitsFocusBounds, let focusBounds = response.focusBounds {
                    output.focusBounds.send(focusBounds)
                }
            case .failure(let error):
                output.route.send(.showErrorAlert(error))
            }
        }
    }

    private func fetchMoreCards() {
        loadMoreTask = Task { @MainActor [weak self] in
            guard let self else { return }
            guard !state.isLoading, state.hasMore else { return }
            state.isLoading = true

            let request = createFetchInput(cursor: state.nextCursor)
            let result = await dependency.screenRepository.fetchHomeSectionList(input: request)

            state.isLoading = false

            guard !Task.isCancelled else { return }

            switch result {
            case .success(let response):
                appendCardsSkippingDuplicatedIds(excludingSavedInterestAreaAlertCard(response.cards))
                state.nextCursor = response.cursor?.nextCursor
                state.hasMore = response.cursor?.hasMore ?? false
                prefetchCardImages(response.cards)
                emitCards()
                sendListSectionImpressionLog(response.impressionLog)
            case .failure:
                break
            }
        }
    }

    private func appendCardsSkippingDuplicatedIds(_ cards: [HomeSectionItem]) {
        var existingIds = Set(state.cards.map(\.id))
        for card in cards where existingIds.insert(card.id).inserted {
            state.cards.append(card)
        }
    }

    private func sendListSectionImpressionLog(_ impressionLog: SDImpressionLog?) {
        guard let impressionLog else { return }
        output.listSectionImpressionLog.send(impressionLog)
    }

    private func emitCards() {
        output.bottomSheetCards.send(state.cards)
        output.markerCards.send(state_markerCards)
    }

    private func prefetchCardImages(_ cards: [HomeSectionItem]) {
        let urls = cards
            .compactMap(\.basicCard)
            .flatMap { card in
                card.images.map { $0.url } + [card.header.badge?.url].compactMap { $0 }
            }
            .compactMap { URL(string: $0) }

        guard urls.isNotEmpty else { return }
        ImagePrefetcher(urls: urls).start()
    }

    private func handleMarkerTap(at index: Int) {
        let cards = state_markerCards
        guard let card = cards[safe: index], let marker = card.marker else { return }
        guard let storeId = card.storeId else { return }

        dependency.logManager.sendEvent(event: ClickEvent(clickLog: marker.clickLog))

        output.route.send(.presentStorePreview(
            storeId: storeId,
            latitude: marker.location.latitude,
            longitude: marker.location.longitude
        ))
    }

    private func handleCurationStoreSelection(_ store: HomeCurationSelectedStore) {
        output.cameraPosition.send((CLLocation(latitude: store.latitude, longitude: store.longitude), nil))
        if let markerIndex = state_markerCards.firstIndex(where: { $0.storeId == store.storeId }) {
            output.focusMarkerAt.send(markerIndex)
        }
        output.route.send(.presentStorePreview(
            storeId: store.storeId,
            latitude: store.latitude,
            longitude: store.longitude
        ))
    }

    private func sendSearchArea() {
        guard let location = state.resultCameraPosition else { return }
        output.searchArea.send(HomeSearchArea(location: location, maxDistance: state.mapMaxDistance))
    }

    private func createFetchInput(cursor: String?) -> FetchHomeSectionListInput {
        var dynamicParams = collectDynamicParams()
        mergeUserSelectedCategoryOutsideServerFilters(into: &dynamicParams)

        return FetchHomeSectionListInput(
            distanceM: state.mapMaxDistance,
            cursor: cursor,
            mapLatitude: state.resultCameraPosition?.coordinate.latitude ?? 0,
            mapLongitude: state.resultCameraPosition?.coordinate.longitude ?? 0,
            dynamicParams: dynamicParams
        )
    }

    private func collectDynamicParams() -> [String: String] {
        var params: [String: String] = [:]
        for case let radioBar as HomeFilterRadioBar in allBars {
            let selectedIndex = state.radioSelection[radioBar.paramKey] ?? 0
            guard let option = radioBar.options[safe: selectedIndex],
                  let paramValue = option.paramValue else { continue }
            params[radioBar.paramKey] = paramValue
        }
        params.merge(mapControlViewModel.output.filterParams.value) { _, mapControl in mapControl }
        fillRequiredSortTypeIfMissing(&params)
        return params
    }

    private func mergeUserSelectedCategoryOutsideServerFilters(into params: inout [String: String]) {
        guard let category = state.categoryFilter else { return }
        params["categoryIds"] = category.categoryId
    }

    private func fillRequiredSortTypeIfMissing(_ params: inout [String: String]) {
        guard params["sortType"] == nil else { return }
        params["sortType"] = state.sortType.rawValue
    }

    private func currentParamValue(for paramKey: String) -> String? {
        guard
            let radioBar = (allBars.first { ($0 as? HomeFilterRadioBar)?.paramKey == paramKey }) as? HomeFilterRadioBar,
            let idx = state.radioSelection[paramKey],
            let option = radioBar.options[safe: idx]
        else {
            return legacyParamValue(for: paramKey)
        }
        return option.paramValue
    }

    private func fetchAdvertisementMarker() {
        Task {
            let input = FetchAdvertisementInput(position: .storeMarker, size: nil)
            let response = await dependency.advertisementRepository.fetchAdvertisements(input: input).data

            guard let advertisement = response?.advertisements.first else { return }
            state.advertisementMarker = advertisement
            output.advertisementMarker.send(advertisement)
        }
        .store(in: taskBag)
    }

    private func presentSearchAddress() {
        let viewModel = SearchAddressViewModel()
        viewModel.output.selectAddress
            .subscribe(input.searchByAddress)
            .store(in: &viewModel.cancellables)

        output.route.send(.presentSearchAddress(viewModel))
    }

    private func hiddenTooltip() {
        guard dependency.preference.isShownFilterTooltip.isNot else { return }
        dependency.preference.isShownFilterTooltip = true
        output.isShowFilterTooltip.send(false)
    }

    @MainActor
    private func fetchLandingStore(storeId: Int, isExpanded: Bool) async {
        let deviceLocation = dependency.preference.userCurrentLocation
        let input = FetchStoreScreenInput(
            storeId: String(storeId),
            latitude: deviceLocation.coordinate.latitude,
            longitude: deviceLocation.coordinate.longitude
        )
        let result = await dependency.storeRepository.fetchStorePreview(input: input)

        guard !Task.isCancelled else { return }

        guard case .success(let response) = result,
              let marker = response.previewSection?.markers?.first else {
            output.route.send(.pushStoreDetail(storeId: storeId))
            return
        }

        let landingStore = LandingStore(
            storeId: storeId,
            location: CLLocation(latitude: marker.location.latitude, longitude: marker.location.longitude),
            isExpanded: isExpanded
        )

        if state.hasMovedInitialCamera {
            applyLandingStore(landingStore)
        } else {
            state.pendingLandingStore = landingStore
        }
    }

    private func applyPendingLandingStoreIfNeeded() -> Bool {
        guard let landingStore = state.pendingLandingStore else { return false }
        state.pendingLandingStore = nil
        applyLandingStore(landingStore)
        return true
    }

    private func applyLandingStore(_ landingStore: LandingStore) {
        let location = landingStore.location
        state.newCameraPosition = location
        state.resultCameraPosition = location
        state.skipsFocusBoundsFitForNextFetch = true
        output.isHiddenResearchButton.send(true)
        output.initialCameraPosition.send((location, state.initialMapZoomLevel))
        fetchAddress(location: location)
        output.route.send(.presentLandingStorePreview(
            storeId: landingStore.storeId,
            location: location,
            isExpanded: landingStore.isExpanded
        ))
    }

    private func fetchAddress(location: CLLocation) {
        Task {
            let result = await dependency.mapRepository.getAddressFromLocation(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude
            )

            switch result {
            case .success(let address):
                state.address = address
                output.address.send(address)
            case .failure(let error):
                output.route.send(.showErrorAlert(error))
            }
        }
        .store(in: taskBag)
    }

    private func presentCategoryFilter() {
        let config = CategoryFilterViewModel.Config(currentCategory: state.categoryFilter)
        let viewModel = CategoryFilterViewModel(config: config)

        viewModel.output.didSelectCategory
            .subscribe(input.selectCategory)
            .store(in: &viewModel.cancellables)
        output.route.send(.presentCategoryFilter(viewModel))
    }

    private func presentPolicyIfNeeded() {
        Task {
            let user = await dependency.userRepository.fetchUser().data

            guard
                let user,
                MarketingConsent(value: user.settings.marketingConsent) == .unverified
            else {
                return
            }

            output.route.send(.presentPolicy)
        }.store(in: taskBag)
    }

    private func showFilterTooltipIfNeeded() {
        guard dependency.preference.isShownFilterTooltip.isNot else { return }
        output.isShowFilterTooltip.send(true)
    }

}

extension HomeViewModel {
    private func updateFilterDatasource() {
        let datasource = state.hasLoadedFilterScreen
            ? flattenFilterDatasource()
            : makeFallbackFilterDatasource()
        output.filterDatasource.send(datasource)
    }

    private func applyDeepLink(_ params: DeepLinkParams) {
        bottomSheetTabTask?.cancel()
        if let preset = params.preset {
            output.preset.send(preset)
            fetchFilterScreen(shouldRefreshCards: true, tabId: params.tabId)
        } else if let tabId = params.tabId {
            fetchBottomSheetTab(tabId: tabId)
        }
    }

    private func fetchBottomSheetTab(tabId: String) {
        let task = Task<Void, Never> { @MainActor [weak self] in
            guard let self else { return }
            let input = FetchHomeFilterScreenInput(preset: output.preset.value, tabId: tabId)
            let result = await dependency.screenRepository.fetchHomeFilterScreen(input: input)
            guard !Task.isCancelled, case .success(let response) = result else { return }
            sendBottomSheetTabSection(from: response, resetsSelection: true)
        }
        task.store(in: taskBag)
        bottomSheetTabTask = task
    }

    private func sendBottomSheetTabSection(from response: HomeFilterScreenResponse, resetsSelection: Bool) {
        if resetsSelection {
            output.resetBottomSheetTabSelection.send(())
        }
        output.bottomSheetTabSection.send(
            response.sections.compactMap { $0 as? HomeBottomSheetTabSection }.first
        )
    }

    private func fetchFilterScreen(shouldRefreshCards: Bool = false, tabId: String? = nil) {
        Task { @MainActor in
            let input = FetchHomeFilterScreenInput(preset: output.preset.value, tabId: tabId)
            let result = await dependency.screenRepository.fetchHomeFilterScreen(input: input)
            switch result {
            case .success(let response):
                state.filterSections = response.sections
                state.hasLoadedFilterScreen = true
                state.initialMapZoomLevel = response.configuration?.initialMapZoomLevel
                applyServerSelectionDefaults()
                output.filterDatasource.send(flattenFilterDatasource())
                mapControlViewModel.input.setSection.send(
                    response.sections.compactMap { $0 as? HomeMapControlSection }.first
                )
                sendBottomSheetTabSection(from: response, resetsSelection: tabId.isNotNil)

                if shouldRefreshCards && state.resultCameraPosition.isNotNil {
                    fetchInitialCards()
                }
            case .failure:
                output.filterDatasource.send(makeFallbackFilterDatasource())
                mapControlViewModel.input.setSection.send(nil)
                output.bottomSheetTabSection.send(nil)
            }
            firstFetchGateOpenedByFilterResponse.send()
        }
        .store(in: taskBag)
    }

    private func applyServerSelectionDefaults() {
        state.radioSelection = [:]
        for case let radioBar as HomeFilterRadioBar in allBars {
            state.radioSelection[radioBar.paramKey] = 0
            applyParamValueToLegacyState(paramKey: radioBar.paramKey, paramValue: radioBar.options.first?.paramValue)
        }
    }

    private func applyRadioSelection(paramKey: String, optionIndex: Int) {
        guard let radioBar = (allBars.first { ($0 as? HomeFilterRadioBar)?.paramKey == paramKey }) as? HomeFilterRadioBar,
              let option = radioBar.options[safe: optionIndex] else { return }
        state.radioSelection[paramKey] = optionIndex
        applyParamValueToLegacyState(paramKey: paramKey, paramValue: option.paramValue)
        sendClickFilterLog(option: option)
    }

    private func sendClickFilterLog(option: HomeFilterRadioOption) {
        guard let clickLog = option.clickLog else { return }
        dependency.logManager.sendEvent(event: ClickEvent(clickLog: clickLog))
    }

    private func sendActionBarClickLog(for link: SDLink) {
        let actionBar = allBars
            .compactMap { $0 as? HomeFilterActionBar }
            .first { $0.button.link == link }
        guard let clickLog = actionBar?.clickLog else { return }
        dependency.logManager.sendEvent(event: ClickEvent(clickLog: clickLog))
    }

    private func sendCurrentCategoryCloseLog() {
        let currentCategory = allBars
            .compactMap { $0 as? HomeFilterCategoryBar }
            .first?
            .currentCategoryFilter
        guard let clickLog = currentCategory?.clickLog else { return }
        dependency.logManager.sendEvent(event: ClickEvent(clickLog: clickLog))
    }

    private func applyParamValueToLegacyState(paramKey: String, paramValue: String?) {
        switch paramKey {
        case "filterOpenStatuses":
            if let value = paramValue, let status = FilterOpenStatuses(rawValue: value) {
                state.openStatuses = [status]
            } else {
                state.openStatuses = nil
            }
        case "filterConditions":
            state.isOnlyRecentActivity = (paramValue != nil)
        case "sortType":
            state.sortType = paramValue.flatMap(StoreSortType.init(rawValue:)) ?? .distanceAsc
        case "targetStores":
            state.isOnlyBossStore = (paramValue == "BOSS_STORE")
        default:
            break
        }
    }

    private func syncRadioSelectionFromLegacy() {
        for case let radioBar as HomeFilterRadioBar in allBars {
            let targetValue: String? = legacyParamValue(for: radioBar.paramKey)
            if let idx = radioBar.options.firstIndex(where: { $0.paramValue == targetValue }) {
                state.radioSelection[radioBar.paramKey] = idx
            }
        }
    }

    private func legacyParamValue(for paramKey: String) -> String? {
        switch paramKey {
        case "filterOpenStatuses":
            return state.openStatuses?.first?.rawValue
        case "filterConditions":
            return state.isOnlyRecentActivity ? "RECENT_ACTIVITY" : nil
        case "sortType":
            return state.sortType.rawValue
        case "targetStores":
            return state.isOnlyBossStore ? "BOSS_STORE" : nil
        default:
            return nil
        }
    }

    private func flattenFilterDatasource() -> [HomeFilterCollectionView.CellType] {
        var cells: [HomeFilterCollectionView.CellType] = []
        for bar in allBars {
            switch bar {
            case let categoryBar as HomeFilterCategoryBar:
                cells.append(.chip(categoryBar.categoriesFilter, action: .openCategoryFilter))
                if let category = state.categoryFilter {
                    let fontColor = categoryBar.currentCategoryFilter?.fontColor ?? "#000000"
                    let chip = makeSelectedCategoryChip(category: category, fontColor: fontColor)
                    cells.append(.selectedCategoryChip(chip, current: categoryBar.currentCategoryFilter))
                }
            case let radioBar as HomeFilterRadioBar:
                let selectedIndex = state.radioSelection[radioBar.paramKey] ?? 0
                guard radioBar.options.isEmpty.isNot,
                      let currentOption = radioBar.options[safe: selectedIndex] else { break }
                let nextIndex = (selectedIndex + 1) % radioBar.options.count
                let action = HomeFilterCollectionView.ChipAction.selectRadio(paramKey: radioBar.paramKey, optionIndex: nextIndex)
                cells.append(.chip(currentOption.chip, action: action))
            case let actionBar as HomeFilterActionBar:
                cells.append(.button(actionBar.button, surface: nil))
            default:
                break
            }
        }
        return cells
    }

    private func makeSelectedCategoryChip(category: StoreFoodCategoryResponse, fontColor: String) -> SDChip {
        SDChip(
            image: SDImage(url: category.imageUrl, style: SDImageStyle(width: 16, height: 16)),
            text: SDText(text: category.name, isHtml: false, fontColor: fontColor),
            style: nil
        )
    }

    private func makeFallbackFilterDatasource() -> [HomeFilterCollectionView.CellType] {
        let categoriesChip = SDChip(
            image: nil,
            text: SDText(text: "음식 종류", isHtml: false, fontColor: "#5A5A5A"),
            style: nil
        )
        var cells: [HomeFilterCollectionView.CellType] = [
            .chip(categoriesChip, action: .openCategoryFilter)
        ]
        if let category = state.categoryFilter {
            let chip = makeSelectedCategoryChip(category: category, fontColor: "#000000")
            cells.append(.selectedCategoryChip(chip, current: nil))
        }
        return cells
    }
}

extension HomeViewModel {
    private func sendClickAddressLog() {
        dependency.logManager.sendEvent(event: ClickEvent(
            screen: output.screenName,
            objectType: .button,
            objectId: .address
        ))
    }

    private func sendClickCategoryFilterLog() {
        if let clickLog = allBars
            .compactMap({ $0 as? HomeFilterCategoryBar })
            .first?
            .categoriesFilterClickLog {
            dependency.logManager.sendEvent(event: ClickEvent(clickLog: clickLog))
            return
        }
        dependency.logManager.sendEvent(event: ClickEvent(
            screen: output.screenName,
            objectType: .button,
            objectId: .categoryFilter
        ))
    }

    private func sendClickOnlyBossFilterLog(isOn: Bool) {
        dependency.logManager.sendEvent(event: ClickEvent(
            screen: output.screenName,
            objectType: .button,
            objectId: .bossFilter,
            extraParameters: [.value: isOn]
        ))
    }

    private func sendClickSortingFilterLog(sortType: StoreSortType) {
        dependency.logManager.sendEvent(event: ClickEvent(
            screen: output.screenName,
            objectType: .button,
            objectId: .sorting,
            extraParameters: [.value: sortType.rawValue]
        ))
    }

    private func sendClickAdMarker(advertisement: AdvertisementResponse) {
        dependency.logManager.sendEvent(event: ClickEvent(
            screen: output.screenName,
            objectType: .marker,
            objectId: .advertisement,
            extraParameters: [.advertisementId: "\(advertisement.advertisementId)"]
        ))
    }

    private func sendClickRecentActivityFilter(isOn: Bool) {
        dependency.logManager.sendEvent(event: ClickEvent(
            screen: output.screenName,
            objectType: .button,
            objectId: .recentActivityFilter,
            extraParameters: [.value: isOn]
        ))
    }

    private func sendClickWriteButtonLog() {
        dependency.logManager.sendEvent(event: ClickEvent(
            screen: output.screenName,
            objectType: .button,
            objectId: .write
        ))
    }
}

extension HomeViewModel {
    private func bindMapControl() {
        mapControlViewModel.output.moveToCurrentLocation
            .withUnretained(self)
            .sink { (owner: HomeViewModel, payload) in
                owner.state.currentLocation = payload.location
                owner.state.newCameraPosition = payload.location
                owner.output.currentLocationCameraPosition.send((payload.location, payload.zoomLevel))
                owner.showResearchButtonIfAvailable()
            }
            .store(in: &cancellables)

        mapControlViewModel.output.didChangeFilter
            .withUnretained(self)
            .sink { (owner: HomeViewModel, _) in
                owner.fetchInitialCards()
            }
            .store(in: &cancellables)

        mapControlViewModel.output.isAnyFilterOn
            .removeDuplicates()
            .filter { $0 }
            .withUnretained(self)
            .sink { (owner: HomeViewModel, _) in
                owner.output.isHiddenResearchButton.send(true)
            }
            .store(in: &cancellables)

        mapControlViewModel.output.route
            .withUnretained(self)
            .sink { (owner: HomeViewModel, route: HomeMapControlViewModel.Route) in
                switch route {
                case .presentSigninDialog:
                    owner.output.route.send(.presentSigninDialog)
                case .showErrorAlert(let error):
                    owner.output.route.send(.showErrorAlert(error))
                }
            }
            .store(in: &cancellables)
    }

    private func showResearchButtonIfAvailable() {
        guard mapControlViewModel.output.isAnyFilterOn.value.isNot else { return }
        output.isHiddenResearchButton.send(false)
    }

    private func bindActionCard() {
        input.bottomSheetDidTapInterestAreaAlert
            .withUnretained(self)
            .sink { (owner: HomeViewModel, searchArea: HomeSearchArea) in
                owner.output.route.send(.presentInterestAreaAlert(searchArea))
            }
            .store(in: &cancellables)

        input.bottomSheetDidTapStoreCreate
            .withUnretained(self)
            .sink { (owner: HomeViewModel, _) in
                owner.presentWriteStore()
            }
            .store(in: &cancellables)

        input.didSaveInterestArea
            .withUnretained(self)
            .sink { (owner: HomeViewModel, _) in
                owner.removeInterestAreaAlertCard()
                owner.output.route.send(.toast(Strings.HomeList.Toast.saveInterestArea))
            }
            .store(in: &cancellables)

        input.didSigninForInterestArea
            .withUnretained(self)
            .sink { (owner: HomeViewModel, _) in
                owner.fetchInitialCards()
            }
            .store(in: &cancellables)
    }

    private func presentWriteStore() {
        guard let location = state.newCameraPosition ?? state.currentLocation else { return }
        output.route.send(.presentWriteStore(address: state.address, location: location))
    }

    private func removeInterestAreaAlertCard() {
        state.savedInterestAreaAfterFetch = true
        state.cards.removeAll { $0.opensInterestAreaAlert }
        output.bottomSheetCards.send(state.cards)
    }

    private func excludingSavedInterestAreaAlertCard(_ cards: [HomeSectionItem]) -> [HomeSectionItem] {
        guard state.savedInterestAreaAfterFetch else { return cards }
        return cards.filter { $0.opensInterestAreaAlert.isNot }
    }

    private func bindGlobalEvent() {
        dependency.appModuleInterface.globalEventBus.onReportStore
            .withUnretained(self)
            .sink { (owner: HomeViewModel, _) in
                owner.fetchInitialCards()
            }
            .store(in: &cancellables)
    }
}

private extension HomeSectionItem {
    var opensInterestAreaAlert: Bool {
        guard case .actionCard(let card) = self else { return false }
        return card.button.customAction?.actionType == .homeListOpenInterestAreaAlert
    }
}

extension HomeViewModel: HomeFilterSelectable {
    var onTapCategoryFilter: PassthroughSubject<Void, Never> {
        input.onTapCategoryFilter
    }

    var onTapRadioOption: PassthroughSubject<(paramKey: String, optionIndex: Int), Never> {
        input.onTapRadioOption
    }

    var onTapActionLink: PassthroughSubject<SDLink, Never> {
        input.onTapActionLink
    }

    var onTapCloseSelectedCategory: PassthroughSubject<Void, Never> {
        input.onTapCloseSelectedCategory
    }

    var selectCategory: PassthroughSubject<StoreFoodCategoryResponse?, Never> {
        input.selectCategory
    }

    var filterDatasource: CurrentValueSubject<[HomeFilterCollectionView.CellType], Never> {
        output.filterDatasource
    }
}
