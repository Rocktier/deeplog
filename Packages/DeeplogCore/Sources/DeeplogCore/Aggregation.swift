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

    /// 各项目累计小时数（不是占比）。
    /// 分布图上的百分比是「相对」，用户真正想比的是「我在这件事上花了多少时间」，
    /// 所以分布行同时要拿到绝对小时数。
    public static func hoursByProject(
        sessions: [PracticeSession],
        at now: Date
    ) -> [UUID: Double] {
        sessions.reduce(into: [UUID: Double]()) { acc, s in
            acc[s.projectId, default: 0] += TimerEngine.totalSeconds(of: s, at: now) / 3600
        }
    }

    /// 最近 `days` 天里有多少个自然日真的有投入（≥ `minSeconds`）。
    ///
    /// 这是「账本」口径，不是 streak：只数天数，不要求连续，也不显示断签。
    /// 窗口外与今天之后（时区/补录造成的未来日期）都不计入。
    public static func practicedDays(
        sessions: [PracticeSession],
        days: Int,
        minSeconds: TimeInterval = 60,
        calendar: Calendar,
        now: Date
    ) -> Int {
        guard days > 0 else { return 0 }
        let today = calendar.startOfDay(for: now)
        guard let cutoff = calendar.date(byAdding: .day, value: -(days - 1), to: today) else { return 0 }

        let counted = sessions.filter { session in
            TimerEngine.totalSeconds(of: session, at: now) >= minSeconds
        }
        let daySet = Set(counted.map { calendar.startOfDay(for: $0.endedAt ?? $0.startedAt) })
        return daySet.filter { $0 >= cutoff && $0 <= today }.count
    }
}

/// 本月至今 vs 上月同期。
///
/// 「同期」的定义是**同样的已过去时长**，不是同一天号。因为月长不等，
/// 拿 12 月 3 日的数据去比 11 月全月，会得出「这个月在退步」的假结论——
/// 而这款产品的前提就是记录不说谎。
public struct MonthComparison: Sendable, Equatable {
    public let thisMonth: Double
    public let lastMonth: Double

    public init(thisMonth: Double, lastMonth: Double) {
        self.thisMonth = thisMonth
        self.lastMonth = lastMonth
    }

    public var delta: Double { thisMonth - lastMonth }
}

extension Aggregation {
    /// 本月至今，与上月走过同样时长的区间对比。
    /// 只看已结束的会话（`endedAt` 落在区间内），正在跑的那段不计入——它还没有终点。
    public static func monthToDate(
        sessions: [PracticeSession],
        calendar: Calendar,
        now: Date
    ) -> MonthComparison {
        guard let thisStart = calendar.dateInterval(of: .month, for: now)?.start,
              let lastStart = calendar.date(byAdding: .month, value: -1, to: thisStart)
        else {
            return MonthComparison(thisMonth: 0, lastMonth: 0)
        }

        let elapsed = now.timeIntervalSince(thisStart)
        let lastEnd = lastStart.addingTimeInterval(max(0, elapsed))

        return MonthComparison(
            thisMonth: hours(from: thisStart, to: now, in: sessions, at: now),
            lastMonth: hours(from: lastStart, to: lastEnd, in: sessions, at: now)
        )
    }
}
