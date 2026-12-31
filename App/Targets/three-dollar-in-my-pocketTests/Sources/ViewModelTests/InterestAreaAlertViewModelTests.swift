import Combine
import XCTest

import Common
import Model
import Networking
@testable import MyPage

@MainActor
final class InterestAreaAlertViewModelTests: XCTestCase {
    private typealias ViewData = InterestAreaAlertViewData

    private var cancellables = Set<AnyCancellable>()
    private let location = LocationResponse(latitude: 37.5006, longitude: 127.0364)
    private let maxCountError = InterestAreaFixture.serverError(
        "forbidden_max_interest_area_count",
        message: "관심 지역 개수가 최대 한도에 도달했어요"
    )

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    func test_TH1781_TC8_알림받기를누르면_고른위치와반경과간식으로저장하고_완료를알린다() async throws {
        let repository = MockInterestAreaRepository()
        repository.fetchInterestAreasResults = [.success(try InterestAreaFixture.page([]))]
        repository.saveInterestAreaResults = [.success(InterestAreaFixture.area(id: "new"))]
        let viewModel = try await makeLoadedViewModel(repository: repository)
        let recorder = Recorder(viewModel)

        viewModel.input.didTapSnackChip.send(.category(id: "HOTTEOK"))
        viewModel.input.didTapRadius.send(2000)
        viewModel.input.didTapSave.send(())

        await waitUntil { recorder.savedIds.isEmpty == false }
        XCTAssertEqual(repository.saveInterestAreaInputs, [SaveInterestAreaInput(
            name: nil,
            location: .init(latitude: 37.5006, longitude: 127.0364),
            radiusMeters: 2000,
            targets: [.store(categoryIds: ["HOTTEOK"])]
        )])
        XCTAssertEqual(recorder.savedIds, ["new"])
        XCTAssertEqual(recorder.dismissCount, 1)
        XCTAssertEqual(repository.deletedInterestAreaIds, [])
    }

    func test_TH1781_TC9_반경을2km로바꾸면_설명의숫자도2km로바뀐다() async throws {
        let repository = MockInterestAreaRepository()
        repository.fetchInterestAreasResults = [.success(try InterestAreaFixture.page([]))]
        let viewModel = try await makeLoadedViewModel(repository: repository)
        let before = viewModel.output.viewData.value.description

        viewModel.input.didTapRadius.send(2000)

        XCTAssertTrue(before.contains("1km"))
        XCTAssertTrue(viewModel.output.viewData.value.description.contains("2km"))
    }

    func test_TH1781_TC9_1km나2km가아닌반경으로저장된지역을수정하면_그값도선택된채로보인다() async throws {
        let repository = MockInterestAreaRepository()
        let area = InterestAreaFixture.area(id: "old", radiusMeters: 1500)
        repository.fetchInterestAreasResults = [.success(try InterestAreaFixture.page([area]))]

        let viewModel = try await makeLoadedViewModel(repository: repository, mode: .edit(area))

        let chips = viewModel.output.viewData.value.radiusChips
        XCTAssertEqual(chips.map(\.meters), [1000, 1500, 2000])
        XCTAssertEqual(chips.map(\.isSelected), [false, true, false])
    }

    func test_TH1781_TC10_같은동에등록한지역이있으면_바뀐다고안내하고_별칭을유지해저장한다() async throws {
        let repository = MockInterestAreaRepository()
        let area = InterestAreaFixture.area(id: "old", name: "회사", address: "서울특별시 강남구 역삼동")
        repository.fetchInterestAreasResults = [
            .success(try InterestAreaFixture.page([InterestAreaFixture.area(id: "other")], nextCursor: "next")),
            .success(try InterestAreaFixture.page([area]))
        ]
        repository.saveInterestAreaResults = [.success(area)]
        let viewModel = try await makeLoadedViewModel(repository: repository)
        let recorder = Recorder(viewModel)
        let notices = viewModel.output.viewData.value.notices

        viewModel.input.didTapSave.send(())

        await waitUntil { recorder.savedIds.isEmpty == false }
        XCTAssertEqual(notices, [.sameArea(neighborhood: "역삼동")])
        XCTAssertEqual(repository.fetchInterestAreasInputs.map(\.cursor), [nil, "next"])
        XCTAssertEqual(repository.saveInterestAreaInputs.first?.name, "회사")
    }

    func test_TH1781_TC10_이름이앞부분만같은다른동이면_안내하지않는다() async throws {
        let repository = MockInterestAreaRepository()
        let area = InterestAreaFixture.area(id: "old", address: "서울특별시 강남구 역삼")
        repository.fetchInterestAreasResults = [.success(try InterestAreaFixture.page([area]))]

        let viewModel = try await makeLoadedViewModel(repository: repository)

        XCTAssertEqual(viewModel.output.viewData.value.notices, [])
    }

    func test_TH1781_TC11_저장이403이면_서버문구를보여주고_완료로처리하지않는다() async throws {
        let repository = MockInterestAreaRepository()
        repository.fetchInterestAreasResults = [.success(try InterestAreaFixture.page([]))]
        repository.saveInterestAreaResults = [.failure(maxCountError)]
        let viewModel = try await makeLoadedViewModel(repository: repository)
        let recorder = Recorder(viewModel)

        viewModel.input.didTapSave.send(())

        await waitUntil { recorder.errorMessages.isEmpty == false }
        XCTAssertEqual(recorder.errorMessages, ["관심 지역 개수가 최대 한도에 도달했어요"])
        XCTAssertEqual(recorder.savedIds, [])
        XCTAssertEqual(recorder.dismissCount, 0)
        XCTAssertTrue(viewModel.output.viewData.value.isButtonEnabled)
    }

    func test_TH1781_TC12_수정에서다른동으로옮기면_저장한뒤기존지역을지운다() async throws {
        let repository = MockInterestAreaRepository()
        let area = InterestAreaFixture.area(id: "old", name: "집", categoryIds: ["HOTTEOK"])
        repository.fetchInterestAreasResults = [.success(try InterestAreaFixture.page([area]))]
        repository.saveInterestAreaResults = [.success(InterestAreaFixture.area(id: "moved"))]
        repository.deleteInterestAreaResult = .success("OK")
        let viewModel = try await makeLoadedViewModel(repository: repository, mode: .edit(area))
        let recorder = Recorder(viewModel)

        viewModel.input.didSelectLocation.send(location)
        await waitUntil { viewModel.output.viewData.value.isButtonEnabled }
        viewModel.input.didTapSave.send(())

        await waitUntil { recorder.savedIds.isEmpty == false }
        XCTAssertEqual(repository.saveInterestAreaInputs.first?.name, "집")
        XCTAssertEqual(repository.saveInterestAreaInputs.first?.targets, [.store(categoryIds: ["HOTTEOK"])])
        XCTAssertEqual(repository.deletedInterestAreaIds, ["old"])
        XCTAssertEqual(recorder.removedIds, ["old"])
        XCTAssertEqual(recorder.savedIds, ["moved"])
    }

    func test_TH1781_TC12_수정에서같은동에저장하면_기존지역을지우지않는다() async throws {
        let repository = MockInterestAreaRepository()
        let area = InterestAreaFixture.area(id: "old")
        repository.fetchInterestAreasResults = [.success(try InterestAreaFixture.page([area]))]
        repository.saveInterestAreaResults = [.success(area)]
        let viewModel = try await makeLoadedViewModel(repository: repository, mode: .edit(area))
        let recorder = Recorder(viewModel)

        viewModel.input.didTapSave.send(())

        await waitUntil { recorder.savedIds.isEmpty == false }
        XCTAssertEqual(repository.deletedInterestAreaIds, [])
    }

    func test_TH1781_TC13_상한인상태에서다른동으로옮기면_기존지역을지우고다시저장한다() async throws {
        let repository = MockInterestAreaRepository()
        let area = InterestAreaFixture.area(id: "old")
        repository.fetchInterestAreasResults = [.success(try InterestAreaFixture.page([area]))]
        repository.saveInterestAreaResults = [.failure(maxCountError), .success(InterestAreaFixture.area(id: "moved"))]
        repository.deleteInterestAreaResult = .success("OK")
        let viewModel = try await makeLoadedViewModel(repository: repository, mode: .edit(area))
        let recorder = Recorder(viewModel)

        viewModel.input.didTapSave.send(())

        await waitUntil { recorder.savedIds.isEmpty == false }
        XCTAssertEqual(repository.saveInterestAreaInputs.count, 2)
        XCTAssertEqual(repository.deletedInterestAreaIds, ["old"])
        XCTAssertEqual(recorder.errorMessages, [])
    }

    func test_TH1781_TC13_상한에서다시저장하기에실패하면_원래지역을되살리고_에러를보여준다() async throws {
        let repository = MockInterestAreaRepository()
        let area = InterestAreaFixture.area(id: "old", name: "집", radiusMeters: 2000, categoryIds: ["HOTTEOK"])
        repository.fetchInterestAreasResults = [.success(try InterestAreaFixture.page([area]))]
        repository.saveInterestAreaResults = [
            .failure(maxCountError),
            .failure(InterestAreaFixture.serverError("too_many_requests", message: "잠시 후 다시 시도해주세요")),
            .success(InterestAreaFixture.area(id: "restored", name: "집"))
        ]
        repository.deleteInterestAreaResult = .success("OK")
        let viewModel = try await makeLoadedViewModel(repository: repository, mode: .edit(area))
        let recorder = Recorder(viewModel)
        viewModel.input.didTapRadius.send(1000)

        viewModel.input.didTapSave.send(())

        await waitUntil { recorder.errorMessages.isEmpty == false }
        XCTAssertEqual(recorder.errorMessages, ["잠시 후 다시 시도해주세요"])
        XCTAssertEqual(recorder.restoredIds, ["restored"])
        XCTAssertEqual(recorder.savedIds, [])
        XCTAssertEqual(repository.saveInterestAreaInputs.last, SaveInterestAreaInput(
            name: "집",
            location: .init(latitude: 37.4979, longitude: 127.0276),
            radiusMeters: 2000,
            targets: [.store(categoryIds: ["HOTTEOK"])]
        ))
    }

    func test_TH1781_TC14_비로그인이면_저장대신로그인을띄우고_로그인하면고른값을유지한다() async throws {
        let repository = MockInterestAreaRepository()
        repository.fetchInterestAreasResults = [.success(try InterestAreaFixture.page([]))]
        let preference = Preference(name: "InterestAreaAlertViewModelTests-anonymous")
        preference.isAnonymousUser = true
        let viewModel = try await makeLoadedViewModel(repository: repository, preference: preference)
        let recorder = Recorder(viewModel)
        let signedOutNotices = viewModel.output.viewData.value.notices
        viewModel.input.didTapRadius.send(2000)

        viewModel.input.didTapSave.send(())
        viewModel.input.didSignin.send(())

        await waitUntil { viewModel.output.viewData.value.isButtonEnabled }
        XCTAssertEqual(signedOutNotices, [.signin])
        XCTAssertEqual(recorder.signinCount, 1)
        XCTAssertEqual(recorder.didSigninCount, 1)
        XCTAssertEqual(repository.saveInterestAreaInputs, [])
        XCTAssertEqual(viewModel.output.viewData.value.radiusMeters, 2000)
        XCTAssertEqual(viewModel.output.viewData.value.notices, [])
    }

    func test_TH1781_TC15_푸시가꺼져있으면_설정으로보내고_켜고돌아오면저장한다() async throws {
        let repository = MockInterestAreaRepository()
        repository.fetchInterestAreasResults = [.success(try InterestAreaFixture.page([]))]
        repository.saveInterestAreaResults = [.success(InterestAreaFixture.area(id: "new"))]
        let push = MockPushPermissionProvider(permission: .denied)
        let viewModel = try await makeLoadedViewModel(repository: repository, push: push)
        let recorder = Recorder(viewModel)
        let notices = viewModel.output.viewData.value.notices

        viewModel.input.didTapSave.send(())
        XCTAssertEqual(recorder.openSettingCount, 1)
        XCTAssertEqual(repository.saveInterestAreaInputs, [])
        push.permission = .granted
        viewModel.input.didBecomeActive.send(())

        await waitUntil { recorder.savedIds.isEmpty == false }
        XCTAssertEqual(notices, [.pushDenied])
        XCTAssertEqual(repository.saveInterestAreaInputs.count, 1)
    }

    func test_TH1781_TC15_푸시를묻기전이면_권한을요청하고_거절하면저장하지않는다() async throws {
        let repository = MockInterestAreaRepository()
        repository.fetchInterestAreasResults = [.success(try InterestAreaFixture.page([]))]
        let push = MockPushPermissionProvider(permission: .notDetermined, requestResult: .denied)
        let viewModel = try await makeLoadedViewModel(repository: repository, push: push)

        viewModel.input.didTapSave.send(())

        await waitUntil { viewModel.output.viewData.value.notices == [.pushDenied] }
        XCTAssertEqual(push.requestCallCount, 1)
        XCTAssertEqual(repository.saveInterestAreaInputs, [])
    }

    private func makeLoadedViewModel(
        repository: MockInterestAreaRepository,
        mode: InterestAreaAlertViewModel.Mode? = nil,
        push: MockPushPermissionProvider = MockPushPermissionProvider(),
        preference: Preference = Preference(name: "InterestAreaAlertViewModelTests")
    ) async throws -> InterestAreaAlertViewModel {
        let categoryRepository = MockCategoryRepository()
        categoryRepository.fetchCategoriesResult = .success(
            try InterestAreaFixture.categories([("BUNGEOPPANG", "붕어빵"), ("HOTTEOK", "호떡"), ("GUKHWAPPANG", "국화빵")])
        )
        let mapRepository = MockMapRepository()
        mapRepository.getAddressFromLocationResult = .success("서울특별시 강남구 역삼동 823")
        let viewModel = InterestAreaAlertViewModel(
            config: .init(mode: mode ?? .create(location)),
            dependency: .init(
                interestAreaRepository: repository,
                categoryRepository: categoryRepository,
                mapRepository: mapRepository,
                pushPermissionProvider: push,
                preference: preference
            )
        )
        viewModel.input.viewDidLoad.send(())
        await waitUntil {
            let viewData = viewModel.output.viewData.value
            return viewData.isButtonEnabled && viewData.snackChips.count > 2
        }
        for _ in 0..<20 {
            await Task.yield()
        }
        return viewModel
    }
}

private final class Recorder {
    private(set) var savedIds: [String] = []
    private(set) var removedIds: [String] = []
    private(set) var restoredIds: [String] = []
    private(set) var errorMessages: [String?] = []
    private(set) var dismissCount = 0
    private(set) var signinCount = 0
    private(set) var openSettingCount = 0
    private(set) var didSigninCount = 0
    private var cancellables = Set<AnyCancellable>()

    init(_ viewModel: InterestAreaAlertViewModel) {
        viewModel.output.saved.sink { [weak self] in self?.savedIds.append($0.interestAreaId) }.store(in: &cancellables)
        viewModel.output.removed.sink { [weak self] in self?.removedIds.append($0) }.store(in: &cancellables)
        viewModel.output.restored.sink { [weak self] in self?.restoredIds.append($0.interestAreaId) }.store(in: &cancellables)
        viewModel.output.didSignin.sink { [weak self] in self?.didSigninCount += 1 }.store(in: &cancellables)
        viewModel.output.route.sink { [weak self] in self?.record($0) }.store(in: &cancellables)
    }

    private func record(_ route: InterestAreaAlertViewModel.Route) {
        switch route {
        case .dismiss:
            dismissCount += 1
        case .presentSignin:
            signinCount += 1
        case .openAppSetting:
            openSettingCount += 1
        case .showErrorAlert(let error):
            guard case .errorContainer(let container) = error as? NetworkError else { return }
            errorMessages.append(container.message)
        default:
            break
        }
    }
}
