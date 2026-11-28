import SwiftUI
import DeeplogCore
import DeeplogData
import DeeplogUI

/// 三 Tab 主导航（Home / Projects / Insights），设置从齿轮进入（R1 定稿）。
struct ContentView: View {
    @Environment(AppModel.self) private var app
    @Environment(ThemeController.self) private var themeController
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        @Bindable var app = app
        let theme = themeController.resolve(for: scheme)
        TabView {
            NavigationStack { HomeView() }
                .tabItem { Label("Home", systemImage: "house") }
            NavigationStack { ProjectsView() }
                .tabItem { Label("Projects", systemImage: "folder") }
            NavigationStack { InsightsView() }
                .tabItem { Label("Insights", systemImage: "chart.bar") }
        }
        .tint(theme.accent)
        .environment(\.theme, theme)
        .sheet(item: $app.paywallContext) { _ in
            PaywallView()
        }
        .alert("Something went wrong", isPresented: .init(
            get: { app.lastError != nil },
            set: { if !$0 { app.clearError() } }
        )) {
            Button("OK", role: .cancel) { app.clearError() }
        } message: {
            Text(app.lastError ?? "")
        }
    }
}
