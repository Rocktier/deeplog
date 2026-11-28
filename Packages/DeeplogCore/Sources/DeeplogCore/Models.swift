import Foundation

/// 一个长期投入项目。targetHours 为 nil 表示纯累计模式（不设目标）。
/// goal 是用户的个人目标（why），展示在 Home 副标题；nil = 不展示。
public struct Project: Identifiable, Codable, Sendable, Equatable {
    public let id: UUID
    public var title: String
    public var goal: String?
    public var targetHours: Double?
    public var accentKey: String
    public var sortOrder: Int
    public var isArchived: Bool
    public let createdAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        goal: String? = nil,
        targetHours: Double? = nil,
        accentKey: String = "sage",
        sortOrder: Int = 0,
        isArchived: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.goal = goal
        self.targetHours = targetHours
        self.accentKey = accentKey
        self.sortOrder = sortOrder
        self.isArchived = isArchived
        self.createdAt = createdAt
    }
}

/// 单次投入记录。绝对时间戳算法不依赖前台累加：
/// accumulatedSeconds 是已完成段的总和，lastResumedAt 是当前运行段起点。
public struct PracticeSession: Identifiable, Codable, Sendable, Equatable {
    public let id: UUID
    public let projectId: UUID
    public var startedAt: Date
    public var endedAt: Date?
    public var accumulatedSeconds: TimeInterval
    public var lastResumedAt: Date?
    public var note: String?
    public let createdAt: Date

    public init(
        id: UUID = UUID(),
        projectId: UUID,
        startedAt: Date = Date(),
        endedAt: Date? = nil,
        accumulatedSeconds: TimeInterval = 0,
        lastResumedAt: Date? = nil,
        note: String? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.projectId = projectId
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.accumulatedSeconds = accumulatedSeconds
        self.lastResumedAt = lastResumedAt
        self.note = note
        self.createdAt = createdAt
    }
}
