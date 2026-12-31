public enum NetworkError: Error {
    case decodingError
    case timeoutError
    case noData
    case message(String)
    case unknown
    case invalidURL
    case errorContainer(ErrorContainer)
}

public struct ErrorContainer {
    public let message: String?
    public let resultCode: String?
    public let error: String?
    
    public init(message: String?, resultCode: String?, error: String? = nil) {
        self.message = message
        self.resultCode = resultCode
        self.error = error
    }
}
