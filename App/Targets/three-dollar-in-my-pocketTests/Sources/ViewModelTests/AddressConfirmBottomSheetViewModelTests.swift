import Combine
import XCTest

import Model
@testable import Write

final class AddressConfirmBottomSheetViewModelTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    func test_TH1683_TC12_근처가게행을누르면_그가게상세를띄우는Route가발행된다() throws {
        let stores = try FixtureLoader.decode(
            ContentsWithCursorResponse<StoreWithExtraResponse>.self,
            from: "AroundStoresNearAddress"
        ).contents
        let viewModel = AddressConfirmBottomSheetViewModel(config: .init(stores: stores, address: "서울 강남구"))
        var routes: [AddressConfirmBottomSheetViewModel.Route] = []
        viewModel.output.route
            .sink { routes.append($0) }
            .store(in: &cancellables)

        viewModel.input.didTapStore.send(1)

        let expectedStoreId = try XCTUnwrap(Int(stores[1].store.storeId))
        XCTAssertEqual(routes, [.presentStoreDetail(storeId: expectedStoreId)])
    }

    func test_TH1683_TC12_가게상세를띄워도_모달을닫는Route는발행되지않는다() throws {
        let stores = try FixtureLoader.decode(
            ContentsWithCursorResponse<StoreWithExtraResponse>.self,
            from: "AroundStoresNearAddress"
        ).contents
        let viewModel = AddressConfirmBottomSheetViewModel(config: .init(stores: stores, address: "서울 강남구"))
        var routes: [AddressConfirmBottomSheetViewModel.Route] = []
        viewModel.output.route
            .sink { routes.append($0) }
            .store(in: &cancellables)

        viewModel.input.didTapStore.send(0)
        viewModel.input.didTapStore.send(stores.count)

        XCTAssertFalse(routes.contains(.dismiss))
        XCTAssertEqual(routes.count, 1)
    }
}
