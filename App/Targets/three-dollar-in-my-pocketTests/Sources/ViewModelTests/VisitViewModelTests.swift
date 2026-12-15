import Combine
import CoreLocation
import XCTest

import Common
import Model
@testable import Store

final class VisitViewModelTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    func test_TH1658_TC3_가게조회가끝나면_위치응답전이라도_로딩이해제된다() throws {
        let locationManager = PendingLocationManager()
        let viewModel = try makeViewModel(locationManager: locationManager)
        var loadingStates: [Bool] = []
        let loadingFinished = expectation(description: "로딩 해제")
        viewModel.output.isLoading
            .sink { isLoading in
                loadingStates.append(isLoading)
                if isLoading.isNot { loadingFinished.fulfill() }
            }
            .store(in: &cancellables)

        viewModel.input.viewWillAppear.send(())

        wait(for: [loadingFinished], timeout: 1)
        let locationRequested = expectation(description: "위치 요청")
        waitUntilPending(locationManager, fulfill: locationRequested)
        wait(for: [locationRequested], timeout: 1)

        XCTAssertEqual(loadingStates, [true, false])
        XCTAssertEqual(locationManager.pendingCount, 1)
    }

    func test_TH1658_TC4_로딩해제후위치가도착하면_가게까지거리를내보낸다() throws {
        let locationManager = PendingLocationManager()
        let viewModel = try makeViewModel(locationManager: locationManager)
        var distances: [Int] = []
        let distanceReceived = expectation(description: "거리 수신")
        viewModel.output.distance
            .sink { distance in
                distances.append(distance)
                distanceReceived.fulfill()
            }
            .store(in: &cancellables)
        viewModel.input.viewWillAppear.send(())
        let locationRequested = expectation(description: "위치 요청")
        waitUntilPending(locationManager, fulfill: locationRequested)
        wait(for: [locationRequested], timeout: 1)

        locationManager.resumeAll(with: CLLocation(latitude: 37.5, longitude: 127.0))

        wait(for: [distanceReceived], timeout: 1)
        XCTAssertEqual(distances, [0])
    }

    func test_TH1741_TC2_가게있어요로방문인증에성공하면_방문트리거로평점요청을한번부른다() async throws {
        let visitRepository = MockVisitRepository()
        visitRepository.visitStoreResult = .success(nil)
        let appReviewPromptManager = MockAppReviewPromptManager()
        let requested = expectation(description: "평점 요청")
        appReviewPromptManager.onRequest = { _ in requested.fulfill() }
        let viewModel = try makeViewModel(visitRepository: visitRepository, appReviewPromptManager: appReviewPromptManager)

        viewModel.input.didTapVisit.send(.exists)

        await fulfillment(of: [requested], timeout: 2)
        XCTAssertEqual(appReviewPromptManager.requestedTriggers, [.visit])
    }

    func test_TH1741_TC2_가게없어요로방문인증에성공하면_평점요청을부르지않는다() async throws {
        let visitRepository = MockVisitRepository()
        visitRepository.visitStoreResult = .success(nil)
        let appReviewPromptManager = MockAppReviewPromptManager()
        let viewModel = try makeViewModel(visitRepository: visitRepository, appReviewPromptManager: appReviewPromptManager)

        let dismissed = expectDismiss(viewModel)

        viewModel.input.didTapVisit.send(.notExists)

        await fulfillment(of: [dismissed], timeout: 2)
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertTrue(appReviewPromptManager.requestedTriggers.isEmpty)
    }

    func test_TH1741_TC2_방문인증에실패하면_평점요청을부르지않는다() async throws {
        let visitRepository = MockVisitRepository()
        visitRepository.visitStoreResult = .failure(NSError(domain: "Visit", code: -1))
        let appReviewPromptManager = MockAppReviewPromptManager()
        let viewModel = try makeViewModel(visitRepository: visitRepository, appReviewPromptManager: appReviewPromptManager)
        let errorReceived = expectation(description: "에러")
        viewModel.output.route
            .sink { route in
                if case .showErrorAlert = route { errorReceived.fulfill() }
            }
            .store(in: &cancellables)

        viewModel.input.didTapVisit.send(.exists)

        await fulfillment(of: [errorReceived], timeout: 2)
        XCTAssertTrue(appReviewPromptManager.requestedTriggers.isEmpty)
    }

    private func expectDismiss(_ viewModel: VisitViewModel) -> XCTestExpectation {
        let dismissed = expectation(description: "dismiss")
        viewModel.output.route
            .sink { route in
                if case .dismiss = route { dismissed.fulfill() }
            }
            .store(in: &cancellables)
        return dismissed
    }

    private func makeViewModel(
        locationManager: LocationManagerProtocol = PendingLocationManager(),
        visitRepository: MockVisitRepository = MockVisitRepository(),
        appReviewPromptManager: MockAppReviewPromptManager = MockAppReviewPromptManager()
    ) throws -> VisitViewModel {
        let storeRepository = MockStoreRepository()
        storeRepository.fetchStoreResult = .success(try makeStore(latitude: 37.5, longitude: 127.0))
        return VisitViewModel(
            config: .init(storeId: "1"),
            dependency: .init(
                locationManager: locationManager,
                storeRepository: storeRepository,
                visitRepository: visitRepository,
                logManager: MockLogManager(),
                appReviewPromptManager: appReviewPromptManager
            )
        )
    }

    private func makeStore(latitude: Double, longitude: Double) throws -> StoreDetailResponse {
        let json = """
        {
          "storeId": "1",
          "storeType": "USER_STORE",
          "name": "테스트 가게",
          "rating": 0,
          "isOwner": false,
          "location": { "latitude": \(latitude), "longitude": \(longitude) },
          "address": {},
          "distanceM": 0,
          "categories": [],
          "activitiesStatus": "RECENT_ACTIVITY"
        }
        """
        return try JSONDecoder().decode(StoreDetailResponse.self, from: Data(json.utf8))
    }

    private func waitUntilPending(_ locationManager: PendingLocationManager, fulfill expectation: XCTestExpectation) {
        Task {
            while locationManager.pendingCount == 0 {
                try await Task.sleep(nanoseconds: 10_000_000)
            }
            expectation.fulfill()
        }
    }
}

private final class PendingLocationManager: LocationManagerProtocol {
    private let lock = NSLock()
    private var continuations: [CheckedContinuation<CLLocation, Error>] = []

    var pendingCount: Int { lock.withLock { continuations.count } }

    func getCurrentLocationPublisher() -> LocationManager.LocationPublisher {
        LocationManager.shared.getCurrentLocationPublisher()
    }

    func getCurrentLocation() async throws -> CLLocation {
        try await withCheckedThrowingContinuation { continuation in
            lock.withLock { continuations.append(continuation) }
        }
    }

    func resumeAll(with location: CLLocation) {
        let pending = lock.withLock {
            let pending = continuations
            continuations.removeAll()
            return pending
        }
        pending.forEach { $0.resume(returning: location) }
    }
}
