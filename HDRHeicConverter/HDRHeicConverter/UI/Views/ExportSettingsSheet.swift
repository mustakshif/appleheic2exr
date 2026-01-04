//
//  ExportSettingsSheet.swift
//  HDR Heic Converter
//
//  Created by Claude
//

import SwiftUI

struct ExportSettingsSheet: View {
    @Bindable var settings: ExportSettings
    @Environment(\.dismiss) private var dismiss
    let originalMetadata: GainMapMetadata?
    @State private var showingSavePreset = false
    @State private var presetName = ""

    var body: some View {
        VStack(spacing: 16) {
            Text("HDR 导出参数")
                .font(.headline)

            // 预设选择器
            HStack {
                Picker("预设", selection: $settings.selectedPreset) {
                    Text("自动检测").tag(nil as ExportPreset?)
                    ForEach(settings.allPresets) { preset in
                        Text(preset.name).tag(preset as ExportPreset?)
                    }
                }
                .onChange(of: settings.selectedPreset) { _, newValue in
                    if let preset = newValue {
                        settings.applyPreset(preset)
                    }
                }

                Button {
                    presetName = ""
                    showingSavePreset = true
                } label: {
                    Image(systemName: "plus")
                }
                .help("保存当前为预设")
            }

            Divider()

            ScrollView {
                VStack(spacing: 16) {
                    // HDR Capacity
                    VStack(alignment: .leading, spacing: 8) {
                        Text("动态范围 (HDR Capacity)")
                            .font(.subheadline)
                        HStack {
                            Text("Min")
                            Slider(value: $settings.hdrCapacityMin, in: 0.5...1.0)
                            Text(settings.hdrCapacityMin, format: .number.precision(.fractionLength(2)))
                                .frame(width: 40)
                        }
                        HStack {
                            Text("Max")
                            Slider(value: $settings.hdrCapacityMax, in: 2.0...8.0)
                            Text(settings.hdrCapacityMax, format: .number.precision(.fractionLength(2)))
                                .frame(width: 40)
                        }
                    }

                    // Gamma
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Gamma 校正")
                            .font(.subheadline)
                        HStack {
                            Slider(value: $settings.gamma, in: 0.8...1.5)
                            Text(settings.gamma, format: .number.precision(.fractionLength(2)))
                                .frame(width: 40)
                        }
                    }

                    // Offset
                    VStack(alignment: .leading, spacing: 8) {
                        Text("亮度偏移 (Offset)")
                            .font(.subheadline)
                        HStack {
                            Text("SDR")
                            Slider(value: $settings.offsetSDR, in: -0.5...0.5)
                            Text(settings.offsetSDR, format: .number.precision(.fractionLength(2)))
                                .frame(width: 40)
                        }
                        HStack {
                            Text("HDR")
                            Slider(value: $settings.offsetHDR, in: 0.0...1.0)
                            Text(settings.offsetHDR, format: .number.precision(.fractionLength(2)))
                                .frame(width: 40)
                        }
                    }

                    // JPEG Quality
                    VStack(alignment: .leading, spacing: 8) {
                        Text("JPEG 质量")
                            .font(.subheadline)
                        HStack {
                            Slider(value: $settings.jpegQuality, in: 0.5...1.0)
                            Text("\(Int(settings.jpegQuality * 100))%")
                                .frame(width: 40)
                        }
                    }

                    // EXIF 保留
                    Toggle("保留原始 EXIF 信息", isOn: $settings.preserveExif)
                }
                .padding(.vertical, 4)
            }

            Divider()

            HStack {
                Button("重置为自动") {
                    if let metadata = originalMetadata {
                        settings.resetToAuto(from: metadata)
                    }
                }
                .buttonStyle(.bordered)

                Spacer()

                Button("取消") {
                    dismiss()
                }
                .buttonStyle(.bordered)

                Button("应用") {
                    settings.useAutoDetected = false
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
        .frame(width: 380, height: 520)
        .sheet(isPresented: $showingSavePreset) {
            savePresetSheet
        }
    }

    var savePresetSheet: some View {
        VStack(spacing: 16) {
            Text("保存预设")
                .font(.headline)

            TextField("预设名称", text: $presetName)
                .textFieldStyle(.roundedBorder)

            HStack {
                Button("取消") {
                    showingSavePreset = false
                }
                .buttonStyle(.bordered)

                Button("保存") {
                    settings.saveAsPreset(name: presetName)
                    showingSavePreset = false
                }
                .buttonStyle(.borderedProminent)
                .disabled(presetName.isEmpty)
            }
        }
        .padding()
        .frame(width: 250, height: 140)
    }
}

// MARK: - Settings View (for Settings menu)

struct SettingsView: View {
    var body: some View {
        VStack(spacing: 20) {
            Text("HDR Heic Converter")
                .font(.title2)

            Text("版本 1.0.0")
                .foregroundStyle(.secondary)

            Divider()

            VStack(alignment: .leading, spacing: 12) {
                Text("关于")
                    .font(.headline)

                Text("将 Apple HEIC HDR 图片转换为 Gain Map JPEG 格式，提高跨平台传播能力。")
                    .foregroundStyle(.secondary)

                VStack(alignment: .leading, spacing: 8) {
                    Link("GitHub", destination: URL(string: "https://github.com")!)
                    Link("问题反馈", destination: URL(string: "https://github.com")!)
                }
            }

            Spacer()
        }
        .padding()
        .frame(width: 400, height: 300)
    }
}

// MARK: - Preview

#Preview {
    ExportSettingsSheet(settings: ExportSettings(), originalMetadata: nil)
}
