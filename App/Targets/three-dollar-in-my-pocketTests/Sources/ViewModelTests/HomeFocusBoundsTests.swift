import Combine
import CoreLocation
import XCTest

import Common
import Log
import Model
import Networking
@testable import Home

@MainActor
final class HomeFocusBoundsTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    func test_TH1683_TC4_즐겨찾기필터를켜면_첫응답의focusBounds로_지도를한번맞춘다() async throws {
        let screenRepository = try makeScreenRepository()
        let viewModel = try makeViewModelWithMapControl(screenRepository: screenRepository)
        let focusBoundsCount = countFocusBounds(of: viewModel)

        await waitForFetch(of: viewModel) { viewModel.mapControlViewModel.input.didTapControl.send(0) }

        XCTAssertEqual(focusBoundsCount(), 1)
    }

    func test_TH1729_TC3_즐겨찾기중_필터를바꾸면_다시조회하고_응답의focusBounds로_지도를다시맞춘다() async throws {
        let screenRepository = try makeScreenRepository()
        let viewModel = try makeViewModelWithMapControl(screenRepository: screenRepository)
        let focusBoundsCount = countFocusBounds(of: viewModel)
        await waitForFetch(of: viewModel) { viewModel.mapControlViewModel.input.didTapControl.send(0) }
        let fetchCountAfterFavoriteOn = screenRepository.fetchHomeSectionListInputs.count

        await waitForFetch(of: viewModel) { viewModel.input.onTapOnlyRecentActivity.send(()) }

        XCTAssertEqual(screenRepository.fetchHomeSectionListInputs.count, fetchCountAfterFavoriteOn + 1)
        XCTAssertEqual(focusBoundsCount(), 2)
    }

    func test_TH1729_TC3_재검색응답에도_focusBounds가있으면_지도를맞춘다() async throws {
        let screenRepository = try makeScreenRepository()
        let viewModel = try makeViewModelWithMapControl(screenRepository: screenRepository)
        let focusBoundsCount = countFocusBounds(of: viewModel)
        await waitForFetch(of: viewModel) { viewModel.mapControlViewModel.input.didTapControl.send(0) }

        await waitForFetch(of: viewModel) { viewModel.input.onTapResearch.send(()) }

        XCTAssertEqual(focusBoundsCount(), 2)
    }

    func test_TH1683_TC7_지도를맞춘위치가_다음재검색의조회위치와반경이된다() async throws {
        let screenRepository = try makeScreenRepository()
        let viewModel = try makeViewModelWithMapControl(screenRepository: screenRepository)
        await waitForFetch(of: viewModel) { viewModel.mapControlViewModel.input.didTapControl.send(0) }
        let fittedLocation = CLLocation(latitude: 37.5661, longitude: 126.9783)
        viewModel.input.didFitFocusBounds.send((location: fittedLocation, maxDistance: 1200))

        await waitForFetch(of: viewModel) { viewModel.input.onTapResearch.send(()) }

        let input = try XCTUnwrap(screenRepository.fetchHomeSectionListInputs.last)
        XCTAssertEqual(input.mapLatitude, 37.5661, accuracy: 0.0001)
        XCTAssertEqual(input.mapLongitude, 126.9783, accuracy: 0.0001)
        XCTAssertEqual(input.distanceM, 1200)
    }

    private func makeScreenRepository() throws -> MockScreenRepository {
        let response = try FixtureLoader.decode(HomeListSectionResponse.self, from: "HomeListSectionWithFocusBounds")
        return MockScreenRepository(fetchHomeSectionListResult: .success(response))
    }

    private func makeViewModelWithMapControl(screenRepository: MockScreenRepository) throws -> HomeViewModel {
        let viewModel = HomeViewModel(dependency: .init(
            screenRepository: screenRepository,
            advertisementRepository: MockAdvertisementRepository(),
            userRepository: MockUserRepository(),
            mapRepository: MockMapRepository(),
            locationManager: MockLocationManager(),
            preference: Preference(name: "HomeFocusBoundsTests"),
            logManager: MockLogManager()
        ))
        let filterScreen = try FixtureLoader.decode(HomeFilterScreenResponse.self, from: "HomeFilterScreenWithMapControl")
        let mapControlSection = try XCTUnwrap(filterScreen.sections.compactMap { $0 as? HomeMapControlSection }.first)
        viewModel.mapControlViewModel.input.setSection.send(mapControlSection)
        return viewModel
    }

    private func countFocusBounds(of viewModel: HomeViewModel) -> () -> Int {
        var count = 0
        viewModel.output.focusBounds
            .sink { _ in count += 1 }
            .store(in: &cancellables)
        return { count }
    }

    private func waitForFetch(of viewModel: HomeViewModel, trigger: () -> Void) async {
        let fetched = expectation(description: "fetch")
        viewModel.output.bottomSheetCardsReplaced
            .first()
            .sink { _ in fetched.fulfill() }
            .store(in: &cancellables)

        trigger()

        await fulfillment(of: [fetched], timeout: 1)
    }
}
