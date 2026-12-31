import Model

public struct CategorySelectionConfig {
    public let categories: [StoreFoodCategoryResponse]
    public let selectedCategoryIds: [String]

    public init(categories: [StoreFoodCategoryResponse], selectedCategoryIds: [String]) {
        self.categories = categories
        self.selectedCategoryIds = selectedCategoryIds
    }
}
