import Foundation

import Common
import Model

struct SearchedPlace: Hashable {
    let placeName: String
    let roadAddress: String?
    let jibunAddress: String?
    let location: LocationResponse

    var displayAddress: String {
        if let roadAddress, roadAddress.isNotEmpty {
            return roadAddress
        }

        return jibunAddress ?? ""
    }
}

extension SearchedPlace {
    init?(keywordSearchResponse response: AddressKeywordSearchResponse) {
        guard let location = response.location else { return nil }

        self.init(
            placeName: response.placeName,
            roadAddress: response.roadAddress,
            jibunAddress: response.jibunAddress,
            location: location
        )
    }

    init(recentSearch place: PlaceResponse) {
        self.init(
            placeName: place.placeName,
            roadAddress: place.roadAddressName,
            jibunAddress: place.addressName,
            location: place.location
        )
    }

    var saveMyPlaceInput: SaveMyPlaceInput {
        SaveMyPlaceInput(
            location: .init(
                latitude: String(location.latitude),
                longitude: String(location.longitude)
            ),
            placeName: placeName,
            addressName: jibunAddress ?? "",
            roadAddressName: roadAddress ?? ""
        )
    }
}
