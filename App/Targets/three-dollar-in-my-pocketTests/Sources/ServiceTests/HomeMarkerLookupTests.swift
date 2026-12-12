import XCTest

@testable import Home
import Model

final class HomeMarkerLookupTests: XCTestCase {
    private let storeLocation = LocationResponse(latitude: 37.4979, longitude: 127.0276)
    private let otherLocation = LocationResponse(latitude: 37.5001, longitude: 127.0300)

    func test_TH1736_TC1_미리보기가게와같은위치의홈마커가있으면_그마커인덱스를돌려준다() {
        let locations = [0: otherLocation, 3: storeLocation]

        let index = HomeMarkerLookup.index(at: storeLocation, in: locations, preferring: nil)

        XCTAssertEqual(index, 3)
    }

    func test_TH1736_TC2_같은위치의홈마커가없으면_nil을돌려준다() {
        let locations = [0: otherLocation]

        let index = HomeMarkerLookup.index(at: storeLocation, in: locations, preferring: nil)

        XCTAssertNil(index)
    }

    func test_TH1736_TC3_같은위치에마커가여러개면_이미선택된마커를유지한다() {
        let locations = [1: storeLocation, 4: storeLocation, 7: storeLocation]

        let index = HomeMarkerLookup.index(at: storeLocation, in: locations, preferring: 4)

        XCTAssertEqual(index, 4)
    }

    func test_TH1736_TC4_같은위치에마커가여러개고선택된마커가없으면_목록앞쪽마커를고른다() {
        let locations = [7: storeLocation, 1: storeLocation, 4: storeLocation]

        let index = HomeMarkerLookup.index(at: storeLocation, in: locations, preferring: 9)

        XCTAssertEqual(index, 1)
    }
}
