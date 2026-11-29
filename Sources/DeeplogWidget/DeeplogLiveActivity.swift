import ActivityKit
import SwiftUI
import WidgetKit

/// Widget 扩展入口：桌面小组件 + Deep Mode / 会话 Live Activity（锁屏与灵动岛）。
@main
struct DeeplogWidgetBundle: WidgetBundle {
    var body: some Widget {
        DeeplogWidget()
        DeeplogSessionActivityWidget()
    }
}

/// Deep Mode Live Activity：
/// 普通会话显示正计时（自动走秒）；Deep Mode 显示承诺倒计时，中断态如实标记。
struct DeeplogSessionActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: DeeplogSessionAttributes.self) { context in
            // 锁屏 / 灵动岛展开视图
            LockedView(attributes: context.attributes, state: context.state)
                .activityBackgroundTint(Color.black.opacity(0.35))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: context.attributes.deepMode ? "brain.head.profile" : "figure.run")
                        .font(.title2)
                        .foregroundStyle(.blue)
                }
                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 2) {
                        Text(context.attributes.projectTitle)
                            .font(.headline)
                            .lineLimit(1)
                        if let focus = context.attributes.focus, !focus.isEmpty {
                            Text(focus)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    timerText(context)
                        .font(.title2.monospacedDigit())
                        .multilineTextAlignment(.trailing)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    if context.attributes.deepMode {
                        Text(context.state.interrupted
                             ? "Interrupted — recorded as it happened"
                             : "Deep Mode · no pause")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            } compactLeading: {
                Image(systemName: context.attributes.deepMode ? "brain.head.profile" : "figure.run")
                    .foregroundStyle(.blue)
            } compactTrailing: {
                timerText(context)
                    .font(.caption2.monospacedDigit())
                    .frame(maxWidth: 44)
            } minimal: {
                Image(systemName: context.attributes.deepMode ? "brain.head.profile" : "figure.run")
                    .foregroundStyle(.blue)
            }
        }
    }

    /// 自动走秒的计时文本：
    /// Deep Mode = 承诺倒计时（resumedAt + 剩余）；普通会话 = 正计时。
    private func timerText(_ context: ActivityViewContext<DeeplogSessionAttributes>) -> Text {
        let state = context.state
        if state.lastResumedAt == nil {
            return clockText(state.accumulatedSeconds)
        } else if context.attributes.deepMode, let minutes = context.attributes.plannedMinutes {
            let end = state.lastResumedAt!.addingTimeInterval(TimeInterval(minutes * 60) - state.accumulatedSeconds)
            return Text(timerInterval: Date()...end, countsDown: true)
        } else {
            return Text(timerInterval: state.lastResumedAt!...Date(), countsDown: false)
        }
    }
}

/// Widget 扩展内不可用 App 主 target 的 Format；最小复刻。
private func clockText(_ seconds: TimeInterval) -> Text {
    let s = max(0, Int(seconds))
    let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
    let str: String
    if h > 0 {
        str = String(format: "%d:%02d:%02d", h, m, sec)
    } else {
        str = String(format: "%02d:%02d", m, sec)
    }
    return Text(str)
}

private struct LockedView: View {
    let attributes: DeeplogSessionAttributes
    let state: DeeplogSessionAttributes.ContentState

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: attributes.deepMode ? "brain.head.profile" : "figure.run")
                .font(.title)
                .foregroundStyle(.blue)
            VStack(alignment: .leading, spacing: 3) {
                Text(attributes.projectTitle)
                    .font(.headline)
                    .lineLimit(1)
                if let focus = attributes.focus, !focus.isEmpty {
                    Text(focus)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                if attributes.deepMode {
                    Text(state.interrupted ? "Interrupted" : "Deep Mode · \(attributes.plannedMinutes ?? 0) min")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 3) {
                if state.lastResumedAt == nil {
                    clockText(state.accumulatedSeconds)
                        .font(.title3.monospacedDigit())
                } else if attributes.deepMode, let minutes = attributes.plannedMinutes {
                    let end = state.lastResumedAt!.addingTimeInterval(TimeInterval(minutes * 60) - state.accumulatedSeconds)
                    Text(timerInterval: Date()...end, countsDown: true)
                        .font(.title3.monospacedDigit())
                } else {
                    Text(timerInterval: state.lastResumedAt!...Date(), countsDown: false)
                        .font(.title3.monospacedDigit())
                }
                Text(state.lastResumedAt == nil ? "Paused" : "Running")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
    }
}
