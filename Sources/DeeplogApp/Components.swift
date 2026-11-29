import DeeplogCore
import SwiftUI
import DeeplogUI

// MARK: - 统计行（今日 / 本周 两等分栏，栏内居中 —— R1 定稿）

struct StatsRow: View {
    let leftValue: String
    let leftLabel: String
    let rightValue: String
    let rightLabel: String

    var body: some View {
        HStack(spacing: 0) {
            StatBlock(value: leftValue, label: leftLabel)
                .frame(maxWidth: .infinity)
            StatBlock(value: rightValue, label: rightLabel)
                .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - 三栏统计（详情页：总 / 本月 / 连续）

struct TripleStatsRow: View {
    let values: [(value: String, label: String)]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(values.indices, id: \.self) { i in
                StatBlock(value: values[i].value, label: values[i].label)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

// MARK: - 会话行（详情页时间线）

struct SessionRow: View {
    let session: PracticeSession
    let theme: Theme

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(Format.shortDuration(session.accumulatedSeconds))
                    .font(.subheadline.weight(.medium))
                    .monospacedDigit()
                Spacer()
                if isInterrupted {
                    Text("interrupted")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                if session.deepMode {
                    Image(systemName: "lock.fill")
                        .font(.caption2)
                        .foregroundStyle(theme.accent)
                }
            }
            if let focus = session.focus {
                Text("Focus · \(focus)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let note = session.note {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    /// Deep Mode 未练满承诺时长 → 如实标注中断（R1Q4：灰色小字，无惩罚视觉）。
    private var isInterrupted: Bool {
        guard session.deepMode, let planned = session.plannedMinutes else { return false }
        return session.accumulatedSeconds < Double(planned) * 60 * 0.98
    }
}

// MARK: - 项目分布条（Insights）

struct DistributionBar: View {
    let segments: [(title: String, share: Double, color: Color)]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            GeometryReader { geo in
                HStack(spacing: 2) {
                    ForEach(segments.indices, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 4)
                            .fill(segments[i].color)
                            .frame(width: max(6, geo.size.width * segments[i].share))
                    }
                }
            }
            .frame(height: 12)
            ForEach(segments.indices, id: \.self) { i in
                HStack(spacing: 6) {
                    Circle().fill(segments[i].color).frame(width: 8, height: 8)
                    Text(segments[i].title).font(.caption)
                    Spacer()
                    Text("\(Int((segments[i].share * 100).rounded()))%")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

// MARK: - 周趋势柱（Swift Charts）

import Charts

struct WeekTrendChart: View {
    let daily: [(label: String, hours: Double)]
    let accent: Color

    var body: some View {
        Chart(daily.indices, id: \.self) { i in
            BarMark(
                x: .value("Day", daily[i].label),
                y: .value("Hours", daily[i].hours)
            )
            .foregroundStyle(accent.opacity(0.85))
            .cornerRadius(4)
        }
        .chartXAxis {
            AxisMarks { _ in
                AxisValueLabel()
                    .font(.caption2)
            }
        }
        .frame(height: 120)
    }
}

// MARK: - 月度投入柱（近 12 个月，Phase 2 洞察深化）

struct MonthlyTrendChart: View {
    let monthly: [(label: String, hours: Double)]
    let accent: Color

    var body: some View {
        Chart(monthly.indices, id: \.self) { i in
            BarMark(
                x: .value("Month", monthly[i].label),
                y: .value("Hours", monthly[i].hours)
            )
            .foregroundStyle(accent.opacity(0.85))
            .cornerRadius(3)
        }
        .chartXAxis {
            AxisMarks { _ in
                AxisValueLabel()
                    .font(.caption2)
            }
        }
        .chartYAxis {
            AxisMarks { _ in
                AxisGridLine()
                AxisValueLabel()
                    .font(.caption2)
            }
        }
        .frame(height: 130)
    }
}

// MARK: - 主题芯片网格（Settings / Onboarding 复用）

struct ThemeChip: View {
    let theme: Theme
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack {
                    Circle()
                        .stroke(theme.accent.opacity(0.25), lineWidth: 6)
                    Circle()
                        .trim(from: 0, to: 0.65)
                        .stroke(theme.accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
                .frame(width: 34, height: 34)
                Text(theme.name)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(theme.foreground.opacity(0.85))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 14).fill(theme.background))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(isSelected ? Color.accentColor : Color.secondary.opacity(0.3),
                            lineWidth: isSelected ? 2 : 1)
            )
            .overlay(alignment: .topTrailing) {
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(Color.accentColor)
                        .offset(x: 6, y: -6)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Theme \(theme.name)")
    }
}

struct ThemePickerGrid: View {
    let current: Theme
    let onSelect: (Theme) -> Void

    private let lightThemes: [Theme] = [.green, .sierraBlue, .starlight, .pink]
    private let darkThemes: [Theme] = [.midnight, .deepPurple, .spaceBlack, .desertTitanium]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("LIGHT")
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
            HStack(spacing: 10) {
                ForEach(lightThemes) { theme in
                    ThemeChip(theme: theme, isSelected: current.id == theme.id) {
                        onSelect(theme)
                    }
                }
            }
            Text("DARK")
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
            HStack(spacing: 10) {
                ForEach(darkThemes) { theme in
                    ThemeChip(theme: theme, isSelected: current.id == theme.id) {
                        onSelect(theme)
                    }
                }
            }
        }
    }
}

// MARK: - 空状态（无项目）

struct EmptyStateView: View {
    @Environment(\.theme) private var theme
    let onCreate: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle().stroke(Color.accentColor.opacity(0.25), lineWidth: 10)
                Circle()
                    .trim(from: 0, to: 0.2)
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 120, height: 120)
            Text("See your practice compound.")
                .font(.title3.weight(.semibold))
            Text("Create a project and start tracking\nthe hours behind what you're becoming.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button {
                onCreate()
            } label: {
                Text("Create your first project")
                    .font(.headline)
                    .foregroundStyle(theme.buttonText)
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(24)
    }
}
