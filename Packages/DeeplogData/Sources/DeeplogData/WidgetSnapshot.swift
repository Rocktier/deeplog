import Foundation

/// App → Widget 的状态快照（Task 10）。
/// 字段级快照比传整段会话列表更稳：Widget 不重新聚合，渲染只看这几个值；
/// 放在 DeeplogData 以便 App 与 Widget 共享同一份定义。
public struct WidgetSnapshot: Codable, Sendable {
    public var projectTitle: String
    public var projectHours: Double
    public var targetHours: Double?
    public var todayHours: Double
    public var isRunning: Bool

    public init(
        projectTitle: String,
        projectHours: Double,
        targetHours: Double?,
        todayHours: Double,
        isRunning: Bool
    ) {
        self.projectTitle = projectTitle
        self.projectHours = projectHours
        self.targetHours = targetHours
        self.todayHours = todayHours
        self.isRunning = isRunning
    }
}
