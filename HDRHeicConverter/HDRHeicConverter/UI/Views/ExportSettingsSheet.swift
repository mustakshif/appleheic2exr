//
//  ExportSettingsSheet.swift
//  HDR Heic Converter
//

import SwiftUI

struct ExportSettingsSheet: View {
    @Bindable var settings: ExportSettings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("导出设置")
                .font(.headline)

            Text("Gain Map及其HDR参数由Core Image根据原始SDR与HDR图像自动生成，手动填写参数会破坏兼容性。")
                .font(.callout)
                .foregroundStyle(.secondary)

            HStack {
                Text("JPEG质量")
                Slider(value: $settings.jpegQuality, in: 0.5...1.0)
                Text("\(Int(settings.jpegQuality * 100))%")
                    .monospacedDigit()
                    .frame(width: 42, alignment: .trailing)
            }

            HStack {
                Spacer()
                Button("完成") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .frame(width: 420)
    }
}

struct SettingsView: View {
    var body: some View {
        VStack(spacing: 16) {
            Text("HDR HEIC Converter")
                .font(.title2)
            Text("将Apple Adaptive HDR HEIC直接转换为带Gain Map的HDR JPEG。")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
        .frame(width: 420, height: 220)
    }
}

#Preview {
    ExportSettingsSheet(settings: ExportSettings())
}
