//
//  mylifeosApp.swift
//  mylifeos
//
//  Created by macmini on 2026/4/26.
//

import SwiftUI

@main
struct mylifeosApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var applicationCompositionRoot: ApplicationCompositionRoot

    init() {
        ApplicationCompositionRoot.resetStaleActionTabChromeFlagsOnColdLaunch()
        UIImageAssetBundleFallback.installIfNeeded()
        ButtonSFXManager.shared.installIfNeeded()
        _applicationCompositionRoot = StateObject(
            wrappedValue: ApplicationCompositionRoot.live()
        )
        TelemetryTracker.shared.trackAppOpened(openSource: "app_launch")
        #if DEBUG
        debugPrintLevelFocusHoursTableLevels1Through100()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(applicationCompositionRoot.gameState)
                .environmentObject(applicationCompositionRoot)
                .environmentObject(applicationCompositionRoot.problemArchiveStore)
                .environment(\.applicationIntent, applicationCompositionRoot.intentRouter)
                .task { await applicationCompositionRoot.start() }
                .onChange(of: scenePhase) { _, phase in
                    switch phase {
                    case .active:
                        Task { await applicationCompositionRoot.start() }
                    case .background:
                        applicationCompositionRoot.suspend()
                    case .inactive:
                        break
                    @unknown default:
                        applicationCompositionRoot.suspend()
                    }
                }
        }
    }
}
