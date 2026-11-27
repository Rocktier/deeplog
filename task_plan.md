# Task Plan: Deeplog — 从 0 到可上架的 iOS 极简长期投入追踪应用

<!--
  WHAT: 整个项目的路线图，"磁盘上的工作记忆"。
  WHY: 多次工具调用后原始目标会被遗忘，此文件保持目标常驻。
  WHEN: 每个阶段完成后更新。
-->

## Goal

在 `/Users/danglei/Documents/vibe coding/iOS/Deeplog` 从零构建 Deeplog：一款面向海外市场、采用 Swift 6 + SwiftUI + SwiftData/CloudKit 的极简 iOS 长期投入追踪应用，第一阶段交付可直接提交 App Store 的 MVP。

## Current Phase

Phase 1（需求整合 & 规划体系建立）— 进行中

## Governing Skills（本项目遵循的工作流）

| 技能 | 作用 | 状态 |
|------|------|------|
| **planning-with-files** | 用 `task_plan.md` / `findings.md` / `progress.md` 作为持久化工作记忆 | ✅ 已启用 |
| **superpowers-brainstorming** | 硬性门槛：写代码前必须完成设计并获用户批准 | ⏳ 本轮进行中 |
| superpowers-writing-plans | 设计批准后，产出详细实现计划 | ⏸ 待触发 |
| appforge-mobile-dev | iOS 原生开发专家角色（本会话 Expert） | ✅ 生效中 |

## Phases

### Phase 1: 需求整合 & 规划体系建立
- [x] 阅读 Grok 对话记录（31 轮）与 Gemini 纪要
- [x] 合并两份报告为唯一事实源 `docs/PROJECT_BRIEF.md`
- [x] 建立 planning 三件套（task_plan / findings / progress）
- [x] 解决命名决策（Deeplog）
- [ ] 用户审查并批准 `PROJECT_BRIEF.md` 基线
- **Status:** in_progress

### Phase 2: 设计（superpowers-brainstorming 门槛）
- [x] 探索项目上下文（当前代码为 0，已完成）
- [x] 逐条澄清待决问题（真机、账号、仓库、架构、MVP 范围）
- [x] 提出 2-3 个 MVP 实现方案与权衡（用户选 A）
- [x] 写设计规格文档到 `docs/superpowers/specs/2026-11-27-deeplog-design.md`
- [x] 规格自审（占位符/矛盾/模糊/范围）
- [x] 用户审查书面规格 → **已批准**（用户 2026-11-27 23:27「可以开始工作」）
- **Status:** complete

### Phase 3: 实现计划（superpowers-writing-plans）
- [x] 调用 writing-plans 生成分步实现计划 → `docs/plans/2026-11-27-deeplog-implementation.md`（13 个 Task）
- [ ] 用户选择执行方式（本会话 subagent-driven / 新会话 executing-plans）
- **Status:** in_progress

### Phase 4: 工程搭建 & 核心功能实现
- [ ] Task 1: 仓库初始化 + SwiftPM 包 + XcodeGen 工程
- [ ] Task 2: Core 领域模型（Project / PracticeSession）
- [ ] Task 3: Core 计时引擎（绝对时间戳 + 后台恢复 + 负时长钳制）
- [ ] Task 4: Core 聚合逻辑（总时长/区间/热力图/分布）
- [ ] Task 5: Data 持久化 + Repository + 免费版裁剪
- [ ] Task 6: Data CSV 导出（RFC-4180 转义）
- [ ] Task 7: UI 设计 Token + ProgressRing + HeatmapView
- [ ] Task 8: App 三 Tab 导航 + 核心视图
- [ ] Task 9: StoreKit 2 买断 + 3 天试用 + 付费墙
- [ ] Task 10: WidgetKit 小组件
- [ ] Task 11: Onboarding + 设置 + iCloud entitlement
- [ ] Task 12: GitHub Actions CI
- [ ] Task 13: 本地验证 + README 交付
- 可本机完整验证：Task 1-6、12-13（纯 Swift + 文件生成）
- 需用户 Xcode 编译：Task 7-11（UI/App/Widget 源码）
- **Status:** pending

### Phase 5: 测试 & 真机验证
- [ ] 单元测试（计时引擎、聚合逻辑）
- [ ] UI 测试 / 快照
- [ ] 真机验证（后台计时、小组件、CloudKit、StoreKit）
- [ ] TestFlight 分发
- **Status:** pending

### Phase 6: 上架 & 交付
- [ ] App Store Connect 素材（名称占名测试、副标题、关键词、截图）
- [ ] 隐私政策 / Support URL（挂靠母站）
- [ ] 提交审核 → 上线
- **Status:** pending

## Key Questions

1. ~~真机验证怎么做？~~ ✅ **已定：先用模拟器开发，晚点再买真机**
2. ~~开发者账号是否就绪？~~ ✅ **已定：账号已有**；bundle id 待定
3. ~~GitHub 仓库是否已建？~~ ✅ **已定：已建好且为空** — `https://github.com/Rocktier/deeplog`
4. 是否复用此前那套 GitHub Actions 构建工作流？（推测复用，待确认）
5. ~~第一阶段 MVP 范围？~~ ✅ **已定：全都要，一次做到位**（PROJECT_BRIEF 第 8 节全部 + 小组件/Onboarding/CSV/iCloud/付费墙）
6. 命名 Deeplog 是否需要在 App Store Connect 先做占名测试？

## Decisions Made

| Decision | Rationale |
|----------|-----------|
| 产品名 Deeplog | deep 挂接 Deep Work/Deliberate Practice 正向语义；可占名、品牌资产可积累；避开 Hourglass 重名与倒计时意象 |
| 两份报告以 Gemini 为准 + 最新命名决策 | Gemini 纪要是收敛后的工程级约束，Grok 是推演过程；冲突处已在 PROJECT_BRIEF 第 9 节裁决 |
| 本轮不写任何业务代码 | superpowers-brainstorming 硬性门槛：先设计获批准，再实现 |
| 规划文件放项目根目录 | planning-with-files 规范：模板在技能目录，规划文件在项目目录 |
| 工程架构选方案 A（SwiftPM 本地包） | 计时/聚合逻辑必须在 App 与 Widget 间共享同一份；可单元测试；单人可维护 |
| GitHub 仓库 `Rocktier/deeplog` 作为远程 | 用户已建好且为空，git ls-remote 验证可访问 |

## Errors Encountered

| Error | Attempt | Resolution |
|-------|---------|------------|
| 目录名大小写不一致（deeplog vs Deeplog） | 1 | 以实际创建的 `Deeplog`（大写 D）为准 |
| `swift package describe` 报 `sandbox-exec: Operation not permitted` | 1 | 执行环境沙箱限制，加 `--disable-sandbox` 标志 |
| `xcodegen` 报 `Unknown Target type: app_extension` | 1-3 | 该 xcodegen 2.46 精简版只支持 application/framework/bundle；Widget 源码保留，README 写明在 Xcode 手动添加 Widget Extension |
| `swift test` 报 `no such module 'XCTest'` | 1 | 本机 Command Line Tools 无 XCTest；改用零依赖纯 Swift 测试 runner（`swift run CoreTests`） |
| Swift 6 报静态变量非并发安全 | 1 | 给 TestRunner 加 `@MainActor` |

## Notes

- 每次决策前重读本文件（注意力管理）。
- 每个阶段完成后更新状态：pending → in_progress → complete。
- 所有错误都要记录，避免重复踩坑。
- 2-Action Rule：每 2 次查看/浏览器/搜索操作后，立即把关键发现写入 `findings.md`。
