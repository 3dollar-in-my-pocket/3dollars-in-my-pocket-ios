import XCTest

import Model

final class AddressResponseTests: XCTestCase {
    func test_TH1685_TC1_fullAddress가있으면_그대로표시한다() throws {
        let response = try FixtureLoader.decode(AddressResponse.self, from: "AddressByLocation")

        XCTAssertEqual(response.displayAddress, "서울특별시 서초구 서초동 1373")
    }

    func test_TH1685_TC2_빈data면_주소를알수없는위치문구를표시한다() throws {
        let response = try FixtureLoader.decode(AddressResponse.self, from: "AddressByLocationEmpty")

        XCTAssertNil(response.fullAddress)
        XCTAssertEqual(response.displayAddress, "주소를 알 수 없는 위치입니다.")
    }
}
