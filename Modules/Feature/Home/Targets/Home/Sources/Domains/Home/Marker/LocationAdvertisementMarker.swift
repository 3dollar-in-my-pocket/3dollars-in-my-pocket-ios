import UIKit

import NMapsMap

struct LocationAdvertisementMarkerLayout: Equatable {
    let canvasSize: CGSize
    let advertisementFrame: CGRect
    let locationDotFrame: CGRect
    let anchor: CGPoint

    init(advertisementSize: CGSize, advertisementAnchor: CGPoint, locationDotSize: CGSize) {
        let locationPoint = CGPoint(
            x: advertisementSize.width * advertisementAnchor.x,
            y: advertisementSize.height * advertisementAnchor.y
        )
        let advertisementRect = CGRect(origin: .zero, size: advertisementSize)
        let locationDotRect = CGRect(
            x: locationPoint.x - locationDotSize.width / 2,
            y: locationPoint.y - locationDotSize.height / 2,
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

    init(advertisement: LocationAdvertisementIcon, locationDot: UIImage) {
        let advertisementSize = CGSize(
            width: advertisement.layout.size.width > 0 ? advertisement.layout.size.width : advertisement.image.size.width,
            height: advertisement.layout.size.height > 0 ? advertisement.layout.size.height : advertisement.image.size.height
        )
        let layout = LocationAdvertisementMarkerLayout(
            advertisementSize: advertisementSize,
            advertisementAnchor: advertisement.layout.anchor,
            locationDotSize: locationDot.size
        )
        let format = UIGraphicsImageRendererFormat.preferred()
        format.opaque = false

        self.layout = layout
        self.image = UIGraphicsImageRenderer(size: layout.canvasSize, format: format).image { _ in
            advertisement.image.draw(in: layout.advertisementFrame)
            locationDot.draw(in: layout.locationDotFrame)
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
