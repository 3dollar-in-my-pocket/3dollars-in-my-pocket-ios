import Combine
import CoreLocation
import XCTest

import Common
import Log
import Model
import Networking
@testable import Home

@MainActor
final class HomeResearchButtonTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()
    private let movedLocation = CLLocation(latitude: 37.5661, longitude: 126.9783)

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    func test_TH1729_TC1_즐겨찾기를켜면_떠있던재검색버튼을숨긴다() throws {
        let viewModel = try makeViewModelWithMapControl()
        let isHiddenValues = recordIsHiddenResearchButton(of: viewModel)
        viewModel.input.changeMapLocation.send(movedLocation)

        viewModel.mapControlViewModel.input.didTapControl.send(0)

        XCTAssertEqual(isHiddenValues(), [false, true])
    }

    func test_TH1729_TC1_즐겨찾기중에는_지도를움직여도_재검색버튼을노출하지않는다() throws {
        let viewModel = try makeViewModelWithMapControl()
        viewModel.mapControlViewModel.input.didTapControl.send(0)
        let isHiddenValues = recordIsHiddenResearchButton(of: viewModel)

        viewModel.input.changeMapLocation.send(movedLocation)
        viewModel.input.changeMaxDistance.send(1200)

        XCTAssertEqual(isHiddenValues(), [])
    }

    func test_TH1729_TC1_즐겨찾기중에는_현재위치로이동해도_재검색버튼을노출하지않는다() async throws {
        let viewModel = try makeViewModelWithMapControl(
            locationManager: MockLocationManager(getCurrentLocationResult: .success(movedLocation))
        )
        viewModel.mapControlViewModel.input.didTapControl.send(0)
        let isHiddenValues = recordIsHiddenResearchButton(of: viewModel)
        let moved = expectation(description: "moveToCurrentLocation")
        viewModel.output.currentLocationCameraPosition
            .first()
            .sink { _ in moved.fulfill() }
            .store(in: &cancellables)

        viewModel.mapControlViewModel.input.didTapControl.send(1)

        await fulfillment(of: [moved], timeout: 1)
        XCTAssertEqual(isHiddenValues(), [])
    }

    func test_TH1729_TC2_즐겨찾기를끄면_지도를움직일때_재검색버튼을다시노출한다() throws {
        let viewModel = try makeViewModelWithMapControl()
        viewModel.mapControlViewModel.input.didTapControl.send(0)
        viewModel.mapControlViewModel.input.didTapControl.send(0)
        let isHiddenValues = recordIsHiddenResearchButton(of: viewModel)

        viewModel.input.changeMapLocation.send(movedLocation)

        XCTAssertEqual(isHiddenValues(), [false])
    }

    func test_TH1729_TC2_즐겨찾기를켜지않으면_지도를움직일때_재검색버튼을노출한다() throws {
        let viewModel = try makeViewModelWithMapControl()
        let isHiddenValues = recordIsHiddenResearchButton(of: viewModel)

        viewModel.input.changeMapLocation.send(movedLocation)

        XCTAssertEqual(isHiddenValues(), [false])
    }

    private func makeViewModelWithMapControl(
        locationManager: MockLocationManager = MockLocationManager()
    ) throws -> HomeViewModel {
        let response = try FixtureLoader.decode(HomeListSectionResponse.self, from: "HomeListSectionWithFocusBounds")
        let viewModel = HomeViewModel(dependency: .init(
            screenRepository: MockScreenRepository(fetchHomeSectionListResult: .success(response)),
            advertisementRepository: MockAdvertisementRepository(),
            userRepository: MockUserRepository(),
            mapRepository: MockMapRepository(),
            locationManager: locationManager,
            preference: Preference(name: "HomeResearchButtonTests"),
            logManager: MockLogManager()
        ))
        let filterScreen = try FixtureLoader.decode(HomeFilterScreenResponse.self, from: "HomeFilterScreenWithMapControl")
        let mapControlSection = try XCTUnwrap(filterScreen.sections.compactMap { $0 as? HomeMapControlSection }.first)
        viewModel.mapControlViewModel.input.setSection.send(mapControlSection)
        return viewModel
    }

    private func recordIsHiddenResearchButton(of viewModel: HomeViewModel) -> () -> [Bool] {
        var values: [Bool] = []
        viewModel.output.isHiddenResearchButton
            .sink { values.append($0) }
            .store(in: &cancellables)
        return { values }
    }
}
