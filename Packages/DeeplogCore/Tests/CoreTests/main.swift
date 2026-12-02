import Foundation
import DeeplogCore

print("Running DeeplogCore tests...")

// MARK: - Models

do {
    print("[Models]")
    let p = Project(
        id: UUID(), title: "写作", targetHours: nil,
        accentKey: "sage", sortOrder: 0, isArchived: false, createdAt: Date()
    )
    TestRunner.check(p.targetHours == nil, "纯累计模式 targetHours 为 nil")
    TestRunner.check(p.goal == nil, "未设置 goal 时为 nil（Home 隐藏副标题）")

    // goal 往返：用户自定义目标随项目编码解码
    let withGoal = Project(
        id: UUID(), title: "钢琴", goal: "Play Chopin's Nocturnes",
        targetHours: 100, accentKey: "sage", sortOrder: 0,
        isArchived: false, createdAt: Date()
    )
    do {
        let data = try JSONEncoder().encode(withGoal)
        let decoded = try JSONDecoder().decode(Project.self, from: data)
        TestRunner.check(decoded.goal == "Play Chopin's Nocturnes", "Project goal Codable 往返")
    } catch {
        TestRunner.check(false, "Project goal 编解码抛错: \(error)")
    }

    // 会话焦点 + Deep Mode 字段：Codable 往返与默认值
    TestRunner.check(
        PracticeSession(projectId: UUID()).deepMode == false,
        "普通会话 deepMode 默认 false"
    )
    let withFocus = PracticeSession(
        id: UUID(), projectId: UUID(), startedAt: Date(), endedAt: nil,
        accumulatedSeconds: 0, lastResumedAt: nil,
        note: nil, focus: "Nocturne bars 1–24",
        deepMode: true, plannedMinutes: 45, createdAt: Date()
    )
    do {
        let data = try JSONEncoder().encode(withFocus)
        let decoded = try JSONDecoder().decode(PracticeSession.self, from: data)
        TestRunner.check(decoded.focus == "Nocturne bars 1–24", "Session focus Codable 往返")
        TestRunner.check(decoded.deepMode == true, "Session deepMode Codable 往返")
        TestRunner.check(decoded.plannedMinutes == 45, "Session plannedMinutes Codable 往返")
    } catch {
        TestRunner.check(false, "Session focus/deepMode 编解码抛错: \(error)")
    }

    let s = PracticeSession(
        id: UUID(), projectId: UUID(), startedAt: Date(), endedAt: nil,
        accumulatedSeconds: 3600, lastResumedAt: Date(), note: "测试", createdAt: Date()
    )
    do {
        let data = try JSONEncoder().encode(s)
        let decoded = try JSONDecoder().decode(PracticeSession.self, from: data)
        TestRunner.check(decoded.id == s.id, "Session Codable id 往返")
        TestRunner.check(decoded.accumulatedSeconds == 3600, "Session Codable 累计秒数往返")
        TestRunner.check(decoded.note == "测试", "Session Codable 备注往返")
    } catch {
        TestRunner.check(false, "Session Codable 往返抛错: \(error)")
    }
}

// MARK: - TimerEngine

do {
    print("[TimerEngine]")
    let t0 = Date(timeIntervalSince1970: 1_000_000)

    // 运行中总秒数 = 已完成累计 + (now - lastResumedAt)
    let running = PracticeSession(
        projectId: UUID(), startedAt: t0,
        accumulatedSeconds: 600, lastResumedAt: t0
    )
    TestRunner.check(
        TestRunner.almostEqual(TimerEngine.totalSeconds(of: running, at: t0.addingTimeInterval(90)), 690),
        "运行中总秒数 = 累计600 + 运行90 = 690"
    )

    // 暂停把运行段并入累计并清除标记
    var paused = running
    TimerEngine.pause(&paused, at: t0.addingTimeInterval(30))
    TestRunner.check(TestRunner.almostEqual(paused.accumulatedSeconds, 630), "暂停后累计 = 630")
    TestRunner.check(paused.lastResumedAt == nil, "暂停后 lastResumedAt 为 nil")

    // 系统时间被改回过去：运行段钳制为 0，总时长不低于已完成累计
    TestRunner.check(
        TestRunner.almostEqual(TimerEngine.totalSeconds(of: running, at: t0.addingTimeInterval(-100)), 600),
        "时钟回拨时总秒数钳制为已完成累计 600"
    )

    // 开始 → 结束完整周期
    var cycle = PracticeSession(projectId: UUID(), startedAt: t0)
    TimerEngine.start(&cycle, at: t0)
    TimerEngine.end(&cycle, at: t0.addingTimeInterval(120))
    TestRunner.check(
        TestRunner.almostEqual(TimerEngine.totalSeconds(of: cycle, at: t0.addingTimeInterval(120)), 120),
        "开始到结束 120 秒总时长正确"
    )
    TestRunner.check(cycle.endedAt != nil, "结束后 endedAt 非空")
    TestRunner.check(cycle.lastResumedAt == nil, "结束后 lastResumedAt 为 nil")

    // 模拟杀进程后重开：原会话仍在运行，按 now 还原
    let restored = TimerEngine.restoreTotals(of: [running], at: t0.addingTimeInterval(3600))
    TestRunner.check(
        TestRunner.almostEqual(restored[running.id] ?? -1, 4200),
        "杀进程重开后按绝对时间还原 = 600 + 3600"
    )
}

// MARK: - Aggregation

do {
    print("[Aggregation]")
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(secondsFromGMT: 0)!
    let t0 = Date(timeIntervalSince1970: 1_000_000)

    // totalHours：只汇总指定项目的会话
    let pid = UUID()
    let other = UUID()
    let sessions = [
        PracticeSession(projectId: pid, startedAt: t0, endedAt: t0, accumulatedSeconds: 3600),
        PracticeSession(projectId: pid, startedAt: t0, endedAt: t0, accumulatedSeconds: 1800),
        PracticeSession(projectId: other, startedAt: t0, endedAt: t0, accumulatedSeconds: 9999),
    ]
    TestRunner.check(
        TestRunner.almostEqual(Aggregation.totalHours(of: pid, in: sessions, at: t0), 1.5),
        "totalHours 只汇总该项目会话 = 1.5 小时"
    )

    // hours(from:to:)：按会话结束时刻落入区间判定
    let dayStart = cal.startOfDay(for: t0)
    TestRunner.check(
        TestRunner.almostEqual(
            Aggregation.hours(from: dayStart, to: dayStart.addingTimeInterval(86400), in: sessions, at: t0),
            1.5 + 9999 / 3600
        ),
        "区间小时数包含当天结束的全部会话"
    )

    // heatmap：按天分组，天数窗口固定
    let d1 = cal.date(byAdding: .day, value: -1, to: t0)!
    let heatSessions = [
        PracticeSession(projectId: UUID(), startedAt: t0, endedAt: t0, accumulatedSeconds: 3600),
        PracticeSession(projectId: UUID(), startedAt: d1, endedAt: d1, accumulatedSeconds: 7200),
    ]
    let heat = Aggregation.heatmap(sessions: heatSessions, days: 7, calendar: cal, now: t0)
    TestRunner.check(heat.count == 7, "热力图窗口固定 7 天")
    TestRunner.check(
        TestRunner.almostEqual(heat.values.reduce(0, +), 10800),
        "热力图总秒数 = 3600 + 7200 = 10800"
    )
    let todayKey = cal.startOfDay(for: t0)
    TestRunner.check(
        TestRunner.almostEqual(heat[todayKey] ?? -1, 3600),
        "热力图当天格 = 3600 秒"
    )

    // distribution：各项目时间占比归一化
    let a = UUID(), b = UUID()
    let distSessions = [
        PracticeSession(projectId: a, startedAt: t0, endedAt: t0, accumulatedSeconds: 3600),
        PracticeSession(projectId: b, startedAt: t0, endedAt: t0, accumulatedSeconds: 3600),
    ]
    let dist = Aggregation.distribution(sessions: distSessions, at: t0)
    TestRunner.check(
        TestRunner.almostEqual(dist[a] ?? -1, 0.5) && TestRunner.almostEqual(dist[b] ?? -1, 0.5),
        "分布各占 0.5"
    )
    TestRunner.check(
        Aggregation.distribution(sessions: [], at: t0).isEmpty,
        "空会话分布为空字典"
    )
}

// MARK: - Deep Mode 承诺：到点收尾与中断判定
//
// 这两条是 1.2 的地基：记录必须等于事实。
// 到点不收尾 → 用户练 45 分钟放下手机，记录变成几小时；
// 中断靠「练没练满」推断 → 与界面文案「离开 App 即中断」对不上。

do {
    print("[DeepMode]")

    let start = Date(timeIntervalSince1970: 1_700_000_000)
    let deep = PracticeSession(
        projectId: UUID(),
        startedAt: start,
        accumulatedSeconds: 0,
        lastResumedAt: start,
        deepMode: true,
        plannedMinutes: 45
    )

    let deadline = TimerEngine.deepModeDeadline(of: deep)
    TestRunner.check(
        deadline == start.addingTimeInterval(45 * 60),
        "承诺结束时刻 = startedAt + plannedMinutes"
    )

    TestRunner.check(
        TimerEngine.deepModeDeadline(
            of: PracticeSession(projectId: UUID(), startedAt: start, deepMode: false)
        ) == nil,
        "普通会话没有承诺时刻"
    )

    // 未到点：不收尾
    TestRunner.check(
        TimerEngine.autoFinishDate(of: deep, at: start.addingTimeInterval(44 * 60)) == nil,
        "承诺时刻之前不自动收尾"
    )
    // 刚过点：裁到承诺时刻，而不是「此刻」
    TestRunner.check(
        TimerEngine.autoFinishDate(of: deep, at: start.addingTimeInterval(46 * 60))
            == start.addingTimeInterval(45 * 60),
        "越过承诺时刻后按承诺时刻收尾（不记超时部分）"
    )
    // 隔天回来看：仍然只记 45 分钟
    TestRunner.check(
        TimerEngine.autoFinishDate(of: deep, at: start.addingTimeInterval(20 * 3600))
            == start.addingTimeInterval(45 * 60),
        "隔很久再回前台，收尾时刻仍是承诺时刻"
    )
    // 暂停后很晚才恢复：结束时刻不得早于运行段起点
    var lateResume = deep
    lateResume.lastResumedAt = start.addingTimeInterval(50 * 60)
    TestRunner.check(
        TimerEngine.autoFinishDate(of: lateResume, at: start.addingTimeInterval(55 * 60))
            == start.addingTimeInterval(50 * 60),
        "结束时刻不早于当前运行段起点（避免负时长）"
    )

    // 中断判定：事实字段优先
    var leftApp = deep
    leftApp.leftAppAt = start.addingTimeInterval(5 * 60)
    leftApp.accumulatedSeconds = 45 * 60
    TestRunner.check(
        TimerEngine.isInterrupted(leftApp),
        "练满承诺时长但中途离开过 App → 仍标记中断（与文案一致）"
    )

    var stayed = deep
    stayed.accumulatedSeconds = 45 * 60
    TestRunner.check(
        !TimerEngine.isInterrupted(stayed),
        "全程没离开且练满 → 不标记中断"
    )

    var endedEarly = deep
    endedEarly.accumulatedSeconds = 10 * 60
    TestRunner.check(
        TimerEngine.isInterrupted(endedEarly),
        "老数据无 leftAppAt 时退化为「没练满」推断"
    )

    TestRunner.check(
        !TimerEngine.isInterrupted(
            PracticeSession(projectId: UUID(), accumulatedSeconds: 60, deepMode: false)
        ),
        "普通会话永不标记中断"
    )

    // leftAppAt 的 Codable 往返（CloudKit 同步与跨进程传递都靠它）
    do {
        let data = try JSONEncoder().encode(leftApp)
        let decoded = try JSONDecoder().decode(PracticeSession.self, from: data)
        TestRunner.check(decoded.leftAppAt != nil, "leftAppAt Codable 往返")
    } catch {
        TestRunner.check(false, "leftAppAt 编解码抛错: \(error)")
    }
}

// MARK: - Milestone

do {
    print("[Milestone]")

    TestRunner.check(
        Milestone.crossed(previousHours: 9.5, currentHours: 10.2) == 10,
        "跨过 10 小时阈值报一次"
    )
    TestRunner.check(
        Milestone.crossed(previousHours: 10.1, currentHours: 10.5) == nil,
        "已过阈值不再重复报"
    )
    TestRunner.check(
        Milestone.crossed(previousHours: 9, currentHours: 55) == 50,
        "一次跨两档取较高那档（只弹一条）"
    )
    TestRunner.check(
        Milestone.crossed(previousHours: 99, currentHours: 100) == 100,
        "恰好停在阈值上也算跨过"
    )
    TestRunner.check(
        Milestone.crossed(previousHours: 100, currentHours: 100) == nil,
        "时长没变不报（区间为空）"
    )
    TestRunner.check(
        Milestone.crossed(previousHours: 50, currentHours: 20) == nil,
        "编辑会话把累计改小不算达成"
    )
    TestRunner.check(
        Milestone.crossed(previousHours: 0, currentHours: 0) == nil,
        "零时长不报"
    )
    TestRunner.check(
        Milestone.thresholds == Milestone.thresholds.sorted(),
        "阈值表有序（二分/取最高都依赖它）"
    )

    let hundred = Milestone.line(for: 100)
    TestRunner.check(
        hundred.contains("body of work") && hundred.contains("streak"),
        "100 小时文案点出「不是连续天数，是作品」"
    )
    let thousand = Milestone.line(for: 1000)
    TestRunner.check(
        thousand.hasPrefix(Int(1000).formatted()),
        "1000 小时按当前 locale 分组（1,000 而不是 1000）"
    )
    TestRunner.check(
        !Milestone.line(for: 10).isEmpty,
        "10 小时也有文案"
    )
    TestRunner.check(
        !Milestone.line(for: 999).isEmpty,
        "全区间都有文案（不落空字符串）"
    )
}

// MARK: - Aggregation（长期视角）

do {
    print("[Aggregation·长期视角]")

    var utc = Calendar(identifier: .gregorian)
    utc.timeZone = TimeZone(identifier: "UTC")!

    func date(_ iso: String) -> Date {
        let formatter = ISO8601DateFormatter()
        formatter.timeZone = TimeZone(identifier: "UTC")
        return formatter.date(from: iso)!
    }

    let now = date("2026-12-15T12:00:00Z")
    let projectA = UUID()
    let projectB = UUID()

    // 各项目小时数：占比之外还要拿绝对数
    let perProject = [
        PracticeSession(
            projectId: projectA, startedAt: date("2026-12-10T08:00:00Z"),
            endedAt: date("2026-12-10T10:00:00Z"), accumulatedSeconds: 7200
        ),
        PracticeSession(
            projectId: projectA, startedAt: date("2026-12-11T08:00:00Z"),
            endedAt: date("2026-12-11T09:00:00Z"), accumulatedSeconds: 3600
        ),
        PracticeSession(
            projectId: projectB, startedAt: date("2026-12-12T08:00:00Z"),
            endedAt: date("2026-12-12T08:30:00Z"), accumulatedSeconds: 1800
        )
    ]
    let hoursByProject = Aggregation.hoursByProject(sessions: perProject, at: now)
    TestRunner.check(
        TestRunner.almostEqual(hoursByProject[projectA] ?? 0, 3.0),
        "项目 A 累计 3 小时（多会话累加）"
    )
    TestRunner.check(
        TestRunner.almostEqual(hoursByProject[projectB] ?? 0, 0.5),
        "项目 B 累计 0.5 小时"
    )
    TestRunner.check(
        TestRunner.almostEqual(hoursByProject.values.reduce(0, +), 3.5),
        "小时数合计 3.5（3 + 0.5），没有把时长重复算进别的项目"
    )

    // 近一年有多少天在练：只数天数，不要求连续
    let daySessions = [
        PracticeSession(
            projectId: projectA, startedAt: date("2026-12-01T08:00:00Z"),
            endedAt: date("2026-12-01T09:00:00Z"), accumulatedSeconds: 3600
        ),
        // 同一天两次，只算一天
        PracticeSession(
            projectId: projectA, startedAt: date("2026-12-01T18:00:00Z"),
            endedAt: date("2026-12-01T19:00:00Z"), accumulatedSeconds: 3600
        ),
        PracticeSession(
            projectId: projectA, startedAt: date("2026-12-05T08:00:00Z"),
            endedAt: date("2026-12-05T09:00:00Z"), accumulatedSeconds: 3600
        ),
        // 不足 1 分钟不计
        PracticeSession(
            projectId: projectA, startedAt: date("2026-12-06T08:00:00Z"),
            endedAt: date("2026-12-06T08:00:40Z"), accumulatedSeconds: 40
        ),
        PracticeSession(
            projectId: projectA, startedAt: date("2026-12-14T08:00:00Z"),
            endedAt: date("2026-12-14T09:00:00Z"), accumulatedSeconds: 3600
        ),
        // 窗口外（超过一年）
        PracticeSession(
            projectId: projectA, startedAt: date("2025-11-01T08:00:00Z"),
            endedAt: date("2025-11-01T09:00:00Z"), accumulatedSeconds: 3600
        )
    ]
    TestRunner.check(
        Aggregation.practicedDays(
            sessions: daySessions, days: 365, calendar: utc, now: now
        ) == 3,
        "近一年练习天数：同一天去重、40 秒不计、窗外不计 → 3 天"
    )
    TestRunner.check(
        Aggregation.practicedDays(
            sessions: daySessions, days: 7, calendar: utc, now: now
        ) == 1,
        "7 天窗口（12-09 起）只剩 12-14 那天"
    )
    TestRunner.check(
        Aggregation.practicedDays(
            sessions: [], days: 365, calendar: utc, now: now
        ) == 0,
        "没有会话时返回 0，不是 1"
    )
    TestRunner.check(
        Aggregation.practicedDays(
            sessions: daySessions, days: 0, calendar: utc, now: now
        ) == 0,
        "窗口为 0 时返回 0（不上溢）"
    )

    // 本月至今 vs 上月同期
    let monthSessions = [
        PracticeSession(
            projectId: projectA, startedAt: date("2026-12-10T08:00:00Z"),
            endedAt: date("2026-12-10T09:00:00Z"), accumulatedSeconds: 3600
        ),
        PracticeSession(
            projectId: projectA, startedAt: date("2026-11-10T08:00:00Z"),
            endedAt: date("2026-11-10T10:00:00Z"), accumulatedSeconds: 7200
        ),
        // 上月同期之后（11-20），不该出现在同期对比里
        PracticeSession(
            projectId: projectA, startedAt: date("2026-11-20T08:00:00Z"),
            endedAt: date("2026-11-20T09:00:00Z"), accumulatedSeconds: 3600
        )
    ]
    let comparison = Aggregation.monthToDate(sessions: monthSessions, calendar: utc, now: now)
    TestRunner.check(
        TestRunner.almostEqual(comparison.thisMonth, 1.0),
        "本月至今 1 小时"
    )
    TestRunner.check(
        TestRunner.almostEqual(comparison.lastMonth, 2.0),
        "上月同期 2 小时（11-20 那次不算）"
    )
    TestRunner.check(
        TestRunner.almostEqual(comparison.delta, -1.0),
        "差值带符号：比上月同期少 1 小时"
    )
    TestRunner.check(
        Aggregation.monthToDate(sessions: [], calendar: utc, now: now).delta == 0,
        "没有数据时差值为 0（不显示假增长）"
    )
}

// MARK: - 性能基线（一年数据 + 大量会话）

do {
    print("[Performance·一年数据]")

    var utc = Calendar(identifier: .gregorian)
    utc.timeZone = TimeZone(identifier: "UTC")!

    let now = Date()
    let projectA = UUID()
    let projectB = UUID()

    // 一年 × 每天 8 条 = 2920 条，模拟重度用户（每段 45 分钟）
    var many: [PracticeSession] = []
    many.reserveCapacity(2920)
    for day in 0..<365 {
        for slot in 0..<8 {
            let start = now.addingTimeInterval(-Double(day) * 86_400 - Double(slot) * 1_800)
            many.append(
                PracticeSession(
                    projectId: slot.isMultiple(of: 2) ? projectA : projectB,
                    startedAt: start,
                    endedAt: start.addingTimeInterval(2_700),
                    accumulatedSeconds: 2_700
                )
            )
        }
    }

    let started = Date()
    // Insights 一屏要用到的聚合，一次跑齐
    _ = Aggregation.heatmap(sessions: many, days: 365, calendar: utc, now: now)
    _ = Aggregation.hoursByProject(sessions: many, at: now)
    _ = Aggregation.distribution(sessions: many, at: now)
    _ = Aggregation.practicedDays(sessions: many, days: 365, calendar: utc, now: now)
    _ = Aggregation.monthToDate(sessions: many, calendar: utc, now: now)
    // 12 个月柱 + 7 天柱
    for offset in 0..<12 {
        let end = utc.date(byAdding: .month, value: -offset, to: now)!
        let start = utc.date(byAdding: .month, value: -1, to: end)!
        _ = Aggregation.hours(from: start, to: end, in: many, at: now)
    }
    let elapsed = Date().timeIntervalSince(started)

    print(String(format: "  2920 条会话 · Insights 全屏聚合耗时 %.0f ms", elapsed * 1000))
    // 阈值给得很宽（真机 A 系列芯片只会更快）：这条不是测极限，是防有人写出 O(n²)。
    TestRunner.check(elapsed < 1.0, "一年数据下 Insights 聚合 < 1s（防 O(n²) 回退）")

    TestRunner.check(
        TestRunner.almostEqual(
            Aggregation.hoursByProject(sessions: many, at: now).values.reduce(0, +),
            2190.0,
            accuracy: 1.0
        ),
        "365 天 × 8 段 × 45 分钟 = 2190 小时（聚合没漏没重）"
    )
}

TestRunner.finish()
