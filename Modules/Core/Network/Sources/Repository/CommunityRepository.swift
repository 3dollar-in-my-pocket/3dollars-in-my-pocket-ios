import Model

public protocol CommunityRepository {
    func fetchPopularStores(input: FetchPopularStoresInput) async -> Result<ContentsWithCursorResponse<StoreResponse>, Error>
    func fetchPopularStoreNeighborhoods() async -> Result<NeighborhoodsResponse, Error>
    func fetchPollReportReasons(type: FetchPollReportReasonsGroupType) async -> Result<PollReportReasonResponse, Error>
    func reportPoll(pollId: String, input: PollReportCreateRequestInput) async -> Result<String, Error>
    func fetchPolls(input: FetchPollsRequestInput) async -> Result<ContentsWithCursorResponse<PollWithMetaApiResponse>, Error>
    func fetchMyPolls(input: CursorRequestInput) async -> Result<PollListWithUserPollMetaApiResponse, Error>
    func createChoicePoll(pollId: String, input: PollChoiceCreateRequestInput) async -> Result<String, Error>
    func fetchPoll(pollId: String) async -> Result<PollWithMetaApiResponse, Error>
    func fetchUserPollPolicy() async -> Result<PollPolicyApiResponse, Error>
    func fetchPollComments(pollId: String, input: CursorRequestInput) async -> Result<ContentsWithCursorResponse<PollCommentWithUserRecursiveApiResponse>, Error>
    func createPollComment(pollId: String, input: CreatePollCommentRequestInput) async -> Result<IdResponseString, Error>
    func createPoll(input: PollCreateRequestInput) async -> Result<IdResponseString, Error>
    func fetchPollComment(pollId: String, commentId: String) async -> Result<PollCommentWithUserRecursiveApiResponse, Error>
    func deletePollComment(pollId: String, commentId: String) async -> Result<String, Error>
    func reportComment(pollId: String, commentId: String, input: PollCommentReportCreateRequestInput) async -> Result<String, Error>
    func fetchPollCategories() async -> Result<PollCategoryListApiReponse, Error>
    func toggleReviewSticker(pollId: String, commentId: String, input: PollCommentStickerListInput) async -> Result<String?, Error>
}

public struct CommunityRepositoryImpl: CommunityRepository {
    public init() { }

    public func fetchPopularStores(input: FetchPopularStoresInput) async -> Result<ContentsWithCursorResponse<StoreResponse>, Error> {
        let request = CommunityApi.fetchPopularStores(input: input)

        return await NetworkManager.shared.request(requestType: request)
    }

    public func fetchPopularStoreNeighborhoods() async -> Result<NeighborhoodsResponse, Error> {
        let request = CommunityApi.fetchPopularStoreNeighborhoods

        return await NetworkManager.shared.request(requestType: request)
    }

    public func fetchPollReportReasons(type: FetchPollReportReasonsGroupType) async -> Result<PollReportReasonResponse, Error> {
        let request = CommunityApi.fetchPollReportReasons(type: type)
        
        return await NetworkManager.shared.request(requestType: request)
    }

    public func reportPoll(pollId: String, input: PollReportCreateRequestInput) async -> Result<String, Error> {
        let request = CommunityApi.reportPoll(pollId: pollId, input: input)

        return await NetworkManager.shared.request(requestType: request)
    }

    public func fetchPolls(input: FetchPollsRequestInput) async -> Result<ContentsWithCursorResponse<PollWithMetaApiResponse>, Error> {
        let request = CommunityApi.fetchPolls(input: input)

        return await NetworkManager.shared.request(requestType: request)
    }
    
    public func fetchMyPolls(input: CursorRequestInput) async -> Result<PollListWithUserPollMetaApiResponse, Error> {
        let request = CommunityApi.fetchMyPolls(input: input)
        return await NetworkManager.shared.request(requestType: request)
    }

    public func createChoicePoll(pollId: String, input: PollChoiceCreateRequestInput) async -> Result<String, Error> {
        let request = CommunityApi.createChoicePoll(pollId: pollId, input: input)

        return await NetworkManager.shared.request(requestType: request)
    }

    public func fetchPoll(pollId: String) async -> Result<PollWithMetaApiResponse, Error> {
        let request = CommunityApi.fetchPoll(pollId: pollId)

        return await NetworkManager.shared.request(requestType: request)
    }

    public func fetchUserPollPolicy() async -> Result<PollPolicyApiResponse, Error> {
        let request = CommunityApi.fetchUserPollPolicy

        return await NetworkManager.shared.request(requestType: request)
    }

    public func fetchPollComments(pollId: String, input: CursorRequestInput) async -> Result<ContentsWithCursorResponse<PollCommentWithUserRecursiveApiResponse>, Error> {
        let request = CommunityApi.fetchPollComments(pollId: pollId, input: input)

        return await NetworkManager.shared.request(requestType: request)
    }

    public func createPollComment(pollId: String, input: CreatePollCommentRequestInput) async -> Result<IdResponseString, Error> {
        let request = CommunityApi.createPollComment(pollId: pollId, input: input)

        return await NetworkManager.shared.request(requestType: request)
    }

    public func createPoll(input: PollCreateRequestInput) async -> Result<IdResponseString, Error> {
        let request = CommunityApi.createPoll(input: input)

        return await NetworkManager.shared.request(requestType: request)
    }

    public func fetchPollComment(pollId: String, commentId: String) async -> Result<PollCommentWithUserRecursiveApiResponse, Error> {
        let request = CommunityApi.fetchPollComment(pollId: pollId, commentId: commentId)

        return await NetworkManager.shared.request(requestType: request)
    }

    public func deletePollComment(pollId: String, commentId: String) async -> Result<String, Error> {
        let request = CommunityApi.deletePollComment(pollId: pollId, commentId: commentId)

        return await NetworkManager.shared.request(requestType: request)
    }

    public func reportComment(pollId: String, commentId: String, input: PollCommentReportCreateRequestInput) async -> Result<String, Error> {
        let request = CommunityApi.reportComment(pollId: pollId, commentId: commentId, input: input)

        return await NetworkManager.shared.request(requestType: request)
    }
    
    public func fetchPollCategories() async -> Result<PollCategoryListApiReponse, Error> {
        let request = CommunityApi.fetchPollCategories
        
        return await NetworkManager.shared.request(requestType: request)
    }
    
    public func toggleReviewSticker(pollId: String, commentId: String, input: PollCommentStickerListInput) async -> Result<String?, Error> {
        let request = CommunityApi.toggleReviewSticker(pollId: pollId, commentId: commentId, input: input)
        
        return await NetworkManager.shared.request(requestType: request)
    }
}
