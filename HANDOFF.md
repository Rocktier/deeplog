# HANDOFF · Agent 协作与交接协议

> **角色与用法**：本文件是规划 Agent 与执行 Agent 之间的现役接口，只保留当前基线、待派发指令、硬约束与关键资源。已完成版本（1.0–1.3）的历史排障归档在 `progress.md` 与 git 历史，不再堆放于此。
> **更新于**：2026-12-07 16:12（`1.4 (build 7)` 已过审 `READY_FOR_SALE`；进入 1.5 收口发版）

---

## 1. Live Baseline（现役基线）

| 维度 | 当前事实 |
|---|---|
| 线上版本 | `1.4 (build 7)` `READY_FOR_SALE`（`releaseType=AFTER_APPROVAL`，`asc-status.yml` run `47777642443` 核验） |
| 审核中版本 | 无（1.4 已过审，准备合入并提审 1.5） |
| 内购 | `com.rocktier.deeplog.pro`（Non-Consumable，$6.99，`APPROVED`，174/175 区，剔除中国大陆） |
| 仓库主干 | `Rocktier/deeplog` `master` HEAD `487f027`（1.4 基线）；1.5 PR 栈待依次合入：`#8` → `#9` → `#10` |
| 最新实测 CI | PR #10 `47684730875`（3/3 ✅）；`workflow_dispatch` `47686812697`（`widget-compile`/`test-and-build`/`storekit-test`/`screenshots` ✅，`storekit-live` 因 iOS 18.6 慢模拟器超时抖动失败，合入 `master` 后重跑复验） |
| 当前版本号 | `project.yml:85` 现为 `"1.4"`；build **`7`** 在售；下一个可用 build 号为 **`8`** |
| 多语言现状 | `master` 6 语；1.5 PR 栈已扩至 **9 语**（新增 `es`/`pt-BR`/`fr`，共 288 词条/语） |
| 本地就绪资产 | 1.5 真迹 ASO v3 暖纸白宣传图 10 张：`/Users/danglei/Downloads/deeplog-v1.5-aso-v3/`；9 语更新日志：`/Users/danglei/Downloads/deeplog-v1.5-asc-metadata.md` |

---

## 2. Active Dispatch（下一棒指令 · Agent 直接执行）

### Dispatch A · 1.5 收口发版（今日主线 · 2026-12-07）

> 历史记录：`1.4 (build 7)` 已于 2026-12-07 `READY_FOR_SALE`（提审流程详见 `progress.md` 与 `docs/asc/release-1.4-checklist.md`）。

按以下顺序执行，每步看到明确通过证据后再进下一步：

1. **合入 1.5 PR 栈与同步台账**
   - 按顺序合入 `master`：`PR #8`（Card A 扩语 `es`/`pt-BR`/`fr` + Card D）→ `PR #9`（Card B 补录/编辑）→ `PR #10`（Card E `Xh Ym` + 英文润色 + 按需 3 天试用 + ASO v3 批处理脚本）。
   - 切回 `master` 拉取最新并同步更新 `progress.md`。
2. **升版本号与发版清单**
   - 修改 `project.yml:85`：`CFBundleShortVersionString: "1.4"` → `"1.5"`（同步注释 build 号起点 `8`）。
   - 新增 `docs/asc/release-1.5-checklist.md`，核对 `docs/asc/appstore-copy-i18n.md` 中 9 语（含新增 `es` / `pt-BR` / `fr`）商店文案。
   - 提交 `release(1.5): 升版本号至 1.5 并补齐发版清单` 并推送 `origin/master`。
3. **5-job 全量复验 & 打包上传 `build 8`**
   - 确认 `master` push CI（3-job）全绿后，触发 `gh workflow run ci.yml --ref master` 跑满 5-job（重点确保 `storekit-live` 绿灯；若遇 iOS 18.6 模拟器基建抖动则 `gh run rerun --failed`）。
   - 执行 `gh workflow run release.yml --repo Rocktier/deeplog -f build_number=8`，并用 `asc-status.yml` 核验 `build 8 | VALID | expired=False`。
4. **ASC 建 `1.5` 版本页 + 9 语配置 + ASO v3 宣传图提审**（使用 `ego-browser`）
   - 在 `https://appstoreconnect.apple.com/apps/6840284722/distribution` 新建 `1.5` 版本页，挂入 `build 8`，确认 `AFTER_APPROVAL`。
   - 填入 9 语 What's New（文案见 `/Users/danglei/Downloads/deeplog-v1.5-asc-metadata.md`），并为新增语种 `es-ES`、`pt-BR`、`fr-FR` 补全六字段商店文案（见 `docs/asc/appstore-copy-i18n.md`）。
   - 替换 6.9"（1320×2868）宣传图为新版 ASO v3 暖纸白撞色 10 张成品（`/Users/danglei/Downloads/deeplog-v1.5-aso-v3/`）。
   - 提交审核后跑 `asc-status.yml` 确认 `1.5 | IOS | WAITING_FOR_REVIEW`，并更新 `HANDOFF.md` / `progress.md`。

### Dispatch B · 1.6 / 后续预备队列

- **RTL 专项（单独立卡）**：`ar`。必须前置全界面 RTL 镜像审计（不可只靠静态断言）。
- **用户侧真机待验**：Card 4 转场开合手感、浅↔深主题切换零白闪、德/西/法长词裁切、CloudKit 双设备同步与 StoreKit 真实沙盒四项。
- **ASO v3 批处理已落地**：局部特写硬规则（零半截文字、零 TabBar/滚动条残影）已固化至 `scripts/compose-store-screenshots.swift`。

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
