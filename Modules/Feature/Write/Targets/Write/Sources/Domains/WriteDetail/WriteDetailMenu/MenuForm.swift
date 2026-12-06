import Foundation

import Common
import Model

struct MenuMove: Equatable {
    let sourceIndex: Int
    let destinationIndex: Int
}

struct MenuForm {
    enum ValidationError {
        case invalidCount
        case invalidPrice
    }

    private(set) var categories: [StoreFoodCategoryResponse]
    private var menusByCategoryId: [String: [UserStoreMenuRequestV3]]

    init(categories: [StoreFoodCategoryResponse], menus: [UserStoreMenuRequestV3]) {
        self.categories = categories
        self.menusByCategoryId = Dictionary(grouping: menus, by: { $0.category })
    }

    var allMenus: [UserStoreMenuRequestV3] {
        let categoryIds = categories.map(\.categoryId)
        let ordered = categoryIds.flatMap { menusByCategoryId[$0] ?? [] }
        let others = menusByCategoryId
            .filter { categoryIds.contains($0.key).isNot }
            .flatMap(\.value)
        return ordered + others
    }

    func menus(categoryId: String) -> [UserStoreMenuRequestV3] {
        return menusByCategoryId[categoryId] ?? []
    }

    mutating func seedEmptyMenuIfNeeded(categoryId: String) {
        guard menusByCategoryId[categoryId]?.isEmpty ?? true else { return }
        menusByCategoryId[categoryId] = [UserStoreMenuRequestV3(category: categoryId)]
    }

    mutating func addMenu(categoryId: String) {
        menusByCategoryId[categoryId, default: []].append(UserStoreMenuRequestV3(category: categoryId))
    }

    mutating func deleteMenu(categoryId: String, index: Int) {
        guard menusByCategoryId[categoryId]?.indices.contains(index) == true else { return }
        menusByCategoryId[categoryId]?.remove(at: index)
    }

    mutating func moveMenu(categoryId: String, move: MenuMove) {
        guard var menus = menusByCategoryId[categoryId],
              menus.indices.contains(move.sourceIndex),
              menus.indices.contains(move.destinationIndex),
              move.sourceIndex != move.destinationIndex else { return }
        let menu = menus.remove(at: move.sourceIndex)
        menus.insert(menu, at: move.destinationIndex)
        menusByCategoryId[categoryId] = menus
    }

    mutating func updateName(categoryId: String, index: Int, name: String) {
        guard menusByCategoryId[categoryId]?.indices.contains(index) == true else { return }
        menusByCategoryId[categoryId]?[index].name = name
    }

    mutating func updateCount(categoryId: String, index: Int, count: Int?) {
        guard menusByCategoryId[categoryId]?.indices.contains(index) == true else { return }
        menusByCategoryId[categoryId]?[index].count = count
    }

    mutating func updatePrice(categoryId: String, index: Int, price: Int?) {
        guard menusByCategoryId[categoryId]?.indices.contains(index) == true else { return }
        menusByCategoryId[categoryId]?[index].price = price
    }

    mutating func replaceCategories(_ newCategories: [StoreFoodCategoryResponse]) {
        let newCategoryIds = newCategories.map(\.categoryId)
        for category in categories where newCategoryIds.contains(category.categoryId).isNot {
            menusByCategoryId[category.categoryId] = nil
        }
        for categoryId in newCategoryIds where menusByCategoryId[categoryId] == nil {
            menusByCategoryId[categoryId] = [UserStoreMenuRequestV3(category: categoryId)]
        }
        categories = newCategories
    }

    func merging(
        categories newCategories: [StoreFoodCategoryResponse],
        menus newMenus: [UserStoreMenuRequestV3],
        maximumCategoryCount: Int
    ) -> MenuForm {
        var merged = self
        for category in newCategories where merged.categories.count < maximumCategoryCount {
            guard merged.categories.contains(where: { $0.categoryId == category.categoryId }).isNot else { continue }
            merged.categories.append(category)
        }

        let categoryIds = Set(merged.categories.map(\.categoryId))
        for menu in newMenus where categoryIds.contains(menu.category) {
            merged.appendIfNotDuplicated(menu)
        }
        return merged
    }

    private mutating func appendIfNotDuplicated(_ menu: UserStoreMenuRequestV3) {
        var menus = menusByCategoryId[menu.category, default: []].filter { $0.isBlank.isNot }
        if menus.contains(where: { Self.isSameMenu($0, menu) }).isNot {
            menus.append(menu)
        }
        menusByCategoryId[menu.category] = menus
    }

    private static func isSameMenu(_ lhs: UserStoreMenuRequestV3, _ rhs: UserStoreMenuRequestV3) -> Bool {
        return normalizedName(lhs.name) == normalizedName(rhs.name)
            && lhs.count == rhs.count
            && lhs.price == rhs.price
    }

    private static func normalizedName(_ name: String) -> String {
        return name.lowercased().filter { $0.isWhitespace.isNot }
    }

    func validate() -> ValidationError? {
        let menus = allMenus
        if menus.contains(where: { ($0.count ?? 1) <= 0 }) {
            return .invalidCount
        }
        if menus.contains(where: { ($0.price ?? 1) <= 0 }) {
            return .invalidPrice
        }
        return nil
    }
}

private extension UserStoreMenuRequestV3 {
    var isBlank: Bool {
        return name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && count == nil && price == nil
    }
}
