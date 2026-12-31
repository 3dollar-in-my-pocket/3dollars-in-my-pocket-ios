import XCTest

extension XCTestCase {
    @MainActor
    func waitUntil(_ condition: () -> Bool, file: StaticString = #filePath, line: UInt = #line) async {
        for _ in 0..<1000 {
            guard condition() == false else { return }
            try? await Task.sleep(for: .milliseconds(5))
        }
        XCTFail("조건을 만족하지 못했습니다", file: file, line: line)
    }
}
