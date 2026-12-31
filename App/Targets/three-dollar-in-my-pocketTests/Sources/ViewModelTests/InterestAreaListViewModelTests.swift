import Combine
import XCTest

import Common
import Model
import Networking
@testable import MyPage

@MainActor
final class InterestAreaListViewModelTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    func test_TH1781_TC16_다음페이지가남으면개수에더하기를붙이고_이어서불러오면전체개수로바뀐다() async throws {
        let repository = MockInterestAreaRepository()
        repository.fetchInterestAreasResults = [
            .success(try InterestAreaFixture.page(areas(0..<20), nextCursor: "next")),
            .success(try InterestAreaFixture.page(areas(19..<23)))
        ]
        let viewModel = try makeViewModel(repository: repository)

        viewModel.input.viewDidLoad.send(())
        await waitUntil { countText(viewModel) == "20+개" }
        viewModel.input.willDisplayLast.send(())
        viewModel.input.willDisplayLast.send(())
        await waitUntil { countText(viewModel) == "23개" }
        viewModel.input.willDisplayLast.send(())

        XCTAssertEqual(areaItems(viewModel).map(\.interestAreaId), (0..<23).map { "area-\($0)" })
        XCTAssertEqual(repository.fetchInterestAreasInputs, [
            FetchInterestAreasInput(cursor: nil, size: 20),
            FetchInterestAreasInput(cursor: "next", size: 20)
        ])
    }

    func test_TH1781_TC17_삭제하면_다시조회하지않고_그지역과개수를줄인다() async throws {
        let repository = MockInterestAreaRepository()
        repository.fetchInterestAreasResults = [.success(try InterestAreaFixture.page(areas(0..<1)))]
        repository.deleteInterestAreaResult = .success("OK")
        let viewModel = try makeViewModel(repository: repository)
        viewModel.input.viewDidLoad.send(())
        await waitUntil { countText(viewModel) == "1개" }

        viewModel.input.didTapDelete.send("area-0")
        await waitUntil { countText(viewModel) == "0개" }

        XCTAssertEqual(viewModel.output.items.value, [.header(countText: "0개"), .empty, .footer])
        XCTAssertEqual(repository.deletedInterestAreaIds, ["area-0"])
        XCTAssertEqual(repository.fetchInterestAreasInputs.count, 1)
    }

    func test_TH1781_TC18_수정한지역은_다시조회하지않고_저장응답으로그자리에서바뀐다() async throws {
        let repository = MockInterestAreaRepository()
        repository.fetchInterestAreasResults = [.success(try InterestAreaFixture.page(areas(0..<2)))]
        let viewModel = try makeViewModel(repository: repository)
        viewModel.input.viewDidLoad.send(())
        await waitUntil { countText(viewModel) == "2개" }
        let alertViewModel = InterestAreaAlertViewModel(config: .init(mode: .edit(InterestAreaFixture.area(id: "area-1"))))
        viewModel.bindAlert(alertViewModel)

        alertViewModel.output.saved.send(InterestAreaFixture.area(
            id: "area-1",
            name: "회사",
            radiusMeters: 2000,
            categoryIds: ["BUNGEOPPANG", "HOTTEOK"]
        ))
        await waitUntil { areaItems(viewModel).last?.title.contains("회사") == true }

        XCTAssertEqual(areaItems(viewModel), [
            InterestAreaItemViewData(interestAreaId: "area-0", title: "서초동 근처 · 반경 1km", snackText: "모든 간식"),
            InterestAreaItemViewData(interestAreaId: "area-1", title: "회사 · 반경 2km", snackText: "붕어빵, 호떡")
        ])
        XCTAssertEqual(repository.fetchInterestAreasInputs.count, 1)
    }

    private func areas(_ range: Range<Int>) -> [InterestAreaResponse] {
        range.map { InterestAreaFixture.area(id: "area-\($0)") }
    }

    private func makeViewModel(repository: MockInterestAreaRepository) throws -> InterestAreaListViewModel {
        let categoryRepository = MockCategoryRepository()
        categoryRepository.fetchCategoriesResult = .success(
            try InterestAreaFixture.categories([("BUNGEOPPANG", "붕어빵"), ("HOTTEOK", "호떡")])
        )
        return InterestAreaListViewModel(dependency: .init(
            interestAreaRepository: repository,
            categoryRepository: categoryRepository
        ))
    }

    private func countText(_ viewModel: InterestAreaListViewModel) -> String? {
        guard case .header(let countText) = viewModel.output.items.value.first else { return nil }
        return countText
    }

    private func areaItems(_ viewModel: InterestAreaListViewModel) -> [InterestAreaItemViewData] {
        viewModel.output.items.value.compactMap { item in
            guard case .area(let viewData) = item else { return nil }
            return viewData
        }
    }

    private func waitUntil(_ condition: () -> Bool, file: StaticString = #filePath, line: UInt = #line) async {
        let deadline = Date().addingTimeInterval(2)
        while condition() == false {
            guard Date() < deadline else {
                XCTFail("조건을 만족하지 못했습니다", file: file, line: line)
                return
            }
            await Task.yield()
        }
    }
}
