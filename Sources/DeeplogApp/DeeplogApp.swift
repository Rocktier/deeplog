import SwiftUI
import SwiftData

@main
struct DeeplogApp: App {
    @State private var container = Persistence.makeContainer()
    @State private var store = StoreManager()
    @State private var themeController = ThemeController()
    @State private var appModel: AppModel?
    @AppStorage("onboardingDone") private var onboardingDone = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var systemScheme

    /// CI 截图走查用启动参数
    private let uiTestSeed = ProcessInfo.processInfo.arguments.contains("-uiTestSeed")
    private let uiTestSkipOnboarding = ProcessInfo.processInfo.arguments.contains("-uiTestSkipOnboarding")

    var body: some Scene {
        WindowGroup {
            Group {
                if let appModel {
                    ContentView()
                        .environment(appModel)
                        .environment(store)
                        .environment(themeController)
                        .sheet(isPresented: Binding(
                            get: { !onboardingDone },
                            set: { onboardingDone = !$0 }
                        )) {
                            let theme = themeController.resolve(for: systemScheme)
                            OnboardingView()
                                .environment(appModel)
                                .environment(themeController)
                                // 与 ContentView 同款对齐：sheet 不在 ContentView 子树内
                                .environment(\.colorScheme, theme.appearance == .dark ? .dark : .light)
                                .preferredColorScheme(themeController.followSystem ? nil : (theme.appearance == .dark ? .dark : .light))
                        }
                } else {
                    Text("Deeplog")
                }
            }
            .task {
                if appModel == nil {
                    let repository = SwiftDataRepository(modelContainer: container)
                    let model = AppModel(
                        projectRepository: repository,
                        sessionRepository: repository
                    )
                    model.store = store
                    appModel = model
                    await model.load()
                    if uiTestSeed {
                        await model.seedDemoDataIfNeeded()
                    }
                    // 只有显式 skipOnboarding 才跳过；种子不再连带跳过
                    // （走查 01 图要拍真 onboarding 价值页，之前拍成 Home 冷启动）
                    if uiTestSkipOnboarding {
                        onboardingDone = true
                    }
                    await store.configure()
                }
            }
            .onChange(of: scenePhase) { _, phase in
                switch phase {
                case .active:
                    appModel?.handleForeground()
                case .background:
                    appModel?.handleBackground()
                default:
                    break
                }
            }
            .onOpenURL { url in
                handleDeepLink(url)
            }
        }
    }

    /// deeplog://start —— 桌面小组件的中尺寸「Start」按钮。
    /// 把「解锁→找 App→进项目→点开始」四步压成一步。
    private func handleDeepLink(_ url: URL) {
        guard url.scheme == "deeplog", url.host == "start", let model = appModel else { return }
        Task {
            if model.runningSession == nil, let project = model.currentProject {
                await model.startTimer(for: project)
            }
            model.wantsTimerPresented = true
        }
    }
}
