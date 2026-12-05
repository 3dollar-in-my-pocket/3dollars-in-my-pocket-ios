import XCTest

import Model

final class HomeSectionItemDecodingTests: XCTestCase {
    private let allTypes: [HomeSectionItemType] = [.basicCard, .carousel, .contentCard, .admobCard, .adCard, .emptyCard]

    func test_TH1642_TC1_주변가게응답에CAROUSEL이오면_서버순서대로캐러셀아이템이되고_impressionLog를가진다() throws {
        let fixture = "HomeListSectionWithCarousel"

        let response = try FixtureLoader.decode(HomeListSectionResponse.self, from: fixture)

        XCTAssertEqual(
            response.cards.map(\.testType),
            [.admobCard, .basicCard, .basicCard, .carousel, .basicCard, .basicCard, .adCard]
        )
        let carousel = try XCTUnwrap(response.cards[3].testCarousel)
        XCTAssertEqual(response.cards[3].id, "NEW_STORES")
        XCTAssertEqual(carousel.cards.count, 2)
        let impressionLog = try XCTUnwrap(carousel.impressionLog)
        XCTAssertEqual(impressionLog.objectType, "carousel")
        XCTAssertEqual(impressionLog.objectId, "curation_carousel")
        XCTAssertEqual(impressionLog.extraParameters["tabId"]?.anyValue as? String, "DEFAULT")
        XCTAssertEqual(response.cards[3].impressionLog, impressionLog)
    }

    func test_TH1642_TC2_주변가게응답에6종모듈과모르는type이섞이면_6종은그대로두고모르는type만건너뛴다() throws {
        let data = try mixedPayload(key: "cards")

        let response = try JSONDecoder().decode(HomeListSectionResponse.self, from: data)

        XCTAssertEqual(response.cards.map(\.testType), allTypes)
    }

    func test_TH1642_TC2_요즘뜨는응답에6종모듈과모르는type이섞이면_6종은그대로두고모르는type만건너뛴다() throws {
        let data = try mixedPayload(key: "items")

        let response = try JSONDecoder().decode(HomeCurationSectionResponse.self, from: data)

        XCTAssertEqual(response.items.map(\.testType), allTypes)
    }

    func test_TH1642_TC2_동네소식응답에6종모듈과모르는type이섞이면_6종은그대로두고모르는type만건너뛴다() throws {
        let data = try mixedPayload(key: "items")

        let response = try JSONDecoder().decode(HomeNewsSectionResponse.self, from: data)

        XCTAssertEqual(response.items.map(\.testType), allTypes)
    }

    private func mixedPayload(key: String) throws -> Data {
        let listCards = try fixtureObject("HomeListSectionWithCarousel")["cards"] as? [[String: Any]] ?? []
        let newsItems = try fixtureObject("HomeNewsSection")["items"] as? [[String: Any]] ?? []
        let basicCard = try XCTUnwrap(listCards.first { $0["type"] as? String == "BASIC_CARD" })
        let carousel = try XCTUnwrap(listCards.first { $0["type"] as? String == "CAROUSEL" })
        let contentCard = try XCTUnwrap(newsItems.first { $0["type"] as? String == "CONTENT_CARD" })
        let admobCard = try XCTUnwrap(listCards.first { $0["type"] as? String == "ADMOB_CARD" })
        let adCard = try XCTUnwrap(listCards.first { $0["type"] as? String == "AD_CARD" })
        let emptyCard: [String: Any] = [
            "type": "EMPTY_CARD",
            "cardId": "EMPTY:1",
            "impressionLog": [
                "screenName": "home",
                "objectType": "card",
                "objectId": "empty",
                "extraParameters": [:],
                "eventType": "IMPRESSION"
            ]
        ]
        let unknownCard: [String: Any] = ["type": "NEW_MODULE", "cardId": "NEW:1"]
        let json: [String: Any] = [
            key: [basicCard, unknownCard, carousel, contentCard, admobCard, adCard, emptyCard],
            "cursor": ["hasMore": false]
        ]
        return try JSONSerialization.data(withJSONObject: json)
    }

    private func fixtureObject(_ name: String) throws -> [String: Any] {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: name, withExtension: "json"))
        return try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
    }
}
