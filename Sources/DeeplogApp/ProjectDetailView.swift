import DeeplogCore
import DeeplogData
import SwiftUI
import DeeplogUI

/// 项目详情页（R2Q7 四段）：头部（名+goal+小环）→ 统计行（总/本月/连续）→
/// 会话时间线（按天分组）→ 导航栏编辑 + 补录。
struct ProjectDetailView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.theme) private var theme

    private let seed: Project

    init(project: Project) {
        self.seed = project
    }

    /// 实时项目（编辑/归档后随 AppModel 刷新；项目被删除时退回快照）。
    private var project: Project {
        app.projects.first { $0.id == seed.id } ?? seed
    }

    @State private var showManual = false
    @State private var showEdit = false
    @State private var confirmArchive = false
    @State private var showShare = false

    /// 海报数据源：最近一次 focus/note（record for yourself 的素材）。
    private var posterFocusLine: String? {
        app.sessions(of: project, limit: 1).first.flatMap { $0.focus ?? $0.note }
    }

    var body: some View {
        List {
            headerSection
            statsSection
            timelineSection
        }
        .scrollContentBackground(.hidden)
        .background(theme.background)
        .navigationTitle(project.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showManual = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel(Text("Add manual session"))
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showShare = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .accessibilityLabel(Text("Share poster"))
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Edit project") { showEdit = true }
                    // 三元两支显式标 LocalizedStringKey（同上：避免与 Button(String) 重载撞歧义）
                    Button(
                        project.isArchived
                            ? LocalizedStringKey("Restore project")
                            : LocalizedStringKey("Archive project"),
                        role: project.isArchived ? nil : .destructive
                    ) {
                        if project.isArchived {
                            Task { await app.setArchived(project, false) }
                        } else {
                            confirmArchive = true
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel(Text("Project options"))
            }
        }
        .sheet(isPresented: $showManual) {
            ManualSessionSheet(project: project)
        }
        .sheet(isPresented: $showShare) {
            SharePosterSheet(
                theme: theme,
                title: project.title,
                hours: app.totalHours(of: project),
                targetHours: project.targetHours,
                focusLine: posterFocusLine,
                dateText: Format.posterStamp(Date())
            )
        }
        .sheet(isPresented: $showEdit) {
            EditProjectSheet(project: project)
        }
        .confirmationDialog(
            "Archive \"\(project.title)\"?",
            isPresented: $confirmArchive,
            titleVisibility: .visible
        ) {
            Button("Archive", role: .destructive) {
                Task { await app.setArchived(project, true) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Archived projects stay in your archive and don't count toward the free plan.")
        }
    }

    // MARK: ① 头部：goal / 目标 + 小环（总进度；标题在导航栏展示不重复，环色随 App 主题）

    private var headerSection: some View {
        Section {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    if let goal = project.goal {
                        Text(goal)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                    }
                    // 三元里混了插值会被推成 String，Text(String) 不查表 → 拆成两支。
                    if let target = project.targetHours {
                        Text("Target \(Int(target)) h")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Cumulative log")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                ProgressRing(
                    hours: app.totalHours(of: project),
                    targetHours: project.targetHours,
                    accent: theme.accent,
                    lineWidth: 8,
                    numberFont: .system(size: 20, weight: .semibold),
                    showsSubtitle: false
                )
                .frame(width: 92, height: 92)
            }
            .padding(.vertical, 6)
        }
    }

    // MARK: ② 统计行：总 / 本月 / 连续（温和 streak）

    private var statsSection: some View {
        Section {
            // TripleStatsRow 的 label 是 String（StatBlock 内部 Text(value) 直出），
            // 不走自动查表，这里显式取译文。
            TripleStatsRow(values: [
                ("\(Format.hours(app.totalHours(of: project))) h", String(localized: "Total")),
                ("\(Format.hours(monthHours)) h", String(localized: "This month")),
                ("\(app.streakDays(for: project)) d", String(localized: "Streak")),
            ])
            .padding(.vertical, 6)
        }
    }

    // MARK: ③ 会话时间线（按天分组，新在前）

    private var timelineSection: some View {
        Section {
            ForEach(dayGroups, id: \.day) { group in
                Section {
                    ForEach(group.sessions) { session in
                        SessionRow(session: session, theme: theme)
                    }
                } header: {
                    Text(Format.dayStamp(group.day, now: app.now))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("SESSIONS")
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
        } footer: {
            if !app.isUnlocked {
                Text("Showing the last \(PlanLimits.free.historyDays ?? 14) days — unlock for full history.")
            }
        }
    }

    private var monthHours: Double {
        let cal = Calendar.current
        let start = cal.dateInterval(of: .month, for: app.now)?.start ?? cal.startOfDay(for: app.now)
        let end = cal.date(byAdding: .month, value: 1, to: start)!
        return Aggregation.hours(from: start, to: end, in: app.sessions, at: app.now)
    }

    private struct DayGroup {
        let day: Date
        let sessions: [PracticeSession]
    }

    private var dayGroups: [DayGroup] {
        let cal = Calendar.current
        let grouped = Dictionary(grouping: app.sessions(of: project)) { session in
            cal.startOfDay(for: session.startedAt)
        }
        return grouped
            .map { DayGroup(day: $0.key, sessions: $0.value.sorted { $0.startedAt > $1.startedAt }) }
            .sorted { $0.day > $1.day }
    }
}

/// 补录表单（R2Q3）：起止时间 + 备注；倒挂时内联报错。
struct ManualSessionSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss

    let project: Project

    @State private var start = Date().addingTimeInterval(-3600)
    @State private var end = Date()
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("When") {
                    DatePicker("Starts", selection: $start)
                    DatePicker("Ends", selection: $end)
                    if end <= start {
                        Label("End must be after start", systemImage: "exclamationmark.triangle")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }
                Section("Note (optional)") {
                    TextField("What did you work on?", text: $note, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle("Add record")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        Task {
                            await app.addManualSession(project: project, start: start, end: end, note: note)
                            dismiss()
                        }
                    }
                    .disabled(end <= start)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// 编辑项目（改名 / 改目标 / 改强调色）。
struct EditProjectSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss

    let project: Project

    @State private var title = ""
    @State private var goal = ""
    @State private var targetText = ""
    @State private var accentKey = "sage"

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Project name", text: $title)
                }
                Section("Goal (optional)") {
                    TextField("Your why — shown on Home", text: $goal, axis: .vertical)
                        .lineLimit(2...3)
                }
                Section("Target hours (optional)") {
                    TextField("e.g. 100", text: $targetText)
                        .keyboardType(.decimalPad)
                }
                Section("Accent") {
                    HStack(spacing: 14) {
                        ForEach(ProjectAccent.allCases, id: \.self) { accent in
                            Button {
                                accentKey = accent.rawValue
                            } label: {
                            Circle()
                                .fill(accent.color)
                                .frame(width: 32, height: 32)
                                .overlay(
                                    Circle().stroke(
                                        accentKey == accent.rawValue
                                            ? Color.accentColor : .clear,
                                        lineWidth: 2.5
                                    )
                                )
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        }
                    }
                }
            }
            .navigationTitle("Edit project")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            var updated = project
                            updated.title = title
                            updated.goal = goal.isEmpty ? nil : goal
                            updated.targetHours = Double(targetText)
                            updated.accentKey = accentKey
                            await app.updateProject(updated)
                            dismiss()
                        }
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                title = project.title
                goal = project.goal ?? ""
                targetText = project.targetHours.map { "\(Int($0))" } ?? ""
                accentKey = project.accentKey
            }
        }
        .presentationDetents([.medium, .large])
    }
}
