import Foundation
import CoreLocation
import Combine

import Networking
import Model
import Common
import AppInterface
import Log
import WriteInterface

extension WriteAddressViewModel {
    enum Constant {
        static let maxDistance: Double = 100
    }
    
    struct Input {
        let moveMapCenter = PassthroughSubject<CLLocation, Never>()
        let didTapCurrentLocation = PassthroughSubject<Void, Never>()
        let didTapSetAddress = PassthroughSubject<Void, Never>()
        let didTapBossButton = PassthroughSubject<Void, Never>()
        let didTapConfirmAddress = PassthroughSubject<Void, Never>()
    }
    
    struct Output {
        let screenName: ScreenName
        let purpose: WriteAddressPurpose
        let cameraPosition: CurrentValueSubject<CLLocation, Never>
        let address: CurrentValueSubject<String, Never>
        let finishWriteAddress = PassthroughSubject<(address: String, location: CLLocation), Never>()
        let route = PassthroughSubject<Route, Never>()
    }
    
    enum Route {
        case presentConfirmPopup(AddressConfirmBottomSheetViewModel)
        case presentBossAppBottomSheet(BossAppBottomSheetViewModel)
        case showErrorAlert(Error)
    }
    
    private struct State {
        var cameraPosition: CLLocation?
        let shouldSkipCheckingAround: Bool
    }
    
    public struct Dependency {
        let mapRepository: MapRepository
        let storeRepository: StoreRepository
        let locationManager: LocationManagerProtocol
        let logManager: LogManagerProtocol
        
        public init(
            mapRepository: MapRepository = MapRepositoryImpl(),
            storeRepository: StoreRepository = StoreRepositoryImpl(),
            locationManager: LocationManagerProtocol = LocationManager.shared,
            logManager: LogManagerProtocol = LogManager.shared
        ) {
            self.mapRepository = mapRepository
            self.storeRepository = storeRepository
            self.locationManager = locationManager
            self.logManager = logManager
        }
    }
}

public final class WriteAddressViewModel: BaseViewModel, WriteAddressViewModelInterface {
    let input = Input()
    let output: Output
    private let dependency: Dependency
    private var state: State
    
    public var onFinishWriteAddress: PassthroughSubject<(address: String, location: CLLocation), Never> {
        return output.finishWriteAddress
    }
    
    public convenience init(config: WriteAddressViewModelConfig) {
        self.init(config: config, dependency: Dependency())
    }
    
    public init(config: WriteAddressViewModelConfig, dependency: Dependency = Dependency()) {
        self.dependency = dependency
        self.state = State(
            cameraPosition: config.location,
            shouldSkipCheckingAround: config.shouldSkipCheckingAround
        )
        
        self.output = Output(
            screenName: config.purpose == .writeStore ? .writeAddress : .empty,
            purpose: config.purpose,
            cameraPosition: .init(config.location),
            address: .init(config.address)
        )
        super.init()
    }
    
    public override func bind() {
        input.moveMapCenter
            .throttle(for: 0.5, scheduler: RunLoop.main, latest: true)
            .sink(receiveValue: { [weak self] location in
                self?.state.cameraPosition = location
                self?.updateAddress(location: location)
            })
            .store(in: &cancellables)
        
        input.didTapCurrentLocation
            .sink { [weak self] _ in
                self?.sendClickCurrentLocationLog()
                self?.fetchCurrentLocation()
            }
            .store(in: &cancellables)
        
        input.didTapSetAddress
            .sink { [weak self] _ in
                guard let self,
                      let cameraPosition = state.cameraPosition else { return }
                
                sendClickSetAddressLog(address: output.address.value)
                
                if state.shouldSkipCheckingAround {
                    output.finishWriteAddress.send((output.address.value, cameraPosition))
                } else {
                    checkStoreExistedAround(location: cameraPosition)
                }
            }
            .store(in: &cancellables)
        
        input.didTapBossButton
            .sink { [weak self] _ in
                self?.sendClickBossButtonLog()
                let viewModel = BossAppBottomSheetViewModel()
                self?.output.route.send(.presentBossAppBottomSheet(viewModel))
            }
            .store(in: &cancellables)
        
        input.didTapConfirmAddress
            .sink { [weak self] _ in
                guard let location = self?.state.cameraPosition,
                      let address = self?.output.address.value else { return }
                self?.output.finishWriteAddress.send((address, location))
            }
            .store(in: &cancellables)
    }
    
    private func fetchCurrentLocation() {
        Task { [weak self] in
            guard let self else { return }
            
            do {
                let currentLocation = try await dependency.locationManager.getCurrentLocation()
                state.cameraPosition = currentLocation
                output.cameraPosition.send(currentLocation)
                updateAddress(location: currentLocation)
            } catch {
                output.route.send(.showErrorAlert(error))
            }
        }
    }
    
    private func checkStoreExistedAround(location: CLLocation) {
        Task {
            let input = FetchAroundStoreInput(
                distanceM: 50,
                targetStores: [.userStore, .bossStore],
                mapLatitude: location.coordinate.latitude,
                mapLongitude: location.coordinate.longitude,
                dynamicParams: ["sortType": "DISTANCE_ASC"]
            )
            let result = await dependency.storeRepository.fetchAroundStores(input: input)

            switch result {
            case .success(let response):
                if response.contents.isEmpty {
                    output.finishWriteAddress.send((output.address.value, location))
                } else {
                    presentConfirmPopup(stores: response.contents, address: output.address.value)
                }
            case .failure(let error):
                output.route.send(.showErrorAlert(error))
            }
        }
    }
    
    private func updateAddress(location: CLLocation) {
        Task {
            let result = await dependency.mapRepository.getAddressFromLocation(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude
            )
            
            switch result {
            case .success(let address):
                output.address.send(address)
            case .failure(let error):
                output.route.send(.showErrorAlert(error))
            }
        }
    }
        
    private func presentConfirmPopup(stores: [StoreWithExtraResponse], address: String) {
        let config = AddressConfirmBottomSheetViewModel.Config(stores: stores, address: address)
        let viewModel = AddressConfirmBottomSheetViewModel(config: config)
        
        output.route.send(.presentConfirmPopup(viewModel))
    }
}

extension WriteAddressViewModel {
    private func sendEvent(_ event: ClickEvent) {
        guard output.purpose == .writeStore else { return }
        dependency.logManager.sendEvent(event: event)
    }

    private func sendClickCurrentLocationLog() {
        sendEvent(ClickEvent(
            screen: output.screenName,
            objectType: .button,
            objectId: .currentLocation
        ))
    }

    private func sendClickSetAddressLog(address: String) {
        sendEvent(ClickEvent(
            screen: output.screenName,
            objectType: .button,
            objectId: .setAddress,
            extraParameters: [.address: output.address.value]
        ))
    }
    
    private func sendClickBossButtonLog() {
        dependency.logManager.sendEvent(event: ClickEvent(
            screen: output.screenName,
            objectType: .button,
            objectId: .boss
        ))
    }
}
