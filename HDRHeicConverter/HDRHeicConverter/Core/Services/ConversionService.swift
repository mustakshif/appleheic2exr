//
//  ConversionService.swift
//  HDR Heic Converter
//
//  Created by Claude
//

import AppKit
import Foundation

// MARK: - Conversion Result

enum ConversionResult {
    case success(inputURL: URL, outputURL: URL)
    case failed(inputURL: URL, error: Error)
}

// MARK: - Conversion Service

actor ConversionService {
    private let extractor = HeicGainMapExtractor()
    private let writer = JpegGainMapWriter()
    private var currentTask: Task<Void, Never>?

    func cancel() {
        currentTask?.cancel()
        currentTask = nil
    }

    func convert(
        inputURL: URL,
        outputURL: URL,
        settings: ExportSettings
    ) async -> ConversionResult {
        do {
            // 1. 提取 Gain Map
            let extracted = try extractor.extract(from: inputURL)

            // 2. 应用设置的元数据（如果有手动调整）
            var finalMetadata = extracted.metadata
            if !settings.useAutoDetected {
                finalMetadata = GainMapMetadata(
                    version: finalMetadata.version,
                    hdrCapacityMax: settings.hdrCapacityMax,
                    hdrCapacityMin: settings.hdrCapacityMin,
                    gamma: settings.gamma,
                    offsetSDR: settings.offsetSDR,
                    offsetHDR: settings.offsetHDR
                )
            }

            // 3. 写入 JPEG
            try writer.write(
                mainImage: extracted.mainImage,
                gainMap: extracted.gainMap,
                metadata: finalMetadata,
                settings: settings,
                to: outputURL
            )

            return .success(inputURL: inputURL, outputURL: outputURL)

        } catch {
            return .failed(inputURL: inputURL, error: error)
        }
    }

    func convertBatch(
        tasks: [(inputURL: URL, outputURL: URL)],
        settings: ExportSettings,
        progress: @escaping (Int, Int) -> Void
    ) async -> AsyncStream<ConversionResult> {
        return AsyncStream { continuation in
            currentTask = Task {
                for (index, task) in tasks.enumerated() {
                    if Task.isCancelled {
                        continuation.finish()
                        return
                    }

                    let result = await convert(
                        inputURL: task.inputURL,
                        outputURL: task.outputURL,
                        settings: settings
                    )

                    progress(index + 1, tasks.count)
                    continuation.yield(result)
                }
                continuation.finish()
            }
        }
    }

    func validateInput(_ url: URL) -> Bool {
        // 检查文件扩展名
        guard url.pathExtension.lowercased() == "heic" else {
            return false
        }

        // 检查文件是否可读
        guard FileManager.default.isReadableFile(atPath: url.path) else {
            return false
        }

        // 检查是否包含 Gain Map
        return extractor.hasGainMap(at: url)
    }
}

// MARK: - File Helper

enum FileHelper {
    static func getSuggestedOutputURL(for inputURL: URL) -> URL {
        let directory = inputURL.deletingLastPathComponent()
        let fileName = inputURL.deletingPathExtension().lastPathComponent
        return directory.appendingPathComponent("\(fileName)_HDR.jpg")
    }

    static func openPanel() -> [URL] {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.heic]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true

        let response = panel.runModal()
        guard response == .OK else {
            return []
        }

        return panel.urls
    }

    static func savePanel(suggestedName: String) -> URL? {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.jpeg]
        panel.nameFieldStringValue = suggestedName
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false

        let response = panel.runModal()
        guard response == .OK else {
            return nil
        }

        return panel.url
    }
}
