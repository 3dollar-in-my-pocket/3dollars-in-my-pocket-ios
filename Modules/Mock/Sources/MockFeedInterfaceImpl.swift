import FeedInterface
import DependencyInjection

public final class MockFeedInterfaceImpl: FeedInterface {
    public static func registerFeedInterface() {
        DIContainer.shared.container.register(FeedInterface.self) { _ in
            return MockFeedInterfaceImpl()
        }
    }
}
