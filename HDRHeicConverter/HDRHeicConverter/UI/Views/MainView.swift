//
//  MainView.swift
//  HDR Heic Converter
//
//  Created by Claude
//

import SwiftUI

struct MainView: View {
    @State private var viewModel = ConversionViewModel()
    @State private var selectedTab: SidebarTab? = nil
    @State private var isPreviewExpanded = true
    @State private var showingSettings = false
    @State private var showingAlert = false
    @State private var alertMessage = ""

    var body: some View {
        NavigationSplitView {
            // Sidebar
            List(selection: $selectedTab) {
                Label("转换", systemImage: "photo.stack")
                    .tag(SidebarTab.conversion)
            }
            .navigationSplitViewColumnWidth(min: 150, ideal: 180)
        } detail: {
            // Main content
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("拖拽 HEIC 文件到下方区域")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding()

                Divider()

                // Content area with sidebar
                HSplitView {
                    // Left: Drag drop + list
                    VStack(spacing: 20) {
                        DragDropView(onFilesDropped: { urls in
                            viewModel.addFiles(urls)
                        })

                        ConversionListView(tasks: $viewModel.tasks)

                        Spacer()

                        // Progress bar
                        if viewModel.isConverting {
                            VStack(spacing: 8) {
                                ProgressView(value: Double(viewModel.completedCount), total: Double(viewModel.totalCount))
                                Text("\(viewModel.completedCount) / \(viewModel.totalCount)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.horizontal)
                        }

                        // Control buttons
                        HStack(spacing: 12) {
                            Button("转换全部") {
                                Task {
                                    await viewModel.startConversion()
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(viewModel.tasks.isEmpty || viewModel.isConverting)

                            Button("取消") {
                                viewModel.cancelConversion()
                            }
                            .buttonStyle(.bordered)
                            .disabled(!viewModel.isConverting)

                            Button("清空") {
                                viewModel.clearAll()
                            }
                            .buttonStyle(.bordered)
                            .disabled(viewModel.isConverting)
                        }
                        .padding()
                    }
                    .frame(minWidth: 350)

                    // Right: Preview sidebar (collapsible)
                    if isPreviewExpanded {
                        VStack(spacing: 16) {
                            HStack {
                                Spacer()
                                Button {
                                    withAnimation {
                                        isPreviewExpanded = false
                                    }
                                } label: {
                                    Image(systemName: "sidebar.trailing")
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                                .help("收起预览")

                                Button {
                                    showingSettings = true
                                } label: {
                                    Image(systemName: "gearshape")
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                                .help("导出参数")
                            }
                            .padding(.trailing)

                            PreviewContent()
                        }
                        .frame(minWidth: 250, maxWidth: 350)
                        .background(Color(nsColor: .controlBackgroundColor))
                    }
                }

                // Restore preview button when collapsed
                if !isPreviewExpanded {
                    HStack {
                        Button {
                            withAnimation {
                                isPreviewExpanded = true
                            }
                        } label: {
                            Image(systemName: "sidebar.leading")
                        }
                        .buttonStyle(.plain)
                        .help("展开预览")
                        .padding(.leading)
                        Spacer()
                    }
                    .padding(.bottom, 8)
                }
            }
        }
        .sheet(isPresented: $showingSettings) {
            ExportSettingsSheet(
                settings: viewModel.settings,
                originalMetadata: viewModel.tasks.first.map { _ in GainMapMetadata.default }
            )
        }
        .alert("提示", isPresented: $showingAlert) {
            Button("确定", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
    }
}

// MARK: - Sidebar Tab

enum SidebarTab: String, Identifiable {
    case conversion
    var id: String { rawValue }
}

// MARK: - Preview

#Preview {
    MainView()
}
