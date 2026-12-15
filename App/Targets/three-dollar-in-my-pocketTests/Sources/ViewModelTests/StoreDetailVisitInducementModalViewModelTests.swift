import Combine
import XCTest

import Log
import Model
@testable import Store

final class StoreDetailVisitInducementModalViewModelTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    func test_TH1741_TC6_유도모달에서가게있어요로인증에성공하면_가게상세화면의방문트리거로평점요청을한번부른다() async {
        let appReviewPromptManager = MockAppReviewPromptManager()
        let requested = expectation(description: "평점 요청")
        appReviewPromptManager.onRequest = { _ in requested.fulfill() }
        let viewModel = makeViewModel(visitStoreResult: .success(nil), appReviewPromptManager: appReviewPromptManager)

        viewModel.input.didTapVisit.send(.exists)

        await fulfillment(of: [requested], timeout: 2)
        XCTAssertEqual(appReviewPromptManager.requestedTriggers, [.visit])
        XCTAssertEqual(appReviewPromptManager.requestedScreens, [.storeDetail])
    }

    func test_TH1741_TC6_유도모달에서가게없어요로인증에성공하면_평점요청을부르지않는다() async throws {
        let appReviewPromptManager = MockAppReviewPromptManager()
        let viewModel = makeViewModel(visitStoreResult: .success(nil), appReviewPromptManager: appReviewPromptManager)
        let succeeded = expectation(description: "인증 성공")
        viewModel.output.onSuccessVisit
            .sink { _ in succeeded.fulfill() }
            .store(in: &cancellables)

        viewModel.input.didTapVisit.send(.notExists)

        await fulfillment(of: [succeeded], timeout: 2)
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertTrue(appReviewPromptManager.requestedTriggers.isEmpty)
    }

    func test_TH1741_TC6_유도모달에서방문인증에실패하면_평점요청을부르지않는다() async {
        let appReviewPromptManager = MockAppReviewPromptManager()
        let viewModel = makeViewModel(
            visitStoreResult: .failure(NSError(domain: "Visit", code: -1)),
            appReviewPromptManager: appReviewPromptManager
        )
        let errorReceived = expectation(description: "에러")
        viewModel.output.showErrorAlert
            .sink { _ in errorReceived.fulfill() }
            .store(in: &cancellables)

        viewModel.input.didTapVisit.send(.exists)

        await fulfillment(of: [errorReceived], timeout: 2)
        XCTAssertTrue(appReviewPromptManager.requestedTriggers.isEmpty)
    }

    private func makeViewModel(
        visitStoreResult: Result<String?, Error>,
        appReviewPromptManager: MockAppReviewPromptManager
    ) -> StoreDetailVisitInducementModalViewModel {
        let visitRepository = MockVisitRepository()
        visitRepository.visitStoreResult = visitStoreResult
        return StoreDetailVisitInducementModalViewModel(
            config: .init(storeId: 1),
            dependency: .init(
                visitRepository: visitRepository,
                logManager: MockLogManager(),
                appReviewPromptManager: appReviewPromptManager
            )
        )
    }
}
