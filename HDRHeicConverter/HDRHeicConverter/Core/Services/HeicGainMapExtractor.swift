//
//  HeicGainMapExtractor.swift
//  HDR Heic Converter
//
//  Created by Claude
//

import AppKit
import CoreImage
import Foundation

// MARK: - Extraction Errors

enum ExtractionError: LocalizedError {
    case loadFailed
    case noGainMap
    case invalidFormat

    var errorDescription: String? {
        switch self {
        case .loadFailed:
            return "无法加载图片"
        case .noGainMap:
            return "未找到 HDR Gain Map 信息"
        case .invalidFormat:
            return "不支持的图片格式"
        }
    }
}

// MARK: - HEIC Gain Map Extractor

final class HeicGainMapExtractor {
    struct ExtractedGainMap {
        let mainImage: CGImage
        let gainMap: CGImage?
        let metadata: GainMapMetadata
        let ciImage: CIImage
    }

    private let ciContext = CIContext()

    func extract(from url: URL) throws -> ExtractedGainMap {
        // 1. 加载主图
        guard let ciImage = CIImage(contentsOf: url) else {
            throw ExtractionError.loadFailed
        }

        // 2. 提取 Gain Map (macOS 14+)
        var gainMapCI: CIImage?
        if let gainMap = CIImage(contentsOf: url, options: [
            .init(rawValue: kCIImageAuxiliaryHDRGainMap): true
        ]) {
            gainMapCI = gainMap
        }

        // 3. 解析元数据
        let metadata = parseMetadata(from: ciImage)

        // 4. 渲染主图为 CGImage
        guard let mainCG = ciContext.createCGImage(ciImage, from: ciImage.extent) else {
            throw ExtractionError.loadFailed
        }

        // 5. 渲染增益图为 CGImage（如果存在）
        var gainMapCG: CGImage?
        if let gainMapCI = gainMapCI {
            gainMapCG = ciContext.createCGImage(gainMapCI, from: gainMapCI.extent)
        }

        return ExtractedGainMap(
            mainImage: mainCG,
            gainMap: gainMapCG,
            metadata: metadata,
            ciImage: ciImage
        )
    }

    // MARK: - Metadata Parsing

    private func parseMetadata(from ciImage: CIImage) -> GainMapMetadata {
        // 尝试从 CIImage 的属性中解析 HDR 元数据
        var metadata = GainMapMetadata.default

        // 获取图片属性
        if let properties = ciImage.properties as? [String: Any] {
            // 尝试从 EXIF 中读取
            if let exifDict = properties[kCGImagePropertyExifDictionary as String] as? [String: Any] {
                if let capacityMax = exifDict["HDRCapacityMax" as CFString] as? Double {
                    metadata.hdrCapacityMax = capacityMax
                }
                if let capacityMin = exifDict["HDRCapacityMin" as CFString] as? Double {
                    metadata.hdrCapacityMin = capacityMin
                }
                if let gamma = exifDict["GainMapGamma" as CFString] as? Double {
                    metadata.gamma = gamma
                }
                if let offsetSDR = exifDict["GainMapOffsetSDR" as CFString] as? Double {
                    metadata.offsetSDR = offsetSDR
                }
                if let offsetHDR = exifDict["GainMapOffsetHDR" as CFString] as? Double {
                    metadata.offsetHDR = offsetHDR
                }
            }
        }

        return metadata
    }

    // MARK: - Validation

    func hasGainMap(at url: URL) -> Bool {
        guard let image = CIImage(contentsOf: url) else {
            return false
        }
        return CIImage(contentsOf: url, options: [
            .init(rawValue: kCIImageAuxiliaryHDRGainMap): true
        ]) != nil
    }
}

// MARK: - CIImage Options Keys

private extension String {
    static let kCIImageAuxiliaryHDRGainMap = kCIImageAuxiliaryHDRGainMap as String
}
