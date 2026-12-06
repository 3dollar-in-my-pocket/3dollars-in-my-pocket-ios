import UIKit
import XCTest

@testable import Home

final class LocationAdvertisementMarkerTests: XCTestCase {
    private let bubbleWithTailAtBottom = LocationAdvertisementMarkerLayout(
        advertisementSize: CGSize(width: 80, height: 40),
        advertisementAnchor: CGPoint(x: 0.5, y: 1),
        locationDotSize: CGSize(width: 20, height: 20),
        locationDotAnchor: CGPoint(x: 0.5, y: 0.5)
    )

    func test_TH1662_TC9_꼬리가아래중앙인광고에점을합치면_점이캔버스중앙에오도록위아래대칭으로감싼다() {
        let layout = bubbleWithTailAtBottom

        XCTAssertEqual(layout.canvasSize, CGSize(width: 80, height: 80))
        XCTAssertEqual(layout.advertisementFrame, CGRect(x: 0, y: 0, width: 80, height: 40))
        XCTAssertEqual(layout.locationDotFrame, CGRect(x: 30, y: 30, width: 20, height: 20))
        XCTAssertEqual(LocationAdvertisementMarkerLayout.anchor, CGPoint(x: 0.5, y: 0.5))
    }

    func test_TH1662_TC9_점이광고밖으로나가면_점을중앙에두고좌우대칭으로넓힌다() {
        let layout = LocationAdvertisementMarkerLayout(
            advertisementSize: CGSize(width: 40, height: 40),
            advertisementAnchor: CGPoint(x: 0, y: 0.5),
            locationDotSize: CGSize(width: 20, height: 20),
            locationDotAnchor: CGPoint(x: 0.5, y: 0.5)
        )

        XCTAssertEqual(layout.canvasSize, CGSize(width: 80, height: 40))
        XCTAssertEqual(layout.advertisementFrame, CGRect(x: 40, y: 0, width: 40, height: 40))
        XCTAssertEqual(layout.locationDotFrame, CGRect(x: 30, y: 10, width: 20, height: 20))
    }

    func test_TH1662_TC9_점의기준점이중앙이아니면_점중심이아니라기준점을위치에맞춘다() {
        let layout = LocationAdvertisementMarkerLayout(
            advertisementSize: CGSize(width: 80, height: 40),
            advertisementAnchor: CGPoint(x: 0.5, y: 1),
            locationDotSize: CGSize(width: 20, height: 30),
            locationDotAnchor: CGPoint(x: 0.5, y: 0.25)
        )

        XCTAssertEqual(layout.canvasSize, CGSize(width: 80, height: 80))
        XCTAssertEqual(layout.locationDotFrame, CGRect(x: 30, y: 32.5, width: 20, height: 30))
    }

    func test_TH1662_TC9_합친마커의광고위치는_점기준으로자르기전광고와같다() {
        let advertisementLayout = TrimmedOverlayImageLayout(
            pixelSize: CGSize(width: 500, height: 545),
            opaqueBounds: CGRect(x: 10, y: 32, width: 480, height: 244),
            serverWidth: 90,
            serverHeight: 98
        )
        let layout = LocationAdvertisementMarkerLayout(
            advertisementSize: advertisementLayout.size,
            advertisementAnchor: advertisementLayout.anchor,
            locationDotSize: CGSize(width: 36, height: 36),
            locationDotAnchor: CGPoint(x: 0.5, y: 0.5)
        )
        let locationPoint = CGPoint(x: layout.canvasSize.width / 2, y: layout.canvasSize.height / 2)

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
        let locationDot = makeImage(size: CGSize(width: 4, height: 4), opaqueRect: CGRect(x: 0, y: 0, width: 4, height: 4))

        let marker = LocationAdvertisementMarker(
            advertisement: TrimmedOverlayImage(image: advertisementImage),
            locationDot: TrimmedOverlayImage(image: locationDot)
        )

        XCTAssertEqual(marker.layout.advertisementFrame.size, CGSize(width: 10, height: 20))
        XCTAssertEqual(marker.layout.canvasSize, CGSize(width: 10, height: 20))
        XCTAssertEqual(marker.image.size, CGSize(width: 10, height: 20))
    }

    func test_TH1662_TC5_점이미지의투명여백은_잘라서합쳐_캔버스가불필요하게커지지않는다() {
        let advertisementImage = makeImage(size: CGSize(width: 10, height: 20), opaqueRect: CGRect(x: 0, y: 0, width: 10, height: 20))
        let paddedLocationDot = makeImage(size: CGSize(width: 40, height: 40), opaqueRect: CGRect(x: 18, y: 18, width: 4, height: 4))

        let marker = LocationAdvertisementMarker(
            advertisement: TrimmedOverlayImage(image: advertisementImage),
            locationDot: TrimmedOverlayImage(image: paddedLocationDot)
        )

        XCTAssertEqual(marker.layout.locationDotFrame, CGRect(x: 3, y: 8, width: 4, height: 4))
        XCTAssertEqual(marker.layout.canvasSize, CGSize(width: 10, height: 20))
    }

    func test_TH1662_TC4_말풍선이나점을누르면_보이는영역으로판정한다() {
        let locationPoint = CGPoint(x: 200, y: 300)

        XCTAssertTrue(bubbleWithTailAtBottom.containsVisiblePart(CGPoint(x: 200, y: 270), locationPoint: locationPoint, iconRotationDegrees: 0, tolerance: 0))
        XCTAssertTrue(bubbleWithTailAtBottom.containsVisiblePart(CGPoint(x: 165, y: 262), locationPoint: locationPoint, iconRotationDegrees: 0, tolerance: 0))
        XCTAssertTrue(bubbleWithTailAtBottom.containsVisiblePart(CGPoint(x: 200, y: 308), locationPoint: locationPoint, iconRotationDegrees: 0, tolerance: 0))
    }

    func test_TH1662_TC5_점아래나점옆의투명영역을누르면_보이는영역이아니다() {
        let locationPoint = CGPoint(x: 200, y: 300)

        XCTAssertFalse(bubbleWithTailAtBottom.containsVisiblePart(CGPoint(x: 200, y: 330), locationPoint: locationPoint, iconRotationDegrees: 0, tolerance: 0))
        XCTAssertFalse(bubbleWithTailAtBottom.containsVisiblePart(CGPoint(x: 170, y: 305), locationPoint: locationPoint, iconRotationDegrees: 0, tolerance: 0))
        XCTAssertFalse(bubbleWithTailAtBottom.containsVisiblePart(CGPoint(x: 200, y: 255), locationPoint: locationPoint, iconRotationDegrees: 0, tolerance: 0))
    }

    func test_TH1662_TC5_터치허용반경만큼은_보이는영역바깥도보이는영역으로판정한다() {
        let locationPoint = CGPoint(x: 200, y: 300)
        let justBelowDot = CGPoint(x: 200, y: 311)

        XCTAssertFalse(bubbleWithTailAtBottom.containsVisiblePart(justBelowDot, locationPoint: locationPoint, iconRotationDegrees: 0, tolerance: 0))
        XCTAssertTrue(bubbleWithTailAtBottom.containsVisiblePart(justBelowDot, locationPoint: locationPoint, iconRotationDegrees: 0, tolerance: 2))
    }

    func test_TH1662_TC4_지도가돌아아이콘이반시계로90도돌면_왼쪽으로돌아간말풍선을눌러야광고로판정한다() {
        let locationPoint = CGPoint(x: 200, y: 300)
        let rotatedBubble = CGPoint(x: 170, y: 300)
        let whereBubbleWasBeforeRotation = CGPoint(x: 200, y: 265)

        XCTAssertTrue(bubbleWithTailAtBottom.containsVisiblePart(rotatedBubble, locationPoint: locationPoint, iconRotationDegrees: -90, tolerance: 0))
        XCTAssertFalse(bubbleWithTailAtBottom.containsVisiblePart(whereBubbleWasBeforeRotation, locationPoint: locationPoint, iconRotationDegrees: -90, tolerance: 0))
    }

    func test_TH1662_TC5_실제소재크기에서점아래30pt는_SDK터치범위안이지만_보이는영역이아니다() {
        let advertisementLayout = TrimmedOverlayImageLayout(
            pixelSize: CGSize(width: 500, height: 545),
            opaqueBounds: CGRect(x: 10, y: 32, width: 480, height: 244),
            serverWidth: 90,
            serverHeight: 98
        )
        let layout = LocationAdvertisementMarkerLayout(
            advertisementSize: advertisementLayout.size,
            advertisementAnchor: advertisementLayout.anchor,
            locationDotSize: CGSize(width: 36, height: 36),
            locationDotAnchor: CGPoint(x: 0.5, y: 0.5)
        )
        let locationPoint = CGPoint(x: 200, y: 300)
        let belowDot = CGPoint(x: 200, y: 330)
        let bubbleTop = CGPoint(x: 200, y: 262)

        XCTAssertGreaterThan(layout.canvasSize.height / 2, 30)
        XCTAssertFalse(layout.containsVisiblePart(belowDot, locationPoint: locationPoint, iconRotationDegrees: 0, tolerance: 2))
        XCTAssertTrue(layout.containsVisiblePart(bubbleTop, locationPoint: locationPoint, iconRotationDegrees: 0, tolerance: 2))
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
