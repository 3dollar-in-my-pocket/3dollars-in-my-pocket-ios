import Foundation
import Combine

import Common
import Model
import Networking
import Log

extension HomeSectionViewModel {
    struct Input {
        let setContext = PassthroughSubject<Context, Never>()
        let setItems = PassthroughSubject<[HomeSectionItem], Never>()
        let replaceItems = PassthroughSubject<[HomeSectionItem], Never>()
        let action = PassthroughSubject<HomeSectionAction, Never>()
        let updateFavorite = PassthroughSubject<(storeId: String, isFavorited: Bool), Never>()
    }

    struct Output {
        let items = CurrentValueSubject<[HomeSectionItemViewData], Never>([])
        let route = PassthroughSubject<Route, Never>()
        let favoriteChanged = PassthroughSubject<(storeId: String, isFavorited: Bool), Never>()
        let toast = PassthroughSubject<String, Never>()
    }

    enum Route {
        case deepLink(SDLink)
        case selectStore(HomeCurationSelectedStore)
        case presentPhotoViewer(imageUrls: [String], selectedIndex: Int)
        case openInterestAreaAlert(HomeSearchArea)
        case openStoreCreate
    }

    struct Context: Equatable {
        let tabId: String?
        let searchArea: HomeSearchArea?
    }

    enum ImpressionPolicy {
        case everyDisplay
        case once
    }

    struct Config {
        let impressionPolicy: ImpressionPolicy
    }

    struct State {
        var context = Context(tabId: nil, searchArea: nil)
        var items: [HomeSectionItem] = []
        var selectedCategoryIds: [String: String] = [:]
        var loadedCategoryIds: [String: String] = [:]
        var carouselCards: [String: [HomeCurationCard]] = [:]
        var impressedItemIds: Set<String> = []
        var impressedCarouselCardIds: Set<String> = []
        var favoriteOverrides: [String: Bool] = [:]
        var favoriteRequestingStoreIds: Set<String> = []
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

final class HomeSectionViewModel: BaseViewModel {
    let input = Input()
    let output = Output()
    private var state = State()
    private let config: Config
    private let dependency: Dependency
    private var cardTasks: [String: Task<Void, Never>] = [:]
    private var storeTask: Task<Void, Never>?

    init(config: Config, dependency: Dependency = Dependency()) {
        self.config = config
        self.dependency = dependency
        super.init()
    }

    override func bind() {
        input.setContext
            .withUnretained(self)
            .sink { (owner: HomeSectionViewModel, context: Context) in
                owner.state.context = context
            }
            .store(in: &cancellables)

        input.setItems
            .withUnretained(self)
            .sink { (owner: HomeSectionViewModel, items: [HomeSectionItem]) in
                owner.applyItems(items)
            }
            .store(in: &cancellables)

        input.replaceItems
            .withUnretained(self)
            .sink { (owner: HomeSectionViewModel, items: [HomeSectionItem]) in
                owner.resetState()
                owner.applyItems(items)
            }
            .store(in: &cancellables)

        input.action
            .withUnretained(self)
            .sink { (owner: HomeSectionViewModel, action: HomeSectionAction) in
                owner.handle(action)
            }
            .store(in: &cancellables)

        input.updateFavorite
            .withUnretained(self)
            .sink { (owner: HomeSectionViewModel, favorite: (storeId: String, isFavorited: Bool)) in
                guard owner.isFavorited(storeId: favorite.storeId) != favorite.isFavorited else { return }
                owner.state.favoriteOverrides[favorite.storeId] = favorite.isFavorited
                owner.emitItems()
            }
            .store(in: &cancellables)
    }

    func isFavorited(_ card: HomeListBasicCardResponse) -> Bool {
        guard let storeId = card.additionalInfos?.storeId else { return false }
        return state.favoriteOverrides[storeId] ?? card.additionalInfos?.isSubscriber ?? false
    }

    private func applyItems(_ items: [HomeSectionItem]) {
        var seenIds = Set<String>()
        state.items = items.filter { seenIds.insert($0.id).inserted }
        for case .carousel(let carousel) in state.items where state.carouselCards[carousel.carouselId] == nil {
            state.selectedCategoryIds[carousel.carouselId] = carousel.defaultCategoryId
            state.loadedCategoryIds[carousel.carouselId] = carousel.defaultCategoryId
            state.carouselCards[carousel.carouselId] = carousel.cards
        }
        emitItems()
    }

    private func resetState() {
        cardTasks.values.forEach { $0.cancel() }
        cardTasks = [:]
        state.selectedCategoryIds = [:]
        state.loadedCategoryIds = [:]
        state.carouselCards = [:]
        state.impressedItemIds = []
        state.impressedCarouselCardIds = []
        state.favoriteOverrides = [:]
    }

    private func handle(_ action: HomeSectionAction) {
        switch action {
        case .didTapItem(let id):
            guard let item = item(id: id) else { return }
            handleItemTap(item)
        case .willDisplayItem(let id):
            guard let item = item(id: id) else { return }
            sendImpressionLog(item)
        case .didTapFavorite(let cardId):
            toggleFavorite(cardId: cardId)
        case .didTapActionButton(let cardId):
            handleActionButtonTap(cardId: cardId)
        case .didTapStoreImage(let images, let index):
            output.route.send(.presentPhotoViewer(imageUrls: images.map(\.url), selectedIndex: index))
        case .didTapContentImage(let cardId, let blockIndex, let imageIndex):
            handleContentImageTap(cardId: cardId, blockIndex: blockIndex, imageIndex: imageIndex)
        case .didTapCarouselCategory(let carouselId, let categoryId):
            selectCategory(carouselId: carouselId, categoryId: categoryId)
        case .didTapCarouselCard(let carouselId, let cardId):
            guard let card = carouselCard(carouselId: carouselId, cardId: cardId) else { return }
            handleCarouselCardTap(card)
        case .willDisplayCarouselCard(let carouselId, let cardId):
            guard let card = carouselCard(carouselId: carouselId, cardId: cardId) else { return }
            sendCarouselCardImpressionLog(card, carouselId: carouselId)
        }
    }

    private func handleItemTap(_ item: HomeSectionItem) {
        switch item {
        case .basicCard(let card):
            dependency.logManager.sendEvent(event: ClickEvent(clickLog: card.clickLog))
            if let marker = card.marker, let storeId = card.storeId {
                output.route.send(.selectStore(HomeCurationSelectedStore(
                    storeId: storeId,
                    latitude: marker.location.latitude,
                    longitude: marker.location.longitude
                )))
            } else if let link = card.link {
                output.route.send(.deepLink(link))
            }
        case .contentCard(let card):
            if let clickLog = card.clickLog {
                dependency.logManager.sendEvent(event: ClickEvent(clickLog: clickLog))
            }
            if let link = card.link {
                output.route.send(.deepLink(link))
            }
        case .admobCard(let card):
            dependency.logManager.sendEvent(event: ClickEvent(clickLog: card.clickLog))
        case .adCard(let card):
            dependency.logManager.sendEvent(event: ClickEvent(clickLog: card.clickLog))
            if let link = card.link {
                output.route.send(.deepLink(link))
            }
        case .emptyCard(let card):
            if let clickLog = card.clickLog {
                dependency.logManager.sendEvent(event: ClickEvent(clickLog: clickLog))
            }
        case .carousel, .actionCard:
            break
        }
    }

    private func handleActionButtonTap(cardId: String) {
        guard case .actionCard(let card) = item(id: cardId) else { return }
        if let clickLog = card.button.clickLog {
            dependency.logManager.sendEvent(event: ClickEvent(clickLog: clickLog))
        }

        switch card.button.customAction?.actionType {
        case .homeListOpenInterestAreaAlert:
            guard let searchArea = state.context.searchArea else { return }
            output.route.send(.openInterestAreaAlert(searchArea))
        case .homeListOpenStoreCreate:
            output.route.send(.openStoreCreate)
        default:
            break
        }
    }

    private func handleContentImageTap(cardId: String, blockIndex: Int, imageIndex: Int) {
        guard case .contentCard(let card) = item(id: cardId),
              let block = card.bodyBlocks[safe: blockIndex],
              block.images.indices.contains(imageIndex) else { return }
        output.route.send(.presentPhotoViewer(imageUrls: block.images.map(\.url), selectedIndex: imageIndex))
    }

    private func sendImpressionLog(_ item: HomeSectionItem) {
        guard let impressionLog = item.impressionLog else { return }
        if config.impressionPolicy == .once {
            guard state.impressedItemIds.insert(item.id).inserted else { return }
        }
        dependency.logManager.sendEvent(event: ImpressionEvent(impressionLog: impressionLog))
    }

    private func isFavorited(storeId: String) -> Bool {
        if let override = state.favoriteOverrides[storeId] {
            return override
        }
        let card = state.items
            .compactMap(\.basicCard)
            .first { $0.additionalInfos?.storeId == storeId }
        return card?.additionalInfos?.isSubscriber ?? false
    }

    private func toggleFavorite(cardId: String) {
        guard let card = item(id: cardId)?.basicCard,
              let storeId = card.additionalInfos?.storeId,
              state.favoriteRequestingStoreIds.insert(storeId).inserted else { return }

        let isDelete = isFavorited(card)
        sendClickFavoriteLog(card: card, isOn: isDelete.isNot)

        Task { @MainActor [weak self] in
            guard let self else { return }
            let result = await dependency.storeRepository.saveStore(storeId: storeId, isDelete: isDelete)
            state.favoriteRequestingStoreIds.remove(storeId)

            guard case .success = result else { return }
            state.favoriteOverrides[storeId] = isDelete.isNot
            emitItems()
            output.favoriteChanged.send((storeId: storeId, isFavorited: isDelete.isNot))
            output.toast.send(isDelete ? Strings.HomeList.Toast.removeFavorite : Strings.HomeList.Toast.addFavorite)
        }
        .store(in: taskBag)
    }

    private func sendClickFavoriteLog(card: HomeListBasicCardResponse, isOn: Bool) {
        var extraParameters: [ParameterName: Any] = [.value: isOn ? "on" : "off"]
        extraParameters[.storeId] = card.additionalInfos?.storeId
        extraParameters[.storeType] = card.additionalInfos?.storeType
        dependency.logManager.sendEvent(event: ClickEvent(
            screen: .home,
            objectType: .button,
            objectId: .favorite,
            extraParameters: extraParameters
        ))
    }

    private func selectCategory(carouselId: String, categoryId: String) {
        guard let carousel = carousel(id: carouselId),
              let filter = carousel.categoryFilters.first(where: { $0.categoryId == categoryId }),
              state.selectedCategoryIds[carouselId] != categoryId,
              let tabId = state.context.tabId,
              let searchArea = state.context.searchArea else { return }

        dependency.logManager.sendEvent(event: ClickEvent(clickLog: filter.clickLog))

        state.selectedCategoryIds[carouselId] = categoryId
        emitItems()

        cardTasks[carouselId]?.cancel()
        cardTasks[carouselId] = Task { @MainActor [weak self] in
            guard let self else { return }
            let input = FetchHomeCurationCarouselCardsInput(
                categoryId: categoryId,
                mapLatitude: searchArea.latitude,
                mapLongitude: searchArea.longitude,
                maxDistanceM: searchArea.maxDistance
            )
            let result = await dependency.screenRepository.fetchHomeCurationCarouselCards(
                curationTabId: tabId,
                carouselId: carouselId,
                input: input
            )
            guard !Task.isCancelled else { return }

            switch result {
            case .success(let response):
                state.carouselCards[carouselId] = response.cards
                state.loadedCategoryIds[carouselId] = categoryId
                state.impressedCarouselCardIds = state.impressedCarouselCardIds.filter {
                    !$0.hasPrefix(impressionKeyPrefix(carouselId: carouselId))
                }
            case .failure:
                state.selectedCategoryIds[carouselId] = state.loadedCategoryIds[carouselId]
            }
            emitItems()
        }
    }

    private func handleCarouselCardTap(_ card: HomeCurationCard) {
        switch card {
        case .imagePreviewCard(let preview):
            if let clickLog = preview.clickLog {
                dependency.logManager.sendEvent(event: ClickEvent(clickLog: clickLog))
            }
            selectStore(preview)
        case .admobCard(let admob):
            dependency.logManager.sendEvent(event: ClickEvent(clickLog: admob.clickLog))
        case .adCard(let adCard):
            dependency.logManager.sendEvent(event: ClickEvent(clickLog: adCard.clickLog))
            if let link = adCard.link {
                output.route.send(.deepLink(link))
            }
        }
    }

    private func sendCarouselCardImpressionLog(_ card: HomeCurationCard, carouselId: String) {
        let impressionLog: SDImpressionLog?
        switch card {
        case .imagePreviewCard(let preview):
            impressionLog = preview.impressionLog
        case .admobCard(let admob):
            impressionLog = admob.impressionLog
        case .adCard(let adCard):
            impressionLog = adCard.impressionLog
        }
        guard let impressionLog,
              state.impressedCarouselCardIds.insert(impressionKeyPrefix(carouselId: carouselId) + card.cardId).inserted
        else { return }
        dependency.logManager.sendEvent(event: ImpressionEvent(impressionLog: impressionLog))
    }

    private func selectStore(_ card: StoreImagePreviewCard) {
        guard let storeId = storeId(of: card) else {
            routeToLink(of: card)
            return
        }

        storeTask?.cancel()
        storeTask = Task { @MainActor [weak self] in
            guard let self else { return }
            let input = FetchStoreInput(storeId: String(storeId), includes: [])
            let result = await dependency.storeRepository.fetchStore(input: input)
            guard !Task.isCancelled else { return }

            guard case .success(let store) = result, let location = store.location else {
                routeToLink(of: card)
                return
            }
            output.route.send(.selectStore(HomeCurationSelectedStore(
                storeId: storeId,
                latitude: location.latitude,
                longitude: location.longitude
            )))
        }
    }

    private func routeToLink(of card: StoreImagePreviewCard) {
        guard let link = card.link else { return }
        output.route.send(.deepLink(link))
    }

    private func storeId(of card: StoreImagePreviewCard) -> Int? {
        if let value = card.clickLog?.extraParameters["store_id"]?.anyValue {
            if let storeId = value as? Int { return storeId }
            if let storeId = (value as? String).flatMap(Int.init) { return storeId }
        }
        if let link = card.link?.link,
           let storeId = URLComponents(string: "x://x\(link)")?
            .queryItems?
            .first(where: { $0.name == "storeId" })?
            .value
            .flatMap(Int.init) {
            return storeId
        }
        return card.refs.first.flatMap { Int($0.storeId) }
    }

    private func impressionKeyPrefix(carouselId: String) -> String {
        "\(carouselId)/"
    }

    private func emitItems() {
        let hasEmptyCard = state.items.contains {
            if case .emptyCard = $0 { return true }
            return false
        }
        let items = state.items.map { item -> HomeSectionItemViewData in
            switch item {
            case .basicCard(let card):
                return .basicCard(card, isFavorited: isFavorited(card))
            case .carousel(let carousel):
                let selectedCategoryId = state.selectedCategoryIds[carousel.carouselId] ?? carousel.defaultCategoryId
                return .carousel(HomeCurationCarouselViewData(
                    carouselId: carousel.carouselId,
                    header: carousel.header,
                    categories: carousel.categoryFilters.map {
                        HomeCurationCategoryViewData(filter: $0, isSelected: $0.categoryId == selectedCategoryId)
                    },
                    selectedCategoryId: selectedCategoryId,
                    cards: state.carouselCards[carousel.carouselId] ?? carousel.cards
                ))
            case .contentCard(let card):
                return .contentCard(card)
            case .admobCard(let card):
                return .admobCard(card)
            case .adCard(let card):
                return .adCard(card)
            case .emptyCard(let card):
                return .emptyCard(card)
            case .actionCard(let card):
                return .actionCard(card, placement: hasEmptyCard ? .belowEmptyCard : .betweenStores)
            }
        }
        output.items.send(items)
    }

    private func item(id: String) -> HomeSectionItem? {
        state.items.first { $0.id == id }
    }

    private func carousel(id: String) -> HomeCurationCarousel? {
        for case .carousel(let carousel) in state.items where carousel.carouselId == id {
            return carousel
        }
        return nil
    }

    private func carouselCard(carouselId: String, cardId: String) -> HomeCurationCard? {
        (state.carouselCards[carouselId] ?? carousel(id: carouselId)?.cards)?.first { $0.cardId == cardId }
    }
}
