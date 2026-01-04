//
//  ExportSettings.swift
//  HDR Heic Converter
//
//  Created by Claude
//

import Foundation
import Observation

// MARK: - Export Preset

struct ExportPreset: Identifiable, Codable {
    let id: UUID
    var name: String
    var hdrCapacityMin: Double
    var hdrCapacityMax: Double
    var gamma: Double
    var offsetSDR: Double
    var offsetHDR: Double
    var jpegQuality: Double

    static let `default` = ExportPreset(
        id: UUID(),
        name: "标准",
        hdrCapacityMin: 1.0,
        hdrCapacityMax: 4.0,
        gamma: 1.0,
        offsetSDR: 0.0,
        offsetHDR: 0.5,
        jpegQuality: 0.9
    )

    static let soft = ExportPreset(
        id: UUID(),
        name: "柔和",
        hdrCapacityMin: 1.0,
        hdrCapacityMax: 2.5,
        gamma: 1.2,
        offsetSDR: 0.0,
        offsetHDR: 0.3,
        jpegQuality: 0.9
    )

    static let strong = ExportPreset(
        id: UUID(),
        name: "强烈",
        hdrCapacityMin: 0.8,
        hdrCapacityMax: 6.0,
        gamma: 0.9,
        offsetSDR: -0.1,
        offsetHDR: 0.7,
        jpegQuality: 0.95
    )
}

// MARK: - Export Settings

@Observable
final class ExportSettings {
    // MARK: - UserDefaults Keys

    private let customPresetsKey = "customExportPresets"
    private let preserveExifKey = "preserveExif"

    // MARK: - Properties

    // HDR Capacity 动态范围
    var hdrCapacityMin: Double = 1.0      // 范围: 0.5 ~ 1.0
    var hdrCapacityMax: Double = 4.0      // 范围: 2.0 ~ 8.0

    // 增益图 Gamma
    var gamma: Double = 1.0               // 范围: 0.8 ~ 1.5

    // 亮度偏移
    var offsetSDR: Double = 0.0           // 范围: -0.5 ~ 0.5
    var offsetHDR: Double = 0.5           // 范围: 0.0 ~ 1.0

    // JPEG 质量
    var jpegQuality: Double = 0.9         // 范围: 0.5 ~ 1.0

    // 是否保留原始 EXIF
    var preserveExif: Bool {
        didSet {
            UserDefaults.standard.set(preserveExif, forKey: preserveExifKey)
        }
    }

    // 来源：自动检测 或 手动设置
    var useAutoDetected: Bool = true

    // 当前选中的预设
    var selectedPreset: ExportPreset? = nil
    var customPresets: [ExportPreset] {
        didSet {
            savePresetsToDisk()
        }
    }

    init() {
        // 从 UserDefaults 加载设置
        self.preserveExif = UserDefaults.standard.bool(forKey: preserveExifKey)
        loadPresetsFromDisk()
    }

    // MARK: - Persistence

    private func savePresetsToDisk() {
        guard let data = try? JSONEncoder().encode(customPresets) else { return }
        UserDefaults.standard.set(data, forKey: customPresetsKey)
    }

    private func loadPresetsFromDisk() {
        guard let data = UserDefaults.standard.data(forKey: customPresetsKey),
              let presets = try? JSONDecoder().decode([ExportPreset].self, from: data) else {
            customPresets = []
            return
        }
        customPresets = presets
    }

    // 从元数据初始化（自动检测）
    func update(from metadata: GainMapMetadata) {
        if useAutoDetected {
            hdrCapacityMin = metadata.hdrCapacityMin
            hdrCapacityMax = metadata.hdrCapacityMax
            gamma = metadata.gamma
            offsetSDR = metadata.offsetSDR
            offsetHDR = metadata.offsetHDR
        }
    }

    // 重置为自动
    func resetToAuto(from metadata: GainMapMetadata) {
        useAutoDetected = true
        update(from: metadata)
        selectedPreset = nil
    }

    // 应用预设
    func applyPreset(_ preset: ExportPreset) {
        hdrCapacityMin = preset.hdrCapacityMin
        hdrCapacityMax = preset.hdrCapacityMax
        gamma = preset.gamma
        offsetSDR = preset.offsetSDR
        offsetHDR = preset.offsetHDR
        jpegQuality = preset.jpegQuality
        selectedPreset = preset
        useAutoDetected = false
    }

    // 保存当前为预设
    func saveAsPreset(name: String) {
        let preset = ExportPreset(
            id: UUID(),
            name: name.isEmpty ? "自定义" : name,
            hdrCapacityMin: hdrCapacityMin,
            hdrCapacityMax: hdrCapacityMax,
            gamma: gamma,
            offsetSDR: offsetSDR,
            offsetHDR: offsetHDR,
            jpegQuality: jpegQuality
        )
        customPresets.append(preset)
        selectedPreset = preset
    }

    // 所有预设
    var allPresets: [ExportPreset] {
        [.default, .soft, .strong] + customPresets
    }
}

// MARK: - Gain Map Metadata

struct GainMapMetadata {
    let version: String                  // "1.0"
    let hdrCapacityMax: Double           // 最大 HDR 容量
    let hdrCapacityMin: Double           // 最小 HDR 容量
    let gamma: Double                    // 增益图 Gamma
    let offsetSDR: Double                // SDR 偏移
    let offsetHDR: Double                // HDR 偏移

    // 默认值
    static let `default` = GainMapMetadata(
        version: "1.0",
        hdrCapacityMax: 4.0,
        hdrCapacityMin: 1.0,
        gamma: 1.0,
        offsetSDR: 0.0,
        offsetHDR: 0.5
    )
}
