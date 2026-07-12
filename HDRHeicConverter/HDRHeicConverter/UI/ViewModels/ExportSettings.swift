//
//  ExportSettings.swift
//  HDR Heic Converter
//

import Foundation
import Observation

@Observable
final class ExportSettings {
    private let jpegQualityKey = "jpegQuality"

    var jpegQuality: Double {
        didSet {
            UserDefaults.standard.set(jpegQuality, forKey: jpegQualityKey)
        }
    }

    init() {
        let savedQuality = UserDefaults.standard.double(forKey: jpegQualityKey)
        jpegQuality = savedQuality == 0 ? 0.95 : savedQuality
    }
}
