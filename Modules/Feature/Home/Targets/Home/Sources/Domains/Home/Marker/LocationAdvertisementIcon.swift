import UIKit

import NMapsMap

struct LocationAdvertisementIconLayout: Equatable {
    static let untrimmedAnchor = CGPoint(x: 0.5, y: 0.5)

    let cropRect: CGRect?
    let size: CGSize
    let anchor: CGPoint

    init(pixelSize: CGSize, opaqueBounds: CGRect?, serverSize: CGSize?) {
        guard let opaqueBounds,
              !opaqueBounds.isEmpty,
              pixelSize.width > 0,
              pixelSize.height > 0 else {
            self.cropRect = nil
            self.size = serverSize ?? .zero
            self.anchor = Self.untrimmedAnchor
            return
        }

        let widthRatio = opaqueBounds.width / pixelSize.width
        let heightRatio = opaqueBounds.height / pixelSize.height
        let originalAnchorPoint = CGPoint(
            x: pixelSize.width * Self.untrimmedAnchor.x,
            y: pixelSize.height * Self.untrimmedAnchor.y
        )

        self.cropRect = opaqueBounds
        self.size = serverSize.map {
            CGSize(width: $0.width * widthRatio, height: $0.height * heightRatio)
        } ?? .zero
        self.anchor = CGPoint(
            x: (originalAnchorPoint.x - opaqueBounds.minX) / opaqueBounds.width,
            y: (originalAnchorPoint.y - opaqueBounds.minY) / opaqueBounds.height
        )
    }
}

struct LocationAdvertisementIcon {
    let image: UIImage
    let layout: LocationAdvertisementIconLayout

    init(image: UIImage, serverSize: CGSize?) {
        guard let cgImage = image.cgImage else {
            self.image = image
            self.layout = LocationAdvertisementIconLayout(pixelSize: .zero, opaqueBounds: nil, serverSize: serverSize)
            return
        }

        let layout = LocationAdvertisementIconLayout(
            pixelSize: CGSize(width: cgImage.width, height: cgImage.height),
            opaqueBounds: Self.opaqueBounds(of: cgImage),
            serverSize: serverSize
        )

        if let cropRect = layout.cropRect,
           let cropped = cgImage.cropping(to: cropRect) {
            self.image = UIImage(cgImage: cropped, scale: image.scale, orientation: image.imageOrientation)
            self.layout = layout
        } else {
            self.image = image
            self.layout = LocationAdvertisementIconLayout(pixelSize: .zero, opaqueBounds: nil, serverSize: serverSize)
        }
    }

    static func opaqueBounds(of cgImage: CGImage) -> CGRect? {
        let width = cgImage.width
        let height = cgImage.height
        let bytesPerPixel = 4
        let bytesPerRow = width * bytesPerPixel
        var pixels = [UInt8](repeating: 0, count: height * bytesPerRow)

        let didDraw = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: bytesPerRow,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard didDraw else { return nil }

        var minX = width
        var minY = height
        var maxX = -1
        var maxY = -1
        for row in 0..<height {
            let rowStart = row * bytesPerRow
            for column in 0..<width where pixels[rowStart + column * bytesPerPixel + 3] > 0 {
                minX = min(minX, column)
                maxX = max(maxX, column)
                minY = min(minY, row)
                maxY = max(maxY, row)
            }
        }
        guard maxX >= minX, maxY >= minY else { return nil }

        return CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
    }
}

extension NMFLocationOverlay {
    func applyAdvertisementSubIcon(_ icon: LocationAdvertisementIcon) {
        subIcon = NMFOverlayImage(image: icon.image)
        subIconWidth = icon.layout.size.width
        subIconHeight = icon.layout.size.height
        subAnchor = icon.layout.anchor
    }
}
