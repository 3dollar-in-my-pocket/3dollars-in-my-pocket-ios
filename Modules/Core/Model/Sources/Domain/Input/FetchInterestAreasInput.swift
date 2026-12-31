import Foundation

public struct FetchInterestAreasInput: Encodable, Equatable {
    public let cursor: String?
    public let size: Int

    public init(cursor: String?, size: Int) {
        self.cursor = cursor
        self.size = size
    }
}
