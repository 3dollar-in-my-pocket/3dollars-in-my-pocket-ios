import Foundation

enum MockError: Error, Equatable {
    case notStubbed(function: String)

    static func notStubbed(_ function: String = #function) -> MockError {
        .notStubbed(function: function)
    }
}
