import Combine
import XCTest

import Model
@testable import Membership

final class PolicyViewModelTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    func test_TH1672_TC1_마케팅동의를체크하고다음을누르면_APPROVE만담아한번요청한다() {
        let repository = MockUserRepository()
        repository.editUserSettingResult = .success("OK")
        let viewModel = makeViewModel(userRepository: repository)
        let dismissed = expectRoute(of: viewModel) { if case .dismiss = $0 { return true } else { return false } }

        viewModel.input.onTapMarketingCheckButton.send(())
        viewModel.input.onTapPolicyCheckButton.send(())
        viewModel.input.onTapNextButton.send(())

        wait(for: [dismissed], timeout: 1)
        XCTAssertEqual(repository.editUserSettingInputs.count, 1)
        XCTAssertEqual(repository.editUserSettingInputs.first?.marketingConsent, .approve)
        XCTAssertNil(repository.editUserSettingInputs.first?.enableActivitiesPush)
    }

    func test_TH1672_TC2_마케팅동의를체크하지않고다음을누르면_DENY만담아요청한다() {
        let repository = MockUserRepository()
        repository.editUserSettingResult = .success("OK")
        let viewModel = makeViewModel(userRepository: repository)
        let dismissed = expectRoute(of: viewModel) { if case .dismiss = $0 { return true } else { return false } }

        viewModel.input.onTapPolicyCheckButton.send(())
        viewModel.input.onTapNextButton.send(())

        wait(for: [dismissed], timeout: 1)
        XCTAssertEqual(repository.editUserSettingInputs.map(\.marketingConsent), [.deny])
        XCTAssertNil(repository.editUserSettingInputs.first?.enableActivitiesPush)
    }

    func test_TH1672_TC3_마케팅동의저장에성공하면_약관화면이닫힌다() {
        let repository = MockUserRepository()
        repository.editUserSettingResult = .success("OK")
        let viewModel = makeViewModel(userRepository: repository)
        let loadingHidden = expectRoute(of: viewModel) { if case .showLoading(isShow: false) = $0 { return true } else { return false } }
        let dismissed = expectRoute(of: viewModel) { if case .dismiss = $0 { return true } else { return false } }

        viewModel.input.onTapAllCheckButton.send(())
        viewModel.input.onTapNextButton.send(())

        wait(for: [loadingHidden, dismissed], timeout: 1, enforceOrder: true)
    }

    func test_TH1672_TC4_마케팅동의저장에실패하면_에러알럿을띄우고닫히지않는다() {
        let repository = MockUserRepository()
        repository.editUserSettingResult = .failure(MockError.notStubbed())
        let viewModel = makeViewModel(userRepository: repository)
        let errorShown = expectRoute(of: viewModel) { if case .showErrorAlert = $0 { return true } else { return false } }
        let dismissed = expectRoute(of: viewModel) { if case .dismiss = $0 { return true } else { return false } }
        dismissed.isInverted = true

        viewModel.input.onTapAllCheckButton.send(())
        viewModel.input.onTapNextButton.send(())

        wait(for: [errorShown, dismissed], timeout: 1)
    }

    func test_TH1672_TC5_마케팅동의만바꾸는요청은_enableActivitiesPush키가없다() throws {
        let repository = MockUserRepository()
        repository.editUserSettingResult = .success("OK")
        let viewModel = makeViewModel(userRepository: repository)
        let dismissed = expectRoute(of: viewModel) { if case .dismiss = $0 { return true } else { return false } }

        viewModel.input.onTapAllCheckButton.send(())
        viewModel.input.onTapNextButton.send(())

        wait(for: [dismissed], timeout: 1)
        let input = try XCTUnwrap(repository.editUserSettingInputs.first)
        XCTAssertEqual(try encodedBody(input) as NSDictionary, ["marketingConsent": "APPROVE"])
    }

    private func makeViewModel(userRepository: MockUserRepository) -> PolicyViewModel {
        PolicyViewModel(
            userRepository: userRepository,
            deviceRepository: MockDeviceRepository(),
            appInterface: MockAppModuleInterface()
        )
    }

    private func expectRoute(
        of viewModel: PolicyViewModel,
        matching isMatched: @escaping (PolicyViewModel.Route) -> Bool
    ) -> XCTestExpectation {
        let routed = expectation(description: "route")
        viewModel.output.route
            .filter(isMatched)
            .sink { _ in routed.fulfill() }
            .store(in: &cancellables)
        return routed
    }

    private func encodedBody(_ input: UserAccountSettingPatchApiRequestInput) throws -> [String: Any] {
        try XCTUnwrap(input.dictionary)
    }
}
