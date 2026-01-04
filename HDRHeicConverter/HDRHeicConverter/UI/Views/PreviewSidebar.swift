//
//  PreviewSidebar.swift
//  HDR Heic Converter
//
//  Created by Claude
//

import SwiftUI

struct PreviewContent: View {
    @State private var selectedMode: PreviewMode = .sideBySide

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Mode selector
            Picker("预览模式", selection: $selectedMode) {
                Text("并排").tag(PreviewMode.sideBySide)
                Text("滑动").tag(PreviewMode.slider)
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            Divider()

            // Preview area
            GroupBox("HDR 预览") {
                VStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color(nsColor: .textBackgroundColor))
                            .aspectRatio(4/3, contentMode: .fit)

                        VStack(spacing: 8) {
                            Image(systemName: "photo.on.rectangle.angled")
                                .font(.system(size: 48))
                                .foregroundStyle(.tertiary)
                            Text("选择文件查看预览")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("输出格式")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("HDR JPEG")
                                .font(.body)
                                .foregroundStyle(.primary)
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 4) {
                            Text("尺寸")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("-")
                                .font(.body)
                        }
                    }
                    .padding(.horizontal, 4)
                }
            }

            Spacer()
        }
        .padding()
    }
}

enum PreviewMode {
    case sideBySide
    case slider
}

// MARK: - Preview

#Preview {
    PreviewContent()
        .frame(width: 300)
}
