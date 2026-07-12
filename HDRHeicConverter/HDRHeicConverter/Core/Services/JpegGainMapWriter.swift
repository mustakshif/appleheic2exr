//
//  JpegGainMapWriter.swift
//  HDR Heic Converter
//

import CoreImage
import Foundation
import ImageIO

enum WriteError: LocalizedError {
    case mismatchedDimensions
    case invalidDimensions
    case renderingFailed
    case encodingFailed(String)
    case verificationFailed

    var errorDescription: String? {
        switch self {
        case .mismatchedDimensions:
            return "SDR 与 HDR 图像尺寸不一致"
        case .invalidDimensions:
            return "图像尺寸无效"
        case .renderingFailed:
            return "无法生成用于 Ultra HDR 编码的像素数据"
        case .encodingFailed(let message):
            return "Ultra HDR 编码失败：\(message)"
        case .verificationFailed:
            return "输出文件未通过 HDR 验证"
        }
    }
}

/// Writes a standards-compatible Ultra HDR JPEG from matching SDR and HDR renditions.
final class JpegGainMapWriter {
    private let context = CIContext()
    private let sdrColorSpace = CGColorSpace(name: CGColorSpace.displayP3)!
    private let hdrColorSpace = CGColorSpace(name: CGColorSpace.extendedLinearDisplayP3)!

    func write(
        sdrImage: CIImage,
        hdrImage: CIImage,
        contentHeadroom: Float,
        quality: Double,
        to url: URL
    ) throws {
        guard sdrImage.extent.size == hdrImage.extent.size else {
            throw WriteError.mismatchedDimensions
        }
        let width = Int(sdrImage.extent.width.rounded())
        let height = Int(sdrImage.extent.height.rounded())
        guard width > 0, height > 0,
              width <= Int(UInt32.max), height <= Int(UInt32.max) else {
            throw WriteError.invalidDimensions
        }

        let sdrData = try render(
            sdrImage,
            width: width,
            height: height,
            format: .RGBA8,
            colorSpace: sdrColorSpace
        )
        let hdrData = try render(
            hdrImage,
            width: width,
            height: height,
            format: .RGBAh,
            colorSpace: hdrColorSpace
        )
        let encoded = try encode(
            sdrData: sdrData,
            hdrData: hdrData,
            width: width,
            height: height,
            contentHeadroom: contentHeadroom,
            quality: Int((quality * 100).rounded())
        )
        try encoded.write(to: url, options: .atomic)

        guard isUltraHDR(encoded), isHDRJPEG(at: url) else {
            try? FileManager.default.removeItem(at: url)
            throw WriteError.verificationFailed
        }
    }

    private func render(
        _ image: CIImage,
        width: Int,
        height: Int,
        format: CIFormat,
        colorSpace: CGColorSpace
    ) throws -> Data {
        let bytesPerPixel = format == .RGBAh ? 8 : 4
        var data = Data(count: width * height * bytesPerPixel)
        let rendered = data.withUnsafeMutableBytes { buffer -> Bool in
            guard let baseAddress = buffer.baseAddress else { return false }
            context.render(
                image,
                toBitmap: baseAddress,
                rowBytes: width * bytesPerPixel,
                bounds: image.extent,
                format: format,
                colorSpace: colorSpace
            )
            return true
        }
        guard rendered else { throw WriteError.renderingFailed }
        return data
    }

    private func encode(
        sdrData: Data,
        hdrData: Data,
        width: Int,
        height: Int,
        contentHeadroom: Float,
        quality: Int
    ) throws -> Data {
        var outputPointer: UnsafeMutablePointer<UInt8>?
        var outputSize = 0
        var errorMessage = [CChar](repeating: 0, count: 256)

        let success = sdrData.withUnsafeBytes { sdrBuffer in
            hdrData.withUnsafeBytes { hdrBuffer in
                errorMessage.withUnsafeMutableBufferPointer { errorBuffer in
                    UHEncodeJPEG(
                        sdrBuffer.bindMemory(to: UInt8.self).baseAddress,
                        hdrBuffer.bindMemory(to: UInt16.self).baseAddress,
                        UInt32(width),
                        UInt32(height),
                        contentHeadroom,
                        Int32(quality),
                        &outputPointer,
                        &outputSize,
                        errorBuffer.baseAddress,
                        errorBuffer.count
                    )
                }
            }
        }

        guard success == 1, let outputPointer, outputSize > 0 else {
            throw WriteError.encodingFailed(String(cString: errorMessage))
        }
        defer { UHFreeBuffer(outputPointer) }
        return Data(bytes: outputPointer, count: outputSize)
    }

    private func isUltraHDR(_ data: Data) -> Bool {
        data.withUnsafeBytes { buffer in
            guard let pointer = buffer.bindMemory(to: UInt8.self).baseAddress else { return false }
            return UHIsUltraHDR(pointer, buffer.count) == 1
        }
    }

    private func isHDRJPEG(at url: URL) -> Bool {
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
}
