//
//  ConversionService.swift
//  HDR Heic Converter
//

import AppKit
import Foundation

enum ConversionResult {
    case success(inputURL: URL, outputURL: URL)
    case failed(inputURL: URL, error: Error)
}

actor ConversionService {
    private let extractor = HeicGainMapExtractor()
    private let writer = JpegGainMapWriter()

    func convert(
        inputURL: URL,
        outputURL: URL,
        jpegQuality: Double
    ) -> ConversionResult {
        do {
            let image = try extractor.extract(from: inputURL)
            try writer.write(
                sdrImage: image.sdrImage,
                hdrImage: image.hdrImage,
                contentHeadroom: image.headroom,
                quality: jpegQuality,
                to: outputURL
            )
            return .success(inputURL: inputURL, outputURL: outputURL)
        } catch {
            return .failed(inputURL: inputURL, error: error)
        }
    }

    func validateInput(_ url: URL) -> Bool {
        guard ["heic", "heif"].contains(url.pathExtension.lowercased()),
              FileManager.default.isReadableFile(atPath: url.path) else {
            return false
        }
        return extractor.isHDR(at: url)
    }
}

enum FileHelper {
    static func getSuggestedOutputURL(for inputURL: URL) -> URL {
        let directory = inputURL.deletingLastPathComponent()
        let fileName = inputURL.deletingPathExtension().lastPathComponent
        return directory.appendingPathComponent("\(fileName)_HDR.jpg")
    }

    static func savePanel(suggestedName: String) -> URL? {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.jpeg]
        panel.nameFieldStringValue = suggestedName
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        return panel.runModal() == .OK ? panel.url : nil
    }
}
