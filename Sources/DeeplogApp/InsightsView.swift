import DeeplogCore
import SwiftUI
import DeeplogUI
import Charts

/// Insights（R1Q10）：总时长+活跃天数 → 热力图 → 本周趋势 → 项目分布。
struct InsightsView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.theme) private var theme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                totalSection
                heatmapSection
                trendSection
                monthlySection
                distributionSection
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .background(theme.background)
        .navigationTitle("Insights")
    }

    // MARK: ① 总时长 + 活跃天数

    private var totalSection: some View {
        HStack(spacing: 0) {
            StatBlock(value: "\(Format.hours(totalAll)) h", label: "Total invested")
                .frame(maxWidth: .infinity, alignment: .leading)
            StatBlock(value: "\(app.activeDays())", label: "Active days")
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }

    // MARK: ② 热力图（免费 30 天 / 付费可切 365）

    private var heatmapSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("HEATMAP") {
                if app.isUnlocked {
                    yearToggle
                }
            }
            HeatmapView(
                data: app.heatmap(days: showYear ? 365 : 30),
                accent: theme.accent,
                days: showYear ? 365 : 30
            )
            .frame(height: 7 * 13)
            if !app.isUnlocked {
                Text("30-day window on the free plan — unlock for a full year.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    @State private var showYear = false

    private var yearToggle: some View {
        Button(showYear ? "30 days" : "1 year") {
            withAnimation { showYear.toggle() }
        }
        .font(.caption.weight(.medium))
    }

    // MARK: ③ 本周趋势（Swift Charts）

    private var trendSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("THIS WEEK")
            WeekTrendChart(daily: weekBars, accent: theme.accent)
        }
    }

    // MARK: ③b 近 12 个月投入（Phase 2 洞察深化）

    private var monthlySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("LAST 12 MONTHS")
            MonthlyTrendChart(monthly: monthlyBars, accent: theme.accent)
        }
    }

    // MARK: ④ 项目分布

    private var distributionSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("DISTRIBUTION")
            if segments.isEmpty {
                Text("Track a few sessions to see your distribution.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                DistributionBar(segments: segments)
            }
        }
    }

    // MARK: - 数据

    private var totalAll: Double {
        app.projects.reduce(0) { $0 + app.totalHours(of: $1) }
    }

    private var weekBars: [(label: String, hours: Double)] {
        let cal = Calendar.current
        let weekStart = cal.dateInterval(of: .weekOfYear, for: app.now)?.start
            ?? cal.startOfDay(for: app.now)
        return (0..<7).map { offset in
            let day = cal.date(byAdding: .day, value: offset, to: weekStart)!
            let hours = Aggregation.hours(
                from: day,
                to: cal.date(byAdding: .day, value: 1, to: day)!,
                in: app.sessions,
                at: app.now
            )
            let label = day.formatted(.dateTime.weekday(.narrow))
            return (label, hours)
        }
    }

    private var segments: [(title: String, share: Double, color: Color)] {
        let dist = app.distribution()
        return app.activeProjects
            .compactMap { project -> (String, Double, Color)? in
                guard let share = dist[project.id], share > 0 else { return nil }
                return (project.title, share, ProjectAccent.resolved(project.accentKey).color)
            }
            .sorted { $0.1 > $1.1 }
    }

    private var monthlyBars: [(label: String, hours: Double)] {
        let cal = Calendar.current
        let firstOfThisMonth = cal.date(from: cal.dateComponents([.year, .month], from: app.now))
            ?? cal.startOfDay(for: app.now)
        return (-11...0).map { offset in
            let start = cal.date(byAdding: .month, value: offset, to: firstOfThisMonth)!
            let end = cal.date(byAdding: .month, value: 1, to: start)!
            let hours = Aggregation.hours(
                from: start,
                to: end,
                in: app.sessions,
                at: app.now
            )
            let label = start.formatted(.dateTime.month(.abbreviated))
            return (label, hours)
        }
    }

    private func sectionHeader<V: View>(_ title: String, @ViewBuilder trailing: () -> V = { EmptyView() }) -> some View {
        HStack {
            Text(title)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
            Spacer()
            trailing()
        }
    }
}
