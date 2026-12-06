import UIKit

import NMapsMap

struct LocationAdvertisementIconLayout: Equatable {
    static let untrimmedAnchor = CGPoint(x: 0.5, y: 0.5)

    let cropRect: CGRect?
    let size: CGSize
    let anchor: CGPoint

    init(pixelSize: CGSize, opaqueBounds: CGRect?, serverWidth: CGFloat?, serverHeight: CGFloat?) {
        guard let opaqueBounds,
              !opaqueBounds.isEmpty,
              pixelSize.width > 0,
              pixelSize.height > 0 else {
            self.cropRect = nil
            self.size = CGSize(width: serverWidth ?? 0, height: serverHeight ?? 0)
            self.anchor = Self.untrimmedAnchor
            return
        }

        let anchorPoint = CGPoint(
            x: pixelSize.width * Self.untrimmedAnchor.x,
            y: pixelSize.height * Self.untrimmedAnchor.y
        )
        let anchorPixel = CGRect(x: floor(anchorPoint.x), y: floor(anchorPoint.y), width: 1, height: 1)
        let imageBounds = CGRect(origin: .zero, size: pixelSize)
        let cropRect = opaqueBounds.union(anchorPixel).intersection(imageBounds)

        self.cropRect = cropRect
        self.size = CGSize(
            width: serverWidth.map { $0 * cropRect.width / pixelSize.width } ?? 0,
            height: serverHeight.map { $0 * cropRect.height / pixelSize.height } ?? 0
        )
        self.anchor = CGPoint(
            x: (anchorPoint.x - cropRect.minX) / cropRect.width,
            y: (anchorPoint.y - cropRect.minY) / cropRect.height
        )
    }
}

struct LocationAdvertisementIcon {
    let image: UIImage
    let layout: LocationAdvertisementIconLayout

    init(image: UIImage, serverWidth: CGFloat?, serverHeight: CGFloat?) {
        let untrimmedLayout = LocationAdvertisementIconLayout(
            pixelSize: .zero,
            opaqueBounds: nil,
            serverWidth: serverWidth,
            serverHeight: serverHeight
        )
        guard image.imageOrientation == .up,
              let cgImage = image.cgImage else {
            self.image = image
            self.layout = untrimmedLayout
            return
        }

        let layout = LocationAdvertisementIconLayout(
            pixelSize: CGSize(width: cgImage.width, height: cgImage.height),
            opaqueBounds: Self.opaqueBounds(of: cgImage),
            serverWidth: serverWidth,
            serverHeight: serverHeight
        )

        if let cropRect = layout.cropRect,
           let cropped = cgImage.cropping(to: cropRect) {
            self.image = UIImage(cgImage: cropped, scale: image.scale, orientation: .up)
            self.layout = layout
        } else {
            self.image = image
            self.layout = untrimmedLayout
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
