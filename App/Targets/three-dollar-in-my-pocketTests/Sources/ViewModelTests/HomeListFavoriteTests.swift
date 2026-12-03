import Combine
import UIKit
import XCTest

import Log
import Model
@testable import Home

@MainActor
final class HomeListFavoriteTests: XCTestCase {
    private typealias Layout = HomeListStoreCell.Layout

    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    private func makeItems() throws -> [HomeSectionItem] {
        let response = try FixtureLoader.decode(HomeListSectionResponse.self, from: "HomeListSectionWithFavorite")
        return response.cards
    }

    private func makeCards() throws -> [HomeListBasicCardResponse] {
        return try makeItems().compactMap(\.basicCard)
    }

    private func makeViewModel(
        storeRepository: MockStoreRepository,
        logManager: MockLogManager = MockLogManager()
    ) -> HomeListViewModel {
        return HomeListViewModel(dependency: .init(
            screenRepository: MockScreenRepository(),
            storeRepository: storeRepository,
            logManager: logManager
        ))
    }

    private func waitUntilRequestFinished(_ storeRepository: MockStoreRepository) async {
        while storeRepository.saveStoreArguments.isEmpty {
            await Task.yield()
        }
        for _ in 0..<10 {
            await Task.yield()
        }
    }

    // MARK: TC-1, TC-11 — 버튼 노출과 가게명 줄 높이

    func test_TH1588_TC1_가게정보가있는카드는_찜버튼을노출하고_가게명줄높이가32다() throws {
        // Given
        let card = try XCTUnwrap(makeCards().first)

        // When
        let hasButton = Layout.hasFavoriteButton(card)
        let headerHeight = Layout.headerRowHeight(response: card)

        // Then
        XCTAssertTrue(hasButton)
        XCTAssertEqual(headerHeight, Layout.favoriteButtonSize)
    }

    func test_TH1588_TC11_가게id가없는카드는_찜버튼을숨기고_가게명줄높이가기존과같다() throws {
        // Given
        let cards = try makeCards()
        let card = try XCTUnwrap(cards.count > 2 ? cards[2] : nil)

        // When
        let hasButton = Layout.hasFavoriteButton(card)
        let headerHeight = Layout.headerRowHeight(response: card)

        // Then
        XCTAssertFalse(hasButton)
        XCTAssertEqual(headerHeight, Layout.headerHeight)
    }

    // MARK: TC-9 — 긴 가게명

    func test_TH1588_TC9_가게명이길면_말줄임되고_찜버튼은오른쪽끝에그대로있다() throws {
        // Given
        let cards = try makeCards()
        let card = try XCTUnwrap(cards.last)
        let width: CGFloat = 375
        let cell = HomeListStoreCell(frame: CGRect(
            x: 0,
            y: 0,
            width: width,
            height: Layout.height(response: card, cellWidth: width)
        ))

        // When
        cell.bind(card, isFavorited: false)
        cell.layoutIfNeeded()

        // Then
        let subviews = allSubviews(of: cell.contentView)
        let button = try XCTUnwrap(subviews.compactMap { $0 as? UIButton }
            .first { $0.accessibilityLabel == HomeStrings.HomeList.favoriteButton })
        let titleLabel = try XCTUnwrap(subviews.compactMap { $0 as? UILabel }
            .first { ($0.attributedText?.string ?? $0.text ?? "").contains("원조 팥붕") })
        let buttonFrame = button.convert(button.bounds, to: cell.contentView)
        let titleFrame = titleLabel.convert(titleLabel.bounds, to: cell.contentView)

        XCTAssertEqual(buttonFrame.size, CGSize(width: Layout.favoriteButtonSize, height: Layout.favoriteButtonSize))
        XCTAssertEqual(buttonFrame.maxX, width - Layout.headerTrailingInset, accuracy: 0.5)
        XCTAssertLessThanOrEqual(titleFrame.maxX, buttonFrame.minX - 4 + 0.5)
        XCTAssertGreaterThan(titleLabel.intrinsicContentSize.width, titleFrame.width)
    }

    private func allSubviews(of view: UIView) -> [UIView] {
        return view.subviews + view.subviews.flatMap { allSubviews(of: $0) }
    }

    // MARK: TC-2 — 초기 찜 상태

    func test_TH1588_TC2_서버isSubscriber값으로_초기찜상태를보여준다() throws {
        // Given
        let items = try makeItems()
        let cards = items.compactMap(\.basicCard)
        let viewModel = makeViewModel(storeRepository: MockStoreRepository())

        // When
        viewModel.input.updateCards.send(items)

        // Then
        XCTAssertFalse(viewModel.sectionViewModel.isFavorited(cards[0]))
        XCTAssertTrue(viewModel.sectionViewModel.isFavorited(cards[1]))
        XCTAssertFalse(viewModel.sectionViewModel.isFavorited(cards[2]))
    }

    // MARK: TC-3, TC-4 — 등록·해제

    func test_TH1588_TC3_찜하지않은카드를탭하면_찜등록후_상태와토스트를갱신한다() async throws {
        // Given
        let items = try makeItems()
        let cards = items.compactMap(\.basicCard)
        let storeRepository = MockStoreRepository()
        storeRepository.saveStoreResult = .success("")
        let viewModel = makeViewModel(storeRepository: storeRepository)
        viewModel.input.updateCards.send(items)
        let updated = expectation(description: "favoriteUpdated")
        var updatedStoreId: String?
        var toastMessage: String?
        viewModel.sectionViewModel.output.favoriteChanged
            .sink { updatedStoreId = $0.storeId; updated.fulfill() }
            .store(in: &cancellables)
        viewModel.output.toast
            .sink { toastMessage = $0 }
            .store(in: &cancellables)

        // When
        viewModel.sectionViewModel.input.action.send(.didTapFavorite(cardId: cards[0].cardId))
        await fulfillment(of: [updated], timeout: 5)

        // Then
        XCTAssertEqual(storeRepository.saveStoreArguments.map(\.storeId), ["120027"])
        XCTAssertEqual(storeRepository.saveStoreArguments.map(\.isDelete), [false])
        XCTAssertEqual(updatedStoreId, cards[0].additionalInfos?.storeId)
        XCTAssertTrue(viewModel.sectionViewModel.isFavorited(cards[0]))
        XCTAssertEqual(toastMessage, HomeStrings.HomeList.Toast.addFavorite)
    }

    func test_TH1588_TC4_찜한카드를탭하면_찜해제후_상태와토스트를갱신한다() async throws {
        // Given
        let items = try makeItems()
        let cards = items.compactMap(\.basicCard)
        let storeRepository = MockStoreRepository()
        storeRepository.saveStoreResult = .success("")
        let viewModel = makeViewModel(storeRepository: storeRepository)
        viewModel.input.updateCards.send(items)
        let updated = expectation(description: "favoriteUpdated")
        var toastMessage: String?
        viewModel.sectionViewModel.output.favoriteChanged
            .sink { _ in updated.fulfill() }
            .store(in: &cancellables)
        viewModel.output.toast
            .sink { toastMessage = $0 }
            .store(in: &cancellables)

        // When
        viewModel.sectionViewModel.input.action.send(.didTapFavorite(cardId: cards[1].cardId))
        await fulfillment(of: [updated], timeout: 5)

        // Then
        XCTAssertEqual(storeRepository.saveStoreArguments.map(\.storeId), ["120009"])
        XCTAssertEqual(storeRepository.saveStoreArguments.map(\.isDelete), [true])
        XCTAssertFalse(viewModel.sectionViewModel.isFavorited(cards[1]))
        XCTAssertEqual(toastMessage, HomeStrings.HomeList.Toast.removeFavorite)
    }

    // MARK: TC-6 — 클릭 로그

    func test_TH1588_TC6_찜버튼을탭하면_클릭로그가한건전송된다() throws {
        // Given
        let items = try makeItems()
        let cards = items.compactMap(\.basicCard)
        let logManager = MockLogManager()
        let viewModel = makeViewModel(storeRepository: MockStoreRepository(), logManager: logManager)
        viewModel.input.updateCards.send(items)

        // When
        viewModel.sectionViewModel.input.action.send(.didTapFavorite(cardId: cards[1].cardId))

        // Then
        XCTAssertEqual(logManager.sentEvents.count, 1)
        let event = try XCTUnwrap(logManager.sentEvents.first as? ClickEvent)
        XCTAssertEqual(event.screen, .home)
        XCTAssertEqual(event.parameters["object_type"] as? String, "button")
        XCTAssertEqual(event.parameters["object_id"] as? String, "favorite")
        XCTAssertEqual(event.parameters["store_id"] as? String, "120009")
        XCTAssertEqual(event.parameters["store_type"] as? String, "BOSS_STORE")
        XCTAssertEqual(event.parameters["value"] as? String, "off")
    }

    // MARK: TC-7 — 실패

    func test_TH1588_TC7_찜API가실패하면_상태를바꾸지않고_토스트를띄우지않는다() async throws {
        // Given
        let items = try makeItems()
        let cards = items.compactMap(\.basicCard)
        let storeRepository = MockStoreRepository()
        let viewModel = makeViewModel(storeRepository: storeRepository)
        viewModel.input.updateCards.send(items)
        var updatedCount = 0
        var toastCount = 0
        viewModel.sectionViewModel.output.favoriteChanged
            .sink { _ in updatedCount += 1 }
            .store(in: &cancellables)
        viewModel.output.toast
            .sink { _ in toastCount += 1 }
            .store(in: &cancellables)

        // When
        viewModel.sectionViewModel.input.action.send(.didTapFavorite(cardId: cards[0].cardId))
        await waitUntilRequestFinished(storeRepository)

        // Then
        XCTAssertEqual(storeRepository.saveStoreArguments.count, 1)
        XCTAssertFalse(viewModel.sectionViewModel.isFavorited(cards[0]))
        XCTAssertEqual(updatedCount, 0)
        XCTAssertEqual(toastCount, 0)
    }

    // MARK: TC-8 — 연타

    func test_TH1588_TC8_요청이끝나기전에다시탭하면_요청은한번만나간다() async throws {
        // Given
        let items = try makeItems()
        let cards = items.compactMap(\.basicCard)
        let storeRepository = MockStoreRepository()
        storeRepository.saveStoreResult = .success("")
        let viewModel = makeViewModel(storeRepository: storeRepository)
        viewModel.input.updateCards.send(items)
        let updated = expectation(description: "favoriteUpdated")
        viewModel.sectionViewModel.output.favoriteChanged
            .sink { _ in updated.fulfill() }
            .store(in: &cancellables)

        // When
        viewModel.sectionViewModel.input.action.send(.didTapFavorite(cardId: cards[0].cardId))
        viewModel.sectionViewModel.input.action.send(.didTapFavorite(cardId: cards[0].cardId))
        await fulfillment(of: [updated], timeout: 5)

        // Then
        XCTAssertEqual(storeRepository.saveStoreArguments.count, 1)
        XCTAssertTrue(viewModel.sectionViewModel.isFavorited(cards[0]))
    }

    // MARK: TC-10 — 페이지 추가·목록 교체

    func test_TH1588_TC10_다음페이지가붙어도_바꾼찜상태를유지하고_목록이교체되면_서버값을따른다() async throws {
        // Given
        let items = try makeItems()
        let cards = items.compactMap(\.basicCard)
        let storeRepository = MockStoreRepository()
        storeRepository.saveStoreResult = .success("")
        let viewModel = makeViewModel(storeRepository: storeRepository)
        viewModel.input.updateCards.send(items)
        let updated = expectation(description: "favoriteUpdated")
        viewModel.sectionViewModel.output.favoriteChanged
            .sink { _ in updated.fulfill() }
            .store(in: &cancellables)
        viewModel.sectionViewModel.input.action.send(.didTapFavorite(cardId: cards[0].cardId))
        await fulfillment(of: [updated], timeout: 5)

        // When
        viewModel.input.updateCards.send(items + items)

        // Then
        XCTAssertTrue(viewModel.sectionViewModel.isFavorited(cards[0]))
        XCTAssertTrue(viewModel.sectionViewModel.isFavorited(cards[1]))

        // When
        viewModel.input.didReplaceCards.send(nil)

        // Then
        XCTAssertFalse(viewModel.sectionViewModel.isFavorited(cards[0]))
        XCTAssertTrue(viewModel.sectionViewModel.isFavorited(cards[1]))
    }

    // MARK: TC-13 — 미리보기 시트 찜 동기화

    func test_TH1588_TC13_미리보기시트에서찜이바뀌면_같은가게카드상태가갱신된다() throws {
        // Given
        let items = try makeItems()
        let cards = items.compactMap(\.basicCard)
        let viewModel = makeViewModel(storeRepository: MockStoreRepository())
        viewModel.input.updateCards.send(items)
        var redrawCount = 0
        viewModel.sectionViewModel.output.items
            .dropFirst()
            .sink { _ in redrawCount += 1 }
            .store(in: &cancellables)

        // When
        viewModel.input.updateFavorite.send((storeId: "120027", isFavorited: true))

        // Then
        XCTAssertTrue(viewModel.sectionViewModel.isFavorited(cards[0]))
        XCTAssertEqual(redrawCount, 1)
    }

    func test_TH1588_TC13_미리보기시트가서버와같은찜상태를보내면_카드를다시그리지않는다() throws {
        // Given
        let items = try makeItems()
        let viewModel = makeViewModel(storeRepository: MockStoreRepository())
        viewModel.input.updateCards.send(items)
        var redrawCount = 0
        viewModel.sectionViewModel.output.items
            .dropFirst()
            .sink { _ in redrawCount += 1 }
            .store(in: &cancellables)

        // When
        viewModel.input.updateFavorite.send((storeId: "120027", isFavorited: false))
        viewModel.input.updateFavorite.send((storeId: "120009", isFavorited: true))

        // Then
        XCTAssertEqual(redrawCount, 0)
    }
}
