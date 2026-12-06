# HANDOFF · Agent 协作与交接协议

> **角色与用法**：本文件是规划 Agent 与执行 Agent 之间的现役接口，只保留当前基线、待派发指令、硬约束与关键资源。已完成版本（1.0–1.3）的历史排障归档在 `progress.md` 与 git 历史，不再堆放于此。
> **更新于**：2026-12-06 21:25（HEAD `487f027`；1.4 已提审，等待审核）

---

## 1. Live Baseline（现役基线）

| 维度 | 当前事实 |
|---|---|
| 线上版本 | `1.3 (build 6)` `READY_FOR_SALE`（2026-12-05T18:09:48Z 自动上线，`releaseType=AFTER_APPROVAL`） |
| 审核中版本 | `1.4 (build 7)` `WAITING_FOR_REVIEW`（2026-12-06 17:41 北京提交，`AFTER_APPROVAL`；过审后自动替换 1.3） |
| 内购 | `com.rocktier.deeplog.pro`（Non-Consumable，$6.99，`APPROVED`，174/175 区，剔除中国大陆） |
| 仓库主干 | `Rocktier/deeplog` `master` HEAD `487f027`（1.4 六张卡 `Card 0`–`Card 5` + PR #7 全部合入；版本号已升 1.4） |
| 最新实测 CI | 升号后 push `47630000057`（3/3 ✅）、5-job 复验 `47631081198`（重跑后 5/5 ✅）、release build 7 `47633462518`（✅）、ASC 核验 `47634485043`（✅）、`archive-check` `47612796827`（✅） |
| 当前版本号 | `project.yml:85` 已升 `"1.4"`；build **`7`** 已上传 ASC 并 `VALID`；下一个可用 build 号为 `8` |
| 多语言现状 | 主干 6 语（`en` / `zh-Hans` / `zh-Hant` / `ja` / `ko` / `de`，275 词条/语）；**feature 分支已扩到 9 语 287 条**（+`es` / `pt-BR` / `fr`）；ASC 五语商店文案已配置到 1.4 版本页，源文档 `docs/asc/appstore-copy-i18n.md` |
| 1.5 开发中 | Stack 两条分支，均已 CI 全绿、**1.4 过审前不合并 master**：<br>① `feature/card-a-localization-es-ptbr-fr` → **PR #8**（A 扩语 9 语 287 条 + D 多语言宣传图脚本与三语示范图）<br>② `feature/card-b-manual-session-edit` → **PR #9**（B 补录焦点 + 历史会话微调/删除），base 是 PR #8<br>Card C（macOS 兼容）核实为**已满足无需改动**：两包早已含 `.macOS(.v14)`、零 UIKit，CI 本就在 macos-26 上跑 Core/Data 测试 |

---

## 2. Active Dispatch（下一棒指令 · Agent 直接执行）

### Dispatch A · 1.4 收口发版（✅ 已完成，2026-12-06 17:41 提审；下方为执行记录保留）

按以下顺序执行，每步必须看到明确通过证据后再进下一步：

1. **升版本号与落清单**
   - 修改 `project.yml:85`：`CFBundleShortVersionString: "1.3"` → `"1.4"`（同步更新注释中 build 号起点为 `7`）。
   - 新增 `docs/asc/release-1.4-checklist.md`（参考 `release-1.3-checklist.md`，登记 build 7、六语覆盖、ASC 五语本地化清单）。
   - 提交 `release(1.4): 升版本号至 1.4 并补齐发版清单` 并推送至 `origin/master`。
2. **升号后 CI 复验**
   - 等 push 自动触发的 `ci.yml` 三 job（`test-and-build` / `widget-compile` / `storekit-test`）全绿。
   - 触发一次 `workflow_dispatch`（默认 `en`）跑满 5-job 验证英文 18 屏与 `storekit-live` 在 `1.4` 下全绿；取消多余重复排队 run 防抢 `macos-26` 槽位。
3. **打包上传 `build 7`**
   - 执行：`gh workflow run release.yml --repo Rocktier/deeplog -f build_number=7`
   - 核实日志：Card 0 加入的旧 API 开发证清理逻辑生效（未触碰个人证书）、`ARCHIVE SUCCEEDED`、`EXPORT SUCCEEDED`。
   - 跑 `gh workflow run asc-status.yml --repo Rocktier/deeplog`，确认输出 `build 7 | VALID | expired=False`。
4. **ASC 建 `1.4` 版本页 + 多语言配置 + 提审**（使用 `ego-browser`，先跑 `ego-browser skill` 读指南；登录态过期则 `await task.handOff()` 请用户登录+2FA，绝不硬绕）
   - 在 `https://appstoreconnect.apple.com/apps/6840284722/distribution` 点「添加 iOS App」建 `1.4` 版本页。
   - **主语言 `en-US`**：填 1.4 What's New（见 `docs/asc/appstore-copy.md` / `appstore-copy-i18n.md`），挂入 `build 7`，核对发布方式为 `自动发布此版本 (AFTER_APPROVAL)`、保留评分、沿用现存 10 张 6.9"（1320×2868）截图。
   - **新增/更新 5 个本地化语言**（`zh-Hans`、`zh-Hant`、`ja`、`ko`、`de`）：从 `docs/asc/appstore-copy-i18n.md` 逐字段填入 Name / Subtitle / Promotional Text / Description / Keywords / What's New；截图暂继承主语言 6.9" 图。
   - 点「保存」→「添加以供审核」→ 抽屉确认 `iOS App 1.4 (7)` →「提交以供审核」。
   - 结束后单独脚本 `await task.finish({ keep: [] })` 关闭任务空间。
5. **API 二次核验与回写台账**
   - 跑 `gh workflow run asc-status.yml --repo Rocktier/deeplog`，确认 `1.4 | IOS | WAITING_FOR_REVIEW | releaseType=AFTER_APPROVAL`、`build 7 | VALID`、`com.rocktier.deeplog.pro | APPROVED`。
   - 更新 `docs/asc/release-1.4-checklist.md`、`progress.md`、`task_plan.md` 与本文件 `## 3. Execution Receipt`。

### Dispatch B · 1.5 预备队列（1.4 提审后再开，勿提前动）

- ~~**扩语（第一优先）**：`es` + `pt-BR`~~ ✅ **已由 1.5 派单 Card A 完成并加做 `fr`**（2026-12-06 深夜，PR #8，feature 分支，9 语齐备，三语截图逐张验过）。流程：往 `Resources/Localizable.xcstrings` 加语种 → `python3 scripts/sync_localizations.py --check` → 扩两 target 的 `CFBundleLocalizations` → 补单测覆盖率闸门 → 补 `docs/asc/appstore-copy-i18n.md` → `workflow_dispatch` 跑对应语种截图肉眼验无裁切。新坑：罗曼语族 `min`/`Total`/`OK` 等与英文同形，照抄 key 会被闸门判漏翻，必须给规范写法。
- **RTL 专项（单独立卡）**：`ar`。必须前置全界面 RTL 镜像审计（不可只靠静态断言）。
- ~~**补录与微调会话**~~ ✅ **已由 1.5 派单 Card B 完成**（2026-12-06 深夜，PR #9）。要点：校验集中在
  `DeeplogCore/SessionEditing.swift`（倒挂 / 未来时间 60s 容差 / 24h 上限），补录强制 `deepMode = false`，
  改起止后必须清 `leftAppAt` / `lastResumedAt`（否则中断判定凭空生效）；`ProjectsView` 项目行挂了
  `project-row-<title>` identifier 供 UI 测试定位（`Button(label:)` 的可访问性标签会被拼接）。
- **用户侧真机待验（TestFlight `build 6`/`7`）**：Card 4 转场开合手感（展开 0.36s snappy / 收起 0.26s）、浅↔深主题切换零白闪、德语真机长词裁切、CloudKit 双设备同步与 StoreKit 真实沙盒四项。

### Dispatch C · ASO 宣传图重构与局部特写（OpenPencil 视觉方案）

**背景与目标**：旧版 `scripts/compose-store-screenshots.swift` 为「整屏铺满 + 顶部遮盖条 + 细灰引线」，无法突出 1.4 的桌面交互式 Widget、StandBy 横屏、月报海报与洞察 RHYTHM 局部亮点。先由执行 Agent 用 **OpenPencil** 画出代表性样张供用户评审定调（样张/临时对比图输出到 `/Users/danglei/Downloads/` 或确认后入 `docs/asc/`）。

#### 局部特写三条硬规则（绝不允许裁断或混入杂物）
1. **独立组件优先直出，不做暴力截图裁切**：Widget（`widget-small` / `widget-medium` / `widget-large`）、StandBy（`widget-standby`）、`SharePosterView` 海报优先直接取 `ImageRenderer` 导出的独立完整卡片 PNG（天然无 TabBar、无状态栏、无相邻控件边缘）。
2. **整屏局部取卡必须走容器完整边界框**：若必须从整屏截图中抠局部模块（如 Insights 的热力图卡、RHYTHM 节律卡、Projects 列表卡），在 `DeeplogUITests` 里按目标卡片的 `accessibilityIdentifier` 读取真实 `frame` 矩形（含完整圆角容器与 `16pt` 内边距），按容器外沿精准裁剪并套上同圆角 `clipPath`，**严禁出现文字切半、边框断线或边缘混入半截 Tab 栏/无关按钮**。
3. **出图四边边缘自检**：每张图生成后必须用视觉/读取检查四边 `24px` 边缘带，发现任何半截字母、残缺图标或多余分割线即判废重切。

#### 三种版式分工（1320×2868，6.9"）
- **版式 1 · 整机悬浮（Hero Frame）**：用于核心全页流程（Home / Timer / Deep Mode）。真实手机截图等比缩至画布宽 `78%`（`1030px`）居中下放、圆角 `88px` + `1px` 微弱冷光描边（`#FFFFFF` 10%）；顶部保留 `460px` 高呼吸感标题区，不再盖住 App 顶部内容。
- **版式 2 · 局部完整卡片特写（Card Spotlight）**：用于交互式 Widget、StandBy 床头模式、Insights 节律/热力图、月报海报。从独立渲染图或完整容器裁剪取卡，放大至画布宽 `86%`（`1135px`）居中悬浮，配合单条极简指示标签（如 `Tap Start or Pause directly`），四周彻底干净无杂物。
- **版式 3 · 焦点放大镜（Callout Spotlight）**：用于在全页上下文中突出某个小操作（如「暂停态直接结束」「长按或 Reorder 排序」）。全屏底图缩为 `76%` 置底并降透明度至 `0.45`，上方悬浮放大的完整独立操作卡片/控制条（`1.18x`），形成清晰的景深与主次聚焦。

#### OpenPencil 范例提示词（直接复制执行，先出 3 张样张）

```text
请使用 OpenPencil 在画布尺寸 1320×2868px（App Store 6.9" 规范）下，为 Deeplog（极简长期刻意练习计时器）绘制 3 张新版宣传图样张（输出 PNG 到 /Users/danglei/Downloads/deeplog-aso-v2-preview/），用于确认视觉风格后再批量脚本化。

【统一视觉 Token（Blue Hour 深色克制美学）】
- 画布背景：深海军蓝渐变 #0E1116 → #131A24（极弱径向微光 #82BFF5 8% 位于卡片后方）
- 主标题：SF Pro Display Bold 88px，行高 1.08，字距 -0.02em，纯白偏冷 #F6F7F9，左对齐或居中对齐（三张保持统一），边距 96px
- 副标题：SF Pro Text Regular 44px，#9AA8B8，与主标题间距 24px；严禁使用感叹号、emoji、彩带、连胜火苗等浮夸装饰
- 强调色：#82BFF5（仅用于极细引导线/圆点标记或 1px 描边微光）
- 素材约束：所有界面内容必须 100% 源自真实 UI 截图或真实组件渲染图（可先用仓库 docs/asc/screenshots/ 或 latest CI artifact 里的真实截图/widget-renders），禁止凭空捏造不存在的 UI；任何局部特写卡片必须保留完整圆角边界和内边距，四边严禁出现切半的文字、断掉的列表线、TabBar 残影或多余控件。

【样张 1 · 版式 1 整机悬浮（Home 概览）】
- 主标题："Your practice, at a glance."
- 副标题："One tap to begin. Honest hours kept."
- 构图：顶部留足 480px 纯净文案区；下方居中放置带细微外边框（1px rgba(255,255,255,0.12)，圆角 84px，柔和投影）的完整 Home 真实屏幕截图（宽度 1030px，底部留白 90px）。

【样张 2 · 版式 2 局部完整卡片特写（交互式 Widget + StandBy）】
- 主标题："Start from your Home Screen."
- 副标题："Interactive widgets & StandBy ready."
- 构图：不使用整屏手机截图。取独立的 `widget-medium` 完整圆角卡片图（放大至宽 1135px 居中偏上）与 `widget-standby` 完整横屏床头卡片图（宽 1135px 居中偏下），两张独立卡片垂直间距 72px，卡片外缘圆角与内部 padding 100% 完整，无任何桌面壁纸杂物或系统状态栏干扰。在 medium 卡右上角 Start/Pause 按钮旁加一条极简 2px 水平引导线与小字标注 "Start or pause in place"（34px #82BFF5）。

【样张 3 · 版式 3 局部卡片聚焦（Insights 节律画像特写）】
- 主标题："See when you focus best."
- 副标题："Time-of-day rhythm & Deep Mode commitment."
- 构图：底层放置 Insights 完整截图（宽 980px，降亮度/透明度至 40% 作为上下文背景）；上层居中偏下悬浮一张清晰放大的「RHYTHM 卡片完整局部特写」（必须严格沿着该卡片自己的圆角矩形外框截取，包含完整标题、四时段分布条与承诺率数字，四周额外加 1px rgba(130,191,245,0.35) 描边与深色投影），确保特写卡片内外均无任何截断文字或混入下方的按钮残片。
```

---

## 3. Execution Receipt（执行 Agent 完成任务后必填）

每次交付完成，直接覆盖下方模板并同步追加 `progress.md`：

```markdown
- Last Task: Dispatch A · 1.4 收口发版（升版本 → CI → build 7 → ASC 五语提审 → API 核验回写）
- Head Commit: 487f027（release(1.4) 升号，代码基线；PR #5/#6/#7 内容已合入）
- Verified CI: 47630000057（push 3/3 ✅）、47631081198（dispatch 5/5 ✅，attempt 2）、
  47633462518（release build 7 ✅）、47634485043（asc-status ✅）；基线 52 条单测 0 失败
- Files Touched: project.yml、docs/asc/release-1.4-checklist.md、docs/asc/appstore-copy-i18n.md、
  progress.md、task_plan.md、HANDOFF.md
- Visual / Artifact Check: 提审前三天内 de/ja/全量 18 屏三轮 dispatch 截图逐张看过，无裁切；
  本轮台账回写为文档操作，无新增视觉产物
- New Pitfalls / Remaining Risks: ① ASC 新建版本页会自动继承 1.3 全部元数据（含 What's New），
  必须主动替换；② 语言菜单是虚拟列表，按 y 坐标点会选错语种（误建波兰语），用 role:menuitem[name*="..."]；
  ③ 误删本地化后必须回 App 信息页再保存一次，否则提交抽屉仍列出；④ 真机待验：转场手感、
  浅↔深主题零白闪、德语长词裁切、CloudKit 双设备同步、StoreKit 沙盒

**1.5（Card A + D + B，2026-12-06 深夜至次日凌晨）**：
- Last Task: 1.5 Card A 扩语 es/pt-BR/fr → Card D 多语言宣传图 → Card B 补录焦点与会话微调删除
- Head Commit: PR #8 `feature/card-a-localization-es-ptbr-fr`（含 A + D）、
  PR #9 `feature/card-b-manual-session-edit`（含 B，base = PR #8）；两分支已 fetch 对齐，无 SHA 分叉
- Verified CI: 47657977355（PR#8 3/3 ✅，53 单测 0 失败）、47667867284（PR#8 最终 3/3 ✅，storekit-test 17m22s）、
  47659524900（es screenshots ✅）、47661449468（pt-BR 5/5 ✅）、47663319145（fr rerun 后 5/5 ✅）、
  47671673008（PR#9 3/3 ✅，107 CoreTests + 53 单测 + `testManualSessionEntryReachesFormAndSubmits` passed 41s）
- Files Touched: Localizable.xcstrings（275→287 条 × 9 语）、Localizations/{es,fr,pt-BR}.lproj、
  project.yml（仅 CFBundleLocalizations，版本号仍 1.4）、LocalizationCoverageTests.swift、
  appstore-copy-i18n.md、compose-store-screenshots.swift、docs/asc/screenshots/{es,fr,pt-BR}/、
  DeeplogCore/SessionEditing.swift、AppModel.swift、ProjectDetailView.swift、ProjectsView.swift、
  SimulatorCoverageUITests.swift、CoreTests/main.swift
- Visual / Artifact Check: 三语各 8 张走查截图 + 三语各 5 张合成宣传图逐张看过——
  **发现并修复法语完成页标题溢出画布**（`Une session, clôturée honnêtement`），
  改法：`fittedFont` 宽度自适应 + 缩短 6 条长文案，改后 99 条文案只剩 1 条 76→73pt
- New Pitfalls / Remaining Risks: ① 罗曼语族同形词（`min`/`Total`/`OK`/`Pause`/`Note`）必须给规范写法，
  否则覆盖率闸门判漏翻；② CI 多语言 dispatch 只产 5 张走查图（命名与正式 11 张不同），合成脚本需
  `--walkthrough` 模式；③ 模拟器 `Boot iOS 18.6` / `find a device` 抖动反复出现，rerun 即可；
  ④ `git push` 被代理 502 掐断时用 Git Data API，**`gh api` 必须带 `--input -` 否则默认 GET 会 404**，
  推完先比 `^{tree}` 再 `checkout -B` 对齐；⑤ `Button(label: 复合视图)` 的可访问性标签会被拼接，
  UI 测试按纯标题定位必落空，要挂 identifier；⑥ 标题文案宽度必须在目标字号下真测。
  真机仍待：转场手感、浅↔深零白闪、德语/法语长词裁切、CloudKit 双设备、StoreKit 沙盒
```

---

## 4. Invariants & Hard Pitfalls（架构不变量与硬坑）

### 代码与视图不变量
- **Card 4 根层转场**：`HomeView` → `TimerView` 已拆掉 `fullScreenCover` 改为 `ContentView` 根级 `ZStack` overlay + `@Namespace` + `matchedGeometryEffect`（跨 `fullScreenCover` 配不上）。覆盖层无呈现事务，`@Environment(\.dismiss)` 为空操作，收起走回调；覆盖层必须保持 `.accessibilityAddTraits(.isModal)`、底层 `.accessibilityHidden`；底色用 `.identity` 瞬时铺满避免双环重影。
- **循环动效与 UI 测试**：`repeatForever` 会导致 XCUITest 等空闲永不返回，所有环境呼吸动效必须受 `AmbientMotion.isUITesting` 与 `accessibilityReduceMotion` 守卫。
- **Card 3 共享存储与前台重读**：`Persistence` / `Formatters` / `AppIntents` 已在 `Sources/DeeplogShared`（App 与 Widget 共编）。扩展进程写同一个 App Group 库后，App 内存态不会自更新，`AppModel.handleForeground()` 必须保持 `reloadFromStore()`。
- **本地化红线**：`Resources/Localizable.xcstrings` 为真值源，改文案后必跑 `sync_localizations.py --check`；**严禁翻译** `accessibilityIdentifier`、CSV 表头（`startedAt`/`hours`）、JSON 备份键名、`deeplog://`；多参数译文用显式位置参数 `%1$lld` / `%2$@`；SwiftUI 缺 key 会静默回落英文且 CI 绿，必须靠单测覆盖率闸门兜底。
- **StoreKit 权益真值**：`StoreManager.state` 只信 `EntitlementSource`（`Transaction.currentEntitlements`），`UserDefaults["proUnlocked"]` 仅为 1.0 只读遗留标记，严禁在 `purchase()` 回写；StoreKit XPC 超时必须用 `TimeoutResumeGate` 非结构化硬超时，不能用 `withTaskGroup`（会死等阻塞子任务）。

### CI、测试与 Git 坑
- **环境边界**：本机无完整 Xcode / iOS Simulator，所有 iOS 编译、单测、UI 测试以 GitHub Actions（`macos-26`）为唯一真值。
- **触发规则**：`screenshots` 与 `storekit-live` 仅在 `workflow_dispatch` 运行，push 时跳过；UI 走查已加 `dismissPendingSystemAlert` 清系统相册权限弹窗；**渲染断言绿 ≠ 视觉正确**（必须拉 `widget-renders` / `appstore-screenshots` artifact 肉眼看图）。
- **Git 推送防坑**：通过 Git Data API 推送时，文件 mode 必须照抄 `git ls-tree`（`scripts/*.sh` 为 `100755`），移动/删除文件必须按 `--name-status` 对旧路径发 `sha: null`；`git fetch` 失败时**严禁 `git reset --hard origin/master`**。

### Portal / ASC / Ego Lite 坑
- **Portal 能力现状（勿重复操作）**：`com.rocktier.deeplog.widget`（id `46ZR6XDJ79`）已开 `ICLOUD` + `XCODE_6`（复用 `iCloud.com.rocktier.deeplog`，勿新建容器）+ `APP_GROUPS`（`group.com.rocktier.deeplog`，勿误勾 `AltStore` group）。Portal 改任何 capability 点 Save 后必点二次 Confirm。
- **ASC 网页交互**：中文界面遇空白弹窗时用 `page.cdp("Emulation.setLocaleOverride", {locale:"en-US"})` + 重载；表格行非 `<tr>` 时用搜索框过滤；DOM ref 跨轮易失效，点击前现场重取 snapshot；页面仅出 canvas 空壳时 reload 一次；脚本末必须 `await task.finish({ keep: [] })`。
- **截图槽位**：1320×2868 仅能传 6.9"「带灵动岛的 iPhone（大显示屏）」槽位，单槽位硬上限 10 张。

### 产品不可破红线（勿再议）
- 商店名 `Deeplog - Practice Timer`（`Deeplog` 已被占）；App 内显示 `Deeplog`。
- 8 款主题 ID 稳定勿改（默认 Blue Hour）。
- Deep Mode 无暂停、离开即如实记中断；永远不做 streak 羞辱、徽章墙、排行榜、彩带、番茄钟。

---

## 5. Fixed Resources & Commands

| 资源 | 值 |
|---|---|
| Repo / Branch | `Rocktier/deeplog` (`master`) |
| Team ID | `7384875SK5`（个人账号 Lei Dang） |
| ASC App ID | `6840284722`（`com.rocktier.deeplog`，Widget `com.rocktier.deeplog.widget` / `46ZR6XDJ79`） |
| iCloud / App Group | `iCloud.com.rocktier.deeplog` / `group.com.rocktier.deeplog` |
| Secrets | `ASC_KEY_ID` (`72YZB3ALG2`) / `ASC_ISSUER_ID` / `ASC_PRIVATE_KEY` / `ASC_TEAM_ID` |
| 隐私 / 支持 URL | `https://www.rocktier.com/privacy/deeplog` / `https://www.rocktier.com` |

```bash
# 只读查 ASC 版本/构建/内购/证书（无需登录网页）
gh workflow run asc-status.yml --repo Rocktier/deeplog
# 全量 5-job CI（支持 screenshot_language 输入：en / de / ja 等）
gh workflow run ci.yml --repo Rocktier/deeplog
# 签名与扩展 profile 体检（build 99，不上传）
gh workflow run archive-check.yml --repo Rocktier/deeplog
# 正式打包上传 ASC（递增 build_number）
gh workflow run release.yml --repo Rocktier/deeplog -f build_number=7
# 查失败日志
gh run view <run-id> --repo Rocktier/deeplog --log-failed
# 校验多语言同步无漂移
python3 scripts/sync_localizations.py --check
```
