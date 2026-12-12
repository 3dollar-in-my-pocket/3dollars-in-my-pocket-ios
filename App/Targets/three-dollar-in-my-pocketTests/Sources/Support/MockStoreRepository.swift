import Foundation

import Model
import Networking

final class MockStoreRepository: StoreRepository {
    var fetchStoreScreenV2Result: Result<StoreScreenV2Response, Error> = .failure(MockError.notStubbed())
    var reportStoreResult: Result<StoreDeleteResponse, Error> = .failure(MockError.notStubbed())
    var fetchStorePhotosResult: Result<ContentsWithCursorResponse<StoreImageWithApiResponse>, Error> = .failure(MockError.notStubbed())
    var deletePhotoResult: Result<String?, Error> = .failure(MockError.notStubbed())
    var patchStoreResult: Result<UserStoreResponse, Error> = .failure(MockError.notStubbed())
    var createStoreResult: Result<UserStoreResponse, Error> = .failure(MockError.notStubbed())
    var uploadPhotosResult: Result<[StoreImageResponse], Error> = .failure(MockError.notStubbed())
    private(set) var uploadPhotosArguments: [(storeId: Int, photos: [Data])] = []
    private(set) var fetchStoreScreenV2CallCount = 0
    var fetchStoreResult: Result<StoreDetailResponse, Error> = .failure(MockError.notStubbed())
    private(set) var fetchStoreInputs: [FetchStoreInput] = []
    var fetchStorePreviewResult: Result<StorePreviewScreenResponse, Error> = .failure(MockError.notStubbed())
    private(set) var fetchStorePreviewCallCount = 0
    private(set) var reportStoreCallCount = 0
    private(set) var lastReportStoreArguments: (storeId: Int, reportReason: String)?
    var writeReviewResult: Result<StoreReviewWithWriterResponse, Error> = .failure(MockError.notStubbed())
    private(set) var writeReviewInputs: [WriteReviewRequestInput] = []
    var editReviewResult: Result<StoreReviewResponse, Error> = .failure(MockError.notStubbed())
    private(set) var editReviewArguments: [(reviewId: Int, input: EditReviewRequestInput)] = []
    var saveStoreResult: Result<String, Error> = .failure(MockError.notStubbed())
    private(set) var saveStoreArguments: [(storeId: String, isDelete: Bool)] = []
    var fetchNewPostsResult: Result<ContentsWithCursorResponse<PostWithStoreResponse>, Error> = .failure(MockError.notStubbed())
    var togglePostStickerResult: Result<String, Error> = .failure(MockError.notStubbed())
    private(set) var togglePostStickerArguments: [(postId: String, stickerIds: [String])] = []

    init(
        fetchStoreScreenV2Result: Result<StoreScreenV2Response, Error>? = nil,
        reportStoreResult: Result<StoreDeleteResponse, Error>? = nil
    ) {
        if let fetchStoreScreenV2Result {
            self.fetchStoreScreenV2Result = fetchStoreScreenV2Result
        }
        if let reportStoreResult {
            self.reportStoreResult = reportStoreResult
        }
    }

    func fetchStoreScreenV2(input: FetchStoreScreenInput) async -> Result<StoreScreenV2Response, Error> {
        fetchStoreScreenV2CallCount += 1
        return fetchStoreScreenV2Result
    }
    func createStore(input: UserStoreCreateRequestV3, nonceToken: String) async -> Result<UserStoreResponse, Error> { createStoreResult }
    func fetchAroundStores(input: FetchAroundStoreInput) async -> Result<ContentsWithCursorResponse<StoreWithExtraResponse>, Error> { .failure(MockError.notStubbed()) }
    func fetchStoreDetail(input: FetchStoreDetailInput) async -> Result<UserStoreDetailResponse, Error> { .failure(MockError.notStubbed()) }
    func saveStore(storeId: String, isDelete: Bool) async -> Result<String, Error> {
        saveStoreArguments.append((storeId: storeId, isDelete: isDelete))
        return saveStoreResult
    }
    func reportStore(storeId: Int, reportReason: String) async -> Result<StoreDeleteResponse, Error> {
        reportStoreCallCount += 1
        lastReportStoreArguments = (storeId: storeId, reportReason: reportReason)
        return reportStoreResult
    }
    func writeReview(input: WriteReviewRequestInput) async -> Result<StoreReviewWithWriterResponse, Error> {
        writeReviewInputs.append(input)
        return writeReviewResult
    }
    func uploadPhotos(storeId: Int, photos: [Data]) async -> Result<[StoreImageResponse], Error> {
        uploadPhotosArguments.append((storeId, photos))
        return uploadPhotosResult
    }
    func fetchStorePhotos(storeId: Int, cursor: String?) async -> Result<ContentsWithCursorResponse<StoreImageWithApiResponse>, Error> { fetchStorePhotosResult }
    func editReview(reviewId: Int, input: EditReviewRequestInput) async -> Result<StoreReviewResponse, Error> {
        editReviewArguments.append((reviewId, input))
        return editReviewResult
    }
    func deletePhoto(photoId: Int) async -> Result<String?, Error> { deletePhotoResult }
    func fetchNewPosts(storeId: String, cursor: CursorRequestInput) async -> Result<ContentsWithCursorResponse<PostWithStoreResponse>, Error> { fetchNewPostsResult }
    func togglePostSticker(storeId: String, postId: String, input: StoreNewsPostStickersReplaceRequest) async -> Result<String, Error> {
        togglePostStickerArguments.append((postId: postId, stickerIds: input.stickers.map(\.stickerId)))
        return togglePostStickerResult
    }
    func fetchStore(input: FetchStoreInput) async -> Result<StoreDetailResponse, Error> {
        fetchStoreInputs.append(input)
        return fetchStoreResult
    }
    func patchStore(storeId: String, input: UserStorePatchRequestV3) async -> Result<UserStoreResponse, Error> { patchStoreResult }
    func fetchDisplayItems(storeId: Int, itemTypes: [StoreDisplayItemType]) async -> Result<ContentListStoreDisplayResponse, Error> { .failure(MockError.notStubbed()) }
    func recordDisplayItemImpression(storeId: Int, itemTypes: [StoreDisplayItemType]) async -> Result<String?, Error> { .failure(MockError.notStubbed()) }
    func fetchStorePreview(input: FetchStoreScreenInput) async -> Result<StorePreviewScreenResponse, Error> {
        fetchStorePreviewCallCount += 1
        return fetchStorePreviewResult
    }
    func fetchStoreContributorHistories(storeId: Int, cursor: String?) async -> Result<StoreContributorHistoriesSection, Error> { .failure(MockError.notStubbed()) }
}
