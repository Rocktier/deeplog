import ActivityKit
import Foundation
import DeeplogCore

/// Live Activity 生命周期控制（App 进程内）。
/// AppModel 在会话 start / pause / resume / end / discard 时调用；
/// 计时显示由 Text(timerInterval:) 自走，这里只在状态转移时推送锚点数据。
@MainActor
final class LiveActivityController {
    private var activity: Activity<DeeplogSessionAttributes>?

    var isEnabled: Bool {
        ActivityAuthorizationInfo().areActivitiesEnabled
    }

    /// 开始（或重启）一个 Activity。全局同时最多一个会话 → 先清掉旧的。
    func start(
        projectTitle: String,
        focus: String?,
        deepMode: Bool,
        plannedMinutes: Int?,
        startedAt: Date,
        accumulatedSeconds: TimeInterval = 0,
        lastResumedAt: Date? = nil
    ) {
        guard isEnabled else { return }
        end(finalSeconds: accumulatedSeconds)
        let resumedAt = lastResumedAt ?? startedAt
        let attributes = DeeplogSessionAttributes(
            projectTitle: projectTitle,
            focus: focus,
            deepMode: deepMode,
            plannedMinutes: plannedMinutes,
            startedAt: startedAt
        )
        let state = DeeplogSessionAttributes.ContentState(
            accumulatedSeconds: accumulatedSeconds,
            lastResumedAt: resumedAt
        )
        do {
            activity = try Activity.request(
                attributes: attributes,
                content: .init(state: state, staleDate: nil)
            )
        } catch {
            // Live Activity 失败不影响计时主功能（锁屏/灵动岛是增强，不是依赖）
        }
    }

    /// 状态转移推送（暂停 / 恢复 / 焦点变化等）。
    func update(accumulatedSeconds: TimeInterval, lastResumedAt: Date?) {
        guard let activity else { return }
        let state = DeeplogSessionAttributes.ContentState(
            accumulatedSeconds: accumulatedSeconds,
            lastResumedAt: lastResumedAt
        )
        Task { @MainActor in
            await activity.update(.init(state: state, staleDate: nil))
        }
    }

    /// 结束并立即从锁屏移除。
    func end(finalSeconds: TimeInterval) {
        guard let activity else { return }
        let state = DeeplogSessionAttributes.ContentState(
            accumulatedSeconds: finalSeconds,
            lastResumedAt: nil
        )
        Task { @MainActor in
            await activity.end(.init(state: state, staleDate: nil), dismissalPolicy: .immediate)
        }
        self.activity = nil
    }
}
