import Foundation
import Observation
import DeeplogCore
import DeeplogData

/// 应用级状态容器（轻量 MVVM）。
/// 数据操作全部走 Repository；展示值一律由 DeeplogCore 聚合层实时计算，不冗余存储。
/// 计时真相来自绝对时间戳：`now` 只用于 UI 刷新显示，状态转移一律用当下 Date()。
@MainActor
@Observable
final class AppModel {
    // MARK: - State

    private(set) var projects: [Project] = []
    private(set) var sessions: [PracticeSession] = []
    /// UI 每秒刷新用的显示时刻（ticker 写入）。
    private(set) var now: Date = Date()
    /// 最近一次持久化错误（视图据此弹提示）。nil = 一切正常。
    private(set) var lastError: String?

    /// 付费状态（Task 9 由 StoreManager 写入）。默认 true 方便开发，接商店前改为 false。
    var isUnlocked = true

    /// 付费墙弹出语境（视图据此呈现 sheet）。
    enum PaywallContext {
        case createProject
        case fullHistory
        case export
    }
    var paywallContext: PaywallContext?

    // MARK: - Dependencies

    private let projectRepository: any ProjectRepository
    private let sessionRepository: any SessionRepository
    private var ticker: Task<Void, Never>?

    init(
        projectRepository: any ProjectRepository,
        sessionRepository: any SessionRepository
    ) {
        self.projectRepository = projectRepository
        self.sessionRepository = sessionRepository
    }

    /// 当前档位的功能裁剪。
    var limits: PlanLimits { isUnlocked ? .paid : .free }

    // MARK: - Lifecycle

    /// 启动 / 回到前台时调用：全量加载并刷新 now。
    /// 正在运行的会话（lastResumedAt != nil）无需特殊处理，
    /// 展示层用新的 now 求值即自动还原真实时长（保持计时连续，不自动结束）。
    func load() async {
        do {
            projects = try await projectRepository.allProjects()
            sessions = try await sessionRepository.allSessions()
        } catch {
            setLastError(error, context: "加载数据")
        }
        now = Date()
        syncTicker()
    }

    func handleForeground() {
        now = Date()
        syncTicker()
    }

    func handleBackground() {
        // 后台无 UI 可刷新，停掉 ticker；
        // 计时本身靠绝对时间戳，回到前台自动还原。
        ticker?.cancel()
        ticker = nil
    }

    // MARK: - Derived data

    var activeProjects: [Project] {
        projects
            .filter { !$0.isArchived }
            .sorted { ($0.sortOrder, $0.createdAt) < ($1.sortOrder, $1.createdAt) }
    }

    var archivedProjects: [Project] {
        projects.filter { $0.isArchived }
    }

    /// 唯一运行中的会话（startTimer 保证全局最多一个）。
    var runningSession: PracticeSession? {
        sessions.first { $0.lastResumedAt != nil }
    }

    /// Home 页的当前项目：正在计时的项目优先，否则取排序最前的活跃项目。
    var currentProject: Project? {
        if let running = runningSession,
           let p = projects.first(where: { $0.id == running.projectId }) {
            return p
        }
        return activeProjects.first
    }

    func totalHours(of project: Project) -> Double {
        Aggregation.totalHours(of: project.id, in: sessions, at: now)
    }

    func todayHours() -> Double {
        let cal = Calendar.current
        let start = cal.startOfDay(for: now)
        let end = cal.date(byAdding: .day, value: 1, to: start)!
        return Aggregation.hours(from: start, to: end, in: sessions, at: now)
    }

    func weekHours() -> Double {
        let cal = Calendar.current
        let start = cal.dateInterval(of: .weekOfYear, for: now)?.start ?? cal.startOfDay(for: now)
        let end = cal.date(byAdding: .weekOfYear, value: 1, to: start)!
        return Aggregation.hours(from: start, to: end, in: sessions, at: now)
    }

    /// 热力图数据。免费版窗口钳制为 30 天。
    func heatmap(days: Int) -> [Date: TimeInterval] {
        let freeDays = PlanLimits.free.heatmapDays ?? days
        let window = isUnlocked ? days : min(days, freeDays)
        return Aggregation.heatmap(sessions: sessions, days: window, calendar: .current, now: now)
    }

    /// 项目时间占比。
    func distribution() -> [UUID: Double] {
        Aggregation.distribution(sessions: sessions, at: now)
    }

    /// 某项目最近的会话（新在前）。免费版历史窗口钳制。
    func sessions(of project: Project, limit: Int? = nil) -> [PracticeSession] {
        var list = sessions.filter { $0.projectId == project.id }
        if !isUnlocked, let days = PlanLimits.free.historyDays {
            let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
            list = list.filter { ($0.endedAt ?? $0.startedAt) >= cutoff }
        }
        if let limit { list = Array(list.prefix(limit)) }
        return list
    }

    /// Home 页「最近一次记录」。
    var recentSession: PracticeSession? {
        sessions.first { $0.endedAt != nil }
    }

    // MARK: - Actions

    /// 新建项目。免费版超出活跃项目上限时返回 false 并设置付费墙语境。
    @discardableResult
    func createProject(
        title: String,
        goal: String? = nil,
        targetHours: Double? = nil,
        accentKey: String = "sage"
    ) async -> Bool {
        let allowed = isUnlocked || PlanLimits.free.canCreateProject(existingActive: activeProjects.count)
        guard allowed else {
            paywallContext = .createProject
            return false
        }
        let project = Project(
            title: title,
            goal: (goal?.isEmpty == true) ? nil : goal,
            targetHours: targetHours,
            accentKey: accentKey,
            sortOrder: nextSortOrder
        )
        do {
            try await projectRepository.save(project: project)
        } catch {
            setLastError(error, context: "保存项目")
        }
        projects.append(project)
        return true
    }

    func updateProject(_ project: Project) async {
        do {
            try await projectRepository.save(project: project)
        } catch {
            setLastError(error, context: "保存项目")
        }
        replace(project)
    }

    func setArchived(_ project: Project, _ archived: Bool) async {
        var updated = project
        updated.isArchived = archived
        await updateProject(updated)
    }

    /// 一键开始：创建新会话并运行。若已有其他运行会话，先暂停它（全局同时最多一个）。
    /// focus 为可选的会话焦点（今天练什么），空串视为 nil。
    func startTimer(for project: Project, focus: String? = nil) async {
        if runningSession != nil {
            await pauseTimer()
        }
        let t = Date()
        let session = PracticeSession(
            projectId: project.id,
            startedAt: t,
            accumulatedSeconds: 0,
            lastResumedAt: t,
            focus: (focus?.isEmpty == true) ? nil : focus
        )
        do {
            try await sessionRepository.save(session: session)  // 状态变化立即落盘
        } catch {
            setLastError(error, context: "开始计时")
        }
        sessions.append(session)
        now = t
        syncTicker()
    }

    /// 暂停：运行段并入累计，会话保持打开（可恢复，未结束）。
    func pauseTimer() async {
        guard var running = runningSession else { return }
        let t = Date()
        TimerEngine.pause(&running, at: t)
        do {
            try await sessionRepository.save(session: running)
        } catch {
            setLastError(error, context: "暂停计时")
        }
        replace(running)
        now = t
        syncTicker()
    }

    /// 恢复暂停中的会话（同项目的最近一个打开会话）。
    func resumeTimer(for project: Project) async {
        guard runningSession == nil else { return }
        guard var open = sessions.first(where: {
            $0.projectId == project.id && $0.endedAt == nil && $0.lastResumedAt == nil
        }) else {
            await startTimer(for: project)
            return
        }
        let t = Date()
        TimerEngine.start(&open, at: t)
        do {
            try await sessionRepository.save(session: open)
        } catch {
            setLastError(error, context: "恢复计时")
        }
        replace(open)
        now = t
        syncTicker()
    }

    /// 结束：暂停 + 标记结束时刻 + 可选备注，归档进历史。
    func endTimer(note: String?) async {
        guard var running = runningSession else { return }
        let t = Date()
        if let note, !note.isEmpty {
            running.note = note
        }
        TimerEngine.end(&running, at: t)
        do {
            try await sessionRepository.save(session: running)
        } catch {
            setLastError(error, context: "结束计时")
        }
        replace(running)
        now = t
        syncTicker()
    }

    /// 手动补录（忘记点开始）：起止时间 + 可选备注，与计时产生的会话无差别。
    func addManualSession(project: Project, start: Date, end: Date, note: String?) async {
        guard end > start else { return }
        let session = PracticeSession(
            projectId: project.id,
            startedAt: start,
            endedAt: end,
            accumulatedSeconds: end.timeIntervalSince(start),
            note: note
        )
        do {
            try await sessionRepository.save(session: session)
        } catch {
            setLastError(error, context: "添加记录")
        }
        sessions.append(session)
        sessions.sort { $0.startedAt > $1.startedAt }
    }

    /// 编辑已有会话（起止 / 累计 / 备注）。
    func updateSession(_ session: PracticeSession) async {
        do {
            try await sessionRepository.save(session: session)
        } catch {
            setLastError(error, context: "保存记录")
        }
        replace(session)
    }

    /// CSV 导出（免费版仅买断开放；调用方先用付费墙语境判断）。
    func exportCSV() -> String {
        CSVExporter.export(sessions: sessions, projects: projects, at: now)
    }

    // MARK: - Private

    /// ticker 生命周期跟随运行会话：运行中每秒刷新显示，暂停/结束后停止。
    private func syncTicker() {
        if runningSession != nil && ticker == nil {
            ticker = Task { [weak self] in
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(1))
                    guard let self else { return }
                    self.now = Date()
                }
            }
        } else if runningSession == nil, let ticker {
            ticker.cancel()
            self.ticker = nil
        }
    }

    private func replace(_ project: Project) {
        if let idx = projects.firstIndex(where: { $0.id == project.id }) {
            projects[idx] = project
        }
    }

    private func replace(_ session: PracticeSession) {
        if let idx = sessions.firstIndex(where: { $0.id == session.id }) {
            sessions[idx] = session
        }
    }

    private func setLastError(_ error: Error, context: String) {
        lastError = "\(context)失败：\(error.localizedDescription)"
    }

    private var nextSortOrder: Int {
        (projects.map(\.sortOrder).max() ?? -1) + 1
    }
}
