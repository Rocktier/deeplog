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
                            OnboardingView()
                                .environment(appModel)
                                .environment(themeController)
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
                    if uiTestSeed || uiTestSkipOnboarding {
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
        }
    }
}
