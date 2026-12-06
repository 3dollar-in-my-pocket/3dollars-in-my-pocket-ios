import UIKit
import XCTest

@testable import Home

final class LocationAdvertisementIconTests: XCTestCase {
    private let pixelSize = CGSize(width: 500, height: 545)
    private let speechBubbleBounds = CGRect(x: 10, y: 32, width: 480, height: 244)
    private let serverWidth: CGFloat = 90
    private let serverHeight: CGFloat = 98

    func test_TH1662_TC6_투명가장자리를자르면_표시크기는서버크기에자른비율을곱한다() {
        let layout = makeLayout(opaqueBounds: speechBubbleBounds)

        XCTAssertEqual(layout.cropRect, speechBubbleBounds)
        XCTAssertEqual(layout.size.width, 90 * 480 / 500, accuracy: 0.0001)
        XCTAssertEqual(layout.size.height, 98 * 244 / 545, accuracy: 0.0001)
    }

    func test_TH1662_TC6_투명가장자리를자르면_기준점은원본중앙이있던자리다() {
        let layout = makeLayout(opaqueBounds: speechBubbleBounds)

        XCTAssertEqual(layout.anchor.x, (250 - 10) / 480, accuracy: 0.0001)
        XCTAssertEqual(layout.anchor.y, (272.5 - 32) / 244, accuracy: 0.0001)
    }

    func test_TH1662_TC6_자른이미지의화면위치는_원본이미지에서보이던위치와같다() {
        let layout = makeLayout(opaqueBounds: speechBubbleBounds)

        assertSameScreenPosition(layout, visibleBounds: speechBubbleBounds)
    }

    func test_TH1662_TC6_보이는영역이원본중앙보다위에서끝나도_기준점이0과1사이이고화면위치는같다() {
        let bubbleAboveCenter = CGRect(x: 10, y: 32, width: 480, height: 150)

        let layout = makeLayout(opaqueBounds: bubbleAboveCenter)

        XCTAssertEqual(layout.cropRect?.minY, 32)
        XCTAssertEqual(layout.cropRect?.maxY, 273)
        XCTAssertTrue((0...1).contains(layout.anchor.x))
        XCTAssertTrue((0...1).contains(layout.anchor.y))
        assertSameScreenPosition(layout, visibleBounds: bubbleAboveCenter)
    }

    func test_TH1662_TC6_아이콘을만들면_이미지가불투명영역크기로잘리고_서버크기비율로줄어든다() {
        let image = makeImage(size: CGSize(width: 10, height: 20), opaqueRect: CGRect(x: 2, y: 3, width: 4, height: 8))

        let icon = LocationAdvertisementIcon(image: image, serverWidth: 5, serverHeight: 10)

        XCTAssertEqual(icon.image.cgImage?.width, 4)
        XCTAssertEqual(icon.image.cgImage?.height, 8)
        XCTAssertEqual(icon.layout.size.width, 2, accuracy: 0.0001)
        XCTAssertEqual(icon.layout.size.height, 4, accuracy: 0.0001)
    }

    func test_TH1662_TC7_불투명영역은_알파가있는픽셀만감싼다() throws {
        let image = makeImage(size: CGSize(width: 10, height: 20), opaqueRect: CGRect(x: 2, y: 3, width: 4, height: 5))
        let cgImage = try XCTUnwrap(image.cgImage)

        let bounds = LocationAdvertisementIcon.opaqueBounds(of: cgImage)

        XCTAssertEqual(bounds, CGRect(x: 2, y: 3, width: 4, height: 5))
    }

    func test_TH1662_TC8_완전히투명한이미지는_자르지않고원본중앙을기준점으로쓴다() {
        let image = makeImage(size: CGSize(width: 10, height: 20), opaqueRect: nil)

        let icon = LocationAdvertisementIcon(image: image, serverWidth: 30, serverHeight: 60)

        XCTAssertNil(icon.layout.cropRect)
        XCTAssertEqual(icon.image.cgImage?.width, 10)
        XCTAssertEqual(icon.image.cgImage?.height, 20)
        XCTAssertEqual(icon.layout.size, CGSize(width: 30, height: 60))
        XCTAssertEqual(icon.layout.anchor, CGPoint(x: 0.5, y: 0.5))
    }

    func test_TH1662_TC8_회전정보가있는이미지는_자르지않고원본그대로쓴다() throws {
        let upright = makeImage(size: CGSize(width: 10, height: 20), opaqueRect: CGRect(x: 2, y: 3, width: 4, height: 5))
        let cgImage = try XCTUnwrap(upright.cgImage)
        let rotated = UIImage(cgImage: cgImage, scale: 1, orientation: .right)

        let icon = LocationAdvertisementIcon(image: rotated, serverWidth: 30, serverHeight: 60)

        XCTAssertNil(icon.layout.cropRect)
        XCTAssertTrue(icon.image === rotated)
        XCTAssertEqual(icon.layout.size, CGSize(width: 30, height: 60))
        XCTAssertEqual(icon.layout.anchor, CGPoint(x: 0.5, y: 0.5))
    }

    func test_TH1662_TC8_서버크기가없으면_표시크기를0으로두어_이미지크기를쓴다() {
        let layout = LocationAdvertisementIconLayout(
            pixelSize: pixelSize,
            opaqueBounds: speechBubbleBounds,
            serverWidth: nil,
            serverHeight: nil
        )

        XCTAssertEqual(layout.size, .zero)
        XCTAssertEqual(layout.cropRect, speechBubbleBounds)
    }

    func test_TH1662_TC8_서버크기가한쪽만있으면_있는축만비율로줄이고없는축은0이다() {
        let layout = LocationAdvertisementIconLayout(
            pixelSize: pixelSize,
            opaqueBounds: speechBubbleBounds,
            serverWidth: serverWidth,
            serverHeight: nil
        )

        XCTAssertEqual(layout.size.width, 90 * 480 / 500, accuracy: 0.0001)
        XCTAssertEqual(layout.size.height, 0)
    }

    private func makeLayout(opaqueBounds: CGRect) -> LocationAdvertisementIconLayout {
        LocationAdvertisementIconLayout(
            pixelSize: pixelSize,
            opaqueBounds: opaqueBounds,
            serverWidth: serverWidth,
            serverHeight: serverHeight
        )
    }

    private func assertSameScreenPosition(
        _ layout: LocationAdvertisementIconLayout,
        visibleBounds: CGRect,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        guard let cropRect = layout.cropRect else {
            return XCTFail("cropRect 가 없다", file: file, line: line)
        }
        let pointPerPixelX = serverWidth / pixelSize.width
        let pointPerPixelY = serverHeight / pixelSize.height
        let expectedTopLeftFromAnchor = CGPoint(
            x: -serverWidth * 0.5 + cropRect.minX * pointPerPixelX,
            y: -serverHeight * 0.5 + cropRect.minY * pointPerPixelY
        )

        let croppedTopLeftFromAnchor = CGPoint(
            x: -layout.anchor.x * layout.size.width,
            y: -layout.anchor.y * layout.size.height
        )

        XCTAssertTrue(cropRect.contains(visibleBounds), file: file, line: line)
        XCTAssertEqual(croppedTopLeftFromAnchor.x, expectedTopLeftFromAnchor.x, accuracy: 0.0001, file: file, line: line)
        XCTAssertEqual(croppedTopLeftFromAnchor.y, expectedTopLeftFromAnchor.y, accuracy: 0.0001, file: file, line: line)
    }

    private func makeImage(size: CGSize, opaqueRect: CGRect?) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            guard let opaqueRect else { return }
            UIColor.red.setFill()
            context.fill(opaqueRect)
        }
    }
}
