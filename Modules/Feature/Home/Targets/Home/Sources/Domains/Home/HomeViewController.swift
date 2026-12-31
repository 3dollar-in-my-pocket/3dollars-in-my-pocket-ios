// swiftlint:disable file_length - 지도·마커·바텀시트 두 패널(HomeList/StorePreview) 을 한 화면에서 조율하는 ViewController
import UIKit
import Combine

import Common
import DesignSystem
import Model
import MyPageInterface
import StoreInterface
import WriteInterface

import NMapsMap
import PanModal
import Log
import Kingfisher
import CombineCocoa
import FloatingPanel

public final class HomeViewController: BaseViewController {
    private enum Layout {
        static let storeDetailExpandStartProgress: CGFloat = 0.02
        static let focusedMarkerZIndexAboveNeighbors = 1
    }

    public override var screenName: ScreenName {
        return viewModel.output.screenName
    }

    public override var extraParameters: [ParameterName: Any]? {
        guard let preset = viewModel.output.preset.value else { return nil }
        return [.preset: preset]
    }

    public var currentAddress: String {
        viewModel.currentAddress
    }

    public var focusedPosition: CLLocation? {
        viewModel.focusedPosition
    }

    private lazy var homeView = HomeView(homeFilterSelectable: viewModel)
    private let viewModel = HomeViewModel()
    private var markersByCardIndex: [Int: NMFMarker] = [:]
    private var markerDataByCardIndex: [Int: HomeListCardMarker] = [:]
    private var focusedMarkerIndex: Int?
    private var storePreviewMarkers: [NMFMarker] = []
    private var storePreviewMarkerData: [HomeListCardMarker] = []
    private var bottomSheetViewController: HomeListViewController?
    private var bottomSheetController: FloatingPanelController?
    private var storePreviewBottomSheet: StorePreviewBottomSheetViewController?
    private var storePreviewBottomSheetController: FloatingPanelController?
    private var isMovingStorePreviewToFull = false
    private var homeListRestoreState: FloatingPanelState?
    private var homeListRestoreContentOffset: CGPoint?
    private var isStorePreviewPresented = false

    private var isFirstLoad = true
    fileprivate let transition = SearchTransition()

    public init() {
        super.init(nibName: nil, bundle: nil)

        tabBarItem = UITabBarItem(
            title: nil,
            image: DesignSystemAsset.Icons.homeSolid.image,
            tag: TabBarTag.home.rawValue
        )
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public static func instance() -> UINavigationController {
        let viewController = HomeViewController()

        let navigationController = UINavigationController(rootViewController: viewController)
        navigationController.isNavigationBarHidden = true
        navigationController.interactivePopGestureRecognizer?.delegate = nil
        return navigationController
    }

    public override func loadView() {
        view = homeView
    }

    public override func viewDidLoad() {
        super.viewDidLoad()
        setupNavigation()
        homeView.mapView.addCameraDelegate(delegate: self)
        installBottomSheet()
        viewModel.input.viewDidLoad.send(())
    }

    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        if isFirstLoad {
            isFirstLoad = false

            viewModel.input.onMapLoad.send(())
        }
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        setStorePreviewPanelHiddenWhileHomeIsCovered(false)
    }

    public override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if let presented = presentedViewController,
           [.custom, .overFullScreen, .overCurrentContext].contains(presented.modalPresentationStyle) {
            return
        }
        setStorePreviewPanelHiddenWhileHomeIsCovered(true)
    }

    private func setStorePreviewPanelHiddenWhileHomeIsCovered(_ isHidden: Bool) {
        storePreviewBottomSheetController?.view.isHidden = isHidden
    }

    public func applyDeepLink(preset: String?, tabId: String?) {
        viewModel.input.applyDeepLink.send(.init(preset: preset, tabId: tabId))
    }

    public func landStoreFromDeepLink(storeId: Int, isExpanded: Bool) {
        viewModel.input.landStoreFromDeepLink.send((storeId: storeId, isExpanded: isExpanded))
    }

    public override func sendPageView() {
        super.sendPageView()

        if isFirstLoad.isNot {
            LogManager.shared.sendEvent(event: CustomEvent(screen: screenName, name: .homeReopen))
        }
    }

    private func setupNavigation() {
        navigationController?.isNavigationBarHidden = true
        navigationController?.interactivePopGestureRecognizer?.delegate = nil
    }

    public override func bindViewModelInput() {
        homeView.addressButton.tap
            .mapVoid
            .subscribe(viewModel.input.onTapSearchAddress)
            .store(in: &cancellables)

        homeView.researchButton
            .controlPublisher(for: .touchUpInside)
            .mapVoid
            .subscribe(viewModel.input.onTapResearch)
            .store(in: &cancellables)

        homeView.mapControlView.didTapButton
            .subscribe(viewModel.mapControlViewModel.input.didTapControl)
            .store(in: &cancellables)

        homeView.homeFilterCollectionView.onLoadFilter = { [weak self] in
            self?.viewModel.input.onLoadFilter.send(())
        }

        homeView.writeButton
            .tapPublisher
            .mapVoid
            .subscribe(viewModel.input.didTapWriteButton)
            .store(in: &cancellables)
    }

    public override func bindViewModelOutput() {
        viewModel.output.preset
            .dropFirst()
            .withUnretained(self)
            .sink { (owner: HomeViewController, _) in
                guard owner.viewIfLoaded?.window != nil else { return }
                LogManager.shared.sendPageView(
                    screen: owner.screenName,
                    type: HomeViewController.self,
                    extraParameters: owner.extraParameters
                )
            }
            .store(in: &cancellables)

        viewModel.mapControlViewModel.output.buttons
            .main
            .withUnretained(self)
            .sink { (owner: HomeViewController, buttons: [HomeMapControlButton]) in
                owner.homeView.mapControlView.bind(buttons: buttons)
            }
            .store(in: &cancellables)

        viewModel.output.address
            .receive(on: DispatchQueue.main)
            .withUnretained(self)
            .sink { owner, address in
                owner.homeView.addressButton.bind(address: address)
            }
            .store(in: &cancellables)

        viewModel.output.isHiddenResearchButton
            .receive(on: DispatchQueue.main)
            .withUnretained(self)
            .sink { owner, isHidden in
                owner.homeView.setHiddenResearchButton(isHidden: isHidden)
            }
            .store(in: &cancellables)

        bindMapOutput()
        bindBottomSheetTabOutput()

        viewModel.output.bottomSheetCards
            .main
            .withUnretained(self)
            .sink { (owner: HomeViewController, cards: [HomeSectionItem]) in
                owner.bottomSheetViewController?.updateCards(cards)
            }
            .store(in: &cancellables)

        viewModel.output.listSectionImpressionLog
            .main
            .withUnretained(self)
            .sink { (owner: HomeViewController, impressionLog: SDImpressionLog) in
                owner.bottomSheetViewController?.updateListSectionImpressionLog(impressionLog)
            }
            .store(in: &cancellables)

        viewModel.output.bottomSheetCardsReplaced
            .main
            .withUnretained(self)
            .sink { (owner: HomeViewController, searchArea: HomeSearchArea?) in
                owner.bottomSheetViewController?.didReplaceCards(searchArea: searchArea)
            }
            .store(in: &cancellables)

        viewModel.output.markerCards
            .main
            .withUnretained(self)
            .sink { (owner: HomeViewController, cards: [HomeListBasicCardResponse]) in
                owner.updateMarkers(cards: cards)
            }
            .store(in: &cancellables)

        viewModel.output.focusMarkerAt
            .main
            .withUnretained(self)
            .sink { (owner: HomeViewController, index: Int) in
                owner.focusMarker(at: index)
            }
            .store(in: &cancellables)

        viewModel.output.scrollBottomSheetToIndex
            .main
            .withUnretained(self)
            .sink { (owner: HomeViewController, index: Int) in
                owner.bottomSheetViewController?.scrollToCard(at: index)
            }
            .store(in: &cancellables)

        viewModel.output.showLoading
            .receive(on: DispatchQueue.main)
            .withUnretained(self)
            .sink { _, isShow in
                LoadingManager.shared.showLoading(isShow: isShow)
            }
            .store(in: &cancellables)

        viewModel.output.route
            .receive(on: DispatchQueue.main)
            .withUnretained(self)
            .sink { (owner: HomeViewController, route) in
                owner.handleRoute(route)
            }
            .store(in: &cancellables)

        viewModel.output.isShowFilterTooltip
            .main
            .withUnretained(self)
            .sink { (owner: HomeViewController, isShow: Bool) in
                owner.homeView.showFilterTooltiop(isShow: isShow)
            }
            .store(in: &cancellables)
    }

    private func bindMapOutput() {
        viewModel.output.cameraPosition
            .receive(on: DispatchQueue.main)
            .withUnretained(self)
            .sink { owner, cameraPosition in
                owner.homeView.moveCamera(
                    location: cameraPosition.0,
                    zoomLevel: cameraPosition.1
                )
            }
            .store(in: &cancellables)

        viewModel.output.currentLocationCameraPosition
            .receive(on: DispatchQueue.main)
            .withUnretained(self)
            .sink { owner, cameraPosition in
                owner.homeView.moveCamera(
                    location: cameraPosition.0,
                    zoomLevel: cameraPosition.1
                ) { [weak owner] in
                    guard let owner else { return }
                    owner.viewModel.input.changeMaxDistance.send(owner.homeView.mapMaxDistance)
                }
            }
            .store(in: &cancellables)

        viewModel.output.initialCameraPosition
            .receive(on: DispatchQueue.main)
            .withUnretained(self)
            .sink { owner, cameraPosition in
                owner.homeView.moveCamera(
                    location: cameraPosition.0,
                    zoomLevel: cameraPosition.1,
                    animated: false
                )
                owner.viewModel.input.onInitialMapDistanceReady.send(owner.homeView.mapMaxDistance)
            }
            .store(in: &cancellables)

        viewModel.output.focusBounds
            .receive(on: DispatchQueue.main)
            .withUnretained(self)
            .sink { (owner: HomeViewController, bounds: LocationBoundsResponse) in
                owner.homeView.moveCamera(bounds: bounds) { [weak owner] in
                    guard let owner else { return }
                    owner.viewModel.input.didFitFocusBounds.send((
                        location: owner.homeView.cameraTargetLocation,
                        maxDistance: owner.homeView.mapMaxDistance
                    ))
                }
            }
            .store(in: &cancellables)

        viewModel.output.advertisementMarker
            .main
            .withUnretained(self)
            .sink { (owner: HomeViewController, advertisement: AdvertisementResponse) in
                owner.homeView.setAdvertisementMarker(advertisement)
                owner.handleCurrentLocationMarkerTapOnlyWhileAdvertising()
            }
            .store(in: &cancellables)
    }

    private func handleCurrentLocationMarkerTapOnlyWhileAdvertising() {
        homeView.mapView.locationOverlay.touchHandler = { [weak self] _ in
            guard let self else { return false }
            guard homeView.isLastTapOnVisibleLocationAdvertisement() else {
                return homeView.forwardLastTapToOverlayBelowLocationAdvertisement()
            }
            viewModel.input.onTapCurrentMarker.send(())
            return true
        }
    }

    private func installBottomSheet() {
        guard bottomSheetController == nil else { return }
        let bottomSheetVM = HomeListViewModel()
        let viewController = HomeListViewController(viewModel: bottomSheetVM)

        bottomSheetVM.output.presentPhotoViewer
            .subscribe(viewModel.input.bottomSheetDidTapImage)
            .store(in: &cancellables)
        bottomSheetVM.output.willLoadMore
            .subscribe(viewModel.input.bottomSheetWillLoadMore)
            .store(in: &cancellables)
        bottomSheetVM.output.didSelectStore
            .subscribe(viewModel.input.bottomSheetDidSelectCurationStore)
            .store(in: &cancellables)
        bottomSheetVM.output.didTapMapView
            .main
            .withUnretained(self)
            .sink { (owner: HomeViewController, _) in
                owner.bottomSheetController?.move(to: .tip, animated: true)
            }
            .store(in: &cancellables)
        bindActionCard(of: bottomSheetVM)
        bindHomeListSheet(viewController)

        let fpc = FloatingPanelController()
        fpc.layout = HomeListLayout()
        fpc.delegate = self
        fpc.set(contentViewController: viewController)
        fpc.track(scrollView: viewController.trackingScrollView)
        fpc.isRemovalInteractionEnabled = false

        let appearance = SurfaceAppearance()
        appearance.cornerRadius = 16
        appearance.backgroundColor = Colors.systemWhite.color
        fpc.surfaceView.appearance = appearance
        fpc.surfaceView.grabberHandle.isHidden = true

        passOutsideTouchesToMap(fpc)

        fpc.addPanel(toParent: self)
        keepTopChromeAbovePanelShadow()

        bottomSheetViewController = viewController
        bottomSheetController = fpc
    }

    private func passOutsideTouchesToMap(_ fpc: FloatingPanelController) {
        fpc.backdropView.isUserInteractionEnabled = false
        fpc.backdropView.backgroundColor = .clear
    }

    private func keepTopChromeAbovePanelShadow() {
        homeView.bringSubviewToFront(homeView.topBackgroundView)
        homeView.bringSubviewToFront(homeView.addressButton)
        homeView.bringSubviewToFront(homeView.homeFilterCollectionView)
    }

    private func updateMarkers(cards: [HomeListBasicCardResponse]) {
        clearMarker()
        for (index, card) in cards.enumerated() {
            guard let cardMarker = card.marker else { continue }
            let nmfMarker = NMFMarker()
            nmfMarker.position = NMGLatLng(
                lat: cardMarker.location.latitude,
                lng: cardMarker.location.longitude
            )
            nmfMarker.iconImage = NMFOverlayImage(name: "")
            nmfMarker.touchHandler = { [weak self] _ in
                self?.focusMarker(at: index)
                self?.viewModel.input.onTapMarker.send(index)
                return true
            }
            nmfMarker.mapView = homeView.mapView
            markersByCardIndex[index] = nmfMarker
            markerDataByCardIndex[index] = cardMarker

            applyMarkerIcon(chip: cardMarker.unfocused, to: nmfMarker)
        }
        showStorePreviewMarkers(storePreviewMarkerData)
    }

    private func focusMarker(at index: Int) {
        guard focusedMarkerIndex != index else { return }
        unfocusSelectedMarker()

        guard let marker = markersByCardIndex[index], let data = markerDataByCardIndex[index] else { return }

        marker.zIndex = Layout.focusedMarkerZIndexAboveNeighbors
        applyMarkerIcon(chip: data.focused, to: marker)
        focusedMarkerIndex = index
    }

    private func unfocusSelectedMarker() {
        defer { focusedMarkerIndex = nil }
        guard let index = focusedMarkerIndex,
              let marker = markersByCardIndex[index],
              let data = markerDataByCardIndex[index] else { return }

        marker.zIndex = 0
        applyMarkerIcon(chip: data.unfocused, to: marker)
    }

    private func applyMarkerIcon(chip: SDChip, to marker: NMFMarker) {
        marker.captionText = chip.text?.text ?? ""
        marker.captionColor = chip.text.flatMap { UIColor(hex: $0.fontColor) } ?? Colors.gray100.color
        marker.captionTextSize = 12
        marker.captionAligns = [NMFAlignType.bottom]

        guard let sdImage = chip.image, let url = URL(string: sdImage.url) else {
            marker.alpha = HomeMarkerIcon.alpha(of: nil)
            return
        }
        ImageDownloader.default.downloadImage(with: url) { [weak marker] result in
            guard let marker, case .success(let value) = result else { return }
            DispatchQueue.main.async {
                marker.applyIcon(value.image, style: sdImage.style)
            }
        }
    }

    private func showStorePreviewMarkers(_ previewMarkers: [HomeListCardMarker]) {
        clearStorePreviewMarkers()
        storePreviewMarkerData = previewMarkers
        let newMarkers = previewMarkers.filter { homeMarkerIndex(at: $0.location) == nil }
        if let homeIndex = previewMarkers.lazy.compactMap({ self.homeMarkerIndex(at: $0.location) }).first {
            focusMarker(at: homeIndex)
        } else if newMarkers.isNotEmpty {
            unfocusSelectedMarker()
        }
        storePreviewMarkers = newMarkers.map { previewMarker in
            let nmfMarker = NMFMarker()
            nmfMarker.position = NMGLatLng(
                lat: previewMarker.location.latitude,
                lng: previewMarker.location.longitude
            )
            nmfMarker.iconImage = NMFOverlayImage(name: "")
            nmfMarker.zIndex = 1
            nmfMarker.touchHandler = { _ in true }
            nmfMarker.mapView = homeView.mapView
            applyMarkerIcon(chip: previewMarker.focused, to: nmfMarker)
            return nmfMarker
        }
    }

    private func clearStorePreviewMarkers() {
        storePreviewMarkers.forEach { $0.mapView = nil }
        storePreviewMarkers.removeAll()
        storePreviewMarkerData.removeAll()
    }

    private func homeMarkerIndex(at location: LocationResponse) -> Int? {
        HomeMarkerLookup.index(
            at: location,
            in: markerDataByCardIndex.mapValues(\.location),
            preferring: focusedMarkerIndex
        )
    }

    private func clearMarker() {
        for marker in markersByCardIndex.values {
            marker.mapView = nil
        }
        markersByCardIndex.removeAll()
        markerDataByCardIndex.removeAll()
        focusedMarkerIndex = nil
    }

    private func showDenyAlert() {
        AlertUtils.showWithAction(
            viewController: self,
            title: HomeStrings.locationDenyTitle,
            message: HomeStrings.locationDenyDescription
        ) {
        }
    }

    private func goToAppSetting() {
        guard let settingsUrl = URL(string: UIApplication.openSettingsURLString) else {
            return
        }

        if UIApplication.shared.canOpenURL(settingsUrl) {
            UIApplication.shared.open(settingsUrl, options: [:], completionHandler: nil)
        }
    }

    private func presentVisit(storeId: Int) {
        let viewController = Environment.storeInterface.getVisitViewController(storeId: storeId) { [weak self] in
            self?.storePreviewBottomSheet?.reload()
        }

        tabBarController?.present(viewController, animated: true)
    }

    private func presentSearchAddress(_ viewModel: SearchAddressViewModel) {
        let viewController = SearchAddressViewController(viewModel: viewModel)

        tabBarController?.present(viewController, animated: true, completion: nil)
    }

    private func presentMarkerPopup() {
        let viewController = MarkerPopupViewController()

        tabBarController?.present(viewController, animated: true)
    }

    private func presentPolicy() {
        let viewController = Environment.membershipInterface.createPolicyViewController()

        tabBarController?.present(viewController, animated: true)
    }

    private func presentAccountInfo(viewModel: BaseViewModel) {
        guard let viewController = Environment.membershipInterface.createAccountInfoViewController(viewModel: viewModel) else { return }

        tabBarController?.present(viewController, animated: true)
    }

    private func presentWriteStore(address: String, location: CLLocation) {
        let config = WriteAddressViewModelConfig(
            address: address,
            location: location,
            shouldSkipCheckingAround: false
        )
        let viewController = Environment.writeInterface.getWriteAddressViewController(config: config) { [weak self] storeId in
            self?.pushStoreDetail(storeId: storeId)
        }

        tabBarController?.present(viewController, animated: true)
    }

    private func pushStoreDetail(storeId: String) {
        guard let storeId = Int(storeId) else { return }
        let viewController = Environment.storeInterface.getStoreDetailFullScreenViewController(storeId: storeId)

        navigationController?.pushViewController(viewController, animated: true)
    }

    private func presentSigninDialog() {
        let viewController = Environment.membershipInterface.createSigninAnonymousViewController { [weak self] in
            self?.viewModel.mapControlViewModel.input.didSignin.send(())
        }

        tabBarController?.present(viewController, animated: true)
    }
}

extension HomeViewController {
    private func bindActionCard(of homeListViewModel: HomeListViewModel) {
        homeListViewModel.output.openInterestAreaAlert
            .subscribe(viewModel.input.bottomSheetDidTapInterestAreaAlert)
            .store(in: &cancellables)
        homeListViewModel.output.openStoreCreate
            .subscribe(viewModel.input.bottomSheetDidTapStoreCreate)
            .store(in: &cancellables)
    }

    private func presentInterestAreaAlert(searchArea: HomeSearchArea) {
        let viewController = Environment.myPageInterface.createInterestAreaAlertViewController(
            latitude: searchArea.latitude,
            longitude: searchArea.longitude,
            onSignin: { [weak self] in
                self?.viewModel.input.didSigninForInterestArea.send(())
            },
            onSaved: { [weak self] in
                self?.viewModel.input.didSaveInterestArea.send(())
            }
        )
        guard let panModalViewController = viewController as? (UIViewController & PanModalPresentable) else { return }

        (tabBarController ?? self).presentPanModal(panModalViewController)
    }
}

extension HomeViewController {
    private func handleRoute(_ route: HomeViewModel.Route) {
        switch route {
        case .presentCategoryFilter(let viewModel):
            let categoryFilterViewController = CategoryFilterViewController(viewModel: viewModel)
            presentPanModal(categoryFilterViewController)

        case .presentVisit(let store):
            let storeId = Int(store.storeId) ?? 0
            presentVisit(storeId: storeId)

        case .presentPolicy:
            presentPolicy()

        case .presentMarkerAdvertisement:
            presentMarkerPopup()

        case .presentStorePreview(let storeId, let latitude, let longitude):
            presentStorePreview(storeId: storeId, latitude: latitude, longitude: longitude)

        case .presentLandingStorePreview(let storeId, let location, let isExpanded):
            presentStorePreview(
                storeId: storeId,
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude
            ) { [weak self] in
                self?.moveStorePreview(isExpanded: isExpanded)
            }

        case .pushStoreDetail(let storeId):
            pushStoreDetail(storeId: String(storeId))

        case .dismissStorePreview:
            dismissStorePreview()

        case .presentSearchAddress(let viewModel):
            presentSearchAddress(viewModel)

        case .presentAccountInfo(let viewModel):
            presentAccountInfo(viewModel: viewModel)
        case .showErrorAlert(let error):
            if error is LocationError {
                showDenyAlert()
            } else {
                showErrorAlert(error: error)
            }

        case .deepLink(let link):
            Environment.appModuleInterface.deepLinkHandler.handleLinkResponse(link)
        case .presentWriteStore(let address, let location):
            presentWriteStore(address: address, location: location)
        case .presentSigninDialog:
            presentSigninDialog()
        case .presentInterestAreaAlert(let searchArea):
            presentInterestAreaAlert(searchArea: searchArea)
        case .toast(let message):
            ToastManager.shared.show(message: message)
        case .presentPhotoViewer(let imageUrls, let selectedIndex):
            presentPhotoViewer(imageUrls: imageUrls, selectedIndex: selectedIndex)
        }
    }
}

extension HomeViewController: NMFMapViewCameraDelegate {
    public func mapView(
        _ mapView: NMFMapView,
        cameraWillChangeByReason reason: Int,
        animated: Bool
    ) {
        if reason == NMFMapChangedByGesture {
            let mapLocation = CLLocation(
                latitude: mapView.cameraPosition.target.lat,
                longitude: mapView.cameraPosition.target.lng
            )
            viewModel.input.changeMaxDistance.send(homeView.mapMaxDistance)
            viewModel.input.changeMapLocation.send(mapLocation)
        }
    }

    public func mapView(_ mapView: NMFMapView, cameraDidChangeByReason reason: Int, animated: Bool) {
        if reason == NMFMapChangedByGesture {
            let mapLocation = CLLocation(
                latitude: mapView.cameraPosition.target.lat,
                longitude: mapView.cameraPosition.target.lng
            )
            viewModel.input.changeMaxDistance.send(homeView.mapMaxDistance)
            viewModel.input.changeMapLocation.send(mapLocation)
        }
    }
}

extension HomeViewController: FloatingPanelControllerDelegate {
    public func floatingPanelDidMove(_ fpc: FloatingPanelController) {
        let tipY = fpc.surfaceLocation(for: .tip).y
        let fullY = fpc.surfaceLocation(for: .full).y
        let range = tipY - fullY
        guard range > 0 else { return }

        let progress = (tipY - fpc.surfaceLocation.y) / range

        if fpc === storePreviewBottomSheetController {
            let isUserDragging = fpc.panGestureRecognizer.state == .changed
            if isUserDragging, progress > Layout.storeDetailExpandStartProgress {
                storePreviewBottomSheet?.beginExpandingToFull()
            }
            return
        }
        homeView.updateTopBackground(progress: progress)
        bottomSheetViewController?.updateMapButton(progress: progress)
        moveMapButtonsWithHomeListSheet(fpc)
    }

    public func floatingPanelDidChangeState(_ fpc: FloatingPanelController) {
        if fpc === storePreviewBottomSheetController {
            if fpc.state == .full {
                updateStorePreviewSurfaceAppearance(fpc, isFullScreen: true)
                if fpc.isAttracting.isNot, isMovingStorePreviewToFull.isNot {
                    storePreviewBottomSheet?.didReachFullState()
                }
            } else if fpc.state == .tip {
                updateStorePreviewSurfaceAppearance(fpc, isFullScreen: false)
                storePreviewBottomSheet?.didReachTipState()
            } else if fpc.state == .collapsed {
                updateStorePreviewSurfaceAppearance(fpc, isFullScreen: false)
                storePreviewBottomSheet?.didReachCollapsedState()
            }
            return
        }
        switch fpc.state {
        case .full:
            homeView.updateTopBackground(progress: 1)
            bottomSheetViewController?.updateMapButton(progress: 1)
        case .tip, .collapsed:
            homeView.updateTopBackground(progress: 0)
            bottomSheetViewController?.updateMapButton(progress: 0)
        default:
            break
        }
        moveMapButtonsWithHomeListSheet(fpc)
    }

    public func floatingPanelWillEndDragging(
        _ fpc: FloatingPanelController,
        withVelocity velocity: CGPoint,
        targetState: UnsafeMutablePointer<FloatingPanelState>
    ) {
        guard fpc === storePreviewBottomSheetController else { return }
        switch targetState.pointee {
        case .tip:
            storePreviewBottomSheet?.didReachTipState()
        case .collapsed:
            storePreviewBottomSheet?.didReachCollapsedState()
        default:
            break
        }
    }

    public func floatingPanelDidEndAttracting(_ fpc: FloatingPanelController) {
        guard fpc === storePreviewBottomSheetController else { return }
        switch fpc.state {
        case .full:
            storePreviewBottomSheet?.didReachFullState()
        case .tip:
            storePreviewBottomSheet?.didReachTipState()
        case .collapsed:
            storePreviewBottomSheet?.didReachCollapsedState()
        default:
            break
        }
    }
}

extension HomeViewController {
    private var homeListCollapsedVisibleHeight: CGFloat {
        (bottomSheetController?.layout as? HomeListLayout)?.collapsedVisibleHeight
            ?? HomeListView.Layout.collapsedVisibleHeight(hasTabs: false)
    }

    private func bindBottomSheetTabOutput() {
        viewModel.output.resetBottomSheetTabSelection
            .main
            .withUnretained(self)
            .sink { (owner: HomeViewController, _) in
                owner.bottomSheetViewController?.resetTabSelection()
            }
            .store(in: &cancellables)

        viewModel.output.bottomSheetTabSection
            .main
            .withUnretained(self)
            .sink { (owner: HomeViewController, section: HomeBottomSheetTabSection?) in
                owner.bottomSheetViewController?.updateTabSection(section)
            }
            .store(in: &cancellables)

        viewModel.output.searchArea
            .main
            .withUnretained(self)
            .sink { (owner: HomeViewController, searchArea: HomeSearchArea) in
                owner.bottomSheetViewController?.updateSearchArea(searchArea)
            }
            .store(in: &cancellables)
    }

    private func bindHomeListSheet(_ viewController: HomeListViewController) {
        viewController.onChangeTrackingScrollView = { [weak self] scrollView in
            self?.bottomSheetController?.track(scrollView: scrollView)
        }
        viewController.onChangeCollapsedVisibleHeight = { [weak self] height in
            self?.updateHomeListCollapsedVisibleHeight(height)
        }
    }

    private func updateHomeListCollapsedVisibleHeight(_ height: CGFloat) {
        guard let fpc = bottomSheetController, homeListCollapsedVisibleHeight != height else { return }
        let isAttached = fpc.parent != nil
        fpc.layout = HomeListLayout(
            initialState: isAttached ? fpc.state : .tip,
            collapsedVisibleHeight: height
        )
        guard isAttached else { return }
        fpc.invalidateLayout()
        moveMapButtonsWithHomeListSheet(fpc)
    }

    private func moveMapButtonsWithHomeListSheet(_ fpc: FloatingPanelController, to state: FloatingPanelState? = nil) {
        guard fpc === bottomSheetController else { return }
        let sheetY = state.map { fpc.surfaceLocation(for: $0).y } ?? fpc.surfaceLocation.y
        homeView.moveMapButtons(down: sheetY - fpc.surfaceLocation(for: .tip).y)
    }
}

extension HomeViewController: UIViewControllerTransitioningDelegate {
    public func animationController(
        forPresented presented: UIViewController,
        presenting: UIViewController,
        source: UIViewController
    ) -> UIViewControllerAnimatedTransitioning? {
        transition.transitionMode = .present
        transition.maskView.frame = homeView.addressButton.frame

        return transition
    }

    public func animationController(
        forDismissed dismissed: UIViewController
    ) -> UIViewControllerAnimatedTransitioning? {
        transition.transitionMode = .dismiss
        transition.maskOriginalFrame = homeView.addressButton.frame

        return transition
    }
}

extension HomeViewController {
    private func presentStorePreview(
        storeId: Int,
        latitude: Double,
        longitude: Double,
        completion: (() -> Void)? = nil
    ) {
        let config = StorePreviewBottomSheetViewModel.Config(
            storeId: storeId,
            latitude: latitude,
            longitude: longitude
        )
        let newViewModel = StorePreviewBottomSheetViewModel(config: config)
        bottomSheetViewController?.syncFavorite(storeId: String(storeId), with: newViewModel.output.isFavoriteOverride)
        clearStorePreviewMarkers()

        if let existing = storePreviewBottomSheet,
           storePreviewBottomSheetController?.parent != nil {
            existing.update(viewModel: newViewModel)
            restoreStorePreviewFromCollapsed()
            completion?()
            return
        }

        let viewController = storePreviewBottomSheet ?? makeStorePreviewViewController(viewModel: newViewModel)
        if storePreviewBottomSheet != nil {
            viewController.update(viewModel: newViewModel)
        }
        let fpc = storePreviewBottomSheetController ?? makeStorePreviewPanelController(content: viewController)

        storePreviewBottomSheet = viewController
        storePreviewBottomSheetController = fpc

        if let homeListPanel = bottomSheetController, homeListPanel.parent != nil, homeListPanel.state != .hidden {
            homeListRestoreState = homeListPanel.state
            homeListRestoreContentOffset = homeListPanel.trackingScrollView?.contentOffset
        }
        isStorePreviewPresented = true
        bottomSheetController?.removePanelFromParent(animated: true) { [weak self] in
            self?.restoreHomeListIfNeeded()
        }
        hideTabBarBeforeMountingStorePreviewToFixTipSafeArea()
        fpc.addPanel(toParent: self, animated: true, completion: completion)
        fpc.view.isHidden = false
    }

    private func hideTabBarBeforeMountingStorePreviewToFixTipSafeArea() {
        tabBarController?.tabBar.isHidden = true
        homeView.mapControlView.isHidden = true
        homeView.writeButton.isHidden = true
    }

    private func dismissStorePreview() {
        guard isStorePreviewPresented, let fpc = storePreviewBottomSheetController, fpc.parent != nil else {
            restoreHomeListIfNeeded()
            return
        }
        isStorePreviewPresented = false
        storePreviewBottomSheet?.dismissDisplayItemModals()
        storePreviewBottomSheet?.didReachTipState()
        unfocusSelectedMarker()
        clearStorePreviewMarkers()
        homeView.mapControlView.isHidden = false
        homeView.writeButton.isHidden = false
        fpc.removePanelFromParent(animated: true) { [weak self] in
            guard let self else { return }
            if self.isStorePreviewPresented.isNot, fpc.parent == nil {
                self.storePreviewBottomSheet?.clearContent()
            }
            self.restoreHomeListIfNeeded()
        }
    }

    private func restoreHomeListIfNeeded() {
        guard isStorePreviewPresented.isNot else { return }
        tabBarController?.tabBar.isHidden = false
        homeView.mapControlView.isHidden = false
        homeView.writeButton.isHidden = false
        guard storePreviewBottomSheetController?.parent == nil,
              let homeListPanel = bottomSheetController,
              homeListPanel.parent == nil else { return }

        let restoreState = homeListRestoreState ?? .tip
        homeListPanel.layout = HomeListLayout(
            initialState: restoreState,
            collapsedVisibleHeight: homeListCollapsedVisibleHeight
        )
        homeListPanel.addPanel(toParent: self, animated: true)
        moveMapButtonsWithHomeListSheet(homeListPanel, to: restoreState)
        if let contentOffset = homeListRestoreContentOffset {
            homeListPanel.trackingScrollView?.setContentOffset(contentOffset, animated: false)
        }
        homeView.updateTopBackground(progress: restoreState == .full ? 1 : 0)
        homeListRestoreState = nil
        homeListRestoreContentOffset = nil
        keepTopChromeAbovePanelShadow()
    }

    private func makeStorePreviewViewController(
        viewModel: StorePreviewBottomSheetViewModel
    ) -> StorePreviewBottomSheetViewController {
        let viewController = StorePreviewBottomSheetViewController(viewModel: viewModel)
        wireStorePreviewCallbacks(viewController)
        return viewController
    }

    private func makeStorePreviewPanelController(
        content: UIViewController
    ) -> FloatingPanelController {
        let fpc = FloatingPanelController()
        fpc.layout = StorePreviewLayout()
        fpc.delegate = self
        fpc.set(contentViewController: content)
        fpc.isRemovalInteractionEnabled = false

        let appearance = SurfaceAppearance()
        appearance.cornerRadius = 16
        appearance.backgroundColor = Colors.systemWhite.color
        let shadow = SurfaceAppearance.Shadow()
        shadow.color = .black
        shadow.opacity = 0.2
        shadow.offset = .zero
        shadow.radius = 10
        appearance.shadows = [shadow]
        fpc.surfaceView.appearance = appearance
        fpc.surfaceView.grabberHandleSize = HandleBar.Layout.handleSize
        fpc.surfaceView.grabberHandlePadding = HandleBar.Layout.handleTopInset
        fpc.surfaceView.grabberHandle.barColor = HandleBar.Layout.handleColor

        passOutsideTouchesToMap(fpc)

        return fpc
    }

    private func updateStorePreviewSurfaceAppearance(
        _ fpc: FloatingPanelController,
        isFullScreen: Bool
    ) {
        let appearance = SurfaceAppearance()
        appearance.cornerRadius = isFullScreen ? 0 : 16
        appearance.backgroundColor = Colors.systemWhite.color
        if isFullScreen.isNot {
            let shadow = SurfaceAppearance.Shadow()
            shadow.color = .black
            shadow.opacity = 0.2
            shadow.offset = .zero
            shadow.radius = 10
            appearance.shadows = [shadow]
        }
        fpc.surfaceView.appearance = appearance
        fpc.surfaceView.grabberHandle.isHidden = isFullScreen
    }

    private func wireStorePreviewCallbacks(_ viewController: StorePreviewBottomSheetViewController) {
        viewController.onRequestExpandPanel = { [weak self] in
            self?.expandStorePreviewToFull()
        }
        viewController.onRequestCollapsePanel = { [weak self] in
            self?.storePreviewBottomSheetController?.move(to: .tip, animated: true)
        }
        viewController.onRequestRestoreFromCollapsed = { [weak self] in
            self?.restoreStorePreviewFromCollapsed()
        }
        viewController.onRequestTrackDetailScroll = { [weak self] scrollView in
            self?.storePreviewBottomSheetController?.track(scrollView: scrollView)
        }
        viewController.onRequestPresentVisit = { [weak self] storeId in
            self?.presentVisit(storeId: storeId)
        }
        viewController.onRequestPresentReviewWrite = { [weak self] storeId, storeName in
            self?.presentStorePreviewReviewWrite(storeId: storeId, storeName: storeName)
        }
        viewController.onRequestShare = { storeId, storeName, latitude, longitude in
            Environment.appModuleInterface.shareKakao(
                storeId: storeId,
                storeName: storeName,
                latitude: latitude,
                longitude: longitude
            )
        }
        viewController.onRequestPresentNavigation = { [weak self] latitude, longitude, storeName in
            self?.presentStorePreviewNavigation(latitude: latitude, longitude: longitude, storeName: storeName)
        }
        viewController.onRequestOpenLink = { link in
            Environment.appModuleInterface.deepLinkHandler.handleLinkResponse(link)
        }
        viewController.onRequestAddPhoto = { [weak self] storeId in
            self?.presentStorePreviewUploadPhoto(storeId: storeId)
        }
        viewController.onRequestClose = { [weak self] in
            self?.dismissStorePreview()
        }
        viewController.onMarkersLoaded = { [weak self] markers in
            guard self?.isStorePreviewPresented == true else { return }
            self?.showStorePreviewMarkers(markers)
        }
        viewController.onContentHeightChanged = { [weak self] height, isPeekingNextSection, collapsedHeight in
            self?.updateStorePreviewPanelHeight(
                height,
                isPeekingNextSection: isPeekingNextSection,
                collapsedHeight: collapsedHeight
            )
        }
    }

    private func expandStorePreviewToFull() {
        guard let fpc = storePreviewBottomSheetController else { return }
        isMovingStorePreviewToFull = true
        fpc.move(to: .full, animated: true) { [weak self] in
            self?.isMovingStorePreviewToFull = false
            self?.storePreviewBottomSheet?.didReachFullState()
        }
    }

    private func moveStorePreview(isExpanded: Bool) {
        if isExpanded {
            expandStorePreviewToFull()
        } else if storePreviewBottomSheetController?.state == .full {
            storePreviewBottomSheetController?.move(to: .tip, animated: true)
        } else {
            restoreStorePreviewFromCollapsed()
        }
    }

    private func restoreStorePreviewFromCollapsed() {
        guard let fpc = storePreviewBottomSheetController, fpc.state == .collapsed else { return }
        fpc.move(to: .tip, animated: true) { [weak self] in
            self?.storePreviewBottomSheet?.didReachTipState()
        }
    }

    private func updateStorePreviewPanelHeight(_ height: CGFloat, isPeekingNextSection: Bool, collapsedHeight: CGFloat?) {
        guard let fpc = storePreviewBottomSheetController else { return }
        let layout = StorePreviewLayout(
            visibleHeight: height,
            isPeekingNextSection: isPeekingNextSection,
            collapsedVisibleHeight: collapsedHeight
        )
        let mustLeaveCollapsed = fpc.state == .collapsed && layout.hasCollapsedState.isNot
        if mustLeaveCollapsed {
            fpc.move(to: .tip, animated: false)
            storePreviewBottomSheet?.didReachTipState()
        }
        fpc.layout = layout
        fpc.invalidateLayout()
    }

    private func presentPhotoViewer(imageUrls: [String], selectedIndex: Int) {
        let viewController = Environment.storeInterface.getPhotoViewerViewController(
            imageUrls: imageUrls,
            selectedIndex: selectedIndex
        )
        present(viewController, animated: true)
    }

    private func presentStorePreviewUploadPhoto(storeId: Int) {
        let config = UploadPhotoConfig(storeId: storeId, onSuccessUpload: { [weak self] in
            self?.storePreviewBottomSheet?.reload()
        })
        let viewController = Environment.storeInterface.getUploadPhotoViewController(config: config)
        present(viewController, animated: true)
    }

    private func presentStorePreviewReviewWrite(storeId: Int, storeName: String?) {
        let reviewViewController = Environment.storeInterface.getReviewBottomSheetViewController(
            storeId: storeId,
            storeName: storeName
        ) { [weak self] in
            self?.storePreviewBottomSheet?.reload()
        }

        if let panModalViewController = reviewViewController as? (UIViewController & PanModalPresentable) {
            presentPanModal(panModalViewController)
        } else {
            present(reviewViewController, animated: true)
        }
    }

    private func presentStorePreviewNavigation(latitude: Double, longitude: Double, storeName: String) {
        let encodedName = storeName.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let bundleId = Bundle.main.bundleIdentifier ?? ""

        let alertController = UIAlertController(
            title: "길 안내 앱 선택",
            message: "지도앱이 설치되어있지 않은 경우 정상적으로 실행되지 않습니다.",
            preferredStyle: .actionSheet
        )
        alertController.addAction(UIAlertAction(title: "네이버 지도", style: .default) { _ in
            let urlString = "nmap://place?lat=\(latitude)&lng=\(longitude)&name=\(encodedName)&zoom=20&appname=\(bundleId)"
            guard let url = URL(string: urlString) else { return }
            UIApplication.shared.open(url)
        })
        alertController.addAction(UIAlertAction(title: "카카오 지도", style: .default) { _ in
            guard let url = URL(string: "kakaomap://look?p=\(latitude),\(longitude)") else { return }
            UIApplication.shared.open(url)
        })
        alertController.addAction(UIAlertAction(title: "애플 지도", style: .default) { _ in
            guard let url = URL(string: "http://maps.apple.com/?daddr=\(latitude),\(longitude)&dirflg=d") else { return }
            UIApplication.shared.open(url)
        })
        alertController.addAction(UIAlertAction(title: "취소", style: .cancel))

        present(alertController, animated: true)
    }
}
