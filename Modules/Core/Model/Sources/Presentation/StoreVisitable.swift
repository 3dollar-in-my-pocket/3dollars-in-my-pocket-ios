import Foundation

public protocol VisitableStore {
    var storeName: String { get }
    var categories: [StoreFoodCategoryResponse] { get }
    var location: LocationResponse? { get }
}

public extension VisitableStore {
    var categoriesString: String {
        if categories.count > 3 {
            let splitedCategories = categories[..<3]
            
            return splitedCategories.map { "#\($0.name)"}.joined(separator: " ")
        } else {
            return categories.map { "#\($0.name)"}.joined(separator: " ")
        }
    }
}
