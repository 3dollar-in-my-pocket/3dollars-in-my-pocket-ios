import Foundation
import Combine

import Common
import Networking
import Model
import Log

final class SearchAddressViewModel: BaseViewModel {
    struct Input {
        let inputKeyword = PassthroughSubject<String, Never>()
        let didTapAddress = PassthroughSubject<Int, Never>()
        let willDisplayAddressCell = PassthroughSubject<Int, Never>()
        let didScroll = PassthroughSubject<Void, Never>()
        let firstLoad = PassthroughSubject<Void, Never>()
        let willDisplayRecentSearchCell = PassthroughSubject<Int, Never>()
        let didTapRecentSearchAddress = PassthroughSubject<Int, Never>()
        let didTapClearButton = PassthroughSubject<Void, Never>()
    }
    
    struct Output {
        let screenName: ScreenName = .searchAddress
        let sections = PassthroughSubject<[SearchAddressSection], Never>()
        let isHiddenClear = PassthroughSubject<Bool, Never>()
        let hideKeyboard = PassthroughSubject<Void, Never>()
        let selectAddress = PassthroughSubject<SearchedPlace, Never>()
        let route = PassthroughSubject<Route, Never>()
        let showErrorAlert = PassthroughSubject<Error, Never>()
    }
    
    struct State {
        var latestInputKeyword: String = ""
        var keyword: String = ""
        var address: [SearchedPlace] = []
        var addressNextCursor: String?
        var addressHasMore: Bool = false
        var isSearchingAddress: Bool = false
        var recentSearchAddress: [PlaceResponse] = []
        var recentSearchNextCursor: String?
        var recentSearchHasMore: Bool = false
        var isLoading: Bool = false
    }
    
    enum Route {
        case dismiss
    }
    
    static let addressPageSize = 10
    static let maxQueryLength = 80
    
    let input = Input()
    let output = Output()
    private var state = State()
    private var searchAddressTask: Task<Void, Never>?
    private let mapRepository: MapRepository
    private let userRepository: UserRepository
    private let logManager: LogManagerProtocol
    
    init(
        mapRepository: MapRepository = MapRepositoryImpl(),
        userRepository: UserRepository = UserRepositoryImpl(),
        logManager: LogManagerProtocol = LogManager.shared
    ) {
        self.mapRepository = mapRepository
        self.userRepository = userRepository
        self.logManager = logManager
        
        super.init()
    }
    
    override func bind() {
        input.inputKeyword
            .withUnretained(self)
            .sink { owner, keyword in
                owner.state.latestInputKeyword = keyword
            }
            .store(in: &cancellables)
        
        bindRecentSearch()
        
        input.inputKeyword
            .filter { !$0.isEmpty }
            .throttle(for: 0.5, scheduler: RunLoop.current, latest: true)
            .withUnretained(self)
            .sink(receiveValue: { (owner: SearchAddressViewModel, keyword: String) in
                owner.searchAddress(keyword: keyword)
            })
            .store(in: &cancellables)
        
        input.inputKeyword
            .map { $0.isEmpty }
            .subscribe(output.isHiddenClear)
            .store(in: &cancellables)
        
        input.willDisplayAddressCell
            .withUnretained(self)
            .filter { owner, row in
                owner.canLoadMoreAddress(willDisplayRow: row)
            }
            .sink { owner, _ in
                owner.searchNextAddressPage()
            }
            .store(in: &cancellables)
        
        input.didTapAddress
            .withUnretained(self)
            .sink(receiveValue: { (owner: SearchAddressViewModel, index: Int) in
                guard let selectedAddress = owner.state.address[safe: index] else { return }
                
                owner.selectAddress(selectedAddress)
                owner.saveAddress(selectedAddress)
                owner.sendClickLog(type: "SEARCH")
            })
            .store(in: &cancellables)
        
        input.didScroll
            .mapVoid
            .subscribe(output.hideKeyboard)
            .store(in: &cancellables)
    }
    
    private func bindRecentSearch() {
        let recentSearchPageSize: Int = 20
        
        let loadMore = input.willDisplayRecentSearchCell
            .withUnretained(self)
            .filter { owner, row in
                owner.canLoadMoreRecentSearch(willDisplayRow: row)
            }
            .mapVoid
            .share()
        
        let loadRecentSearch = input.firstLoad
            .merge(with: loadMore)
            .withUnretained(self)
            .filter { owner, _ in
                owner.state.isLoading.isNot
            }
            .handleEvents(receiveOutput: { owner, _ in
                owner.state.isLoading = true
            })
            .asyncMap { owner, _ in
                await owner.userRepository.getMyPlaces(
                    placeType: .recentSearch,
                    input: CursorRequestInput(
                        size: recentSearchPageSize,
                        cursor: owner.state.recentSearchNextCursor
                    )
                )
            }
            .share()
        
        loadRecentSearch
            .compactMapValue()
            .withUnretained(self)
            .sink { owner, result in
                owner.handleRecentSearchAddressResult(result)
            }
            .store(in: &cancellables)
        
        loadRecentSearch
            .compactMapError()
            .subscribe(output.showErrorAlert)
            .store(in: &cancellables)
        
        input.didTapRecentSearchAddress
            .withUnretained(self)
            .sink(receiveValue: { (owner: SearchAddressViewModel, index: Int) in
                guard let selectedAddress = owner.state.recentSearchAddress[safe: index] else { return }
                
                let place = SearchedPlace(recentSearch: selectedAddress)
                owner.selectAddress(place)
                owner.saveAddress(place)
                owner.sendClickLog(type: "RECENT")
            })
            .store(in: &cancellables)
        
        input.inputKeyword
            .filter { $0.isEmpty }
            .mapVoid
            .merge(with: input.didTapClearButton.mapVoid)
            .withUnretained(self)
            .sink { owner, _ in
                owner.state.latestInputKeyword = ""
                owner.clearSearchAddress()
                owner.reloadRecentSearchDataSource()
            }
            .store(in: &cancellables)
    }
    
    private func searchAddress(keyword: String) {
        guard keyword == state.latestInputKeyword else { return }
        
        cancelAddressRequest()
        state.keyword = keyword
        requestAddressPage(keyword: keyword, cursor: nil)
    }
    
    private func searchNextAddressPage() {
        guard let nextCursor = state.addressNextCursor else { return }
        
        requestAddressPage(keyword: state.keyword, cursor: nextCursor)
    }
    
    private func cancelAddressRequest() {
        searchAddressTask?.cancel()
        searchAddressTask = nil
        state.addressNextCursor = nil
        state.addressHasMore = false
        state.isSearchingAddress = false
    }
    
    private func clearSearchAddress() {
        cancelAddressRequest()
        state.keyword = ""
        state.address = []
    }
    
    private var canRequestNextAddressPage: Bool {
        return state.addressHasMore
            && state.addressNextCursor != nil
            && state.isSearchingAddress.isNot
    }
    
    private func canLoadMoreAddress(willDisplayRow: Int) -> Bool {
        return willDisplayRow == state.address.count - 1 && canRequestNextAddressPage
    }
    
    private func requestAddressPage(keyword: String, cursor: String?) {
        state.isSearchingAddress = true
        let input = AddressKeywordSearchInput(
            query: String(keyword.prefix(Self.maxQueryLength)),
            cursor: cursor,
            size: Self.addressPageSize
        )
        let task = Task { [weak self] in
            guard let result = await self?.mapRepository.searchAddressesByKeyword(input: input) else { return }
            
            await self?.handleAddressPageResult(result, keyword: keyword, isFirstPage: cursor == nil)
        }
        searchAddressTask = task
        task.store(in: taskBag)
    }
    
    @MainActor
    private func handleAddressPageResult(
        _ result: Result<ContentsWithCursorResponse<AddressKeywordSearchResponse>, Error>,
        keyword: String,
        isFirstPage: Bool
    ) {
        guard Task.isCancelled.isNot, state.keyword == keyword else { return }
        
        state.isSearchingAddress = false

        switch result {
        case .success(let response):
            let places = response.contents.compactMap(SearchedPlace.init(keywordSearchResponse:))
            let previousPlaces = isFirstPage ? [] : state.address
            
            state.address = appendingUniquePlaces(places, to: previousPlaces)
            state.addressNextCursor = response.cursor.nextCursor
            state.addressHasMore = response.cursor.hasMore
            reloadAddressDataSource()
            
            if state.address.count == previousPlaces.count, canRequestNextAddressPage {
                searchNextAddressPage()
            }
        case .failure(let error):
            output.showErrorAlert.send(error)
        }
    }
    
    private func appendingUniquePlaces(_ places: [SearchedPlace], to previousPlaces: [SearchedPlace]) -> [SearchedPlace] {
        return places.reduce(into: previousPlaces) { result, place in
            guard result.contains(place).isNot else { return }
            
            result.append(place)
        }
    }
    
    private func reloadAddressDataSource() {
        let sectionItems: [SearchAddressSectionItem] = state.address.map { .address($0) }
        output.sections.send([
            .init(type: .banner, items: [.banner]),
            .init(type: .address, items: sectionItems)
        ])
    }
    
    private func selectAddress(_ place: SearchedPlace) {
        output.selectAddress.send(place)
        output.route.send(.dismiss)
    }
    
    private func canLoadMoreRecentSearch(willDisplayRow: Int) -> Bool {
        return willDisplayRow == state.recentSearchAddress.count - 1 && state.recentSearchHasMore
    }
    
    private func handleRecentSearchAddressResult(_ response: ContentsWithCursorResponse<PlaceResponse>) {
        state.isLoading = false
        state.recentSearchHasMore = response.cursor.hasMore
        state.recentSearchNextCursor = response.cursor.nextCursor
        state.recentSearchAddress.append(contentsOf: response.contents)
        reloadRecentSearchDataSource()
    }
    
    private func saveAddress(_ place: SearchedPlace) {
        Task {
            _ = await userRepository.saveMyPlace(
                placeType: .recentSearch,
                input: place.saveMyPlaceInput
            )
        }
        .store(in: taskBag)
    }
    
    private func bindRecentSearchCellViewModel(with data: PlaceResponse) -> RecentSearchAddressCellViewModel {
        let cellViewModel = RecentSearchAddressCellViewModel(data: data)

        cellViewModel.output.deleteRecentSearch
            .withUnretained(self)
            .sink { owner, placeId in
                Task {
                    _ = await owner.userRepository.deleteMyPlace(
                        placeType: .recentSearch,
                        placeId: placeId
                    )
                }
                .store(in: owner.taskBag)

                owner.state.recentSearchAddress.removeAll(where: { $0.placeId == placeId })
                owner.reloadRecentSearchDataSource()
            }
            .store(in: &cellViewModel.cancellables)

        return cellViewModel
    }
    
    private func reloadRecentSearchDataSource() {
        let sectionItems: [SearchAddressSectionItem] = state.recentSearchAddress.map { .recentSearch(bindRecentSearchCellViewModel(with: $0)) }
        output.sections.send([
            .init(type: .banner, items: [.banner]),
            .init(type: .recentSearch, items: sectionItems)
        ])
    }
    
    private func sendClickLog(type: String) {
        logManager.sendEvent(event: ClickEvent(
            screen: output.screenName,
            objectType: .menu,
            objectId: .address,
            extraParameters: [
                .value: type
            ]
        ))
    }
}
