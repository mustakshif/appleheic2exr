//
//  ConversionViewModel.swift
//  HDR Heic Converter
//
//  Created by Claude
//

import Foundation
import Observation

// MARK: - Conversion Task Model

struct ConversionTask: Identifiable {
    let id = UUID()
    let inputURL: URL
    var outputURL: URL
    var fileName: String
    var fileSize: String
    var status: TaskStatus
    var progress: Double = 0.0
    var errorMessage: String?

    enum TaskStatus {
        case pending
        case processing
        case completed
        case failed
    }

    init(from url: URL) {
        self.inputURL = url
        self.fileName = url.lastPathComponent
        self.outputURL = FileHelper.getSuggestedOutputURL(for: url)
        self.fileSize = ConversionTask.formatFileSize(url)
        self.status = .pending
    }

    private static func formatFileSize(_ url: URL) -> String {
        let attributes = try? FileManager.default.attributesOfItem(atPath: url.path)
        let fileSize = attributes?[.size] as? UInt64 ?? 0
        if fileSize < 1024 {
            return "\(fileSize) B"
        } else if fileSize < 1024 * 1024 {
            return String(format: "%.1f KB", Double(fileSize) / 1024)
        } else {
            return String(format: "%.1f MB", Double(fileSize) / (1024 * 1024))
        }
    }
}

// MARK: - Conversion ViewModel

@Observable
final class ConversionViewModel {
    // MARK: - Published Properties

    var tasks: [ConversionTask] = []
    var isConverting = false
    var completedCount = 0
    var totalCount = 0

    // Export settings
    let settings = ExportSettings()

    // Services
    private let service = ConversionService()

    // MARK: - File Management

    func addFiles(_ urls: [URL]) {
        for url in urls {
            // 检查是否已存在
            if !tasks.contains(where: { $0.inputURL == url }) {
                // 验证文件
                if Task {
                    await service.validateInput(url)
                } {
                    tasks.append(ConversionTask(from: url))
                }
            }
        }
    }

    func removeTask(at index: Int) {
        guard index < tasks.count else { return }
        if !isConverting || tasks[index].status == .pending {
            tasks.remove(at: index)
        }
    }

    func clearCompleted() {
        tasks.removeAll { $0.status == .completed }
    }

    func clearAll() {
        guard !isConverting else { return }
        tasks.removeAll()
    }

    // MARK: - Conversion

    func startConversion() async {
        guard !isConverting else { return }

        let pendingTasks = tasks.filter { $0.status == .pending }
        guard !pendingTasks.isEmpty else { return }

        isConverting = true
        totalCount = pendingTasks.count
        completedCount = 0

        // 确保输出目录存在
        ensureOutputDirectories()

        for index in tasks.indices {
            guard tasks[index].status == .pending else { continue }
            if Task.isCancelled { break }

            tasks[index].status = .processing
            tasks[index].progress = 0.0

            let result = await service.convert(
                inputURL: tasks[index].inputURL,
                outputURL: tasks[index].outputURL,
                settings: settings
            )

            switch result {
            case .success(let inputURL, let outputURL):
                if let index = tasks.firstIndex(where: { $0.inputURL == inputURL }) {
                    tasks[index].status = .completed
                    tasks[index].progress = 1.0
                    tasks[index].outputURL = outputURL
                }
            case .failed(let inputURL, let error):
                if let index = tasks.firstIndex(where: { $0.inputURL == inputURL }) {
                    tasks[index].status = .failed
                    tasks[index].errorMessage = error.localizedDescription
                }
            }

            completedCount += 1
        }

        isConverting = false
    }

    func cancelConversion() {
        service.cancel()
        isConverting = false

        // 重置处理中的任务
        for index in tasks.indices {
            if tasks[index].status == .processing {
                tasks[index].status = .pending
                tasks[index].progress = 0.0
            }
        }
    }

    // MARK: - Output Management

    func chooseOutputDirectory(for task: ConversionTask) {
        if let url = FileHelper.savePanel(suggestedName: task.outputURL.lastPathComponent) {
            if let index = tasks.firstIndex(where: { $0.id == task.id }) {
                tasks[index].outputURL = url
            }
        }
    }

    func revealInFinder(_ task: ConversionTask) {
        NSWorkspace.shared.activateFileViewerSelecting([task.outputURL])
    }

    private func ensureOutputDirectories() {
        let outputDirs = Set(tasks.map { $0.outputURL.deletingLastPathComponent() })
        for dir in outputDirs {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
    }
}

// MARK: - Preview

#Preview {
    let viewModel = ConversionViewModel()
    viewModel.tasks = [
        ConversionTask(from: URL(fileURLWithPath: "/tmp/test1.heic")),
        ConversionTask(from: URL(fileURLWithPath: "/tmp/test2.heic")),
    ]
    return ConversionListView()
        .environmentObject(viewModel)
}
