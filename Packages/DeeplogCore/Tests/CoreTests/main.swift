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

TestRunner.finish()
