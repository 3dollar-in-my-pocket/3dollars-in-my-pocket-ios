import Combine
import XCTest

import Model
import WriteInterface
@testable import Write

final class MenuReorderTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    func test_TH1683_TC14_카테고리안에서메뉴를옮기면_저장요청이옮긴순서로만들어진다() throws {
        let viewModel = WriteDetailMenuViewModel(
            config: try makeMenuConfig(menus: [
                menu("팥붕", category: "BUNGEOPPANG"),
                menu("슈붕", category: "BUNGEOPPANG"),
                menu("피붕", category: "BUNGEOPPANG")
            ]),
            dependencies: .init(categoryRepository: MockCategoryRepository(), logManager: MockLogManager())
        )
        var finishedMenus: [UserStoreMenuRequestV3] = []
        viewModel.output.finishInputMenu
            .sink { finishedMenus = $0 }
            .store(in: &cancellables)

        viewModel.input.moveMenu.send(MenuMove(sourceIndex: 2, destinationIndex: 0))
        viewModel.input.didTapNext.send(())

        XCTAssertEqual(finishedMenus.map(\.name), ["피붕", "팥붕", "슈붕"])
    }

    func test_TH1683_TC14_메뉴를옮기면_행번호가새순서로다시매겨진다() throws {
        let viewModel = WriteDetailMenuViewModel(
            config: try makeMenuConfig(menus: [
                menu("팥붕", category: "BUNGEOPPANG"),
                menu("슈붕", category: "BUNGEOPPANG")
            ]),
            dependencies: .init(categoryRepository: MockCategoryRepository(), logManager: MockLogManager())
        )
        var reloadedIndices: [Int] = []
        var reloadedNames: [String?] = []
        viewModel.output.menus
            .sink { viewModels in
                reloadedIndices = viewModels.map(\.output.index)
                reloadedNames = viewModels.map(\.output.name.value)
            }
            .store(in: &cancellables)

        viewModel.input.moveMenu.send(MenuMove(sourceIndex: 0, destinationIndex: 1))

        XCTAssertEqual(reloadedIndices, [0, 1])
        XCTAssertEqual(reloadedNames, ["슈붕", "팥붕"])
    }

    func test_TH1683_TC14_다른카테고리메뉴는_옮겨지지않는다() throws {
        var form = MenuForm(
            categories: [try makeCategory(id: "BUNGEOPPANG"), try makeCategory(id: "HOTTEOK")],
            menus: [
                menu("팥붕", category: "BUNGEOPPANG"),
                menu("슈붕", category: "BUNGEOPPANG"),
                menu("꿀호떡", category: "HOTTEOK")
            ]
        )

        form.moveMenu(categoryId: "BUNGEOPPANG", move: MenuMove(sourceIndex: 1, destinationIndex: 0))
        form.moveMenu(categoryId: "HOTTEOK", move: MenuMove(sourceIndex: 0, destinationIndex: 3))

        XCTAssertEqual(form.allMenus.map(\.name), ["슈붕", "팥붕", "꿀호떡"])
    }

    func test_TH1683_TC15_수정화면에서메뉴순서만바꿔도_변경으로잡힌다() throws {
        let viewModel = EditStoreViewModel(
            config: EditStoreViewModelConfig(store: try makeStoreWithMenus(), fromScreen: nil),
            dependency: .init(storeRepository: MockStoreRepository(), logManager: MockLogManager())
        )
        var menuViewModel: WriteDetailMenuViewModel?
        viewModel.output.route
            .sink { route in
                if case .editMenu(let viewModel) = route { menuViewModel = viewModel }
            }
            .store(in: &cancellables)
        viewModel.input.didTapMenu.send(())
        let unwrappedMenuViewModel = try XCTUnwrap(menuViewModel)

        unwrappedMenuViewModel.input.moveMenu.send(MenuMove(sourceIndex: 1, destinationIndex: 0))
        unwrappedMenuViewModel.input.didTapNext.send(())

        XCTAssertEqual(viewModel.output.changedCount.value, 1)
    }

    func test_TH1683_TC15_수정화면에서메뉴를그대로두면_변경으로잡히지않는다() throws {
        let viewModel = EditStoreViewModel(
            config: EditStoreViewModelConfig(store: try makeStoreWithMenus(), fromScreen: nil),
            dependency: .init(storeRepository: MockStoreRepository(), logManager: MockLogManager())
        )
        var menuViewModel: WriteDetailMenuViewModel?
        viewModel.output.route
            .sink { route in
                if case .editMenu(let viewModel) = route { menuViewModel = viewModel }
            }
            .store(in: &cancellables)
        viewModel.input.didTapMenu.send(())

        try XCTUnwrap(menuViewModel).input.didTapNext.send(())

        XCTAssertEqual(viewModel.output.changedCount.value, 0)
    }

    private func menu(_ name: String, category: String) -> UserStoreMenuRequestV3 {
        return UserStoreMenuRequestV3(name: name, count: 1, price: 1000, category: category)
    }

    private func makeMenuConfig(menus: [UserStoreMenuRequestV3]) throws -> WriteDetailMenuViewModel.Config {
        return WriteDetailMenuViewModel.Config(
            selectedCategories: [try makeCategory(id: "BUNGEOPPANG")],
            menus: menus,
            afterCreatedStore: false,
            menuExtractionFlow: .create,
            menuExtractionUsage: MenuExtractionUsage()
        )
    }

    private func makeCategory(id: String) throws -> StoreFoodCategoryResponse {
        return try JSONDecoder().decode(StoreFoodCategoryResponse.self, from: Data(categoryJSON(id: id).utf8))
    }

    private func categoryJSON(id: String) -> String {
        return """
        {
            "categoryId": "\(id)",
            "name": "\(id)",
            "imageUrl": "",
            "description": "",
            "classification": { "type": "SNACK", "description": "간식", "priority": 1 },
            "isNew": false
        }
        """
    }

    private func makeStoreWithMenus() throws -> UserStoreResponse {
        let menuJSON = { (name: String) in
            """
            { "name": "\(name)", "price": 1000, "count": 1, "category": \(self.categoryJSON(id: "BUNGEOPPANG")) }
            """
        }
        let json = """
        {
            "storeId": 1,
            "isOwner": false,
            "name": "가게",
            "rating": 0,
            "location": { "latitude": 37.5, "longitude": 127.0 },
            "address": { "fullAddress": "서울" },
            "categories": [\(categoryJSON(id: "BUNGEOPPANG"))],
            "appearanceDays": [],
            "paymentMethods": [],
            "menus": [],
            "menusV3": [\(menuJSON("팥붕")), \(menuJSON("슈붕"))],
            "isDeleted": false,
            "activitiesStatus": "RECENT_ACTIVITY",
            "createdAt": "",
            "updatedAt": ""
        }
        """
        return try JSONDecoder().decode(UserStoreResponse.self, from: Data(json.utf8))
    }
}
