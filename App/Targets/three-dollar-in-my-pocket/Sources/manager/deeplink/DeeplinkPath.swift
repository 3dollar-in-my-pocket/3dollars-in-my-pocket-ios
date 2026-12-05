import Foundation

enum DeeplinkPath: String {
    case bookmark
    case store
    case home
    case medal
    case community
    case tab
    case pollDetail
    case postList
    case browser
    case accountInfo
    case reviewList
    case unknown
    case myCoupons
    case visit
    case storeImages = "store/images"
    case storeContributors = "store-contributors"
    
    init(value: String) {
        self = DeeplinkPath(rawValue: value) ?? .unknown
    }
}

extension DeeplinkPath {
    var path: String {
        rawValue
    }

    static func universalLinkPath(of url: URL) -> String {
        url.relativePath.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }
}

enum StoreLandingSheet: String {
    case expanded
    case collapsed

    init(param: String?) {
        self = param.flatMap(StoreLandingSheet.init(rawValue:)) ?? .collapsed
    }
}

enum StoreLinkDestination: Equatable {
    case homePreview
    case storeDetail

    init(isExternal: Bool, viewParam: String?) {
        let hasViewParam = viewParam.map { $0.isEmpty == false } ?? false
        self = isExternal || hasViewParam ? .homePreview : .storeDetail
    }
}
