import Combine

import Common
import Model
import Networking
import Log

final class ReviewTabViewModel: BaseViewModel {
    struct Input {
        let firstLoad = PassthroughSubject<Void, Never>()
    }

    struct Output {
        let screenName: ScreenName = .myReview
        let route = PassthroughSubject<Route, Never>()
        let showErrorAlert = PassthroughSubject<Error, Never>()
    }
    
    struct State {
        
    }

    enum Route {
        case none
    }
    
    struct Config {
        
    }

    let input = Input()
    let output: Output

    private var state = State()
    
    private let config: Config
    private let communityRepository: CommunityRepository
    private let logManager: LogManagerProtocol

    init(
        config: Config,
        communityRepository: CommunityRepository = CommunityRepositoryImpl(),
        logManager: LogManagerProtocol = LogManager.shared
    ) {
        self.config = config
        self.communityRepository = communityRepository
        self.logManager = logManager
        self.output = Output()

        super.init()
    }
}
