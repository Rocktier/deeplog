import Foundation

/// 从 PracticeSession 实时聚合出的统计视图。
/// 不冗余存储：进度环 / 热力图 / 趋势 / 分布一律由会话按需计算。
public enum Aggregation {
    /// 某项目累计小时数（所有会话，含正在运行）。
    public static func totalHours(
        of projectId: UUID,
        in sessions: [PracticeSession],
        at now: Date
    ) -> Double {
        sessions.filter { $0.projectId == projectId }
            .reduce(0) { $0 + TimerEngine.totalSeconds(of: $1, at: now) } / 3600
    }

    /// 区间小时数（按会话结束时刻落入 [start, end) 判定）。
    public static func hours(
        from start: Date,
        to end: Date,
        in sessions: [PracticeSession],
        at now: Date
    ) -> Double {
        sessions.filter { s in
            guard let e = s.endedAt else { return false }
            return e >= start && e < end
        }
        .reduce(0) { $0 + TimerEngine.totalSeconds(of: $1, at: now) } / 3600
    }

    /// 最近 days 天的每日秒数热力图，key 为当天零点（由传入 calendar 决定时区）。
    public static func heatmap(
        sessions: [PracticeSession],
        days: Int,
        calendar: Calendar,
        now: Date
    ) -> [Date: TimeInterval] {
        let today = calendar.startOfDay(for: now)
        var result: [Date: TimeInterval] = [:]
        for d in 0..<days {
            let day = calendar.date(byAdding: .day, value: -d, to: today)!
            result[day] = 0
        }
        for s in sessions {
            guard let e = s.endedAt else { continue }
            let day = calendar.startOfDay(for: e)
            if result[day] != nil {
                result[day, default: 0] += TimerEngine.totalSeconds(of: s, at: now)
            }
        }
        return result
    }

    /// 各项目时间占比（0...1），按总时长归一化。
    public static func distribution(
        sessions: [PracticeSession],
        at now: Date
    ) -> [UUID: Double] {
        let totals = sessions.reduce(into: [UUID: TimeInterval]()) { acc, s in
            acc[s.projectId, default: 0] += TimerEngine.totalSeconds(of: s, at: now)
        }
        let sum = totals.values.reduce(0, +)
        guard sum > 0 else { return [:] }
        return totals.mapValues { $0 / sum }
    }
}
