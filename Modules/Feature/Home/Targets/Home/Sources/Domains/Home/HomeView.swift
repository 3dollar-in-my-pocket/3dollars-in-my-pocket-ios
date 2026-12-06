import UIKit

import Common
import DesignSystem
import Model

import NMapsMap
import SnapKit

final class HomeView: BaseView {
    enum Layout {
        static let focusBoundsPadding: CGFloat = 24
    }

    private let bottomSheetShortFormHeight: CGFloat = HomeListLayout.Layout.tipVisibleHeight

    private let homeFilterSelectable: HomeFilterSelectable
    
    let mapView: NMFMapView = {
        let mapView = NMFMapView()
        mapView.positionMode = .direction
        mapView.zoomLevel = 15
        return mapView
    }()

    let topBackgroundView: UIView = {
        let view = UIView()
        view.backgroundColor = Colors.systemWhite.color
        view.alpha = 0
        view.isUserInteractionEnabled = false
        return view
    }()

    let addressButton = AddressButton()
    
    lazy var homeFilterCollectionView = HomeFilterCollectionView(homeFilterSelectable: homeFilterSelectable)
    
    let researchButton: UIButton = {
        let researchButton = UIButton()
        researchButton.setTitle(HomeStrings.homeResearchButton, for: .normal)
        researchButton.setTitleColor(DesignSystemAsset.Colors.systemWhite.color, for: .normal)
        researchButton.titleLabel?.font = DesignSystemFontFamily.Pretendard.semiBold.font(size: 12)
        researchButton.contentEdgeInsets = UIEdgeInsets(top: 8, left: 12, bottom: 8, right: 12)
        researchButton.backgroundColor = DesignSystemAsset.Colors.mainRed.color
        researchButton.layer.cornerRadius = 17
        researchButton.alpha = 0.0
        return researchButton
    }()
    
    let mapControlView = HomeMapControlView()

    let writeButton: UIButton = {
        let button = UIButton()
        button.setTitle(Strings.Home.writeButton, for: .normal)
        button.setTitleColor(Colors.systemWhite.color, for: .normal)
        button.titleLabel?.font = Fonts.semiBold.font(size: 16)
        button.setImage(
            Icons.plus.image.resizeImage(scaledTo: 24).withTintColor(Colors.systemWhite.color),
            for: .normal
        )
        button.contentEdgeInsets = .init(top: 10, left: 12, bottom: 10, right: 16)
        button.titleEdgeInsets = .init(top: 0, left: 4, bottom: 0, right: -4)
        button.imageEdgeInsets = .init(top: 0, left: -4, bottom: 0, right: 4)
        button.backgroundColor = Colors.mainPink.color
        button.layer.cornerRadius = 22
        button.layer.borderWidth = 1
        button.layer.borderColor = Colors.systemBlack.color.withAlphaComponent(0.08).cgColor
        button.layer.shadowColor = Colors.systemBlack.color.cgColor
        button.layer.shadowOpacity = 0.4
        button.layer.shadowRadius = 3
        button.layer.shadowOffset = .zero
        return button
    }()
    
    private var homeFilterTooltip: HomeFilterTooltip?
    private let mapTouchPointRecorder = MapTouchPointRecorder()
    private var locationAdvertisementLayout: LocationAdvertisementMarkerLayout?

    init(homeFilterSelectable: HomeFilterSelectable) {
        self.homeFilterSelectable = homeFilterSelectable
        super.init(frame: .zero)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        updateMapContentInset()
    }

    override func setup() {
        addSubViews([
            mapView,
            topBackgroundView,
            researchButton,
            addressButton,
            homeFilterCollectionView,
            mapControlView,
            writeButton
        ])
        mapTouchPointRecorder.attach(to: mapView)
    }
    
    override func bindConstraints() {
        mapView.snp.makeConstraints {
            $0.edges.equalTo(0)
        }

        addressButton.snp.makeConstraints {
            $0.top.equalTo(safeAreaLayoutGuide)
            $0.leading.equalTo(safeAreaLayoutGuide).offset(14)
            $0.trailing.equalTo(safeAreaLayoutGuide).offset(-14)
        }

        homeFilterCollectionView.snp.makeConstraints {
            $0.leading.equalTo(safeAreaLayoutGuide)
            $0.top.equalTo(addressButton.snp.bottom)
            $0.trailing.equalTo(safeAreaLayoutGuide)
            $0.height.equalTo(60)
        }

        topBackgroundView.snp.makeConstraints {
            $0.top.leading.trailing.equalToSuperview()
            $0.bottom.equalTo(homeFilterCollectionView.snp.bottom)
        }
        
        researchButton.snp.makeConstraints { make in
            make.centerX.equalTo(safeAreaLayoutGuide)
            make.bottom.equalTo(homeFilterCollectionView)
            make.height.equalTo(34)
        }
        
        mapControlView.snp.makeConstraints {
            $0.leading.equalTo(safeAreaLayoutGuide).offset(20)
            $0.bottom.equalTo(safeAreaLayoutGuide).offset(-bottomSheetShortFormHeight - 16)
        }

        writeButton.snp.makeConstraints {
            $0.bottom.equalTo(mapControlView)
            $0.trailing.equalTo(safeAreaLayoutGuide).offset(-20)
            $0.height.equalTo(44)
        }
    }
    
    func setHiddenResearchButton(isHidden: Bool) {
        UIView.transition(
            with: researchButton,
            duration: 0.3,
            options: .curveEaseInOut
        ) { [weak self] in
            self?.researchButton.transform = isHidden ? .identity : .init(translationX: 0, y: 35)
            self?.researchButton.alpha = isHidden ? 0.0 : 1.0
        }
    }
    
    private func updateMapContentInset() {
        let contentInset = UIEdgeInsets(
            top: addressButton.frame.maxY,
            left: 0,
            bottom: safeAreaInsets.bottom + bottomSheetShortFormHeight,
            right: 0
        )

        if mapView.contentInset != contentInset {
            mapView.contentInset = contentInset
        }
    }

    var mapMaxDistance: Double {
        let boundsLatLngs = mapView.contentBounds.boundsLatLngs

        return boundsLatLngs[0].distance(to: boundsLatLngs[1]) / 3
    }

    var cameraTargetLocation: CLLocation {
        let target = mapView.cameraPosition.target
        return CLLocation(latitude: target.lat, longitude: target.lng)
    }

    func moveCamera(
        location: CLLocation,
        zoomLevel: Double? = nil,
        animated: Bool = true,
        completion: (() -> Void)? = nil
    ) {
        let currentCameraPosition = mapView.cameraPosition
        let target = NMGLatLng(lat: location.coordinate.latitude, lng: location.coordinate.longitude)
        let cameraPosition = NMFCameraPosition(
            target,
            zoom: zoomLevel ?? currentCameraPosition.zoom,
            tilt: currentCameraPosition.tilt,
            heading: currentCameraPosition.heading
        )
        let cameraUpdate = NMFCameraUpdate(position: cameraPosition)

        cameraUpdate.animation = animated ? .easeIn : .none
        mapView.moveCamera(cameraUpdate) { _ in
            completion?()
        }
    }

    func moveCamera(bounds: LocationBoundsResponse, completion: (() -> Void)? = nil) {
        let southWest = NMGLatLng(lat: bounds.southWest.latitude, lng: bounds.southWest.longitude)
        let northEast = NMGLatLng(lat: bounds.northEast.latitude, lng: bounds.northEast.longitude)
        let latLngBounds = NMGLatLngBounds(southWest: southWest, northEast: northEast)
        let paddingInsets = UIEdgeInsets(
            top: homeFilterCollectionView.frame.maxY - mapView.contentInset.top + Layout.focusBoundsPadding,
            left: Layout.focusBoundsPadding,
            bottom: Layout.focusBoundsPadding,
            right: Layout.focusBoundsPadding
        )
        let cameraUpdate = NMFCameraUpdate(fit: latLngBounds, paddingInsets: paddingInsets)

        cameraUpdate.animation = .easeIn
        mapView.moveCamera(cameraUpdate) { _ in
            completion?()
        }
    }

    func setAdvertisementMarker(_ advertisement: AdvertisementResponse) {
        guard let imageResponse = advertisement.image,
              let url = URL(string: imageResponse.url) else { return }
        let serverWidth = imageResponse.width.map { CGFloat($0) }
        let serverHeight = imageResponse.height.map { CGFloat($0) }
        let locationDot = NMFLocationOverlay.defaultIconImage().image

        DispatchQueue.global().async { [weak self] in
            guard let data = try? Data(contentsOf: url),
                  let image = UIImage(data: data) else { return }
            let advertisement = TrimmedOverlayImage(
                image: image,
                serverWidth: serverWidth,
                serverHeight: serverHeight
            )
            let marker = LocationAdvertisementMarker(
                advertisement: advertisement,
                locationDot: TrimmedOverlayImage(image: locationDot)
            )

            DispatchQueue.main.async {
                self?.locationAdvertisementLayout = marker.layout
                self?.mapView.locationOverlay.applyAdvertisementMarker(marker)            }
        }
    }

    func isLastTapOnVisibleLocationAdvertisement() -> Bool {
        guard let layout = locationAdvertisementLayout else { return false }
        guard let point = mapTouchPointRecorder.lastTouchPoint else { return true }
        let locationOverlay = mapView.locationOverlay
        return layout.containsVisiblePart(
            point,
            locationPoint: mapView.projection.point(from: locationOverlay.location),
            iconRotationDegrees: locationOverlay.heading - mapView.cameraPosition.heading,
            tolerance: CGFloat(mapView.pickTolerance)
        )
    }

    func forwardLastTapToOverlayBelowLocationAdvertisement() -> Bool {
        guard let point = mapTouchPointRecorder.lastTouchPoint else { return false }
        let overlayBelow = mapView.pickAll(point, withTolerance: mapView.pickTolerance)
            .compactMap { $0 as? NMFOverlay }
            .first { !($0 is NMFLocationOverlay) && $0.touchHandler != nil }
        guard let overlayBelow, let touchHandler = overlayBelow.touchHandler else { return false }
        return touchHandler(overlayBelow)
    }
    
    func showFilterTooltiop(isShow: Bool) {
        if isShow,
           let indexPath = homeFilterCollectionView.firstRadioCellIndexPath,
           let cell = homeFilterCollectionView.cellForItem(at: indexPath) as? HomeFilterCell {
            let homeFilterTooltip = HomeFilterTooltip()
            addSubview(homeFilterTooltip)
            homeFilterTooltip.snp.makeConstraints {
                $0.centerX.equalTo(cell)
                $0.top.equalTo(cell.snp.bottom).offset(4)
            }
            self.homeFilterTooltip = homeFilterTooltip
        } else {
            homeFilterTooltip?.removeFromSuperview()
        }
    }

    func moveMapButtons(down offset: CGFloat) {
        let transform = CGAffineTransform(translationX: 0, y: max(0, offset))
        mapControlView.transform = transform
        writeButton.transform = transform
    }

    func updateTopBackground(progress: CGFloat) {
        let clamped = max(0, min(1, progress))
        topBackgroundView.alpha = clamped
        addressButton.updateBorder(progress: clamped)
    }
    
}
