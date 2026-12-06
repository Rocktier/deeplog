import SwiftUI

/// 进度环：长期投入的核心视觉。targetHours 为 nil（纯累计模式）时画虚线刻度环，
/// 不用满环表示进度——满环会被读成「目标已达成」，而纯累计本来没有目标。
public struct ProgressRing: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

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

    private var hasTarget: Bool {
        guard let t = targetHours, t > 0 else { return false }
        return true
    }

    private var progress: Double {
        guard let t = targetHours, t > 0 else { return 0 }
        return min(1, hours / t)
    }

    private var hoursLabel: String {
        hours < 100 ? String(format: "%.1f", hours) : String(format: "%.0f", hours)
    }

    /// 副标是 String（Text(String) 原文直出），查表必须显式做。
    private var subtitle: String {
        switch targetHours {
        case nil, .some(0): return String(localized: "hours total")
        case .some(let t):  return String(localized: "of \(Int(t)) h")
        }
    }

    public var body: some View {
        ZStack {
            if hasTarget {
                Circle().stroke(accent.opacity(0.2), lineWidth: lineWidth)
                Circle().trim(from: 0, to: progress)
                    .stroke(accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(reduceMotion ? nil : .easeInOut, value: progress)
            } else {
                // 纯累计模式（无目标）：使用细刻度虚线环表达「持续累积」，不与 100% 达成混淆
                Circle()
                    .stroke(
                        accent.opacity(0.35),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, dash: [3, 10])
                    )
            }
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
