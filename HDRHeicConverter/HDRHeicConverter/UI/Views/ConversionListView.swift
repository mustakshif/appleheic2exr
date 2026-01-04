//
//  ConversionListView.swift
//  HDR Heic Converter
//
//  Created by Claude
//

import SwiftUI

struct ConversionListView: View {
    @Binding var tasks: [ConversionTask]

    var body: some View {
        GroupBox("转换列表") {
            if tasks.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "tray")
                        .font(.system(size: 32))
                        .foregroundStyle(.tertiary)
                    Text("暂无文件")
                        .foregroundStyle(.secondary)
                }
                .frame(height: 150)
            } else {
                List(tasks, id: \.id) { task in
                    ConversionTaskRow(task: task)
                }
                .listStyle(.plain)
                .frame(height: 150)
            }
        }
        .padding(.horizontal)
    }
}

// MARK: - Conversion Task Row

struct ConversionTaskRow: View {
    let task: ConversionTask
    @State private var isHovered = false

    var body: some View {
        HStack {
            Image(nsImage: NSImage(systemSymbolName: "photo", accessibilityDescription: nil))
                .foregroundStyle(.accent)

            VStack(alignment: .leading, spacing: 4) {
                Text(task.fileName)
                    .font(.body)
                Text(task.fileSize)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                // Show error message if failed
                if let error = task.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            Spacer()

            statusIndicator

            // Remove button on hover (for pending tasks)
            if isHovered && task.status == .pending {
                Button {
                    // Remove task - would need parent action
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
        .onHover { hovering in
            isHovered = hovering
        }
    }

    @ViewBuilder
    private var statusIndicator: some View {
        switch task.status {
        case .pending:
            Image(systemName: "clock")
                .foregroundStyle(.secondary)
        case .processing:
            HStack(spacing: 4) {
                ProgressView()
                    .controlSize(.small)
                Text("\(Int(task.progress * 100))%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        case .completed:
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
        case .failed:
            Image(systemName: "xmark.circle.fill")
                .foregroundStyle(.red)
        }
    }
}

// MARK: - Preview

#Preview {
    let sampleTasks = [
        ConversionTask(from: URL(fileURLWithPath: "/tmp/sample1.heic")),
        ConversionTask(from: URL(fileURLWithPath: "/tmp/sample2.heic")),
        ConversionTask(from: URL(fileURLWithPath: "/tmp/sample3.heic")),
    ]
    sampleTasks[1].status = .processing
    sampleTasks[1].progress = 0.5
    sampleTasks[2].status = .completed

    return ConversionListView(tasks: .constant(sampleTasks))
        .padding()
}
