//
//  DragDropView.swift
//  HDR Heic Converter
//
//  Created by Claude
//

import SwiftUI

struct DragDropView: View {
    @State private var isDragging = false
    let onFilesDropped: ([URL]) -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: isDragging ? "arrow.down.doc.fill" : "arrow.down.doc")
                .font(.system(size: 48))
                .foregroundStyle(isDragging ? Color.accentColor : Color.secondary)

            Text("拖拽 HEIC 文件到此处")
                .font(.headline)
                .foregroundStyle(.secondary)

            Text("或点击选择文件")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 120)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isDragging ? Color.accentColor.opacity(0.1) : Color(nsColor: .controlBackgroundColor))
                .stroke(
                    isDragging ? Color.accentColor : Color.secondary.opacity(0.3),
                    style: StrokeStyle(lineWidth: 2, dash: isDragging ? [] : [8, 4])
                )
        )
        .padding(.horizontal)
        .onDrop(of: [.fileURL], isTargeted: $isDragging) { providers in
            handleDrop(providers: providers)
            return true
        }
        .onTapGesture {
            handleFilePicker()
        }
    }

    private func handleDrop(providers: [NSItemProvider]) {
        Task {
            let urls = await loadURLs(from: providers)

            if !urls.isEmpty {
                await MainActor.run {
                    onFilesDropped(urls)
                }
            }
        }
    }

    private func handleFilePicker() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.heic]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true

        let response = panel.runModal()
        guard response == .OK else { return }

        if !panel.urls.isEmpty {
            onFilesDropped(panel.urls)
        }
    }

    private func loadURLs(from providers: [NSItemProvider]) async -> [URL] {
        await withTaskGroup(of: URL?.self) { group in
            for provider in providers {
                group.addTask {
                    await self.loadURL(from: provider)
                }
            }

            var urls: [URL] = []
            for await url in group {
                if let url = url {
                    urls.append(url)
                }
            }
            return urls
        }
    }

    private func loadURL(from provider: NSItemProvider) async -> URL? {
        guard provider.hasItemConformingToTypeIdentifier("public.file-url") else {
            return nil
        }

        return await withCheckedContinuation { continuation in
            provider.loadItem(forTypeIdentifier: "public.file-url") { item, error in
                if let error = error {
                    print("Error loading URL: \(error.localizedDescription)")
                    continuation.resume(returning: nil)
                    return
                }

                guard let data = item as? Data,
                      let url = URL(dataRepresentation: data, relativeTo: nil) else {
                    continuation.resume(returning: nil)
                    return
                }

                continuation.resume(returning: url)
            }
        }
    }
}

// MARK: - Preview

#Preview {
    DragDropView(onFilesDropped: { urls in
        print("Dropped: \(urls)")
    })
    .padding()
}
