import Foundation
import Combine
import CoreLocation

import Common
import Model
import Networking
import Log

public final class VisitViewModel: BaseViewModel {
    enum Constent {
        static let defaultLocation = CLLocation(latitude: 37.497941, longitude: 127.027616)
        static let maxVisitableDistance = 100
    }
    
    struct Input {
        let viewWillAppear = PassthroughSubject<Void, Never>()
        let didTapCurrentLocation = PassthroughSubject<Void, Never>()
        let didTapVisit = PassthroughSubject<VisitType, Never>()
    }
    
    struct Output {
        let screenName: ScreenName = .visitStore
        let store = CurrentValueSubject<StoreDetailResponse?, Never>(nil)
        let distance = PassthroughSubject<Int, Never>()
        let canVisit = PassthroughSubject<Bool, Never>()
        let moveCamera = PassthroughSubject<CLLocation, Never>()
        let toast = PassthroughSubject<String, Never>()
        let route = PassthroughSubject<Route, Never>()
        let isLoading = PassthroughSubject<Bool, Never>()

        let onSuccessVisit = PassthroughSubject<Void, Never>()
    }
    
    enum Route {
        case dismiss
        case showErrorAlert(Error)
    }
    
    struct State {
        var currentLocation: CLLocation?
        var isFetchingLocation = false
    }
    
    public struct Config {
        let storeId: String
        
        public init(storeId: String) {
            self.storeId = storeId
        }
    }
    
    public struct Dependency {
        let locationManager: LocationManagerProtocol
        let storeRepository: StoreRepository
        let visitRepository: VisitRepository
        let logManager: LogManagerProtocol
        let appReviewPromptManager: AppReviewPromptManagerProtocol
        
        public init(
            locationManager: LocationManagerProtocol = LocationManager.shared,
            storeRepository: StoreRepository = StoreRepositoryImpl(),
            visitRepository: VisitRepository = VisitRepositoryImpl(),
            logManager: LogManagerProtocol = LogManager.shared
        ) {
            self.init(
                locationManager: locationManager,
                storeRepository: storeRepository,
                visitRepository: visitRepository,
                logManager: logManager,
                appReviewPromptManager: AppReviewPromptManager()
            )
        }

        init(
            locationManager: LocationManagerProtocol,
            storeRepository: StoreRepository,
            visitRepository: VisitRepository,
            logManager: LogManagerProtocol,
            appReviewPromptManager: AppReviewPromptManagerProtocol
        ) {
            self.locationManager = locationManager
            self.storeRepository = storeRepository
            self.visitRepository = visitRepository
            self.logManager = logManager
            self.appReviewPromptManager = appReviewPromptManager
        }
    }
    
    let input = Input()
    let output = Output()
    private var state = State()
    private let config: Config
    private let dependency: Dependency
    
    public init(config: Config, dependency: Dependency = Dependency()) {
        self.config = config
        self.dependency = dependency
        
        super.init()
    }
    
    public override func bind() {
        input.viewWillAppear
            .first()
            .sink { [weak self] in
                self?.fetchDatas()
                self?.setupTimer()
            }
            .store(in: &cancellables)
        
        input.didTapCurrentLocation
            .sink { [weak self] _ in
                guard let self, let currentLocation = state.currentLocation else { return }
                output.moveCamera.send(currentLocation)
            }
            .store(in: &cancellables)
        
        input.didTapVisit
            .sink { [weak self] (type: VisitType) in
                self?.visitStore(type: type)
                self?.sendClickVisitLog(type: type)
            }
            .store(in: &cancellables)
    }
    
    private func fetchDatas() {
        Task { @MainActor [weak self] in
            guard let self else { return }
            output.isLoading.send(true)
            let input = FetchStoreInput(storeId: config.storeId, includes: [])
            let result = await dependency.storeRepository.fetchStore(input: input)
            output.isLoading.send(false)
            
            switch result {
            case .success(let store):
                output.store.send(store)
                await fetchLocation(fallbackToDefaultLocation: false)
            case .failure(let error):
                output.route.send(.showErrorAlert(error))
            }
        }
        .store(in: taskBag)
    }
    
    private func setupTimer() {
        Timer.publish(every: 5.0, on: .main, in: .common)
            .autoconnect()
            .sink(receiveValue: { [weak self] _ in
                Task { @MainActor [weak self] in
                    await self?.fetchLocation(fallbackToDefaultLocation: true)
                }
            })
            .store(in: &cancellables)
    }
    
    @MainActor
    private func fetchLocation(fallbackToDefaultLocation: Bool) async {
        guard state.isFetchingLocation.isNot else { return }
        state.isFetchingLocation = true
        defer { state.isFetchingLocation = false }
        
        do {
            state.currentLocation = try await dependency.locationManager.getCurrentLocation()
        } catch {
            guard fallbackToDefaultLocation else {
                output.route.send(.showErrorAlert(error))
                return
            }
            state.currentLocation = Constent.defaultLocation
        }
        updateDistance()
    }
    
    private func updateDistance() {
        guard let store = output.store.value,
              let storeLocation = store.location,
              let currentLocation = state.currentLocation else { return }
        
        let distance = Int(currentLocation.distance(from: storeLocation.toCLLocation))
        
        output.distance.send(distance)
        output.canVisit.send(distance <= Constent.maxVisitableDistance)
    }
    
    private func visitStore(type: VisitType) {
        guard let storeId = Int(config.storeId) else { return }
        Task {
            let input = VisitStoreRequestInput(storeId: storeId, visitType: type)
            let result = await dependency.visitRepository.visitStore(input: input)
            
            switch result {
            case .success:
                output.onSuccessVisit.send(())
                output.toast.send(Strings.Visit.resultMessage)
                output.route.send(.dismiss)
                await requestAppReviewIfNeeded(visitType: type)
            case .failure(let error):
                output.route.send(.showErrorAlert(error))
            }
        }
    }
}

extension VisitViewModel {
    private func requestAppReviewIfNeeded(visitType: VisitType) async {
        guard visitType == .exists else { return }
        await dependency.appReviewPromptManager.requestIfNeeded(trigger: .visit, screen: output.screenName)
    }

    private func sendClickVisitLog(type: VisitType) {
        let objectId: LogObjectId

        switch type {
        case .exists:
            objectId = .visitSuccess
        case .notExists:
            objectId = .visitFail
        case .unknown:
            return
        }

        dependency.logManager.sendEvent(event: ClickEvent(
            screen: output.screenName,
            objectType: .button,
            objectId: objectId,
            extraParameters: [.storeId: config.storeId]
        ))
    }
}
