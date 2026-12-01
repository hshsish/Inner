//
//  InnerApp.swift
//  Inner
//
//  Created by Karina Kazbekova on 30.09.2026.
//
import SwiftUI
import os

@main
struct InnerApp: App {
    @State private var container = AppContainer()

    init() {
        WatchConnectivityBridge.shared.activate()
    }

    var body: some Scene {
        WindowGroup {
            AppRootView(container: container)
        }
    }

}
