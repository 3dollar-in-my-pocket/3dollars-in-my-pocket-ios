import Combine
import XCTest

import Model
@testable import Store

final class BossStorePostListLikeTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    func test_TH1715_TC1_좋아요한소식의좋아요를누르면_빈스티커로요청해좋아요를취소한다() throws {
        let repository = MockStoreRepository()
        repository.fetchNewPostsResult = .success(try makePostsResponse(likeCount: 3, reactedByMe: true))
        repository.togglePostStickerResult = .success("")
        let viewModel = try makeLoadedViewModel(repository: repository)

        let sticker = try tapLikeAndWaitUpdate(viewModel: viewModel)

        XCTAssertEqual(repository.togglePostStickerArguments.map(\.stickerIds), [[]])
        XCTAssertFalse(sticker.reactedByMe)
        XCTAssertEqual(sticker.count, 2)
    }

    func test_TH1715_TC2_좋아요하지않은소식의좋아요를누르면_LIKE스티커로요청한다() throws {
        let repository = MockStoreRepository()
        repository.fetchNewPostsResult = .success(try makePostsResponse(likeCount: 2, reactedByMe: false))
        repository.togglePostStickerResult = .success("")
        let viewModel = try makeLoadedViewModel(repository: repository)

        let sticker = try tapLikeAndWaitUpdate(viewModel: viewModel)

        XCTAssertEqual(repository.togglePostStickerArguments.map(\.stickerIds), [["LIKE"]])
        XCTAssertTrue(sticker.reactedByMe)
        XCTAssertEqual(sticker.count, 3)
    }

    func test_TH1715_TC3_좋아요후다시누르면_두번째요청은빈스티커로보낸다() throws {
        let repository = MockStoreRepository()
        repository.fetchNewPostsResult = .success(try makePostsResponse(likeCount: 2, reactedByMe: false))
        repository.togglePostStickerResult = .success("")
        let viewModel = try makeLoadedViewModel(repository: repository)

        _ = try tapLikeAndWaitUpdate(viewModel: viewModel)
        let sticker = try tapLikeAndWaitUpdate(viewModel: viewModel)

        XCTAssertEqual(repository.togglePostStickerArguments.map(\.stickerIds), [["LIKE"], []])
        XCTAssertFalse(sticker.reactedByMe)
        XCTAssertEqual(sticker.count, 2)
    }

    private func makeLoadedViewModel(repository: MockStoreRepository) throws -> BossStorePostListViewModel {
        let viewModel = BossStorePostListViewModel(
            config: .init(storeId: "120009"),
            dependency: .init(storeRepository: repository)
        )
        let loadExpectation = expectation(description: "posts loaded")
        viewModel.output.sectionItems
            .dropFirst()
            .first()
            .sink { _ in loadExpectation.fulfill() }
            .store(in: &cancellables)

        viewModel.input.loadTrigger.send(())

        wait(for: [loadExpectation], timeout: 1)
        return viewModel
    }

    private func tapLikeAndWaitUpdate(viewModel: BossStorePostListViewModel) throws -> StickerResponse {
        let updateExpectation = expectation(description: "posts updated")
        var updatedItems: [BossStorePostListCellViewModel] = []
        viewModel.output.sectionItems
            .dropFirst()
            .first()
            .sink {
                updatedItems = $0
                updateExpectation.fulfill()
            }
            .store(in: &cancellables)

        try XCTUnwrap(viewModel.output.sectionItems.value.first).input.didTapLike.send(())

        wait(for: [updateExpectation], timeout: 1)
        return try XCTUnwrap(updatedItems.first?.output.data.stickers.first)
    }

    private func makePostsResponse(likeCount: Int, reactedByMe: Bool) throws -> ContentsWithCursorResponse<PostWithStoreResponse> {
        let json = """
        {
          "contents": [
            {
              "postId": "18741375",
              "body": "test",
              "sections": [
                { "url": "https://example.com/post.png", "ratio": 0.76, "sectionType": "IMAGE" }
              ],
              "isOwner": false,
              "store": {
                "storeType": "BOSS_STORE",
                "storeId": "120009",
                "isOwner": false,
                "storeName": "뽀미네 두쫀쿠 붕어빵",
                "categories": [],
                "isDeleted": false,
                "activitiesStatus": "RECENT_ACTIVITY"
              },
              "stickers": [
                { "stickerId": "LIKE", "emoji": "", "count": \(likeCount), "reactedByMe": \(reactedByMe) }
              ],
              "createdAt": "2026-11-29T10:24:05",
              "updatedAt": "2026-11-29T10:24:05"
            }
          ],
          "cursor": { "nextCursor": null, "hasMore": false }
        }
        """
        return try JSONDecoder().decode(
            ContentsWithCursorResponse<PostWithStoreResponse>.self,
            from: Data(json.utf8)
        )
    }
}
