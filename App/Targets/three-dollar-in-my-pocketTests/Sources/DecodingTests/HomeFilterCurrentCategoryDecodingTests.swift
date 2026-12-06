import XCTest

import Model

final class HomeFilterCurrentCategoryDecodingTests: XCTestCase {
    func test_TH1667_TC4_fontSize와fontWeight가있으면_숫자로디코딩된다() throws {
        let current = try decode(fontAttributes: "\"fontSize\": 12, \"fontWeight\": 500,")

        XCTAssertEqual(current.fontSize, 12)
        XCTAssertEqual(current.fontWeight, 500)
    }

    func test_TH1667_TC5_fontSize와fontWeight가없거나형식이다르면_nil이고_디코딩은성공한다() throws {
        let missing = try decode(fontAttributes: "")
        let malformed = try decode(fontAttributes: "\"fontSize\": \"12px\", \"fontWeight\": \"medium\",")

        XCTAssertNil(missing.fontSize)
        XCTAssertNil(missing.fontWeight)
        XCTAssertNil(malformed.fontSize)
        XCTAssertNil(malformed.fontWeight)
        XCTAssertEqual(malformed.fontColor, "#FF8181")
    }

    func test_TH1667_TC5_필드가없는기존홈필터응답도_선택카테고리설정이디코딩된다() throws {
        let response = try FixtureLoader.decode(HomeFilterScreenResponse.self, from: "HomeFilterScreenWithMapControl")

        let filterSection = try XCTUnwrap(response.sections.compactMap { $0 as? HomeFilterSection }.first)
        let categoryBar = try XCTUnwrap(filterSection.bars.compactMap { $0 as? HomeFilterCategoryBar }.first)
        let current = try XCTUnwrap(categoryBar.currentCategoryFilter)
        XCTAssertEqual(current.fontColor, "#FF858F")
        XCTAssertNil(current.fontSize)
        XCTAssertNil(current.fontWeight)
    }

    private func decode(fontAttributes: String) throws -> HomeFilterCurrentCategory {
        let json = """
        {
            "fontColor": "#FF8181",
            \(fontAttributes)
            "style": { "backgroundColor": "#FFEFEF" },
            "clickLog": { "screenName": "home", "objectType": "button", "objectId": "cancel_category_filter", "eventType": "CLICK" }
        }
        """
        return try JSONDecoder().decode(HomeFilterCurrentCategory.self, from: Data(json.utf8))
    }
}
