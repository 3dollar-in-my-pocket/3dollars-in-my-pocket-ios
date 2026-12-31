import UserNotifications

enum PushPermission {
    case granted
    case denied
    case notDetermined
}

protocol PushPermissionProvider {
    func currentPermission() async -> PushPermission
    func requestPermission() async -> PushPermission
}

struct SystemPushPermissionProvider: PushPermissionProvider {
    func currentPermission() async -> PushPermission {
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .denied:
            return .denied
        case .notDetermined:
            return .notDetermined
        default:
            return .granted
        }
    }

    func requestPermission() async -> PushPermission {
        let isGranted = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])
        return isGranted == true ? .granted : .denied
    }
}
