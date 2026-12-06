import DeeplogCore
import SwiftUI
import DeeplogUI

/// Home：当前项目大环 + 今日/本周 + Start/Pause/Resume + Last 行（本质减法版）。
struct HomeView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.theme) private var theme
    @State private var showNewProject = false
    @State private var timerPresented = false

    var body: some View {
        Group {
            if let project = app.currentProject {
                mainContent(for: project)
            } else {
                EmptyStateView { showNewProject = true }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.background)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    SettingsView()
                } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityIdentifier("settings-gear")
            }
        }
        .sheet(isPresented: $showNewProject) {
            NewProjectSheet()
        }
        .fullScreenCover(isPresented: $timerPresented) {
            // 大字号覆盖必须挂在被呈现视图的**外面**：
            // ① 挂在 WindowGroup 根上穿不过 fullScreenCover 的呈现边界；
            // ② 挂在 TimerView 自己的 body 上只作用于它内部的内容，
            //    它自己的 @Environment(\.dynamicTypeSize) 与 @ScaledMetric 都读不到。
            // 两处都试过并量过截图字高，才定在这里。
            TimerView()
                .modifier(DynamicTypeOverride())
        }
        // 小组件「Start」深链与 -uiTestCompletion 进来：若在 HomeView 首次挂载前即已置 true，
        // 必须加 initial: true，否则会错过初始赋值。
        .onChange(of: app.wantsTimerPresented, initial: true) { _, wants in
            if wants {
                timerPresented = true
                app.wantsTimerPresented = false
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func mainContent(for project: Project) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                // 顶栏：项目名 + goal（空则隐藏副标题）；多活跃项目且未在计时时可原地切换
                VStack(alignment: .leading, spacing: 2) {
                    if app.activeProjects.count > 1, app.activeSession == nil {
                        Menu {
                            ForEach(app.activeProjects) { candidate in
                                Button {
                                    app.preferredProjectId = candidate.id
                                } label: {
                                    if candidate.id == project.id {
                                        Label(candidate.title, systemImage: "checkmark")
                                    } else {
                                        Text(candidate.title)
                                    }
                                }
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Text(project.title)
                                    .font(.headline.weight(.semibold))
                                Image(systemName: "chevron.down")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .foregroundStyle(.primary)
                        .accessibilityIdentifier("home-project-switcher")
                    } else {
                        Text(project.title)
                            .font(.headline.weight(.semibold))
                    }
                    if let goal = project.goal {
                        Text(goal)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.top, 8)

                // 大进度环（点按进入计时页）
                Button {
                    timerPresented = true
                } label: {
                    ProgressRing(
                        hours: app.totalHours(of: project),
                        targetHours: project.targetHours,
                        accent: theme.accent
                    )
                    .frame(width: 240, height: 240)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("home-ring-button")
                .padding(.top, 36)

                // 今日 / 本周（两等分栏居中）
                // StatsRow / StatBlock 的标签是 String 而不是 LocalizedStringKey，
                // 不走 SwiftUI 的自动查表，这里必须显式取译文。
                StatsRow(
                    leftValue: "\(Format.hours(app.todayHours())) h",
                    leftLabel: String(localized: "Today"),
                    rightValue: "\(Format.hours(app.weekHours())) h",
                    rightLabel: String(localized: "This week")
                )
                .padding(.top, 28)

                // 主按钮：Start / Pause / Resume 三态（R1Q2：离开页面不结束会话）
                mainButton(for: project)
                    .padding(.horizontal, 24)
                    .padding(.top, 32)

                // Last 行（Ive 减法：一行 caption）
                if let last = app.recentSession {
                    Text("Last: \(Format.dayStamp(last.endedAt ?? last.startedAt, now: app.now)) · \(Format.shortDuration(last.accumulatedSeconds))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.top, 16)
                }
            }
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    @ViewBuilder
    private func mainButton(for project: Project) -> some View {
        if app.runningSession != nil {
            HStack(spacing: 12) {
                Button {
                    Task { await app.pauseTimer() }
                } label: {
                    Text("Pause")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
                .tint(theme.accent)

                Button {
                    timerPresented = true
                } label: {
                    Text("Timer")
                        .font(.headline)
                        .foregroundStyle(theme.buttonText)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .tint(theme.accent)
            }
        } else if app.openPausedSession != nil {
            Button {
                Task { await app.resumeTimer(for: project) }
            } label: {
                    Text("Resume")
                        .font(.headline)
                        .foregroundStyle(theme.buttonText)
                        .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.borderedProminent)
            .tint(theme.accent)
        } else {
            Button {
                Task {
                    await app.startTimer(for: project)
                    timerPresented = true
                }
            } label: {
                    Text("Start")
                        .font(.headline)
                        .foregroundStyle(theme.buttonText)
                        .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.borderedProminent)
            .tint(theme.accent)
        }
    }
}
