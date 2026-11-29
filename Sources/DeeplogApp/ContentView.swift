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
                .tabItem { Label("Home", systemImage: "circle.dashed") }
            NavigationStack { ProjectsView() }
                .tabItem { Label("Projects", systemImage: "square.stack.3d.up") }
            NavigationStack { InsightsView() }
                .tabItem { Label("Insights", systemImage: "chart.xyaxis.line") }
        }
        .tint(theme.accent)
        .environment(\.theme, theme)
        // 主题自绘底色，界面样式必须对齐主题外观：否则系统 label 色（.primary）
        // 按系统浅色模式解析成近黑，压在深色主题底上不可读（2026-11-29 截图实锤）
        .environment(\.colorScheme, theme.appearance == .dark ? .dark : .light)
        // followSystem 保持 nil（系统切换实时生效且状态栏本来就与主题一致）；
        // 自选主题时锁定窗口外观，状态栏/玻璃材质跟随主题而非系统
        .preferredColorScheme(themeController.followSystem ? nil : (theme.appearance == .dark ? .dark : .light))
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
