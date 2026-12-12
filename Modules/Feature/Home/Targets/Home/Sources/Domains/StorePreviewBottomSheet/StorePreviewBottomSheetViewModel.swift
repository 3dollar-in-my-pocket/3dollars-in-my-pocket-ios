import Foundation
import Combine

import Common
import Model
import Networking
import Log

extension StorePreviewBottomSheetViewModel {
    struct Input {
        let load = PassthroughSubject<Void, Never>()
        let didTapBody = PassthroughSubject<Void, Never>()
        let didTapSave = PassthroughSubject<Void, Never>()
        let didTapClose = PassthroughSubject<Void, Never>()
        let didTapActionBar = PassthroughSubject<Int, Never>()
        let didTapAddPhoto = PassthroughSubject<Void, Never>()
        let didTapImage = PassthroughSubject<Int, Never>()
        let didEnterDetail = PassthroughSubject<Void, Never>()
        let didClickAd = PassthroughSubject<SDClickLog?, Never>()
        let didImpression = PassthroughSubject<SDImpressionLog?, Never>()
    }

    struct Output {
        let sections = PassthroughSubject<[any StoreSectionComponent], Never>()
        let previewSection = PassthroughSubject<StoreScreenPreviewSection, Never>()
        let markers = PassthroughSubject<[HomeListCardMarker], Never>()
        let detailTitle = PassthroughSubject<String, Never>()
        let pageViewLog = PassthroughSubject<SDPageViewLog, Never>()
        let toast = PassthroughSubject<String, Never>()
        let isFavoriteOverride = PassthroughSubject<Bool, Never>()
        let route = PassthroughSubject<Route, Never>()
    }

    enum Route {
        case expandPanel
        case presentVisit(storeId: Int)
        case presentReviewWrite(storeId: Int, storeName: String?)
        case share(storeId: Int, storeName: String, latitude: Double, longitude: Double)
        case presentShareSheet(URL)
        case presentNavigation(latitude: Double, longitude: Double, storeName: String)
        case openLink(SDLink)
        case presentUploadPhoto(storeId: Int)
        case presentPhotoViewer(imageUrls: [String], selectedIndex: Int)
        case presentDisplayItemModal(StoreDisplayItemType, StoreDisplayTrigger?)
        case close
    }

    struct Config {
        let storeId: Int
        let latitude: Double
        let longitude: Double
    }

    struct Dependency {
        let storeRepository: StoreRepository
        let logManager: LogManagerProtocol
        let preference: Preference

        init(
            storeRepository: StoreRepository = StoreRepositoryImpl(),
            logManager: LogManagerProtocol = LogManager.shared,
            preference: Preference = .shared
        ) {
            self.storeRepository = storeRepository
            self.logManager = logManager
            self.preference = preference
        }
    }

    struct State {
        var section: StoreScreenPreviewSection?
        var storeName: String = ""
        var isFavorited: Bool = false
        var isLoadingPreview: Bool = false
        var isLoadingDisplayItems: Bool = false
        var hasEnteredDetail: Bool = false
        var emittedDisplayItemTypes: Set<StoreDisplayItemType> = []
    }
}

final class StorePreviewBottomSheetViewModel: BaseViewModel {
    let input = Input()
    let output = Output()
    private var state: State
    private let config: Config
    private let dependency: Dependency

    init(config: Config, dependency: Dependency = Dependency()) {
        self.config = config
        self.dependency = dependency
        self.state = State()
        super.init()
    }

    var storeId: Int { config.storeId }
    var latitude: Double { config.latitude }
    var longitude: Double { config.longitude }
    var deviceLatitude: Double { dependency.preference.userCurrentLocation.coordinate.latitude }
    var deviceLongitude: Double { dependency.preference.userCurrentLocation.coordinate.longitude }

    override func bind() {
        input.load
            .withUnretained(self)
            .sink { (owner: StorePreviewBottomSheetViewModel, _) in
                Task { [weak owner] in
                    await owner?.fetchPreview()
                }
            }
            .store(in: &cancellables)

        input.didEnterDetail
            .withUnretained(self)
            .sink { (owner: StorePreviewBottomSheetViewModel, _) in
                guard owner.state.hasEnteredDetail.isNot else { return }
                owner.state.hasEnteredDetail = true
                Task { [weak owner] in
                    await owner?.fetchDisplayItems()
                }
            }
            .store(in: &cancellables)

        input.didTapBody
            .withUnretained(self)
            .sink { (owner: StorePreviewBottomSheetViewModel, _) in
                owner.output.route.send(.expandPanel)
            }
            .store(in: &cancellables)

        input.didTapSave
            .withUnretained(self)
            .sink { (owner: StorePreviewBottomSheetViewModel, _) in
                Task { [weak owner] in
                    await owner?.toggleFavorite()
                }
            }
            .store(in: &cancellables)

        input.didTapClose
            .withUnretained(self)
            .sink { (owner: StorePreviewBottomSheetViewModel, _) in
                owner.output.route.send(.close)
            }
            .store(in: &cancellables)

        input.didTapActionBar
            .withUnretained(self)
            .sink { (owner: StorePreviewBottomSheetViewModel, index: Int) in
                guard let bar = owner.state.section?.actionBars[safe: index] else { return }
                owner.handleActionBar(bar)
            }
            .store(in: &cancellables)

        input.didTapAddPhoto
            .withUnretained(self)
            .sink { (owner: StorePreviewBottomSheetViewModel, _) in
                owner.output.route.send(.presentUploadPhoto(storeId: owner.config.storeId))
            }
            .store(in: &cancellables)

        input.didTapImage
            .withUnretained(self)
            .sink { (owner: StorePreviewBottomSheetViewModel, index: Int) in
                let imageUrls = owner.state.section?.images.map(\.url) ?? []
                guard imageUrls.indices.contains(index) else { return }
                owner.output.route.send(.presentPhotoViewer(imageUrls: imageUrls, selectedIndex: index))
            }
            .store(in: &cancellables)

        input.didClickAd
            .compactMap { $0 }
            .withUnretained(self)
            .sink { (owner: StorePreviewBottomSheetViewModel, clickLog: SDClickLog) in
                owner.dependency.logManager.sendEvent(event: ClickEvent(clickLog: clickLog))
            }
            .store(in: &cancellables)

        input.didImpression
            .compactMap { $0 }
            .withUnretained(self)
            .sink { (owner: StorePreviewBottomSheetViewModel, impressionLog: SDImpressionLog) in
                owner.dependency.logManager.sendEvent(event: ImpressionEvent(impressionLog: impressionLog))
            }
            .store(in: &cancellables)
    }

    private func fetchPreview() async {
        guard !state.isLoadingPreview else { return }
        state.isLoadingPreview = true
        defer { state.isLoadingPreview = false }

        let deviceLocation = dependency.preference.userCurrentLocation
        let input = FetchStoreScreenInput(
            storeId: String(config.storeId),
            latitude: deviceLocation.coordinate.latitude,
            longitude: deviceLocation.coordinate.longitude
        )
        let result = await dependency.storeRepository.fetchStorePreview(input: input)

        switch result {
        case .success(let response):
            guard let preview = response.previewSection else { return }
            state.section = preview
            state.storeName = preview.header.title.map { $0.isHtml ? $0.text.htmlStripped : $0.text } ?? ""
            state.isFavorited = preview.additionalInfos.isSubscriber ?? false
            output.previewSection.send(preview)
            output.sections.send(response.sections)
            output.markers.send(preview.markers ?? [])
            output.detailTitle.send(state.storeName)
            output.isFavoriteOverride.send(state.isFavorited)
            output.pageViewLog.send(response.viewLog)
        case .failure:
            break
        }
    }

    private func fetchDisplayItems() async {
        guard !state.isLoadingDisplayItems else { return }
        state.isLoadingDisplayItems = true
        defer { state.isLoadingDisplayItems = false }

        let viewCount = StoreViewSessionCounter.shared.increment(storeId: config.storeId)
        let itemTypes: [StoreDisplayItemType] = [
            .disappearanceInquiryModal,
            .visitCertificationInducementModal
        ]
        let result = await dependency.storeRepository.fetchDisplayItems(
            storeId: config.storeId,
            itemTypes: itemTypes
        )

        guard case let .success(response) = result else { return }

        for item in response.contents where item.isVisible {
            guard meetsSessionViewCountCondition(trigger: item.trigger, viewCount: viewCount),
                  state.emittedDisplayItemTypes.insert(item.itemType).inserted else {
                continue
            }

            output.route.send(.presentDisplayItemModal(item.itemType, item.trigger))
        }
    }

    private func meetsSessionViewCountCondition(trigger: StoreDisplayTrigger?, viewCount: Int) -> Bool {
        guard let range = trigger?.conditions?.sessionViewCountRange else { return true }
        return range.contains(viewCount)
    }

    func recordDisplayItemImpression(itemType: StoreDisplayItemType) {
        Task { [weak self] in
            guard let self else { return }
            _ = await dependency.storeRepository.recordDisplayItemImpression(
                storeId: config.storeId,
                itemTypes: [itemType]
            )
        }
    }

    private func handleActionBar(_ bar: SDActionBar) {
        if let clickLog = bar.clickLog ?? bar.button.clickLog {
            dependency.logManager.sendEvent(event: ClickEvent(clickLog: clickLog))
        }

        if let customAction = bar.button.customAction {
            switch customAction.actionType {
            case .storePreviewNavigation:
                let extraParams = customAction.extraParams
                output.route.send(.presentNavigation(
                    latitude: extraParams["LATITUDE"]?.doubleValue ?? config.latitude,
                    longitude: extraParams["LONGITUDE"]?.doubleValue ?? config.longitude,
                    storeName: extraParams["STORE_NAME"]?.stringValue ?? state.storeName
                ))
            case .storePreviewShare:
                if let urlString = customAction.extraParams["URL"]?.stringValue, let url = URL(string: urlString) {
                    output.route.send(.presentShareSheet(url))
                } else {
                    output.route.send(.share(
                        storeId: config.storeId,
                        storeName: state.storeName,
                        latitude: config.latitude,
                        longitude: config.longitude
                    ))
                }
            case .storePreviewReviewWrite:
                output.route.send(.presentReviewWrite(
                    storeId: config.storeId,
                    storeName: customAction.extraParams["STORE_NAME"]?.stringValue
                ))
            default:
                output.route.send(.expandPanel)
            }
            return
        }

        if let link = bar.button.link {
            let isVisitDeepLink = link.type == .appScheme && link.link.contains("/visit")
            if isVisitDeepLink {
                output.route.send(.presentVisit(storeId: config.storeId))
            } else {
                output.route.send(.openLink(link))
            }
            return
        }

        output.route.send(.expandPanel)
    }

    private func toggleFavorite() async {
        let isDelete = state.isFavorited
        let result = await dependency.storeRepository.saveStore(
            storeId: String(config.storeId),
            isDelete: isDelete
        )
        switch result {
        case .success:
            state.isFavorited = isDelete.isNot
            output.isFavoriteOverride.send(state.isFavorited)
            let message = isDelete
                ? "즐겨찾기가 삭제되었습니다!"
                : "즐겨찾기가 추가되었습니다!"
            output.toast.send(message)
        case .failure:
            break
        }
    }
}
