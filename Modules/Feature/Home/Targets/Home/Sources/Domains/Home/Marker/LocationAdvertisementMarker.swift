import UIKit

import NMapsMap

struct LocationAdvertisementMarkerLayout: Equatable {
    static let anchor = CGPoint(x: 0.5, y: 0.5)

    let canvasSize: CGSize
    let advertisementFrame: CGRect
    let locationDotFrame: CGRect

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
        let visibleBounds = advertisementRect.union(locationDotRect)
        let halfWidth = max(locationPoint.x - visibleBounds.minX, visibleBounds.maxX - locationPoint.x)
        let halfHeight = max(locationPoint.y - visibleBounds.minY, visibleBounds.maxY - locationPoint.y)
        let canvas = CGRect(
            x: locationPoint.x - halfWidth,
            y: locationPoint.y - halfHeight,
            width: halfWidth * 2,
            height: halfHeight * 2
        )

        self.canvasSize = canvas.size
        self.advertisementFrame = advertisementRect.offsetBy(dx: -canvas.minX, dy: -canvas.minY)
        self.locationDotFrame = locationDotRect.offsetBy(dx: -canvas.minX, dy: -canvas.minY)
    }

    func containsVisiblePart(
        _ point: CGPoint,
        locationPoint: CGPoint,
        iconRotationDegrees: CGFloat,
        tolerance: CGFloat
    ) -> Bool {
        let unrotatedPoint = Self.rotate(point, around: locationPoint, degrees: -iconRotationDegrees)
        let canvasOrigin = CGPoint(
            x: locationPoint.x - canvasSize.width * Self.anchor.x,
            y: locationPoint.y - canvasSize.height * Self.anchor.y
        )
        return [advertisementFrame, locationDotFrame].contains { frame in
            frame
                .offsetBy(dx: canvasOrigin.x, dy: canvasOrigin.y)
                .insetBy(dx: -tolerance, dy: -tolerance)
                .contains(unrotatedPoint)
        }
    }

    private static func rotate(_ point: CGPoint, around center: CGPoint, degrees: CGFloat) -> CGPoint {
        let radians = degrees * .pi / 180
        let offset = CGPoint(x: point.x - center.x, y: point.y - center.y)
        return CGPoint(
            x: center.x + offset.x * cos(radians) - offset.y * sin(radians),
            y: center.y + offset.x * sin(radians) + offset.y * cos(radians)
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
        anchor = LocationAdvertisementMarkerLayout.anchor
    }
}
