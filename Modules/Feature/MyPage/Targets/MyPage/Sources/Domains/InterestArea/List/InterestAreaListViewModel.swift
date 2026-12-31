import Foundation
import Combine

import Common
import Model
import Networking

extension InterestAreaListViewModel {
    enum Constant {
        static let pageSize = 20
    }

    struct Input {
        let viewDidLoad = PassthroughSubject<Void, Never>()
        let willDisplayLast = PassthroughSubject<Void, Never>()
        let didTapArea = PassthroughSubject<String, Never>()
        let didTapDelete = PassthroughSubject<String, Never>()
    }

    struct Output {
        let items = CurrentValueSubject<[InterestAreaListItem], Never>([])
        let route = PassthroughSubject<Route, Never>()
    }

    enum Route {
        case presentAlert(InterestAreaAlertViewModel)
        case showErrorAlert(Error)
    }

    struct State {
        var areas: [InterestAreaResponse] = []
        var categoryNames: [String: String] = [:]
        var nextCursor: String?
        var hasMore = false
        var isLoading = false
        var deletingAreaIds: Set<String> = []
    }

    struct Dependency {
        let interestAreaRepository: InterestAreaRepository
        let categoryRepository: CategoryRepository

        init(
            interestAreaRepository: InterestAreaRepository = InterestAreaRepositoryImpl(),
            categoryRepository: CategoryRepository = CategoryRepositoryImpl()
        ) {
            self.interestAreaRepository = interestAreaRepository
            self.categoryRepository = categoryRepository
        }
    }
}

enum InterestAreaListItem: Equatable {
    case header(countText: String)
    case area(InterestAreaItemViewData)
    case empty
    case footer
}

struct InterestAreaItemViewData: Equatable {
    let interestAreaId: String
    let title: String
    let snackText: String?
}

final class InterestAreaListViewModel: BaseViewModel {
    let input = Input()
    let output = Output()
    private var state = State()
    private let dependency: Dependency

    init(dependency: Dependency = Dependency()) {
        self.dependency = dependency
        super.init()
    }

    override func bind() {
        input.viewDidLoad
            .sink { [weak self] in self?.fetchFirstPage() }
            .store(in: &cancellables)

        input.willDisplayLast
            .sink { [weak self] in self?.fetchNextPage() }
            .store(in: &cancellables)

        input.didTapArea
            .sink { [weak self] interestAreaId in self?.presentAlert(interestAreaId: interestAreaId) }
            .store(in: &cancellables)

        input.didTapDelete
            .sink { [weak self] interestAreaId in self?.deleteArea(interestAreaId: interestAreaId) }
            .store(in: &cancellables)
    }

    private func fetchFirstPage() {
        state.isLoading = true
        Task { @MainActor [weak self] in
            guard let self else { return }
            async let categories = dependency.categoryRepository.fetchCategories()
            async let areas = dependency.interestAreaRepository.fetchInterestAreas(
                input: FetchInterestAreasInput(cursor: nil, size: Constant.pageSize)
            )
            if case .success(let categories) = await categories {
                state.categoryNames = Dictionary(categories.map { ($0.categoryId, $0.name) }, uniquingKeysWith: { first, _ in first })
            }
            handlePage(await areas)
        }
        .store(in: taskBag)
    }

    private func fetchNextPage() {
        guard state.isLoading.isNot, state.hasMore, let cursor = state.nextCursor else { return }
        state.isLoading = true

        Task { @MainActor [weak self] in
            guard let self else { return }
            let input = FetchInterestAreasInput(cursor: cursor, size: Constant.pageSize)
            handlePage(await dependency.interestAreaRepository.fetchInterestAreas(input: input))
        }
        .store(in: taskBag)
    }

    private func handlePage(_ result: Result<ContentsWithCursorResponse<InterestAreaResponse>, Error>) {
        state.isLoading = false
        switch result {
        case .success(let response):
            let loadedIds = Set(state.areas.map(\.interestAreaId))
            state.areas += response.contents.filter { loadedIds.contains($0.interestAreaId).isNot }
            state.nextCursor = response.cursor.nextCursor
            state.hasMore = response.cursor.hasMore
            emitItems()
        case .failure(let error):
            output.route.send(.showErrorAlert(error))
        }
    }

    private func presentAlert(interestAreaId: String) {
        guard let area = state.areas.first(where: { $0.interestAreaId == interestAreaId }) else { return }
        let viewModel = InterestAreaAlertViewModel(config: .init(mode: .edit(area)))
        bindAlert(viewModel)
        output.route.send(.presentAlert(viewModel))
    }

    func bindAlert(_ viewModel: InterestAreaAlertViewModel) {
        viewModel.output.saved
            .merge(with: viewModel.output.restored)
            .main
            .sink { [weak self] area in self?.applySavedArea(area) }
            .store(in: &cancellables)

        viewModel.output.removed
            .main
            .sink { [weak self] interestAreaId in self?.removeArea(interestAreaId: interestAreaId) }
            .store(in: &cancellables)
    }

    private func applySavedArea(_ area: InterestAreaResponse) {
        if let index = state.areas.firstIndex(where: { $0.interestAreaId == area.interestAreaId }) {
            state.areas[index] = area
        } else {
            state.areas.insert(area, at: 0)
        }
        emitItems()
    }

    private func deleteArea(interestAreaId: String) {
        guard state.deletingAreaIds.insert(interestAreaId).inserted else { return }

        Task { @MainActor [weak self] in
            guard let self else { return }
            let result = await dependency.interestAreaRepository.deleteInterestArea(interestAreaId: interestAreaId)
            state.deletingAreaIds.remove(interestAreaId)

            switch result {
            case .success:
                removeArea(interestAreaId: interestAreaId)
            case .failure(let error):
                output.route.send(.showErrorAlert(error))
            }
        }
        .store(in: taskBag)
    }

    private func removeArea(interestAreaId: String) {
        state.areas.removeAll { $0.interestAreaId == interestAreaId }
        emitItems()
    }

    private func emitItems() {
        let count = state.areas.count
        let countText = state.hasMore
            ? Strings.InterestAreaList.countMore(count)
            : Strings.InterestAreaList.count(count)
        let areas = state.areas.map { InterestAreaListItem.area(createItemViewData($0)) }
        let isEmpty = areas.isEmpty && state.hasMore.isNot

        output.items.send([.header(countText: countText)] + (isEmpty ? [.empty] : areas) + [.footer])
    }

    private func createItemViewData(_ area: InterestAreaResponse) -> InterestAreaItemViewData {
        InterestAreaItemViewData(
            interestAreaId: area.interestAreaId,
            title: Strings.InterestAreaList.Item.title(
                area.name ?? InterestAreaText.near(address: area.address),
                InterestAreaText.radius(meters: area.radiusMeters)
            ),
            snackText: area.storeCategoryIds.map(snackText)
        )
    }

    private func snackText(categoryIds: [String]) -> String {
        guard categoryIds.isNotEmpty else { return Strings.InterestArea.allSnacks }
        let names = categoryIds.compactMap { state.categoryNames[$0] }
        guard names.count == categoryIds.count else { return Strings.InterestArea.snackCount(categoryIds.count) }
        return names.joined(separator: ", ")
    }
}
