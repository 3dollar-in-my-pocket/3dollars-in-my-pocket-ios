import Foundation

public struct AddressKeywordSearchInput: Encodable, Equatable {
    public let query: String
    public let cursor: String?
    public let size: Int

    public init(query: String, cursor: String?, size: Int) {
        self.query = query
        self.cursor = cursor
        self.size = size
    }
}
