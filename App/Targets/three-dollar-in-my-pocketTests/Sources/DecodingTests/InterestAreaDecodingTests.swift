import XCTest

import Model

final class InterestAreaDecodingTests: XCTestCase {
    func test_TH1781_TC1_홈리스트에ACTION_CARD가오면_버튼액션과로그를읽고_모르는카드타입은건너뛴다() throws {
        let response = try FixtureLoader.decode(HomeListSectionResponse.self, from: "HomeListSectionWithActionCard")

        XCTAssertEqual(response.cards.map(\.testType), [.emptyCard, .actionCard, .actionCard])
        let alertCard = try XCTUnwrap(response.cards[1].testActionCard)
        XCTAssertEqual(alertCard.button.customAction?.actionType, .homeListOpenInterestAreaAlert)
        XCTAssertEqual(alertCard.button.clickLog?.objectId, "new_store_alert")
        XCTAssertEqual(response.cards[1].impressionLog?.objectId, "new_store_alert")
        XCTAssertEqual(response.cards[2].testActionCard?.button.customAction?.actionType, .homeListOpenStoreCreate)
    }

    func test_TH1781_TC2_관심지역targets에모르는타입이섞이면_그타입만건너뛰고나머지를읽는다() throws {
        let response = try FixtureLoader.decode(ContentsWithCursorResponse<InterestAreaResponse>.self, from: "InterestAreaList")

        XCTAssertEqual(response.contents.map(\.interestAreaId), ["area-1", "area-2"])
        XCTAssertNil(response.contents[0].name)
        XCTAssertEqual(response.contents[0].storeCategoryIds, ["BUNGEOPPANG", "HOTTEOK"])
        XCTAssertEqual(response.contents[1].targets, [.store(categoryIds: [])])
        XCTAssertEqual(response.cursor.nextCursor, "cursor-2")
    }
}
