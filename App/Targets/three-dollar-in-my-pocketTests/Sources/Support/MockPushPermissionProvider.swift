@testable import MyPage

final class MockPushPermissionProvider: PushPermissionProvider {
    var permission: PushPermission
    var requestResult: PushPermission
    private(set) var requestCallCount = 0

    init(permission: PushPermission = .granted, requestResult: PushPermission = .granted) {
        self.permission = permission
        self.requestResult = requestResult
    }

    func currentPermission() async -> PushPermission {
        permission
    }

    func requestPermission() async -> PushPermission {
        requestCallCount += 1
        permission = requestResult
        return requestResult
    }
}
