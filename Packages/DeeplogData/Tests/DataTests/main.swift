import Foundation
import DeeplogCore
import DeeplogData

print("Running DeeplogData tests...")

// MARK: - PlanLimits（免费版裁剪）

do {
    print("[PlanLimits]")
    TestRunner.check(PlanLimits.free.maxActiveProjects == 1, "免费版活跃项目上限 = 1")
    TestRunner.check(PlanLimits.paid.maxActiveProjects == nil, "付费版活跃项目无上限")
    TestRunner.check(PlanLimits.free.heatmapDays == 30, "免费版热力图窗口 = 30 天")
    TestRunner.check(PlanLimits.paid.heatmapDays == nil, "付费版热力图完整")
    TestRunner.check(PlanLimits.free.historyDays == 14, "免费版历史窗口 = 14 天")
    TestRunner.check(PlanLimits.paid.historyDays == nil, "付费版历史完整")
    TestRunner.check(!PlanLimits.free.canCreateProject(existingActive: 1), "免费版已有 1 个项目不可再建")
    TestRunner.check(PlanLimits.free.canCreateProject(existingActive: 0), "免费版 0 个项目可建")
    TestRunner.check(PlanLimits.paid.canCreateProject(existingActive: 5), "付费版任意数量可建")
}

// MARK: - InMemoryProjectRepository

do {
    print("[InMemoryProjectRepository]")
    let repo = InMemoryProjectRepository()
    let p1 = Project(title: "钢琴")
    await repo.save(project: p1)
    let all = await repo.allProjects()
    TestRunner.check(all.count == 1 && all[0].id == p1.id, "保存后可读回 1 个项目")
    let activeAfterCreate = await repo.activeProjectCount()
    TestRunner.check(activeAfterCreate == 1, "活跃项目数 = 1")

    // upsert：同 id 保存覆盖，不追加
    var updated = p1
    updated.title = "Piano"
    await repo.save(project: updated)
    let countAfterUpsert = await repo.allProjects().count
    TestRunner.check(countAfterUpsert == 1, "同 id 保存为覆盖（upsert）")

    // 归档项目不计入活跃数
    let archived = Project(title: "旧目标", isArchived: true)
    await repo.save(project: archived)
    let activeAfterArchive = await repo.activeProjectCount()
    TestRunner.check(activeAfterArchive == 1, "归档项目不计入活跃数")
    let countAfterArchive = await repo.allProjects().count
    TestRunner.check(countAfterArchive == 2, "归档项目仍在列表中")
}

// MARK: - InMemorySessionRepository

do {
    print("[InMemorySessionRepository]")
    let repo = InMemorySessionRepository()
    let pid = UUID()
    let now = Date()
    let s1 = PracticeSession(projectId: pid, startedAt: now, endedAt: now, accumulatedSeconds: 600)
    let s2 = PracticeSession(
        projectId: pid, startedAt: now.addingTimeInterval(-86400 * 30),
        endedAt: now.addingTimeInterval(-86400 * 30), accumulatedSeconds: 1200
    )
    await repo.save(session: s1)
    await repo.save(session: s2)
    let initial = await repo.allSessions()
    TestRunner.check(initial.count == 2, "保存后可读回 2 条会话")

    // upsert：同 id 保存覆盖
    var edited = s1
    edited.accumulatedSeconds = 900
    await repo.save(session: edited)
    let afterUpsert = await repo.allSessions()
    TestRunner.check(afterUpsert.count == 2, "同 id 会话保存为覆盖")
    TestRunner.check(
        afterUpsert.first { $0.id == s1.id }?.accumulatedSeconds == 900,
        "覆盖后累计秒数 = 900"
    )

    // sessions(since:)：按结束时刻过滤最近 N 天
    let recent = await repo.sessions(since: 14)
    TestRunner.check(recent.count == 1 && recent[0].id == s1.id, "最近 14 天只有 1 条会话")
    let all = await repo.sessions(since: nil)
    TestRunner.check(all.count == 2, "since: nil 返回全部会话")
}

TestRunner.finish()
