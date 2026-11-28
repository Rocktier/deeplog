import Foundation

/// 展示格式化。数字一律 monospacedDigit 防抖动（HIG Motion：跳字不加动画）。
enum Format {
    /// 小时数："72.0" / "1,207"；< 100 保留一位小数。
    static func hours(_ h: Double) -> String {
        if h < 100 {
            return String(format: "%.1f", h)
        }
        return String(format: "%.0f", h)
    }

    /// 计时显示：>= 1h 为 h:mm:ss，否则 mm:ss。
    static func clock(_ seconds: TimeInterval) -> String {
        let s = max(0, Int(seconds))
        let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, sec)
        }
        return String(format: "%02d:%02d", m, sec)
    }

    /// 倒计时：mm:ss（Deep Mode 剩余时间）。
    static func countdown(_ seconds: TimeInterval) -> String {
        let s = max(0, Int(seconds.rounded()))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    /// 短时长："45 min" / "1 h 05 min"。
    static func shortDuration(_ seconds: TimeInterval) -> String {
        let mins = Int(max(0, seconds) / 60)
        if mins < 60 {
            return "\(mins) min"
        }
        return "\(mins / 60) h \(String(format: "%02d", mins % 60)) min"
    }

    /// 时间线分组头："Today" / "Yesterday" / "Nov 26"。
    static func dayStamp(_ date: Date, now: Date) -> String {
        let cal = Calendar.current
        if cal.isDate(date, inSameDayAs: now) { return "Today" }
        if let yesterday = cal.date(byAdding: .day, value: -1, to: now),
           cal.isDate(date, inSameDayAs: yesterday) { return "Yesterday" }
        let df = DateFormatter()
        df.dateFormat = "MMM d"
        return df.string(from: date)
    }
}
