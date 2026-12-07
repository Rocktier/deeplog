# HANDOFF · Agent 协作与交接协议

> **角色与用法**：本文件是规划 Agent 与执行 Agent 之间的现役接口，只保留当前基线、待派发指令、硬约束与关键资源。已完成版本（1.0–1.3）的历史排障归档在 `progress.md` 与 git 历史，不再堆放于此。
> **更新于**：2026-12-07 21:20（1.5 全部合入 `master`、`build 8` 已 `VALID`；卡在 ASC 登录态，待建版本页提审）

---

## 1. Live Baseline（现役基线）

| 维度 | 当前事实 |
|---|---|
| 线上版本 | `1.4 (build 7)` `READY_FOR_SALE`（`releaseType=AFTER_APPROVAL`，`asc-status.yml` `47823269196` 核验） |
| 待提审版本 | 无版本页；`build 8` 已上传 `VALID`。1.5 版本页待 ASC 登录后新建 |
| 内购 | `com.rocktier.deeplog.pro`（Non-Consumable，$6.99，`APPROVED`，174/175 区，剔除中国大陆） |
| 仓库主干 | `Rocktier/deeplog` `master` HEAD `17d8157`（1.5 全量）；合入路径 `#8`→`43dbccf`、`#12`（Card B 重建）→`ea6b4ef`、`#13`（Card E 重建）→`f3ff44d` |
| 最新实测 CI | 升号 push `47802662891` 3/3 ✅；`workflow_dispatch` 5-job `47805463256`：`test-and-build`/`widget-compile`/`screenshots` ✅、`storekit-test` rerun 后 ✅，`storekit-live` 连挂模拟器基建（boot 不可见 / 90s 内 entitlement 未交付），rerun 中 |
| 当前版本号 | `project.yml:85` 现为 `"1.5"`；`build 8` 已上传 `VALID`（`47821813077`）；下一个可用 build 号为 **`9`**（同版本重传才需要） |
| 多语言现状 | `master` **9 语**（`en`/`zh-Hans`/`zh-Hant`/`ja`/`ko`/`de`/`es`/`pt-BR`/`fr`），288 词条/语；`sync_localizations --check` 一致 |
| 本地就绪资产 | ASO v3 暖纸白宣传图 10 张（全 1320×2868）：`/Users/danglei/Downloads/deeplog-v1.5-aso-v3/`；9 语 What's New 已进 `docs/asc/appstore-copy-i18n.md`（`## What's New — 1.5`） |

---

## 2. Active Dispatch（下一棒指令 · Agent 直接执行）

### Dispatch A · 1.5 收口发版（今日主线 · 2026-12-07）

> 进度（2026-12-07 21:20）：**步骤 1–3 已完成并留证，步骤 4 进行中（ASC 登录态过期，已 handOff 给用户）。**

1. ✅ **合入 1.5 PR 栈与同步台账**
   - `#8`（A+D）→ `43dbccf`；Card B 因基分支被删导致 #9 自动关闭且无法重开，重建 **#12** → `ea6b4ef`；
     Card E 重建 **#13** → `f3ff44d`。三次合并均在本地复原 master 树解冲突后经 Git Data API 推单父提交。
   - 冲突四文件（`es`/`fr`/`pt-BR` 的 `Localizable.strings` + `xcstrings`）取 Card B 侧（Card A+Card B 超集）。
2. ✅ **升版本号与发版清单**
   - `project.yml:85` → `"1.5"`，build 注释补「1.5 用 8」；新增 `docs/asc/release-1.5-checklist.md`；
     `appstore-copy-i18n.md` 补 `## What's New — 1.5` 九语段（156–442 字符）。提交 `17d8157`。
3. 🟡 **5-job 全量复验 & 打包上传 `build 8`**
   - push `47802662891` 3/3 ✅；`build 8` 已上传 **`VALID`**（`release.yml` `47821813077`，`asc-status` `47823269196`）。
   - **唯一未收口项**：`storekit-live`（run `47805463256`）连续 4 次挂在 iOS 18.6 模拟器基建
     （boot 后 `xcodebuild` 不可见 / 90 秒轮询窗内 entitlement 未交付），当前仍在 rerun；
     同代码 1.4 也是 rerun 才绿，判定非产品缺陷。
4. ⏳ **ASC 建 `1.5` 版本页 + 9 语配置 + ASO v3 宣传图提审**（**下一棒主任务**，使用 `ego-browser`）
   - 先核查 `gh run view 47805463256` 中 `storekit-live` rerun 状态。
   - 检查 `ego-browser` 登录态（若仍为 `/login?authResult=FAILED`，则 `task.handOff()` 请用户完成账号 + 2FA；恢复后继续）：
     1. 在 `https://appstoreconnect.apple.com/apps/6840284722/distribution` 新建 `1.5` 版本页，挂入 `build 8`，确认发布方式为 `AFTER_APPROVAL`。
     2. 替换 6.9" 槽位为 `/Users/danglei/Downloads/deeplog-v1.5-aso-v3/` 的 10 张 ASO v3 暖纸白宣传图（1320×2868），核对顺序与满 10 张缩略图。
     3. 填入 9 语 What's New（`docs/asc/appstore-copy-i18n.md` 的 `## What's New — 1.5`），并为新增语种 `es-ES`、`pt-BR`、`fr-FR` 补全六字段商店文案。
     4. 保存并提交审核后，跑 `gh workflow run asc-status.yml --repo Rocktier/deeplog` 核验 `1.5 | IOS | WAITING_FOR_REVIEW`，再回写 `docs/asc/release-1.5-checklist.md`、`progress.md` 与本文件。

### Dispatch B · 1.6 / 后续预备队列

- **RTL 专项（单独立卡）**：`ar`。必须前置全界面 RTL 镜像审计（不可只靠静态断言）。
- **用户侧真机待验**：Card 4 转场开合手感、浅↔深主题切换零白闪、德/西/法长词裁切、CloudKit 双设备同步与 StoreKit 真实沙盒四项。
- **ASO v3 批处理已落地**：局部特写硬规则（零半截文字、零 TabBar/滚动条残影）已固化至 `scripts/compose-store-screenshots.swift`。

---

## 3. Execution Receipt（执行 Agent 完成任务后必填）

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
