# HANDOFF · Agent 协作与交接协议

> **角色与用法**：本文件是规划 Agent 与执行 Agent 之间的现役接口，只保留当前基线、待派发指令、硬约束与关键资源。已完成版本（1.0–1.3）的历史排障归档在 `progress.md` 与 git 历史，不再堆放于此。
> **更新于**：2026-12-08 23:54（`1.5` 已于远端 `origin/master` `615bceb` **过审上线 `READY_FOR_SALE`**；本文件本地已写入 `1.6` 极致动效与审美精雕规格）

---

## 1. Live Baseline（现役基线）

| 维度 | 当前事实 |
|---|---|
| 线上版本 | `1.5` **`READY_FOR_SALE`**（远端 `origin/master` HEAD `615bceb`，`47972398615` / `47972108049` 均绿） |
| 审核中版本 | 无（1.5 已正式上线，当前处于 1.6 筹备期） |
| 内购 | `com.rocktier.deeplog.pro`（Non-Consumable，$6.99，`APPROVED`，174/175 区，剔除中国大陆） |
| 仓库与本地对齐提示 | 远端 `origin/master` 为 `615bceb`；本机因此前使用 Git Data API 直推，本地 `master` 仍滞后于 `87a246d` 且工作区存有 `.github/workflows/ci.yml`、`StoreKitLiveTests.swift`、`scripts/asc_release.py` 等未提交/未跟踪文件。<br>**接手第一步**：先 `git fetch` 并对比保留本文件 `Dispatch B · 1.6` 规格后对齐 `origin/master` `615bceb`，清理工作区，再开新分支做 1.6。 |

---

## 2. Active Dispatch（下一棒指令 · Agent 直接执行）

### Dispatch A · 1.5 收口发版（✅ 已完成并过审上线 `READY_FOR_SALE`，2026-12-08）
> 详细记录已归档至远端 `origin/master`（`615bceb`）与 `progress.md` / `docs/asc/release-1.5-checklist.md`。

### Dispatch B · 1.6 极致动效与审美精雕 + 后续预备队列（1.5 提审后开启新分支，勿在 1.5 审核期污染 master）

#### 1. 极致动效与审美升级专项（与 Longown 对齐同一工作室 Apple Design Award 级质感）
> **铁律**：全部新增动效必须受 `AmbientMotion.isUITesting` 与 `accessibilityReduceMotion` 守卫；严禁使用 `repeatForever` 导致 XCUITest 等空闲卡死；坚守「无焦虑、无彩带、低饱和克制」产品红线。

1. **计时大圆环「机械表盘刻度 + 末端微光」（`HomeView` / `TimerView`）**
   - 在运行中的进度圆环外沿增加极淡 60 刻度线（机械腕表走时质感），进度末端点附加极微弱径向微光（10% `theme.accent`），不破坏单色极简氛围。
2. **滚轮跳字 + 按键物理压感（`TimerView` / `DeepModeView`）**
   - 计时器、Deep Mode 倒计时及结算累计数字启用 `.contentTransition(.numericText())`（平滑滚轮跳字）。
   - `Start` / `Pause` / `End` 主按钮套用自定义按压微缩样式（按下 `scaleEffect(0.97)`）+ `.sensoryFeedback(.impact(weight: .light), trigger: ...)` 机械快门反馈。
3. **Deep Mode 闭关入场 & 静谧结案仪式（`DeepModeView`）**
   - 进入 Deep Mode 时底部 TabBar 与非关键元素提前 `0.22s` 柔和淡出，形成「关门专注」的沉静心理切换。
   - 练满承诺时长时，圆环完整闭合 + `.sensoryFeedback(.success)` + 极简线框印章 `PROMISE KEPT` 轻落定格，顺势浮出分享海报入口（严禁彩带/烟花）。
4. **分享海报 3D 微倾高光 + 编辑级排版精雕（`SharePosterView` / 全页统一）**
   - 预览海报时支持手指拖动 ±6° `rotation3DEffect` 微倾 + 8% 斜向相纸高光掠过 + spring 弹性回正，赋予实体典藏明信片质感。
   - 统一 `Home` / `Insights` / `ProjectDetail` 的同心圆角（`innerRadius = outerRadius - padding`）与主指标小数阶梯排版（整数大号 Semibold、小数位缩至 70% 且降透明度）。
5. **洞察图表逐帧生长（`InsightsView`）**
   - 进入 `Insights` 时，365 天热力图按列极轻错落淡入（每列 `0.015s`），近 12 个月柱状图从底平滑生长到位（`0.45s` spring）。

#### 2. 其余 1.6 预备队列
- **RTL 专项（单独立卡）**：`ar`。必须前置全界面 RTL 镜像审计（不可只靠静态断言）。
- **用户侧真机待验**：Card 4 转场开合手感、浅↔深主题切换零白闪、德/西/法长词裁切、CloudKit 双设备同步与 StoreKit 真实沙盒四项。
- **ASO v3 批处理已落地**：局部特写硬规则（零半截文字、零 TabBar/滚动条残影）已固化至 `scripts/compose-store-screenshots.swift`。

---

## 3. Execution Receipt（执行 Agent 完成任务后必填）

### 2026-12-09 · Dispatch B / 1.6 代码层（待 CI 真值）

- Last Task: 1.6 极致动效与审美精雕 1–5 全部落地（60 刻度 + 末端微光、numericText + 按压微缩 + 触感、Deep Mode 入场/结案印章、海报 3D 微倾 + 高光、Insights 错落生长）
- 本机验证: `swift build --package-path Packages/DeeplogUI` ✅；`sync_localizations.py --check` ✅（9 语 289 条）；`check_localization.py` PASS；App target 全量编译 / UI 截图 / StoreKit 待 CI
- Files Touched: `Packages/DeeplogUI/.../{ProgressRing,HeatmapView}.swift`、`Sources/DeeplogApp/{Components,HomeView,TimerView,DeepModeView,SharePosterView,InsightsView,ProjectDetailView}.swift`、`Resources/Localizable.xcstrings`、`Localizations/*`
- Notes: 新增动效全部受 `AmbientMotion.isUITesting` + `reduceMotion` 守卫；无 `repeatForever`；未提交、未动 1.5 基线分支

每次交付完成，直接覆盖下方模板并同步追加 `progress.md`：

```markdown
- Last Task: Dispatch A · 1.5 收口发版（合栈 #8/#12/#13 → 升 1.5 → 5-job → build 8 VALID → ASC 待提审）
- Head Commit: 17d8157（master；1.5 全量内容 + 升号 + 1.5 清单）
- Verified CI: 47802662891（push 3/3 ✅）、47805463256（5-job：3 项 ✅ + storekit-test rerun ✅，
  storekit-live 四次模拟器基建抖动、rerun 中）、47821813077（release build 8 ✅）、47823269196（asc-status ✅，build 8 VALID）
- Files Touched: project.yml、docs/asc/release-1.5-checklist.md、docs/asc/appstore-copy-i18n.md、
  HANDOFF.md、progress.md
- Visual / Artifact Check: 5-job screenshots 18 屏抽查（`02-home` = `2h 15m`/`3h 17m`，`09-insights` =
  `24h 56m` + 英文润色句），无裁切；ASO v3 十张全 1320×2868 已核
- New Pitfalls / Remaining Risks: ① **删 stacked PR 的基分支 = 关闭 PR 且不可重开/改 base**，必须先改 base 再删分支；
  ② 合并方向决定 `--theirs` 含义，解冲突后必须用 key 集合差 + `sync_localizations --check` 双验；
  ③ 本机 `git fetch/push` 走代理稳定 502（`codeload` 与 `api` 可通）→ 用 codeload 快照 + Git Data API 推；
  ④ `storekit-live` 在 runner 容量紧张时会在 boot 与 entitlement 交付两处抖动，属基建；
  ⑤ `release.yml` 的 `build/*.ipa` artifact 路径未命中（上传 ASC 正常）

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
- **Stacked PR 防坑**：合并上游 PR 时**先**把下游 PR 的 base 改到 `master`，**再** `--delete-branch`；
  基分支一删，下游 PR 直接 `CLOSED`，且闭态不能改 base、不能 reopen，只能重建 PR。
- **本机网络现状（2026-12-07）**：`git fetch/push` 走代理稳定 `CONNECT tunnel failed 502`；
  `codeload.github.com`（tar）与 `api.github.com`（gh）可通 → 用 codeload 快照复原树 + Git Data API 推送。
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
