import SwiftUI

/// 进度环：长期投入的核心视觉。targetHours 为 nil（纯累计模式）时显示满环。
public struct ProgressRing: View {
    let hours: Double
    let targetHours: Double?
    let accent: Color
    var lineWidth: CGFloat
    var numberFont: Font
    /// 小环（详情页）隐藏副标：双层文字塞进迷你环会失衡，目标由弧长表达
    var showsSubtitle: Bool

    public init(
        hours: Double,
        targetHours: Double?,
        accent: Color,
        lineWidth: CGFloat = 14,
        numberFont: Font = .system(size: 34, weight: .semibold),
        showsSubtitle: Bool = true
    ) {
        self.hours = hours
        self.targetHours = targetHours
        self.accent = accent
        self.lineWidth = lineWidth
        self.numberFont = numberFont
        self.showsSubtitle = showsSubtitle
    }

    private var progress: Double {
        guard let t = targetHours, t > 0 else { return 1 }
        return min(1, hours / t)
    }

    private var hoursLabel: String {
        hours < 100 ? String(format: "%.1f", hours) : String(format: "%.0f", hours)
    }

    private var subtitle: String {
        switch targetHours {
        case nil, .some(0): return "hours total"
        case .some(let t):  return "of \(Int(t)) h"
        }
    }

    public var body: some View {
        ZStack {
            Circle().stroke(accent.opacity(0.2), lineWidth: lineWidth)
            Circle().trim(from: 0, to: progress)
                .stroke(accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut, value: progress)
            VStack(spacing: 2) {
                Text(hoursLabel)
                    .font(numberFont)
                    .monospacedDigit()
                if showsSubtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            }
            .padding(lineWidth)
        }
        .padding()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            targetHours == nil
                ? "Accumulated \(hoursLabel) hours"
                : "Accumulated \(hoursLabel) of \(Int(targetHours ?? 0)) hours"
        )
    }
}
