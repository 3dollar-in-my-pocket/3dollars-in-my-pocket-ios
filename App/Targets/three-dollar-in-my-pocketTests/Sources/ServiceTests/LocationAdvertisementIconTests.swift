import UIKit
import XCTest

@testable import Home

final class LocationAdvertisementIconTests: XCTestCase {
    private let pixelSize = CGSize(width: 500, height: 545)
    private let speechBubbleBounds = CGRect(x: 10, y: 32, width: 480, height: 244)
    private let serverSize = CGSize(width: 90, height: 98)

    func test_TH1662_TC6_투명가장자리를자르면_표시크기는서버크기에자른비율을곱한다() {
        let layout = LocationAdvertisementIconLayout(
            pixelSize: pixelSize,
            opaqueBounds: speechBubbleBounds,
            serverSize: serverSize
        )

        XCTAssertEqual(layout.cropRect, speechBubbleBounds)
        XCTAssertEqual(layout.size.width, 90 * 480 / 500, accuracy: 0.0001)
        XCTAssertEqual(layout.size.height, 98 * 244 / 545, accuracy: 0.0001)
    }

    func test_TH1662_TC6_투명가장자리를자르면_기준점은원본중앙이있던자리다() {
        let layout = LocationAdvertisementIconLayout(
            pixelSize: pixelSize,
            opaqueBounds: speechBubbleBounds,
            serverSize: serverSize
        )

        XCTAssertEqual(layout.anchor.x, (250 - 10) / 480, accuracy: 0.0001)
        XCTAssertEqual(layout.anchor.y, (272.5 - 32) / 244, accuracy: 0.0001)
    }

    func test_TH1662_TC6_자른이미지의화면위치는_원본이미지에서보이던위치와같다() {
        let layout = LocationAdvertisementIconLayout(
            pixelSize: pixelSize,
            opaqueBounds: speechBubbleBounds,
            serverSize: serverSize
        )
        let pointPerPixelX = serverSize.width / pixelSize.width
        let pointPerPixelY = serverSize.height / pixelSize.height
        let originalTopLeftFromAnchor = CGPoint(x: -serverSize.width * 0.5, y: -serverSize.height * 0.5)
        let expectedTopLeftFromAnchor = CGPoint(
            x: originalTopLeftFromAnchor.x + speechBubbleBounds.minX * pointPerPixelX,
            y: originalTopLeftFromAnchor.y + speechBubbleBounds.minY * pointPerPixelY
        )

        let croppedTopLeftFromAnchor = CGPoint(
            x: -layout.anchor.x * layout.size.width,
            y: -layout.anchor.y * layout.size.height
        )

        XCTAssertEqual(croppedTopLeftFromAnchor.x, expectedTopLeftFromAnchor.x, accuracy: 0.0001)
        XCTAssertEqual(croppedTopLeftFromAnchor.y, expectedTopLeftFromAnchor.y, accuracy: 0.0001)
    }

    func test_TH1662_TC6_아이콘을만들면_이미지가불투명영역크기로잘린다() {
        let image = makeImage(size: CGSize(width: 10, height: 20), opaqueRect: CGRect(x: 2, y: 3, width: 4, height: 5))

        let icon = LocationAdvertisementIcon(image: image, serverSize: CGSize(width: 10, height: 20))

        XCTAssertEqual(icon.image.cgImage?.width, 4)
        XCTAssertEqual(icon.image.cgImage?.height, 5)
        XCTAssertEqual(icon.layout.size.width, 4, accuracy: 0.0001)
        XCTAssertEqual(icon.layout.size.height, 5, accuracy: 0.0001)
    }

    func test_TH1662_TC7_불투명영역은_알파가있는픽셀만감싼다() throws {
        let image = makeImage(size: CGSize(width: 10, height: 20), opaqueRect: CGRect(x: 2, y: 3, width: 4, height: 5))
        let cgImage = try XCTUnwrap(image.cgImage)

        let bounds = LocationAdvertisementIcon.opaqueBounds(of: cgImage)

        XCTAssertEqual(bounds, CGRect(x: 2, y: 3, width: 4, height: 5))
    }

    func test_TH1662_TC8_완전히투명한이미지는_자르지않고원본중앙을기준점으로쓴다() {
        let image = makeImage(size: CGSize(width: 10, height: 20), opaqueRect: nil)

        let icon = LocationAdvertisementIcon(image: image, serverSize: CGSize(width: 30, height: 60))

        XCTAssertNil(icon.layout.cropRect)
        XCTAssertEqual(icon.image.cgImage?.width, 10)
        XCTAssertEqual(icon.image.cgImage?.height, 20)
        XCTAssertEqual(icon.layout.size, CGSize(width: 30, height: 60))
        XCTAssertEqual(icon.layout.anchor, CGPoint(x: 0.5, y: 0.5))
    }

    func test_TH1662_TC8_서버크기가없으면_표시크기를0으로두어_이미지크기를쓴다() {
        let layout = LocationAdvertisementIconLayout(
            pixelSize: pixelSize,
            opaqueBounds: speechBubbleBounds,
            serverSize: nil
        )

        XCTAssertEqual(layout.size, .zero)
        XCTAssertEqual(layout.cropRect, speechBubbleBounds)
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
