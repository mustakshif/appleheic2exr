//
//  HDRHeicConverterApp.swift
//  HDR Heic Converter
//
//  Created by Claude
//

import SwiftUI

@main
struct HDRHeicConverterApp: App {
    var body: some Scene {
        WindowGroup {
            MainView()
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 800, height: 500)

        Settings {
            SettingsView()
        }
    }
}
