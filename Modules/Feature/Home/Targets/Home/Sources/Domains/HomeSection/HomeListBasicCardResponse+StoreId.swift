import Foundation

import Model

extension HomeListBasicCardResponse {
    var storeId: Int? {
        if let value = (clickLog.extraParameters["store_id"] ?? clickLog.extraParameters["storeId"])?.anyValue {
            if let int = value as? Int { return int }
            if let str = value as? String, let parsed = Int(str) { return parsed }
        }
        if let link = link?.link ?? marker?.link?.link,
           let queryItems = URLComponents(string: "x://x/\(link)")?.queryItems,
           let storeIdString = queryItems.first(where: { $0.name == "storeId" })?.value,
           let storeId = Int(storeIdString) {
            return storeId
        }
        return nil
    }
}
