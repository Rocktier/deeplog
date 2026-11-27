import Foundation

/// 绝对时间戳计时核心。不依赖前台每秒累加，切后台/锁屏/杀进程/跨时区后
/// 重新打开一律按 now 与 lastResumedAt 的差值精确还原真实时长。
public enum TimerEngine {
    /// 会话在给定时刻的总秒数。
    public static func totalSeconds(of session: PracticeSession, at now: Date) -> TimeInterval {
        let running = session.lastResumedAt.map { now.timeIntervalSince($0) } ?? 0
        // 系统时钟被用户回拨时，运行段可能为负，钳制为 0。
        return session.accumulatedSeconds + max(0, running)
    }

    /// 开始（或恢复）计时。
    public static func start(_ session: inout PracticeSession, at now: Date) {
        session.lastResumedAt = now
    }

    /// 暂停：把当前运行段并入累计，清除运行标记。
    public static func pause(_ session: inout PracticeSession, at now: Date) {
        if let resumed = session.lastResumedAt {
            session.accumulatedSeconds += max(0, now.timeIntervalSince(resumed))
            session.lastResumedAt = nil
        }
    }

    /// 结束：同暂停，并标记结束时刻。
    public static func end(_ session: inout PracticeSession, at now: Date) {
        pause(&session, at: now)
        session.endedAt = now
    }

    /// App 回到前台时的恢复扫描：返回所有会话按 now 求值的当前总秒数。
    public static func restoreTotals(
        of sessions: [PracticeSession],
        at now: Date
    ) -> [UUID: TimeInterval] {
        Dictionary(uniqueKeysWithValues: sessions.map { ($0.id, totalSeconds(of: $0, at: now)) })
    }
}
