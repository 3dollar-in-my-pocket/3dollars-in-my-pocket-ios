import Foundation
import Combine

import Common
import Model
import Networking

extension WriteDetailCategoryBottomSheetViewModel {
    enum SelectionPolicy {
        case limited(maximumCount: Int)
        case any

        static let storeCategory = SelectionPolicy.limited(maximumCount: 10)

        var maximumCount: Int? {
            switch self {
            case .limited(let maximumCount):
                return maximumCount
            case .any:
                return nil
            }
        }

        var allowsEmpty: Bool {
            maximumCount == nil
        }

        func allowsAdding(to selectedCount: Int) -> Bool {
            guard let maximumCount else { return true }
            return selectedCount < maximumCount
        }
    }
    
    struct Input {
        let selectCategory = PassthroughSubject<StoreFoodCategoryResponse, Never>()
        let didTapEdit = PassthroughSubject<Void, Never>()
    }
    
    struct Output {
        let datasource: CurrentValueSubject<[WriteDetailCategorySection], Never>
        let selectedCategoryCount: CurrentValueSubject<Int, Never>
        let setErrorCountState = CurrentValueSubject<Bool, Never>(false)
        let finishEditCategory = PassthroughSubject<[StoreFoodCategoryResponse], Never>()
        let route = PassthroughSubject<Route, Never>()
        let selectionPolicy: SelectionPolicy
    }
    
    enum Route {
        case toast(String)
        case showErrorAlert(Error)
        case dismiss
    }
    
    struct Config {
        let categories: [StoreFoodCategoryResponse]
        let selectedCategories: [StoreFoodCategoryResponse]
        var selectionPolicy: SelectionPolicy = .storeCategory
    }
    
    private struct State {
        var categories: [StoreFoodCategoryResponse]
        var selectedCategories: [StoreFoodCategoryResponse]
    }
}

final class WriteDetailCategoryBottomSheetViewModel: BaseViewModel {
    let input = Input()
    let output: Output
    private var state: State
    
    init(config: Config) {
        let datasource = Self.updateDatasource(
            categories: config.categories,
            selectedCategories: config.selectedCategories
        )
        self.output = Output(
            datasource: .init(datasource),
            selectedCategoryCount: .init(config.selectedCategories.count),
            selectionPolicy: config.selectionPolicy
        )
        self.state = State(
            categories: config.categories,
            selectedCategories: config.selectedCategories
        )
        
        super.init()
    }
    
    override func bind() {
        input.selectCategory
            .sink { [weak self] category in
                guard let self else { return }
                
                if state.selectedCategories.contains(where: { $0.categoryId == category.categoryId }) {
                    state.selectedCategories.removeAll { $0.categoryId == category.categoryId }
                } else {
                    if output.selectionPolicy.allowsAdding(to: state.selectedCategories.count) {
                        state.selectedCategories.append(category)
                    }
                }
                
                output.setErrorCountState.send(false)
                output.selectedCategoryCount.send(state.selectedCategories.count)
            }
            .store(in: &cancellables)
        
        input.didTapEdit
            .sink { [weak self] in
                self?.validateAndComplete()
            }
            .store(in: &cancellables)
    }
    
    private static func updateDatasource(
        categories: [StoreFoodCategoryResponse],
        selectedCategories: [StoreFoodCategoryResponse]
    ) -> [WriteDetailCategorySection] {
        var sections: [WriteDetailCategorySection] = []
        let groupedCategories = Dictionary(grouping: categories) { $0.classification }
        
        for categoryType in groupedCategories.keys.sorted(by: <) {
            if let categories = groupedCategories[categoryType] {
                let categorySection = WriteDetailCategorySection(
                    classification: categoryType,
                    items: categories.map { category in
                        let isSelected = selectedCategories.contains(where: { $0.categoryId == category.categoryId })
                        return .category(category, isSelected: isSelected)
                    }
                )
                sections.append(categorySection)
            }
        }
        
        return sections
    }
    
    private func validateAndComplete() {
        guard state.selectedCategories.isNotEmpty || output.selectionPolicy.allowsEmpty else {
            output.route.send(.toast(Strings.WriteDetailCategoryBottomSheet.Toast.needCategory))
            output.setErrorCountState.send(true)
            return
        }
        
        output.finishEditCategory.send(state.selectedCategories)
        output.route.send(.dismiss)
    }
}
