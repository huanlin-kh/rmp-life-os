import SwiftUI

struct ContentView: View {
    var body: some View {
        HomeView()
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
            .background(Color.clear)
            .overlay(StatusBarHiddenBridge(hidden: true).frame(width: 0, height: 0).allowsHitTesting(false))
            .statusBarHidden(true)
    }
}

#Preview {
    ContentView()
        .environmentObject(GameState())
}
