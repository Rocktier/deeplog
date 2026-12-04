import Foundation
import SwiftData
import DeeplogCore
import DeeplogData

// SwiftData 实体与 Core 领域 struct 之间的映射层。
// CloudKit 同步的硬性要求：所有属性必须有默认值或为可选，
// 且不能使用 @Attribute(.unique)（唯一性由业务层保证）。

@Model
final class ProjectEntity {
    var id: UUID = UUID()
    var title: String = ""
    var goal: String?
    var targetHours: Double?
    var accentKey: String = "sage"
    var sortOrder: Int = 0
    var isArchived: Bool = false
    var createdAt: Date = Date()

    init(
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

    convenience init(_ model: Project) {
        self.init(
            id: model.id,
            title: model.title,
            goal: model.goal,
            targetHours: model.targetHours,
            accentKey: model.accentKey,
            sortOrder: model.sortOrder,
            isArchived: model.isArchived,
            createdAt: model.createdAt
        )
    }

    func toModel() -> Project {
        Project(
            id: id,
            title: title,
            goal: goal,
            targetHours: targetHours,
            accentKey: accentKey,
            sortOrder: sortOrder,
            isArchived: isArchived,
            createdAt: createdAt
        )
    }

    /// 覆盖可变字段（id / createdAt 不可变）。
    func apply(_ p: Project) {
        title = p.title
        goal = p.goal
        targetHours = p.targetHours
        accentKey = p.accentKey
        sortOrder = p.sortOrder
        isArchived = p.isArchived
    }
}

@Model
final class SessionEntity {
    var id: UUID = UUID()
    var projectId: UUID = UUID()
    var startedAt: Date = Date()
    var endedAt: Date?
    var accumulatedSeconds: TimeInterval = 0
    var lastResumedAt: Date?
    var note: String?
    var focus: String?
    var deepMode: Bool = false
    var plannedMinutes: Int?
    /// 本次会话首次离开 App 的时刻（1.2 新增，optional → 轻量迁移；老记录为 nil）。
    var leftAppAt: Date?
    var createdAt: Date = Date()

    init(
        id: UUID = UUID(),
        projectId: UUID,
        startedAt: Date = Date(),
        endedAt: Date? = nil,
        accumulatedSeconds: TimeInterval = 0,
        lastResumedAt: Date? = nil,
        note: String? = nil,
        focus: String? = nil,
        deepMode: Bool = false,
        plannedMinutes: Int? = nil,
        leftAppAt: Date? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.projectId = projectId
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.accumulatedSeconds = accumulatedSeconds
        self.lastResumedAt = lastResumedAt
        self.note = note
        self.focus = focus
        self.deepMode = deepMode
        self.plannedMinutes = plannedMinutes
        self.leftAppAt = leftAppAt
        self.createdAt = createdAt
    }

    convenience init(_ model: PracticeSession) {
        self.init(
            id: model.id,
            projectId: model.projectId,
            startedAt: model.startedAt,
            endedAt: model.endedAt,
            accumulatedSeconds: model.accumulatedSeconds,
            lastResumedAt: model.lastResumedAt,
            note: model.note,
            focus: model.focus,
            deepMode: model.deepMode,
            plannedMinutes: model.plannedMinutes,
            leftAppAt: model.leftAppAt,
            createdAt: model.createdAt
        )
    }

    func toModel() -> PracticeSession {
        PracticeSession(
            id: id,
            projectId: projectId,
            startedAt: startedAt,
            endedAt: endedAt,
            accumulatedSeconds: accumulatedSeconds,
            lastResumedAt: lastResumedAt,
            note: note,
            focus: focus,
            deepMode: deepMode,
            plannedMinutes: plannedMinutes,
            leftAppAt: leftAppAt,
            createdAt: createdAt
        )
    }

    /// 覆盖可变字段（id / projectId / createdAt 不可变）。
    func apply(_ s: PracticeSession) {
        startedAt = s.startedAt
        endedAt = s.endedAt
        accumulatedSeconds = s.accumulatedSeconds
        lastResumedAt = s.lastResumedAt
        note = s.note
        focus = s.focus
        deepMode = s.deepMode
        plannedMinutes = s.plannedMinutes
        leftAppAt = s.leftAppAt
    }
}

// MARK: - Repository（SwiftData 实现）

/// App target 侧的 SwiftData 持久化实现，落实 DeeplogData 定义的仓库协议。
/// 单用户数据量级下直接全量读取（数年记录 ≈ 数千行），窗口裁剪在内存完成。
@ModelActor
actor SwiftDataRepository {
    // MARK: ProjectRepository

    func allProjects() throws -> [Project] {
        let descriptor = FetchDescriptor<ProjectEntity>(
            sortBy: [SortDescriptor(\.sortOrder), SortDescriptor(\.createdAt)]
        )
        return try modelContext.fetch(descriptor).map { $0.toModel() }
    }

    func save(project: Project) throws {
        let id = project.id
        var descriptor = FetchDescriptor<ProjectEntity>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        if let existing = try modelContext.fetch(descriptor).first {
            existing.apply(project)
        } else {
            modelContext.insert(ProjectEntity(project))
        }
        try modelContext.save()
    }

    func activeProjectCount() throws -> Int {
        let descriptor = FetchDescriptor<ProjectEntity>(
            predicate: #Predicate { $0.isArchived == false }
        )
        return try modelContext.fetchCount(descriptor)
    }

    // MARK: SessionRepository

    func allSessions() throws -> [PracticeSession] {
        let descriptor = FetchDescriptor<SessionEntity>(
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor).map { $0.toModel() }
    }

    func save(session: PracticeSession) throws {
        let id = session.id
        var descriptor = FetchDescriptor<SessionEntity>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        if let existing = try modelContext.fetch(descriptor).first {
            existing.apply(session)
        } else {
            modelContext.insert(SessionEntity(session))
        }
        try modelContext.save()
    }

    func delete(session: PracticeSession) throws {
        let id = session.id
        var descriptor = FetchDescriptor<SessionEntity>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        if let existing = try modelContext.fetch(descriptor).first {
            modelContext.delete(existing)
            try modelContext.save()
        }
    }

    func sessions(since days: Int?) throws -> [PracticeSession] {
        let all = try allSessions()
        guard let days else { return all }
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
        return all.filter { ($0.endedAt ?? $0.startedAt) >= cutoff }
    }
}

extension SwiftDataRepository: ProjectRepository, SessionRepository {}

// MARK: - Container

enum Persistence {
    /// 与 widget 扩展共享的 App Group。store 放这里，扩展进程才能读写同一份记录
    /// （交互式 Widget / ControlWidget 的前置）。
    static let appGroupID = "group.com.rocktier.deeplog"
    static let storeFileName = "default.store"

    /// 共享目录；模拟器/未配置时会返回 nil（此时退回 App 自己的容器）。
    static var sharedStoreDirectory: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)
    }

    /// 1.2 及更早版本的 store 位置（SwiftData 默认：Application Support/default.store）。
    static var legacyStoreURL: URL {
        URL.applicationSupportDirectory.appending(path: storeFileName)
    }

    /// 创建 ModelContainer。
    ///
    /// 位置策略（改之前先读 `docs/plans/2026-12-04-app-group-store-migration.md`）：
    /// 1. `-legacyStore` 启动参数 → 强制用旧位置（真机回滚与 A/B 用）。
    /// 2. 有 App Group → 先把旧库迁过去（幂等、失败不动源），再以共享位置打开。
    /// 3. 迁移失败 / 没有 App Group → 退回旧位置，**绝不用空库顶替**。
    ///
    /// CloudKit 优先自动；无 entitlement / 未登录时降级本地，保持原有行为。
    static func makeContainer(inMemory: Bool = false) -> ModelContainer {
        let schema = Schema([ProjectEntity.self, SessionEntity.self])
        let forceLegacy = ProcessInfo.processInfo.arguments.contains("-legacyStore")

        func container(
            cloudKit: ModelConfiguration.CloudKitDatabase,
            groupContainer: ModelConfiguration.GroupContainer? = nil
        ) throws -> ModelContainer {
            let config: ModelConfiguration
            if inMemory {
                config = ModelConfiguration(
                    schema: schema,
                    isStoredInMemoryOnly: true,
                    cloudKitDatabase: cloudKit
                )
            } else if let groupContainer {
                config = ModelConfiguration(
                    schema: schema,
                    groupContainer: groupContainer,
                    cloudKitDatabase: cloudKit
                )
            } else {
                config = ModelConfiguration(
                    schema: schema,
                    isStoredInMemoryOnly: false,
                    cloudKitDatabase: cloudKit
                )
            }
            return try ModelContainer(for: schema, configurations: [config])
        }

        let useShared = !inMemory && !forceLegacy && sharedStoreDirectory != nil
        if useShared {
            if let directory = sharedStoreDirectory {
                let destination = directory.appending(path: storeFileName)
                do {
                    _ = try StoreMigrator.migrateIfNeeded(
                        source: legacyStoreURL,
                        destination: destination
                    )
                } catch {
                    // 迁移失败就别碰共享位置：继续用旧库，用户下次启动还能再试
                    return makeLegacyContainer(schema: schema, container: container)
                }
            }
            do {
                return try container(cloudKit: .automatic, groupContainer: .identifier(appGroupID))
            } catch {
                do {
                    return try container(cloudKit: .none, groupContainer: .identifier(appGroupID))
                } catch {
                    // 共享库打不开（少见）：退回旧位置，避免 App 直接起不来
                    return makeLegacyContainer(schema: schema, container: container)
                }
            }
        }

        return makeLegacyContainer(schema: schema, container: container)
    }

    private static func makeLegacyContainer(
        schema: Schema,
        container: (ModelConfiguration.CloudKitDatabase, ModelConfiguration.GroupContainer?) throws -> ModelContainer
    ) -> ModelContainer {
        do {
            return try container(.automatic, nil)
        } catch {
            do {
                return try container(.none, nil)
            } catch {
                fatalError("Failed to create ModelContainer: \(error)")
            }
        }
    }
}
