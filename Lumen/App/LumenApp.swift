//  LumenApp.swift
//  Lumen
//
//  App entry point. Wires environment objects and handles deep links.

import SwiftUI

@main
struct LumenApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var router   = Router()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(appState)
                .environmentObject(appState.theme)
                .environmentObject(appState.network)
                .environmentObject(appState.admin)
                .environmentObject(appState.journal)
                .environmentObject(appState.purchase)
                .environmentObject(router)
                .preferredColorScheme(appState.theme.appearance.colorScheme)
                .tint(appState.theme.accent)
                .onOpenURL { url in
                    if let link = DeepLink(url: url) {
                        router.handle(link)
                    }
                }
        }
    }
}
