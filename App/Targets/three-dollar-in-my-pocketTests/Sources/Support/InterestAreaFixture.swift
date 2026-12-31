import Foundation

import Model

enum InterestAreaFixture {
    static func area(
        id: String,
        name: String? = nil,
        address: String = "서울특별시 서초구 서초동",
        radiusMeters: Int = 1000,
        categoryIds: [String] = []
    ) -> InterestAreaResponse {
        InterestAreaResponse(
            interestAreaId: id,
            name: name,
            address: address,
            location: LocationResponse(latitude: 37.4979, longitude: 127.0276),
            radiusMeters: radiusMeters,
            targets: [.store(categoryIds: categoryIds)]
        )
    }

    static func page(_ areas: [InterestAreaResponse], nextCursor: String? = nil) throws -> ContentsWithCursorResponse<InterestAreaResponse> {
        let contents = areas.map { area -> [String: Any] in
            var json: [String: Any] = [
                "interestAreaId": area.interestAreaId,
                "address": area.address,
                "location": ["latitude": area.location.latitude, "longitude": area.location.longitude],
                "radiusMeters": area.radiusMeters,
                "targets": [["type": "STORE", "categoryIds": area.storeCategoryIds ?? []] as [String: Any]]
            ]
            json["name"] = area.name
            return json
        }
        var cursor: [String: Any] = ["hasMore": nextCursor != nil]
        cursor["nextCursor"] = nextCursor
        return try decode(["contents": contents, "cursor": cursor])
    }

    static func categories(_ categories: [(id: String, name: String)]) throws -> [StoreFoodCategoryResponse] {
        try decode(categories.map { category -> [String: Any] in
            [
                "categoryId": category.id,
                "name": category.name,
                "imageUrl": "",
                "description": "",
                "classification": ["type": "STREET_FOOD", "description": "", "priority": 1] as [String: Any],
                "isNew": false
            ]
        })
    }

    static func serverError(_ error: String, message: String) -> NetworkError {
        .errorContainer(ErrorContainer(message: message, resultCode: nil, error: error))
    }

    private static func decode<T: Decodable>(_ json: Any) throws -> T {
        try JSONDecoder().decode(T.self, from: JSONSerialization.data(withJSONObject: json))
    }
}
