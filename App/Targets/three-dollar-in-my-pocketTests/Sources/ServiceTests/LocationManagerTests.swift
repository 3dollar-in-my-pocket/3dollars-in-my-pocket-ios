import CoreLocation
import XCTest

@testable import Common

final class LocationManagerTests: XCTestCase {
    // MARK: TH-1658 TC1

    func test_TH1658_TC1_위치를동시에두번요청하면_두요청모두위치를받는다() async throws {
        // Given
        let clLocationManager = StubCLLocationManager(status: .authorizedWhenInUse)
        let sut = LocationManager(locationManager: clLocationManager)
        try await Task.sleep(nanoseconds: 100_000_000)
        let expected = CLLocation(latitude: 37.5, longitude: 127.0)
        let received = LockedLocations()
        let firstReceived = expectation(description: "첫 번째 요청 응답")
        let secondReceived = expectation(description: "두 번째 요청 응답")

        // When
        Task {
            received.append(try await sut.getCurrentLocation())
            firstReceived.fulfill()
        }
        Task {
            received.append(try await sut.getCurrentLocation())
            secondReceived.fulfill()
        }
        try await waitUntil { clLocationManager.startUpdatingLocationCallCount == 2 }
        sut.locationManager(clLocationManager, didUpdateLocations: [expected])

        // Then
        await fulfillment(of: [firstReceived, secondReceived], timeout: 1)
        XCTAssertEqual(received.values.map(\.coordinate.latitude), [37.5, 37.5])
    }

    // MARK: TH-1658 TC2

    func test_TH1658_TC2_권한허용콜백이오면_대기중인요청을위해위치갱신을시작한다() async throws {
        // Given
        let clLocationManager = StubCLLocationManager(status: .notDetermined)
        let sut = LocationManager(locationManager: clLocationManager)
        try await Task.sleep(nanoseconds: 100_000_000)
        let received = expectation(description: "요청 응답")
        Task {
            _ = try await sut.getCurrentLocation()
            received.fulfill()
        }
        try await waitUntil { clLocationManager.requestWhenInUseAuthorizationCallCount >= 1 }
        let startCountBeforeGranted = clLocationManager.startUpdatingLocationCallCount

        // When
        clLocationManager.status = .authorizedWhenInUse
        sut.locationManagerDidChangeAuthorization(clLocationManager)

        // Then
        XCTAssertEqual(clLocationManager.startUpdatingLocationCallCount, startCountBeforeGranted + 1)
        sut.locationManager(clLocationManager, didUpdateLocations: [CLLocation(latitude: 37.5, longitude: 127.0)])
        await fulfillment(of: [received], timeout: 1)
    }

    private func waitUntil(
        timeout: TimeInterval = 1,
        _ condition: () -> Bool
    ) async throws {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition() {
            guard Date() < deadline else {
                XCTFail("조건이 시간 안에 충족되지 않음")
                return
            }
            try await Task.sleep(nanoseconds: 10_000_000)
        }
    }
}

private final class StubCLLocationManager: CLLocationManager {
    private let lock = NSLock()
    private var _status: CLAuthorizationStatus
    private var _startUpdatingLocationCallCount = 0
    private var _requestWhenInUseAuthorizationCallCount = 0

    var status: CLAuthorizationStatus {
        get { lock.withLock { _status } }
        set { lock.withLock { _status = newValue } }
    }

    var startUpdatingLocationCallCount: Int {
        lock.withLock { _startUpdatingLocationCallCount }
    }

    var requestWhenInUseAuthorizationCallCount: Int {
        lock.withLock { _requestWhenInUseAuthorizationCallCount }
    }

    init(status: CLAuthorizationStatus) {
        self._status = status
        super.init()
    }

    override var authorizationStatus: CLAuthorizationStatus { status }

    override static func locationServicesEnabled() -> Bool { true }

    override func startUpdatingLocation() {
        lock.withLock { _startUpdatingLocationCallCount += 1 }
    }

    override func stopUpdatingLocation() { }

    override func startUpdatingHeading() { }

    override func requestWhenInUseAuthorization() {
        lock.withLock { _requestWhenInUseAuthorizationCallCount += 1 }
    }
}

private final class LockedLocations {
    private let lock = NSLock()
    private var _values: [CLLocation] = []

    var values: [CLLocation] { lock.withLock { _values } }

    func append(_ location: CLLocation) {
        lock.withLock { _values.append(location) }
    }
}
