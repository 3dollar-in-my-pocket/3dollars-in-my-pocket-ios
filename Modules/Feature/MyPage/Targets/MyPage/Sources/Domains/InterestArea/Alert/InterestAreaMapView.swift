import UIKit

import Common
import DesignSystem
import Model

import NMapsMap
import SnapKit

final class InterestAreaMapView: BaseView {
    enum Layout {
        static let height: CGFloat = 144
        static let circlePadding: CGFloat = 12
        static let centerDotSize: CGFloat = 12
    }

    private let mapView: NMFMapView = {
        let mapView = NMFMapView()
        mapView.isUserInteractionEnabled = false
        mapView.positionMode = .disabled
        return mapView
    }()

    private let centerDotView: UIView = {
        let view = UIView()
        view.backgroundColor = Colors.mainRed.color
        view.layer.cornerRadius = Layout.centerDotSize / 2
        view.layer.borderWidth = 2
        view.layer.borderColor = Colors.systemWhite.color.cgColor
        return view
    }()

    private let rangeOverlay: NMFCircleOverlay = {
        let overlay = NMFCircleOverlay()
        overlay.fillColor = Colors.mainPink.color.withAlphaComponent(0.35)
        overlay.outlineColor = Colors.mainPink.color
        overlay.outlineWidth = 1.5
        return overlay
    }()

    private var range: (location: LocationResponse, radiusMeters: Int)?
    private var fittedSize: CGSize = .zero

    override func setup() {
        layer.cornerRadius = 12
        layer.masksToBounds = true
        addSubViews([mapView, centerDotView])
    }

    override func bindConstraints() {
        snp.makeConstraints {
            $0.height.equalTo(Layout.height)
        }

        mapView.snp.makeConstraints {
            $0.edges.equalToSuperview()
        }

        centerDotView.snp.makeConstraints {
            $0.center.equalToSuperview()
            $0.size.equalTo(Layout.centerDotSize)
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        guard bounds.size != fittedSize else { return }
        fitCameraToRange()
    }

    func bind(location: LocationResponse, radiusMeters: Int) {
        guard range?.location != location || range?.radiusMeters != radiusMeters else { return }
        range = (location, radiusMeters)

        rangeOverlay.center = NMGLatLng(lat: location.latitude, lng: location.longitude)
        rangeOverlay.radius = Double(radiusMeters)
        rangeOverlay.mapView = mapView
        fitCameraToRange()
    }

    private func fitCameraToRange() {
        guard let range, bounds.width > 0 else { return }
        fittedSize = bounds.size
        mapView.layoutIfNeeded()

        let update = NMFCameraUpdate(
            fit: Self.bounds(of: range.location, radiusMeters: range.radiusMeters),
            padding: Layout.circlePadding
        )
        mapView.moveCamera(update)
    }

    private static func bounds(of location: LocationResponse, radiusMeters: Int) -> NMGLatLngBounds {
        let metersPerLatitudeDegree = 111_320.0
        let latitudeDelta = Double(radiusMeters) / metersPerLatitudeDegree
        let longitudeDelta = latitudeDelta / cos(location.latitude * .pi / 180)

        return NMGLatLngBounds(
            southWest: NMGLatLng(lat: location.latitude - latitudeDelta, lng: location.longitude - longitudeDelta),
            northEast: NMGLatLng(lat: location.latitude + latitudeDelta, lng: location.longitude + longitudeDelta)
        )
    }
}
