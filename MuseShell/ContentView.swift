import SwiftUI

struct ContentView: View {
    @StateObject private var appState = AppState()

    var body: some View {
        TabView(selection: $appState.selectedTab) {
            LauncherView()
                .tabItem {
                    Label("ランチャー", systemImage: "square.grid.2x2")
                }
                .tag(0)

            JSConsoleView()
                .tabItem {
                    Label("JSコンソール", systemImage: "terminal")
                }
                .tag(1)

            ToolboxView()
                .tabItem {
                    Label("道具箱", systemImage: "wrench.and.screwdriver")
                }
                .tag(2)

            WebTabView()
                .tabItem {
                    Label("Web", systemImage: "globe")
                }
                .tag(3)

            SettingsView()
                .tabItem {
                    Label("設定", systemImage: "gearshape")
                }
                .tag(4)
        }
        .tint(ShellTheme.accent)
        .environmentObject(appState)
    }
}

#Preview {
    ContentView()
}
