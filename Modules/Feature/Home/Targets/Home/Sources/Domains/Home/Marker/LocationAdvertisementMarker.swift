import UIKit

import NMapsMap

struct LocationAdvertisementMarkerLayout: Equatable {
    let canvasSize: CGSize
    let advertisementFrame: CGRect
    let locationDotFrame: CGRect
    let anchor: CGPoint

    init(
        advertisementSize: CGSize,
        advertisementAnchor: CGPoint,
        locationDotSize: CGSize,
        locationDotAnchor: CGPoint
    ) {
        let locationPoint = CGPoint(
            x: advertisementSize.width * advertisementAnchor.x,
            y: advertisementSize.height * advertisementAnchor.y
        )
        let advertisementRect = CGRect(origin: .zero, size: advertisementSize)
        let locationDotRect = CGRect(
            x: locationPoint.x - locationDotSize.width * locationDotAnchor.x,
            y: locationPoint.y - locationDotSize.height * locationDotAnchor.y,
            width: locationDotSize.width,
            height: locationDotSize.height
        )
        let canvas = advertisementRect.union(locationDotRect)

        self.canvasSize = canvas.size
        self.advertisementFrame = advertisementRect.offsetBy(dx: -canvas.minX, dy: -canvas.minY)
        self.locationDotFrame = locationDotRect.offsetBy(dx: -canvas.minX, dy: -canvas.minY)
        self.anchor = CGPoint(
            x: (locationPoint.x - canvas.minX) / canvas.width,
            y: (locationPoint.y - canvas.minY) / canvas.height
        )
    }
}

struct LocationAdvertisementMarker {
    let image: UIImage
    let layout: LocationAdvertisementMarkerLayout

    init(advertisement: TrimmedOverlayImage, locationDot: TrimmedOverlayImage) {
        let layout = LocationAdvertisementMarkerLayout(
            advertisementSize: advertisement.displaySize,
            advertisementAnchor: advertisement.layout.anchor,
            locationDotSize: locationDot.displaySize,
            locationDotAnchor: locationDot.layout.anchor
        )
        let format = UIGraphicsImageRendererFormat.preferred()
        format.opaque = false

        self.layout = layout
        self.image = UIGraphicsImageRenderer(size: layout.canvasSize, format: format).image { _ in
            advertisement.image.draw(in: layout.advertisementFrame)
            locationDot.image.draw(in: layout.locationDotFrame)
        }
    }
}

extension NMFLocationOverlay {
    func applyAdvertisementMarker(_ marker: LocationAdvertisementMarker) {
        icon = NMFOverlayImage(image: marker.image)
        iconWidth = marker.layout.canvasSize.width
        iconHeight = marker.layout.canvasSize.height
        anchor = marker.layout.anchor
    }
}
