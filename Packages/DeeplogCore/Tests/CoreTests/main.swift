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

TestRunner.finish()
