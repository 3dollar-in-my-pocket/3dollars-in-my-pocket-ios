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

    func test_TH1683_TC13_시간을고른적이없으면_피커는현재시각의정시로열린다() throws {
        let now = try XCTUnwrap(makeDate(hour: 14, minute: 37))

        let date = OpeningHoursFormatter.defaultPickerDate(now: now)

        let components = Calendar.current.dateComponents([.hour, .minute, .second], from: date)
        XCTAssertEqual(components.hour, 14)
        XCTAssertEqual(components.minute, 0)
        XCTAssertEqual(components.second, 0)
        XCTAssertEqual(OpeningHoursFormatter.string(from: date), "오후 2시")
    }

    func test_TH1683_TC13_피커의분단위는_10분이다() {
        XCTAssertEqual(OpeningHoursFormatter.pickerMinuteInterval, 10)
    }

    private func makeDate(hour: Int, minute: Int) -> Date? {
        Calendar.current.date(from: DateComponents(year: 2026, month: 10, day: 4, hour: hour, minute: minute))
    }
}
