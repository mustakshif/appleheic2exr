//
//  JpegGainMapWriter.swift
//  HDR Heic Converter
//
//  Created by Claude
//

import AppKit
import CoreImage
import ImageIO
import Foundation

// MARK: - Write Errors

enum WriteError: LocalizedError {
    case destinationFailed
    case finalizeFailed
    case writeFailed

    var errorDescription: String? {
        switch self {
        case .destinationFailed:
            return "无法创建输出目标"
        case .finalizeFailed:
            return "写入失败"
        case .writeFailed:
            return "保存文件失败"
        }
    }
}

// MARK: - JPEG Gain Map Writer

final class JpegGainMapWriter {
    private let ciContext = CIContext()

    func write(
        mainImage: CGImage,
        gainMap: CGImage?,
        metadata: GainMapMetadata,
        settings: ExportSettings,
        to url: URL
    ) throws {
        var data = Data()

        guard let destination = CGImageDestinationCreateWithData(
            &data as CFMutableData,
            kUTTypeJPEG,
            1,
            nil
        ) else {
            throw WriteError.destinationFailed
        }

        // 构建主图元数据
        let imageProperties = buildImageProperties(
            metadata: metadata,
            settings: settings
        )

        // 添加主图
        CGImageDestinationAddImage(destination, mainImage, imageProperties as CFDictionary)

        // 尝试添加辅助图像（Gain Map）
        if let gainMap = gainMap {
            addAuxiliaryImageIfNeeded(gainMap: gainMap, to: destination)
        }

        // 完成写入
        guard CGImageDestinationFinalize(destination) else {
            throw WriteError.finalizeFailed
        }

        // 写入文件
        try data.write(to: url)
    }

    // MARK: - Private Methods

    private func buildImageProperties(
        metadata: GainMapMetadata,
        settings: ExportSettings
    ) -> [String: Any] {
        var properties: [String: Any] = [:]

        // EXIF 字典
        var exif: [String: Any] = [:]

        // Gain Map 相关元数据
        exif[kCGImagePropertyExifDictionary] = [
            "HDRCapacityMax": metadata.hdrCapacityMax,
            "HDRCapacityMin": metadata.hdrCapacityMin,
            "GainMapGamma": metadata.gamma,
            "GainMapOffsetSDR": metadata.offsetSDR,
            "GainMapOffsetHDR": metadata.offsetHDR
        ]

        properties[kCGImagePropertyExifDictionary] = exif

        // JPEG 质量
        properties[kCGImageDestinationLossyCompressionQuality] = settings.jpegQuality

        return properties
    }

    private func addAuxiliaryImageIfNeeded(gainMap: CGImage, to destination: CGImageDestination) {
        // macOS 14+ 可能支持 CGImageDestinationAddAuxiliaryImage
        // 使用运行时检查
        let selector = NSSelectorFromString("addAuxiliaryImage:options:")

        guard CGImageDestination.responds(to: selector),
              let addAux = CGImageDestination.method(for: selector) else {
            return
        }

        // 使用 unsafeBits 调用方法
        typealias AddAuxiliaryImageFunction = @convention(c) (
            AnyObject, Selector, CGImage, CFDictionary
        ) -> Void

        unsafeBitCast(addAux, to: AddAuxiliaryImageFunction.self)(
            destination,
            selector,
            gainMap,
            [
                kCGImageDestinationAuxiliaryImageDataType: kUTTypeJPEG
            ] as CFDictionary
        )
    }
}

// MARK: - CGImageDestination Keys

private let kCGImageDestinationAuxiliaryImageDataType = "kCGImageDestinationAuxiliaryImageDataType" as String
