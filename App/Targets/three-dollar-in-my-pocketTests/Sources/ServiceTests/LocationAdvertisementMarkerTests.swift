import UIKit
import XCTest

@testable import Home

final class LocationAdvertisementMarkerTests: XCTestCase {
    func test_TH1662_TC9_꼬리가아래중앙인광고에점을합치면_기준점은점중심이고캔버스는점까지감싼다() {
        let layout = LocationAdvertisementMarkerLayout(
            advertisementSize: CGSize(width: 80, height: 40),
            advertisementAnchor: CGPoint(x: 0.5, y: 1),
            locationDotSize: CGSize(width: 20, height: 20)
        )

        XCTAssertEqual(layout.canvasSize, CGSize(width: 80, height: 50))
        XCTAssertEqual(layout.advertisementFrame, CGRect(x: 0, y: 0, width: 80, height: 40))
        XCTAssertEqual(layout.locationDotFrame, CGRect(x: 30, y: 30, width: 20, height: 20))
        XCTAssertEqual(layout.anchor, CGPoint(x: 0.5, y: 0.8))
    }

    func test_TH1662_TC9_점이광고밖으로나가면_캔버스를넓히고광고를그만큼옮긴다() {
        let layout = LocationAdvertisementMarkerLayout(
            advertisementSize: CGSize(width: 40, height: 40),
            advertisementAnchor: CGPoint(x: 0, y: 0.5),
            locationDotSize: CGSize(width: 20, height: 20)
        )

        XCTAssertEqual(layout.canvasSize, CGSize(width: 50, height: 40))
        XCTAssertEqual(layout.advertisementFrame, CGRect(x: 10, y: 0, width: 40, height: 40))
        XCTAssertEqual(layout.locationDotFrame, CGRect(x: 0, y: 10, width: 20, height: 20))
        XCTAssertEqual(layout.anchor, CGPoint(x: 0.2, y: 0.5))
    }

    func test_TH1662_TC9_합친마커의광고위치는_점기준으로자르기전광고와같다() {
        let advertisementLayout = LocationAdvertisementIconLayout(
            pixelSize: CGSize(width: 500, height: 545),
            opaqueBounds: CGRect(x: 10, y: 32, width: 480, height: 244),
            serverWidth: 90,
            serverHeight: 98
        )
        let layout = LocationAdvertisementMarkerLayout(
            advertisementSize: advertisementLayout.size,
            advertisementAnchor: advertisementLayout.anchor,
            locationDotSize: CGSize(width: 22, height: 22)
        )
        let locationPoint = CGPoint(
            x: layout.anchor.x * layout.canvasSize.width,
            y: layout.anchor.y * layout.canvasSize.height
        )

        let advertisementTopLeftFromLocation = CGPoint(
            x: layout.advertisementFrame.minX - locationPoint.x,
            y: layout.advertisementFrame.minY - locationPoint.y
        )

        XCTAssertEqual(advertisementTopLeftFromLocation.x, -45 + 10 * 90 / 500, accuracy: 0.0001)
        XCTAssertEqual(advertisementTopLeftFromLocation.y, -49 + 32 * 98 / 545, accuracy: 0.0001)
        XCTAssertEqual(layout.locationDotFrame.midX, locationPoint.x, accuracy: 0.0001)
        XCTAssertEqual(layout.locationDotFrame.midY, locationPoint.y, accuracy: 0.0001)
    }

    func test_TH1662_TC9_서버크기가없으면_자른광고이미지크기로합친다() {
        let advertisementImage = makeImage(size: CGSize(width: 10, height: 20), opaqueRect: CGRect(x: 0, y: 0, width: 10, height: 20))
        let advertisement = LocationAdvertisementIcon(image: advertisementImage, serverWidth: nil, serverHeight: nil)
        let locationDot = makeImage(size: CGSize(width: 4, height: 4), opaqueRect: CGRect(x: 0, y: 0, width: 4, height: 4))

        let marker = LocationAdvertisementMarker(advertisement: advertisement, locationDot: locationDot)

        XCTAssertEqual(marker.layout.advertisementFrame.size, CGSize(width: 10, height: 20))
        XCTAssertEqual(marker.layout.canvasSize, CGSize(width: 10, height: 20))
        XCTAssertEqual(marker.image.size, CGSize(width: 10, height: 20))
        XCTAssertEqual(marker.layout.anchor, CGPoint(x: 0.5, y: 0.5))
    }

    private func makeImage(size: CGSize, opaqueRect: CGRect) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.red.setFill()
            context.fill(opaqueRect)
        }
    }
}
