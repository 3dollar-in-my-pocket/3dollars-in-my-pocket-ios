import Foundation
import Combine
import CoreLocation

import Common
import Model
import Log

enum HomeMapFilterChange: Equatable {
    case turnedOn
    case turnedOff
}

enum HomeMapControlButton: Equatable {
    case serverDriven(SDButton)
    case fallbackCurrentLocation
}

extension HomeMapControlViewModel {
    enum Constant {
        static let zoomLevelParamKey = "MAP_ZOOM_LEVEL"
    }

    struct Input {
        let setSection = PassthroughSubject<HomeMapControlSection?, Never>()
        let didTapControl = PassthroughSubject<Int, Never>()
        let didSignin = PassthroughSubject<Void, Never>()
    }

    struct Output {
        let buttons = CurrentValueSubject<[HomeMapControlButton], Never>([.fallbackCurrentLocation])
        let moveToCurrentLocation = PassthroughSubject<(location: CLLocation, zoomLevel: Double?), Never>()
        let filterParams = CurrentValueSubject<[String: String], Never>([:])
        let isAnyFilterOn = CurrentValueSubject<Bool, Never>(false)
        let didChangeFilter = PassthroughSubject<HomeMapFilterChange, Never>()
        let route = PassthroughSubject<Route, Never>()
    }

    enum Route {
        case presentSigninDialog
        case showErrorAlert(Error)
    }

    struct State {
        var renderedControls: [(control: (any HomeMapControl)?, button: HomeMapControlButton)] = []
        var controls: [any HomeMapControl] = []
        var filterValues: [String: Bool] = [:]
        var pendingFilterParamKey: String?
        var isMovingToCurrentLocation = false
    }

    struct Dependency {
        let locationManager: LocationManagerProtocol
        let preference: Preference
        let logManager: LogManagerProtocol

        init(
            locationManager: LocationManagerProtocol = LocationManager.shared,
            preference: Preference = .shared,
            logManager: LogManagerProtocol = LogManager.shared
        ) {
            self.locationManager = locationManager
            self.preference = preference
            self.logManager = logManager
        }
    }
}

final class HomeMapControlViewModel: BaseViewModel {
    let input = Input()
    let output = Output()
    private var state = State()
    private let dependency: Dependency

    init(dependency: Dependency = Dependency()) {
        self.dependency = dependency

        super.init()
    }

    override func bind() {
        input.setSection
            .withUnretained(self)
            .sink { (owner: HomeMapControlViewModel, section: HomeMapControlSection?) in
                owner.applySection(section)
            }
            .store(in: &cancellables)

        input.didTapControl
            .withUnretained(self)
            .sink { (owner: HomeMapControlViewModel, index: Int) in
                owner.handleTap(at: index)
            }
            .store(in: &cancellables)

        input.didSignin
            .withUnretained(self)
            .sink { (owner: HomeMapControlViewModel, _) in
                owner.applyPendingFilter()
            }
            .store(in: &cancellables)
    }

    private func applySection(_ section: HomeMapControlSection?) {
        state.controls = section?.controls ?? []
        state.filterValues = [:]
        state.pendingFilterParamKey = nil
        emitButtons()
        emitFilterParams()
    }

    private func emitButtons() {
        var rendered: [(control: (any HomeMapControl)?, button: HomeMapControlButton)] = []
        for control in state.controls {
            switch control {
            case let action as HomeMapActionControl:
                rendered.append((action, .serverDriven(action.button)))
            case let filter as HomeMapStoreFilterControl:
                guard let option = optionWithTapValueDifferentFromCurrent(for: filter) else { continue }
                rendered.append((filter, .serverDriven(option.button)))
            default:
                continue
            }
        }
        if rendered.isEmpty {
            rendered = [(nil, .fallbackCurrentLocation)]
        }
        state.renderedControls = rendered
        output.buttons.send(rendered.map(\.button))
    }

    private func emitFilterParams() {
        var params: [String: String] = [:]
        for case let filter as HomeMapStoreFilterControl in state.controls {
            params[filter.paramKey] = String(currentValue(for: filter))
        }
        output.filterParams.send(params)
        output.isAnyFilterOn.send(state.filterValues.values.contains(true))
    }

    private func currentValue(for filter: HomeMapStoreFilterControl) -> Bool {
        state.filterValues[filter.paramKey] ?? false
    }

    private func optionWithTapValueDifferentFromCurrent(for filter: HomeMapStoreFilterControl) -> HomeMapStoreFilterOption? {
        let current = currentValue(for: filter)
        return filter.options.first { $0.paramValue != current } ?? filter.options.first
    }

    private func handleTap(at index: Int) {
        guard let entry = state.renderedControls[safe: index] else { return }

        switch entry.button {
        case .fallbackCurrentLocation:
            sendFallbackCurrentLocationLog()
            moveToCurrentLocation(zoomLevel: nil)
        case .serverDriven(let button):
            sendClickLog(button.clickLog)
            if let action = entry.control as? HomeMapActionControl {
                handle(action)
            } else if let filter = entry.control as? HomeMapStoreFilterControl {
                toggle(filter)
            }
        }
    }

    private func handle(_ action: HomeMapActionControl) {
        guard let customAction = action.button.customAction else { return }

        switch customAction.actionType {
        case .homeMapControlMoveToCurrentLocation:
            let zoomLevel = customAction.extraParams[Constant.zoomLevelParamKey]?.doubleValue
            moveToCurrentLocation(zoomLevel: zoomLevel)
        default:
            break
        }
    }

    private func toggle(_ filter: HomeMapStoreFilterControl) {
        guard dependency.preference.isAnonymousUser.isNot else {
            state.pendingFilterParamKey = filter.paramKey
            output.route.send(.presentSigninDialog)
            return
        }
        guard let option = optionWithTapValueDifferentFromCurrent(for: filter) else { return }

        state.filterValues[filter.paramKey] = option.paramValue
        emitButtons()
        emitFilterParams()
        output.didChangeFilter.send(option.paramValue ? .turnedOn : .turnedOff)
    }

    private func applyPendingFilter() {
        guard let paramKey = state.pendingFilterParamKey else { return }
        state.pendingFilterParamKey = nil

        let filter = state.controls
            .compactMap { $0 as? HomeMapStoreFilterControl }
            .first { $0.paramKey == paramKey }
        guard let filter else { return }
        toggle(filter)
    }

    private func moveToCurrentLocation(zoomLevel: Double?) {
        guard state.isMovingToCurrentLocation.isNot else { return }
        state.isMovingToCurrentLocation = true

        Task { @MainActor [weak self] in
            guard let self else { return }
            defer { state.isMovingToCurrentLocation = false }
            do {
                let location = try await dependency.locationManager.getCurrentLocation()
                dependency.preference.userCurrentLocation = location
                output.moveToCurrentLocation.send((location, zoomLevel))
            } catch {
                output.route.send(.showErrorAlert(error))
            }
        }
        .store(in: taskBag)
    }

    private func sendClickLog(_ clickLog: SDClickLog?) {
        guard let clickLog else { return }
        dependency.logManager.sendEvent(event: ClickEvent(clickLog: clickLog))
    }

    private func sendFallbackCurrentLocationLog() {
        dependency.logManager.sendEvent(event: ClickEvent(
            screen: .home,
            objectType: .button,
            objectId: .currentLocation
        ))
    }
}
