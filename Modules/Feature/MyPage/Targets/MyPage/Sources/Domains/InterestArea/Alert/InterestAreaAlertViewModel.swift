import Foundation
import Combine

import Common
import Model
import Networking
import WriteInterface

extension InterestAreaAlertViewModel {
    enum Constant {
        static let radiusOptions = [1000, 2000]
        static let walkingMinutesPerKilometer = 15
        static let shortcutCategoryCount = 2
        static let areaPageSize = 30
        static let maxCountError = "forbidden_max_interest_area_count"
        static let unknownCategoryError = "not_exists_food_category"
    }

    struct Input {
        let viewDidLoad = PassthroughSubject<Void, Never>()
        let didBecomeActive = PassthroughSubject<Void, Never>()
        let didTapChangeLocation = PassthroughSubject<Void, Never>()
        let didSelectLocation = PassthroughSubject<LocationResponse, Never>()
        let didTapSnackChip = PassthroughSubject<InterestAreaSnackChipKind, Never>()
        let didSelectCategories = PassthroughSubject<[StoreFoodCategoryResponse], Never>()
        let didTapRadius = PassthroughSubject<Int, Never>()
        let didTapTurnOnPush = PassthroughSubject<Void, Never>()
        let didTapSave = PassthroughSubject<Void, Never>()
        let didSignin = PassthroughSubject<Void, Never>()
    }

    struct Output {
        let viewData: CurrentValueSubject<InterestAreaAlertViewData, Never>
        let didSignin = PassthroughSubject<Void, Never>()
        let saved = PassthroughSubject<InterestAreaResponse, Never>()
        let removed = PassthroughSubject<String, Never>()
        let restored = PassthroughSubject<InterestAreaResponse, Never>()
        let route = PassthroughSubject<Route, Never>()
    }

    enum Route {
        case dismiss
        case presentSignin
        case openAppSetting
        case presentLocationSelection(address: String, location: LocationResponse)
        case presentCategorySelection(CategorySelectionConfig)
        case showErrorAlert(Error)
        case toast(String)
    }

    enum Mode {
        case create(LocationResponse)
        case edit(InterestAreaResponse)
    }

    struct Config {
        let mode: Mode
    }

    struct State {
        var location: LocationResponse
        var address: String?
        var name: String?
        var editingArea: InterestAreaResponse?
        var radiusMeters: Int
        var selectedCategoryIds: [String]
        var shortcutCategoryIds: [String] = []
        var categories: [StoreFoodCategoryResponse] = []
        var areas: [InterestAreaResponse] = []
        var isSignedIn: Bool
        var pushPermission: PushPermission = .granted
        var isFetchingAddress = false
        var isFetchingAreas = false
        var isSaving = false
        var savesWhenPushGranted = false
        let requiresPushToSave: Bool

        init(mode: Mode, isSignedIn: Bool) {
            self.isSignedIn = isSignedIn
            switch mode {
            case .create(let location):
                self.location = location
                self.radiusMeters = Constant.radiusOptions[0]
                self.selectedCategoryIds = []
                self.requiresPushToSave = true
            case .edit(let area):
                self.location = area.location
                self.address = area.address
                self.name = area.name
                self.editingArea = area
                self.radiusMeters = area.radiusMeters
                self.selectedCategoryIds = area.storeCategoryIds ?? []
                self.requiresPushToSave = false
            }
        }

        var radiusOptions: [Int] {
            guard let savedRadius = editingArea?.radiusMeters,
                  Constant.radiusOptions.contains(savedRadius).isNot else { return Constant.radiusOptions }
            return (Constant.radiusOptions + [savedRadius]).sorted()
        }

        var sameNeighborhoodArea: InterestAreaResponse? {
            guard let address else { return nil }
            return areas.first {
                $0.interestAreaId != editingArea?.interestAreaId && (address == $0.address || address.hasPrefix($0.address + " "))
            }
        }
    }

    struct Dependency {
        let interestAreaRepository: InterestAreaRepository
        let categoryRepository: CategoryRepository
        let mapRepository: MapRepository
        let pushPermissionProvider: PushPermissionProvider
        let preference: Preference

        init(
            interestAreaRepository: InterestAreaRepository = InterestAreaRepositoryImpl(),
            categoryRepository: CategoryRepository = CategoryRepositoryImpl(),
            mapRepository: MapRepository = MapRepositoryImpl(),
            pushPermissionProvider: PushPermissionProvider = SystemPushPermissionProvider(),
            preference: Preference = .shared
        ) {
            self.interestAreaRepository = interestAreaRepository
            self.categoryRepository = categoryRepository
            self.mapRepository = mapRepository
            self.pushPermissionProvider = pushPermissionProvider
            self.preference = preference
        }
    }
}

final class InterestAreaAlertViewModel: BaseViewModel {
    let input = Input()
    let output: Output
    private var state: State
    private let dependency: Dependency
    private var addressTask: Task<Void, Never>?

    init(config: Config, dependency: Dependency = Dependency()) {
        let state = State(mode: config.mode, isSignedIn: dependency.preference.isAnonymousUser.isNot)
        self.state = state
        self.dependency = dependency
        self.output = Output(viewData: .init(InterestAreaAlertViewData(state: state)))
        super.init()
    }

    override func bind() {
        input.viewDidLoad
            .sink { [weak self] in
                self?.fetchAddress()
                self?.fetchCategories()
                self?.fetchAreasIfSignedIn()
                self?.refreshPushPermission()
            }
            .store(in: &cancellables)

        input.didBecomeActive
            .sink { [weak self] in self?.refreshPushPermission() }
            .store(in: &cancellables)

        input.didSignin
            .sink { [weak self] in
                guard let self else { return }
                state.isSignedIn = true
                output.didSignin.send(())
                fetchAreasIfSignedIn()
                emit()
            }
            .store(in: &cancellables)

        input.didTapTurnOnPush
            .sink { [weak self] in self?.output.route.send(.openAppSetting) }
            .store(in: &cancellables)

        input.didTapSave
            .sink { [weak self] in self?.handleSaveTap() }
            .store(in: &cancellables)

        bindSelection()
    }

    private func bindSelection() {
        input.didTapChangeLocation
            .sink { [weak self] in
                guard let self, state.isSaving.isNot else { return }
                output.route.send(.presentLocationSelection(address: state.address ?? "", location: state.location))
            }
            .store(in: &cancellables)

        input.didSelectLocation
            .sink { [weak self] location in
                guard let self else { return }
                state.location = location
                state.address = nil
                fetchAddress()
            }
            .store(in: &cancellables)

        input.didTapSnackChip
            .sink { [weak self] kind in self?.handleSnackChipTap(kind) }
            .store(in: &cancellables)

        input.didSelectCategories
            .sink { [weak self] categories in
                guard let self else { return }
                state.selectedCategoryIds = categories.map(\.categoryId)
                updateShortcutCategories()
                emit()
            }
            .store(in: &cancellables)

        input.didTapRadius
            .sink { [weak self] meters in
                self?.state.radiusMeters = meters
                self?.emit()
            }
            .store(in: &cancellables)
    }

    private func emit() {
        output.viewData.send(InterestAreaAlertViewData(state: state))
    }

    private func handleSnackChipTap(_ kind: InterestAreaSnackChipKind) {
        switch kind {
        case .all:
            state.selectedCategoryIds = []
            emit()
        case .category(let id):
            if state.selectedCategoryIds.contains(id) {
                state.selectedCategoryIds.removeAll { $0 == id }
            } else {
                state.selectedCategoryIds.append(id)
            }
            emit()
        case .more:
            presentCategorySelection()
        }
    }

    private func presentCategorySelection() {
        guard state.categories.isEmpty else {
            routeToCategorySelection()
            return
        }

        Task { @MainActor [weak self] in
            guard let self else { return }
            switch await dependency.categoryRepository.fetchCategories() {
            case .success(let categories):
                applyCategories(categories)
                routeToCategorySelection()
            case .failure(let error):
                output.route.send(.showErrorAlert(error))
            }
        }
        .store(in: taskBag)
    }

    private func routeToCategorySelection() {
        output.route.send(.presentCategorySelection(CategorySelectionConfig(
            categories: state.categories,
            selectedCategoryIds: state.selectedCategoryIds
        )))
    }
}

extension InterestAreaAlertViewModel {
    private func fetchAddress() {
        addressTask?.cancel()
        state.isFetchingAddress = true
        emit()

        let location = state.location
        addressTask = Task { @MainActor [weak self] in
            guard let self else { return }
            let result = await dependency.mapRepository.getAddressFromLocation(
                latitude: location.latitude,
                longitude: location.longitude
            )
            guard Task.isCancelled.isNot else { return }
            state.isFetchingAddress = false
            state.address = (try? result.get()) ?? AddressResponse.unknownLocationAddress
            emit()
        }
    }

    private func fetchCategories() {
        Task { @MainActor [weak self] in
            guard let self,
                  case .success(let categories) = await dependency.categoryRepository.fetchCategories() else { return }
            applyCategories(categories)
        }
        .store(in: taskBag)
    }

    private func applyCategories(_ categories: [StoreFoodCategoryResponse]) {
        state.categories = categories
        updateShortcutCategories()
        emit()
    }

    private func updateShortcutCategories() {
        let shortcutIds = Set(state.categories.prefix(Constant.shortcutCategoryCount).map(\.categoryId))
            .union(state.selectedCategoryIds)
        state.shortcutCategoryIds = state.categories.map(\.categoryId).filter(shortcutIds.contains)
    }

    private func fetchAreasIfSignedIn() {
        guard state.isSignedIn else { return }
        state.isFetchingAreas = true
        emit()

        Task { @MainActor [weak self] in
            guard let self else { return }
            var areas: [InterestAreaResponse] = []
            var cursor: String?
            repeat {
                let input = FetchInterestAreasInput(cursor: cursor, size: Constant.areaPageSize)
                guard case .success(let response) = await dependency.interestAreaRepository.fetchInterestAreas(input: input) else { break }
                areas.append(contentsOf: response.contents)
                cursor = response.cursor.hasMore ? response.cursor.nextCursor : nil
            } while cursor != nil
            state.areas = areas
            state.isFetchingAreas = false
            emit()
        }
        .store(in: taskBag)
    }

    private func refreshPushPermission() {
        Task { @MainActor [weak self] in
            guard let self else { return }
            state.pushPermission = await dependency.pushPermissionProvider.currentPermission()
            emit()

            let shouldSave = state.savesWhenPushGranted && state.pushPermission == .granted
            state.savesWhenPushGranted = false
            if shouldSave {
                save()
            }
        }
        .store(in: taskBag)
    }

    private func handleSaveTap() {
        guard state.isSignedIn else {
            output.route.send(.presentSignin)
            return
        }
        guard state.requiresPushToSave else {
            save()
            return
        }

        switch state.pushPermission {
        case .granted:
            save()
        case .denied:
            state.savesWhenPushGranted = true
            output.route.send(.openAppSetting)
        case .notDetermined:
            requestPushPermissionAndSave()
        }
    }

    private func requestPushPermissionAndSave() {
        Task { @MainActor [weak self] in
            guard let self else { return }
            state.pushPermission = await dependency.pushPermissionProvider.requestPermission()
            emit()
            guard state.pushPermission == .granted else { return }
            save()
        }
        .store(in: taskBag)
    }
}

extension InterestAreaAlertViewModel {
    private func save() {
        guard state.isSaving.isNot else { return }
        state.isSaving = true
        emit()

        Task { @MainActor [weak self] in
            guard let self else { return }
            let result = await saveReplacingEditingAreaIfFull(input: createSaveInput())
            state.isSaving = false
            emit()

            switch result {
            case .success(let area):
                let cleanupError = await deleteMovedArea(savedAreaId: area.interestAreaId)
                output.saved.send(area)
                output.route.send(.dismiss)
                if let cleanupError {
                    output.route.send(.toast(cleanupError.serverMessage))
                }
            case .failure(let error):
                handleSaveFailure(error)
            }
        }
    }

    private func createSaveInput() -> SaveInterestAreaInput {
        SaveInterestAreaInput(
            name: state.name ?? state.sameNeighborhoodArea?.name,
            location: .init(latitude: state.location.latitude, longitude: state.location.longitude),
            radiusMeters: state.radiusMeters,
            targets: [.store(categoryIds: state.selectedCategoryIds)]
        )
    }

    private func saveReplacingEditingAreaIfFull(input: SaveInterestAreaInput) async -> Result<InterestAreaResponse, Error> {
        let result = await dependency.interestAreaRepository.saveInterestArea(input: input)
        guard case .failure(let error) = result,
              error.serverError == Constant.maxCountError,
              let editingArea = state.editingArea else { return result }

        if case .failure(let deleteError) = await dependency.interestAreaRepository.deleteInterestArea(
            interestAreaId: editingArea.interestAreaId
        ) {
            return .failure(deleteError)
        }
        state.editingArea = nil
        output.removed.send(editingArea.interestAreaId)

        let retriedResult = await dependency.interestAreaRepository.saveInterestArea(input: input)
        if case .failure = retriedResult {
            await restore(editingArea)
        }
        return retriedResult
    }

    private func restore(_ area: InterestAreaResponse) async {
        let input = SaveInterestAreaInput(
            name: area.name,
            location: .init(latitude: area.location.latitude, longitude: area.location.longitude),
            radiusMeters: area.radiusMeters,
            targets: [.store(categoryIds: area.storeCategoryIds ?? [])]
        )
        guard case .success(let restoredArea) = await dependency.interestAreaRepository.saveInterestArea(input: input) else { return }
        state.editingArea = restoredArea
        output.restored.send(restoredArea)
    }

    private func deleteMovedArea(savedAreaId: String) async -> Error? {
        guard let editingAreaId = state.editingArea?.interestAreaId, editingAreaId != savedAreaId else { return nil }

        switch await dependency.interestAreaRepository.deleteInterestArea(interestAreaId: editingAreaId) {
        case .success:
            output.removed.send(editingAreaId)
            return nil
        case .failure(let error):
            return error
        }
    }

    private func handleSaveFailure(_ error: Error) {
        if error.serverError == Constant.unknownCategoryError {
            refreshCategoriesRemovingUnknownSelection()
        }
        output.route.send(.showErrorAlert(error))
    }

    private func refreshCategoriesRemovingUnknownSelection() {
        Task { @MainActor [weak self] in
            guard let self,
                  case .success(let categories) = await dependency.categoryRepository.fetchCategories() else { return }
            let availableIds = Set(categories.map(\.categoryId))
            state.selectedCategoryIds.removeAll { availableIds.contains($0).isNot }
            applyCategories(categories)
        }
        .store(in: taskBag)
    }
}

private extension Error {
    var serverMessage: String {
        guard case .errorContainer(let container) = self as? NetworkError,
              let message = container.message else { return localizedDescription }
        return message
    }

    var serverError: String? {
        guard case .errorContainer(let container) = self as? NetworkError else { return nil }
        return container.error
    }
}

private extension InterestAreaAlertViewData {
    init(state: InterestAreaAlertViewModel.State) {
        self.init(
            description: Strings.InterestAreaAlert.description(InterestAreaText.radius(meters: state.radiusMeters)),
            location: state.location,
            radiusMeters: state.radiusMeters,
            locationText: Self.locationText(address: state.address),
            snackChips: Self.snackChips(state: state),
            radiusChips: Self.radiusChips(options: state.radiusOptions, selectedMeters: state.radiusMeters),
            notices: Self.notices(state: state),
            buttonTitle: Self.buttonTitle(state: state),
            isButtonEnabled: state.isSaving.isNot && state.isFetchingAddress.isNot && state.isFetchingAreas.isNot,
            isEditable: state.isSaving.isNot
        )
    }

    static func locationText(address: String?) -> String {
        guard let address else { return "" }
        guard address != AddressResponse.unknownLocationAddress else { return address }
        return InterestAreaText.near(address: address)
    }

    static func snackChips(state: InterestAreaAlertViewModel.State) -> [SnackChip] {
        let shortcuts = state.categories
            .filter { state.shortcutCategoryIds.contains($0.categoryId) }
            .map {
                SnackChip(
                    kind: .category(id: $0.categoryId),
                    title: $0.name,
                    isSelected: state.selectedCategoryIds.contains($0.categoryId)
                )
            }
        let all = SnackChip(
            kind: .all,
            title: Strings.InterestArea.allSnacks,
            isSelected: state.selectedCategoryIds.isEmpty
        )
        let more = SnackChip(kind: .more, title: Strings.InterestAreaAlert.Snack.more, isSelected: false)
        return [all] + shortcuts + [more]
    }

    static func radiusChips(options: [Int], selectedMeters: Int) -> [RadiusChip] {
        options.map { meters in
            RadiusChip(
                meters: meters,
                title: Strings.InterestAreaAlert.Radius.option(
                    InterestAreaText.radius(meters: meters),
                    meters * InterestAreaAlertViewModel.Constant.walkingMinutesPerKilometer / 1000
                ),
                isSelected: meters == selectedMeters
            )
        }
    }

    static func notices(state: InterestAreaAlertViewModel.State) -> [Notice] {
        guard state.isSignedIn else { return [.signin] }
        var notices: [Notice] = []
        if let area = state.sameNeighborhoodArea {
            notices.append(.sameArea(neighborhood: InterestAreaText.neighborhood(of: area.address)))
        }
        if state.pushPermission == .denied {
            notices.append(.pushDenied)
        }
        return notices
    }

    static func buttonTitle(state: InterestAreaAlertViewModel.State) -> String {
        guard state.isSignedIn else { return Strings.InterestAreaAlert.Button.signin }
        guard state.requiresPushToSave else { return Strings.InterestAreaAlert.Button.save }
        return state.pushPermission == .denied
            ? Strings.InterestAreaAlert.Button.turnOnPush
            : Strings.InterestAreaAlert.Button.receive
    }
}
