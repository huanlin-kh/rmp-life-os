//
//  mylifeosApp.swift
//  mylifeos
//
//  Created by macmini on 2026/4/26.
//

import SwiftUI
import UIKit

@MainActor
enum WorldMapOrientationController {
    static var orientationLock: UIInterfaceOrientationMask = .allButUpsideDown

    static func requestLandscape() {
        orientationLock = .landscape
        request(.landscape)
    }

    static func restorePortrait() {
        orientationLock = .allButUpsideDown
        request(.portrait)
    }

    private static func request(_ orientations: UIInterfaceOrientationMask) {
        DispatchQueue.main.async {
            let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            let foregroundScene = scenes.first { $0.activationState == .foregroundActive }
            guard let scene = foregroundScene ?? scenes.first else { return }

            scene.keyWindow?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
            scene.requestGeometryUpdate(.iOS(interfaceOrientations: orientations))
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        WorldMapOrientationController.orientationLock
    }
}

@main
struct mylifeosApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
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
        }
    }
}
