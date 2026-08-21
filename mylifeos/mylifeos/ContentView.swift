import SwiftUI

struct ContentView: View {
    @State private var statusBarHidden = true

    var body: some View {
        HomeView()
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
            .background(Color.clear)
            .overlay(StatusBarHiddenBridge(hidden: statusBarHidden).frame(width: 0, height: 0).allowsHitTesting(false))
            .statusBarHidden(statusBarHidden)
            .background {
                if statusBarHidden {
                    StatusBarHiddenBridge(hidden: true)
                        .frame(width: 0, height: 0)
                        .allowsHitTesting(false)
                        .statusBarHidden(true)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .problemSolverStatusBarHiddenChanged)) { note in
                guard let hidden = note.object as? Bool else { return }
                statusBarHidden = hidden
            }
    }
}

#Preview {
    ContentView()
        .environmentObject(GameState())
}
