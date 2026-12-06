import Foundation

enum DeepLinkURLBuilder {
    static func browserLink(scheme: String, webURL: String) -> String? {
        var components = URLComponents()
        components.scheme = scheme
        components.host = DeeplinkPath.browser.path
        components.queryItems = [URLQueryItem(name: "url", value: webURL)]
        return components.string
    }
}

extension URL {
    var queryParameters: [String: String] {
        let queryItems = URLComponents(url: self, resolvingAgainstBaseURL: false)?.queryItems ?? []
        return queryItems.reduce(into: [:]) { parameters, item in
            guard let value = item.value else { return }
            parameters[item.name] = value
        }
    }
}
