import WidgetKit
import SwiftUI
import DeeplogData
import DeeplogUI

/// 桌面小组件（1.2：小 / 中 / 大 三尺寸）。
/// 只读 App 写入的 WidgetSnapshot 字段级快照（App Group），不在扩展里重新聚合。
///
/// 尺寸分工：
/// - 小：当前项目 + 今日分钟（一眼看到今天有没有动）
/// - 中：今日 + 近 7 天柱 + 「Start」一键开练（四步压成一步，本批单位收益最高）
/// - 大：项目进度环 + 最近三条记录（复利看得见）
struct DeeplogWidget: Widget {
    let kind: String = "DeeplogWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            WidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Deeplog")
        .description("Today, this week, and the hours behind what you're becoming.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), snapshot: .preview)
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> Void) {
        completion(loadEntry() ?? SimpleEntry(date: Date(), snapshot: .preview))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SimpleEntry>) -> Void) {
        // App 每次会话变化都会 reloadAllTimelines；兜底每 30 分钟刷新一次
        let entry = loadEntry() ?? SimpleEntry(date: Date(), snapshot: nil)
        completion(Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(1800))))
    }

    private func loadEntry() -> SimpleEntry? {
        guard let defaults = UserDefaults(suiteName: "group.com.rocktier.deeplog"),
              let data = defaults.data(forKey: "widgetSnapshot"),
              let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) else {
            return nil
        }
        return SimpleEntry(date: Date(), snapshot: snapshot)
    }
}

// MARK: - 入口视图

struct WidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme

    let entry: SimpleEntry

    private var theme: Theme { WidgetTheme.resolved(for: scheme) }

    var body: some View {
        Group {
            if let snap = entry.snapshot {
                switch family {
                case .systemMedium:
                    MediumView(snapshot: snap, theme: theme)
                case .systemLarge:
                    LargeView(snapshot: snap, theme: theme)
                default:
                    SmallView(snapshot: snap, theme: theme)
                }
            } else {
                EmptyWidgetView(theme: theme)
            }
        }
        .containerBackground(for: .widget) {
            theme.background
        }
    }
}

// MARK: - 小尺寸：当前项目 + 今日

private struct SmallView: View {
    let snapshot: WidgetSnapshot
    let theme: Theme

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 5) {
                if snapshot.isRunning {
                    Circle()
                        .fill(theme.accent)
                        .frame(width: 6, height: 6)
                }
                Text(snapshot.projectTitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.foreground.opacity(0.75))
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            Text(WidgetFormat.hourValue(snapshot.todayHours))
                .font(.system(size: 34, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(theme.foreground)
            Text("today")
                .font(.caption2)
                .foregroundStyle(theme.foreground.opacity(0.5))

            Spacer(minLength: 4)

            if let target = snapshot.targetHours, target > 0 {
                WidgetProgressBar(
                    value: min(1, snapshot.projectHours / target),
                    accent: theme.accent,
                    track: theme.foreground.opacity(0.12)
                )
                Text("of \(WidgetFormat.whole(target)) h · \(WidgetFormat.hourValue(snapshot.projectHours)) h")
                    .font(.system(size: 9))
                    .foregroundStyle(theme.foreground.opacity(0.5))
                    .lineLimit(1)
            } else {
                Text("\(WidgetFormat.hourValue(snapshot.projectHours)) h total")
                    .font(.system(size: 9))
                    .foregroundStyle(theme.foreground.opacity(0.5))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

// MARK: - 中尺寸：今日 + 近 7 天 + 一键开练

private struct MediumView: View {
    let snapshot: WidgetSnapshot
    let theme: Theme

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(snapshot.isRunning ? "\(snapshot.projectTitle) · running" : snapshot.projectTitle)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.foreground.opacity(0.75))
                        .lineLimit(1)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(WidgetFormat.hourValue(snapshot.todayHours))
                            .font(.system(size: 26, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(theme.foreground)
                        Text("today")
                            .font(.caption2)
                            .foregroundStyle(theme.foreground.opacity(0.5))
                    }
                }

                Spacer(minLength: 0)

                // 一键开练：把「解锁 → 找 App → 进项目 → 点开始」压成一步
                Link(destination: URL(string: "deeplog://start")!) {
                    HStack(spacing: 5) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 9, weight: .bold))
                        Text("Start")
                            .font(.caption.weight(.semibold))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(theme.accent))
                    .foregroundStyle(theme.buttonText)
                }
            }

            WeekBars(values: snapshot.weekHours ?? [], accent: theme.accent, muted: theme.foreground)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

/// 近 7 天迷你柱（旧 → 新），今天用强调色高亮。
private struct WeekBars: View {
    let values: [Double]
    let accent: Color
    let muted: Color

    private var peak: Double {
        max(values.max() ?? 0, 0.25)
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 6) {
            ForEach(values.indices, id: \.self) { i in
                VStack(spacing: 3) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(i == values.count - 1 ? accent : accent.opacity(0.35))
                        .frame(height: max(3, CGFloat(values[i] / peak) * 30))
                    Text(WidgetFormat.dayInitial(offsetFromToday: values.count - 1 - i))
                        .font(.system(size: 8))
                        .foregroundStyle(muted.opacity(i == values.count - 1 ? 0.65 : 0.35))
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 42)
    }
}

// MARK: - 大尺寸：进度环 + 最近三条

private struct LargeView: View {
    let snapshot: WidgetSnapshot
    let theme: Theme

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text(snapshot.projectTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(theme.foreground)
                    .lineLimit(1)
                Spacer()
                if snapshot.isRunning {
                    Text("running")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(theme.accent)
                }
            }

            HStack(spacing: 18) {
                ZStack {
                    Circle()
                        .stroke(theme.accent.opacity(0.15), lineWidth: 8)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(theme.accent, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 1) {
                        Text(WidgetFormat.hourValue(snapshot.projectHours))
                            .font(.system(size: 20, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(theme.foreground)
                        Text("h")
                            .font(.system(size: 9))
                            .foregroundStyle(theme.foreground.opacity(0.5))
                    }
                }
                .frame(width: 86, height: 86)

                VStack(alignment: .leading, spacing: 5) {
                    if let target = snapshot.targetHours, target > 0 {
                        Text("of \(WidgetFormat.whole(target)) h target")
                            .font(.caption)
                            .foregroundStyle(theme.foreground.opacity(0.6))
                    }
                    Text("\(WidgetFormat.hourValue(snapshot.todayHours)) h today")
                        .font(.caption)
                        .foregroundStyle(theme.foreground.opacity(0.6))
                    if let total = snapshot.totalHours {
                        Text("\(WidgetFormat.hourValue(total)) h all projects")
                            .font(.caption)
                            .foregroundStyle(theme.foreground.opacity(0.6))
                    }
                }
                Spacer(minLength: 0)
            }

            Rectangle()
                .fill(theme.foreground.opacity(0.1))
                .frame(height: 1)

            Text("RECENT")
                .font(.system(size: 9, weight: .medium))
                .tracking(1.5)
                .foregroundStyle(theme.foreground.opacity(0.4))

            VStack(spacing: 8) {
                ForEach(snapshot.recent ?? []) { item in
                    HStack(spacing: 8) {
                        Text(WidgetFormat.duration(item.seconds))
                            .font(.caption.weight(.medium))
                            .monospacedDigit()
                            .foregroundStyle(theme.foreground)
                        Text(item.projectTitle)
                            .font(.caption)
                            .foregroundStyle(theme.foreground.opacity(0.55))
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        Text(WidgetFormat.relativeDay(item.endedAt))
                            .font(.system(size: 9))
                            .foregroundStyle(theme.foreground.opacity(0.4))
                    }
                }
                if (snapshot.recent ?? []).isEmpty {
                    Text("No sessions yet")
                        .font(.caption)
                        .foregroundStyle(theme.foreground.opacity(0.45))
                }
            }

            Spacer(minLength: 6)

            // 底部补一条 7 天带：大尺寸空间足够，让「最近这段时间」也看得见
            WeekBars(values: snapshot.weekHours ?? [], accent: theme.accent, muted: theme.foreground)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var progress: Double {
        guard let target = snapshot.targetHours, target > 0 else { return 0 }
        return min(1, snapshot.projectHours / target)
    }
}

// MARK: - 兜底

private struct WidgetProgressBar: View {
    let value: Double
    let accent: Color
    let track: Color

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule()
                    .fill(accent)
                    .frame(width: max(3, geo.size.width * value))
            }
        }
        .frame(height: 4)
        .padding(.bottom, 4)
    }
}

private struct EmptyWidgetView: View {
    let theme: Theme

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "circle.dashed")
                .font(.title3)
                .foregroundStyle(theme.accent)
            Text("Open Deeplog to start")
                .font(.caption2)
                .foregroundStyle(theme.foreground.opacity(0.6))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - 扩展内格式化（不依赖 App target 的 Format）

private enum WidgetFormat {
    /// < 10 h 保留一位小数，否则整数小时。
    static func hourValue(_ h: Double) -> String {
        if h < 10 { return String(format: "%.1f", h) }
        return String(format: "%.0f", h)
    }

    static func whole(_ value: Double) -> String {
        String(format: "%.0f", value)
    }

    static func duration(_ seconds: TimeInterval) -> String {
        let mins = Int(max(0, seconds) / 60)
        if mins < 60 { return "\(mins) min" }
        return "\(mins / 60) h \(String(format: "%02d", mins % 60))"
    }

    static func relativeDay(_ date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "Today" }
        if cal.isDateInYesterday(date) { return "Yest." }
        let df = DateFormatter()
        df.dateFormat = "MMM d"
        return df.string(from: date)
    }

    /// 近 7 天柱状图的单字母星期（offsetFromToday 0 = 今天）。
    static func dayInitial(offsetFromToday: Int) -> String {
        let cal = Calendar.current
        guard let day = cal.date(byAdding: .day, value: -offsetFromToday, to: Date()) else { return "" }
        let idx = cal.component(.weekday, from: day) - 1
        let letters = ["S", "M", "T", "W", "T", "F", "S"]
        return letters[max(0, min(6, idx))]
    }
}

// MARK: - 预览数据

private extension WidgetSnapshot {
    static let preview = WidgetSnapshot(
        projectTitle: "Piano",
        projectHours: 52.4,
        targetHours: 100,
        todayHours: 1.5,
        isRunning: true,
        weekHours: [0.5, 0, 1.2, 0.8, 0, 1.4, 1.5],
        recent: [
            WidgetRecentSession(projectTitle: "Piano", seconds: 2700, endedAt: Date()),
            WidgetRecentSession(projectTitle: "Language", seconds: 1800, endedAt: Date().addingTimeInterval(-86400)),
            WidgetRecentSession(projectTitle: "Piano", seconds: 3600, endedAt: Date().addingTimeInterval(-172800))
        ],
        totalHours: 74.2
    )
}
