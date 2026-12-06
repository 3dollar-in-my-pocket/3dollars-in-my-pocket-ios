import Combine
import XCTest

import Model
@testable import MyPage

final class SettingViewModelTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    func test_TH1672_TC6_설정화면에서활동알림스위치를끄면_enableActivitiesPush와marketingConsent를둘다보낸다() throws {
        let repository = try makeRepository()
        let viewModel = SettingViewModel(userRepository: repository)
        loadUser(of: viewModel)
        let toastShown = expectToast(of: viewModel)

        viewModel.input.toggleNotification.send(.activity(false))

        wait(for: [toastShown], timeout: 1)
        let input = try XCTUnwrap(repository.editUserSettingInputs.first)
        XCTAssertEqual(input.dictionary as NSDictionary?, ["enableActivitiesPush": false, "marketingConsent": "DENY"])
    }

    func test_TH1672_TC6_설정화면에서마케팅스위치를켜면_기존활동알림값과APPROVE를둘다보낸다() throws {
        let repository = try makeRepository()
        let viewModel = SettingViewModel(userRepository: repository)
        loadUser(of: viewModel)
        let toastShown = expectToast(of: viewModel)

        viewModel.input.toggleNotification.send(.marketing(true))

        wait(for: [toastShown], timeout: 1)
        let input = try XCTUnwrap(repository.editUserSettingInputs.first)
        XCTAssertEqual(input.dictionary as NSDictionary?, ["enableActivitiesPush": true, "marketingConsent": "APPROVE"])
    }

    private func makeRepository() throws -> MockUserRepository {
        let repository = MockUserRepository()
        repository.fetchUserResult = .success(try FixtureLoader.decode(UserDetailResponse.self, from: "MyUser"))
        repository.editUserSettingResult = .success("OK")
        return repository
    }

    private func loadUser(of viewModel: SettingViewModel) {
        let loaded = expectation(description: "cell types")
        viewModel.output.cellTypes
            .first()
            .sink { _ in loaded.fulfill() }
            .store(in: &cancellables)
        viewModel.input.viewDidLoad.send(())
        wait(for: [loaded], timeout: 1)
    }

    private func expectToast(of viewModel: SettingViewModel) -> XCTestExpectation {
        let toastShown = expectation(description: "toast")
        viewModel.output.showToast
            .first()
            .sink { _ in toastShown.fulfill() }
            .store(in: &cancellables)
        return toastShown
    }
}
