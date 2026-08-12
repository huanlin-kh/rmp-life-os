//
//  mylifeosApp.swift
//  mylifeos
//
//  Created by macmini on 2026/4/26.
//

import SwiftUI

@main
struct mylifeosApp: App {
    @StateObject private var gameState: GameState

    init() {
        GamePageLayout.resetStaleActionTabChromeFlagsOnColdLaunch()
        UIImageAssetBundleFallback.installIfNeeded()
        ButtonSFXManager.shared.installIfNeeded()
        _gameState = StateObject(wrappedValue: GameState())
        TelemetryTracker.shared.trackAppOpened(openSource: "app_launch")
        #if DEBUG
        debugPrintLevelFocusHoursTableLevels1Through100()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(gameState)
            .environment(\.applicationAI, ApplicationAIComposition.live)
        }
    }
}
