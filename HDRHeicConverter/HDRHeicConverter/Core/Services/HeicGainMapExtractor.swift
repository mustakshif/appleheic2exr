//
//  HeicGainMapExtractor.swift
//  HDR Heic Converter
//

import CoreImage
import Foundation
import ImageIO

enum ExtractionError: LocalizedError {
    case loadFailed
    case notHDR
    case renderFailed

    var errorDescription: String? {
        switch self {
        case .loadFailed:
            return "无法读取图像"
        case .notHDR:
            return "文件不包含可解码的 HDR 图像"
        case .renderFailed:
            return "无法渲染 HDR 图像"
        }
    }
}

/// Decodes both renditions of an Adaptive HDR image.
///
/// ImageIO's explicit decode request is required for the TMAP-based HEIC files
/// produced by recent Apple systems. Looking only for an auxiliary gain map
/// incorrectly classifies these files as SDR.
final class HeicGainMapExtractor {
    struct ExtractedImage {
        let sdrImage: CIImage
        let hdrImage: CIImage
        let headroom: Float
    }

    func extract(from url: URL) throws -> ExtractedImage {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let hdrCGImage = CGImageSourceCreateImageAtIndex(
                source,
                0,
                [
                    kCGImageSourceDecodeRequest: kCGImageSourceDecodeToHDR,
                    kCGImageSourceShouldCacheImmediately: true
                ] as CFDictionary
              ),
              let sdrImage = CIImage(
                contentsOf: url,
                options: [.applyOrientationProperty: true]
              ) else {
            throw ExtractionError.loadFailed
        }

        let headroom = hdrCGImage.contentHeadroom
        guard headroom > 1 else {
            throw ExtractionError.notHDR
        }

        let orientation = imageOrientation(from: source)
        let hdrImage = try renderLinearHDR(
            hdrCGImage,
            headroom: headroom,
            orientation: orientation
        )

        return ExtractedImage(
            sdrImage: sdrImage,
            hdrImage: hdrImage,
            headroom: headroom
        )
    }

    func isHDR(at url: URL) -> Bool {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(
                source,
                0,
                [kCGImageSourceDecodeRequest: kCGImageSourceDecodeToHDR] as CFDictionary
              ) else {
            return false
        }
        return image.contentHeadroom > 1
    }

    private func imageOrientation(from source: CGImageSource) -> Int32 {
        guard let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil),
              let value = (properties as NSDictionary)[kCGImagePropertyOrientation] as? NSNumber else {
            return 1
        }
        return value.int32Value
    }

    private func renderLinearHDR(
        _ source: CGImage,
        headroom: Float,
        orientation: Int32
    ) throws -> CIImage {
        guard let colorSpace = CGColorSpace(name: CGColorSpace.extendedLinearDisplayP3) else {
            throw ExtractionError.renderFailed
        }

        let bytesPerRow = source.width * 8
        var pixels = Data(count: bytesPerRow * source.height)
        let bitmapInfo = CGBitmapInfo.byteOrder16Little.rawValue
            | CGBitmapInfo.floatComponents.rawValue
            | CGImageAlphaInfo.premultipliedLast.rawValue

        let rendered: CGImage? = pixels.withUnsafeMutableBytes { buffer in
            guard let context = CGContext(
                data: buffer.baseAddress,
                width: source.width,
                height: source.height,
                bitsPerComponent: 16,
                bytesPerRow: bytesPerRow,
                space: colorSpace,
                bitmapInfo: bitmapInfo
            ) else {
                return nil
            }

            _ = context.setEDRTargetHeadroom(headroom)
            context.draw(
                source,
                in: CGRect(x: 0, y: 0, width: source.width, height: source.height)
            )
            return context.makeImage()
        }

        guard let rendered,
              let tagged = CGImageCreateCopyWithContentHeadroom(headroom, rendered) else {
            throw ExtractionError.renderFailed
        }

        return CIImage(cgImage: tagged, options: [.colorSpace: colorSpace])
            .oriented(forExifOrientation: orientation)
    }
}
