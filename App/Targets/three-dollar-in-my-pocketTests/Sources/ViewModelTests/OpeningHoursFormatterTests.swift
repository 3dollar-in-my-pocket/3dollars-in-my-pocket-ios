import XCTest

@testable import Write

final class OpeningHoursFormatterTests: XCTestCase {
    func test_TH1451_TC1_분이있는시간은_시와분까지표시된다() throws {
        let date = try XCTUnwrap(makeDate(hour: 10, minute: 30))

        let text = OpeningHoursFormatter.string(from: date)

        XCTAssertEqual(text, "오전 10시 30분")
    }

    func test_TH1451_TC1_오후시간도_시와분까지표시된다() throws {
        let date = try XCTUnwrap(makeDate(hour: 19, minute: 5))

        let text = OpeningHoursFormatter.string(from: date)

        XCTAssertEqual(text, "오후 7시 5분")
    }

    func test_TH1451_TC2_정각은_기존처럼시까지만표시된다() throws {
        let date = try XCTUnwrap(makeDate(hour: 10, minute: 0))

        let text = OpeningHoursFormatter.string(from: date)

        XCTAssertEqual(text, "오전 10시")
    }

    private func makeDate(hour: Int, minute: Int) -> Date? {
        Calendar.current.date(from: DateComponents(year: 2026, month: 10, day: 4, hour: hour, minute: minute))
    }
}
