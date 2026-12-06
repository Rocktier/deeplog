# HANDOFF · 接手卡

> 新机器 / 新会话冷启动接手用。读完本卡即可继续工作，无需翻全部历史。
> 更新于 2026-12-06 15:05（**1.3 已上线（READY_FOR_SALE，build 6）、IAP APPROVED**；1.4 **六张卡全部合入** master `7d7463f`，只剩收口发版：dispatch 走查 → 升 1.4 → build 7 → ASC 五语 What's New）。

## 零、当前线上状态（2026-12-06）

| 项目 | 状态 |
|---|---|
| 1.3 | **`READY_FOR_SALE`**，2026-12-05T18:09:48Z（北京 12-06 02:09）自动上线；build 6 `VALID`，美区商店已返回 `version 1.3` |
| App 版本 1.1 | `READY_FOR_SALE`，2026-12-01T17:38:30Z（北京 12-02 01:38）上线，美区 `itunes lookup` 已返回 `version 1.1` |
| IAP `com.rocktier.deeplog.pro` | `APPROVED`（非消耗型，$6.99） |
| 上线方式 | `releaseType=AFTER_APPROVAL`，过审即上架，无需手动操作 |
| 1.2 | `READY_FOR_SALE`，2026-12-03T18:30:37Z（北京 12-04 02:30）自动上线 |

**查状态的正确姿势（不用登录 ASC）**：

```bash
ASC_KEY_ID=... ASC_ISSUER_ID=... python3 scripts/asc_status.py
# 或 gh workflow run asc-status.yml --repo Rocktier/deeplog
```

网页端登录态一天就掉，这条走 ASC API，只读，不产生构建记录。

## 零-2、1.4 进展（2026-12-06）

派单文档 `deeplog-v1.4-task-cards.md`（6 张卡）**已全部合入**，master `7d7463f`：

| 卡 | 内容 | 合并提交 | CI |
|---|---|---|---|
| Card 0 | 无真机补盲 + 发版证书止血 | `d4beecf` | `47596270801` 三 job 绿，单测 34 条 |
| Card 1 | 本地化底座 + 简繁中（249 → 271 词条） | `b106dd3` | `47600627717` / `47601919675` 全绿 |
| Card 5 | StandBy 横屏 + 锁屏/床头渲染闸门 | `44c6b67` | `47605362337` 三 job 绿 |
| Card 3 | 交互式 Widget 原地开练 + 控制中心 | `c5ec91e` | `47610393465` / `47611531240` 全绿 + `archive-check` `47612796827` |
| Card 2 | 日 / 韩 / 德全量翻译（275 × 3 = 825 条）+ 五语商店文案 | `7d7463f` | `47616397413` / `47617366457` 全绿，单测 47 → 49 |
| Card 4 | 根层覆盖 + 环的空间连续性 + 轨道微呼吸 + 主题零闪烁 | `258e715` | `47617090032` 三 job 全绿，单测 47 → 50 |

**卡片的真实排期**（派单文档说「第一批几乎零冲突」是错的）：Card 1 / 3 / 5 都改
`Sources/DeeplogShared/WidgetViews.swift`，实际执行为 `Card 0 →（Card 1 ∥）→ Card 5 → Card 3 → Card 2 → Card 4`。

**Card 3 已经做完的 Portal 前置**（别重复操作）：`com.rocktier.deeplog.widget`
（Portal id `46ZR6XDJ79`）已开 iCloud capability，`XCODE_6`/CloudKit，容器复用
`iCloud.com.rocktier.deeplog`（**没有新建容器**），Save 后的二次 Confirm 已点。验证方式：
`archive-check.yml` 会打印扩展 profile 里的 iCloud 容器。

**语言范围的决定（1.4 锁 ja/ko/de）**：es / pt-BR 排 1.5 第一优先，ar 单独立卡并前置 RTL 审计。
理由：没有模拟器时 RTL 的「镜像后不错位」静态图判不了；而且界面没跟上翻译就是「商店说西语、
App 说英语」，比不翻更伤。翻译词表与五语商店文案在 `docs/asc/appstore-copy-i18n.md`，
想补 es/pt 时直接往 `Resources/Localizable.xcstrings` 加语言、`sync_localizations.py` 摊平即可。

**1.4 收口三步（还没做）**：
1. `gh workflow run ci.yml --ref master -f screenshot_language=de`（德语 5 屏裁切）+ 不带参数的一次（全量 18 屏），
   `screenshots` 与 `storekit-live` 在 `push` 事件上按设计 skip，走查只能 dispatch。
   走查里已加 `dismissPendingSystemAlert`（PR #7）：相册权限弹窗不跟 App 语言走，会整块盖住截图。
   **dispatch run 的 `storekit-live` 常年挂在 Boot simulator（模拟器抖动），只看 `screenshots` 的结论**
2. `project.yml` 升 1.4 → `release.yml build_number=7`
3. ASC 五语 What's New 提审（文案已在 `docs/asc/appstore-copy-i18n.md`）

**真机还欠三项**：转场开合手感（展开 0.36s snappy / 收起 0.26s，三条收起路径同一条曲线）、
浅↔深主题切换是否还有一帧白、德语界面是否有裁切。

**Card 4 的两个结构性事实（改这块代码前必读）**：
- 同一 `@Namespace` 的两端必须在同一棵视图树里，隔着 `fullScreenCover` 配不上——这是拆掉呈现边界的**唯一**原因。
- 覆盖层无呈现事务，`@Environment(\.dismiss)` 是空操作；`fullScreenCover` 白送的模态语义（`accessibilityHidden` /
  `.isModal`）也要自己补。

**这一轮学到的三条**：
1. 渲染断言过 ≠ 图看着对。`widget-standby` 第一版数字被单位挤到中线左边 40pt，四条断言全绿，
   是把 `widget-renders` artifact 拉下来逐张看才发现的。
2. `git push` 走本地代理常年 `HTTP2 framing` / `CONNECT 502`，改用 Git Data API 时两件事必须做对：
   文件 mode 照抄 `git ls-tree`（`scripts/*.sh` 是 100755）；用 `--name-status` 处理移动/删除
   （只取 `--name-only` 会把旧路径留在远端树里，树 SHA 永远对不上）。
3. **`git fetch` 失败时不要 `reset --hard origin/master`** —— 那次把本地台账改动回滚了，
   最后靠 GitHub contents API 按字节取回。fetch 失败就先重试，或用 API 取内容。

## 零-1、1.3 进展（2026-12-03 夜，接手复核）

Google 两轮改动（1.3 第一批 + 第二批）此前只在工作区、未编译。本轮逐 hunk 复核后提交 `48453c0`，CI `47143021202` 全绿。

- **修掉 1 处真回归**：删掉唯一 `EditButton()` 后 `List.onMove` 再无编辑态入口，排序实际失效。
  改为长按 0.45s 进 `EditMode`、编辑态右上角 `Done`（`0ca6364`）。**手势命中无真机证据**。
- **登记 1 处决策反转**：R2Q1「计时页自动聚焦」被取消（AX 大字号下键盘吃半屏），以 findings 新行为准。
- **新增可验切片**：`Aggregation.hoursByTimeOfDay` / `dominantTimeOfDay` / `deepModeCommitment`（`5a07581`），
  Insights 加 RHYTHM 两行；无数据返回 nil，不编 0%。CoreTests 61 → 84。
- **新增状态机用例**：`TimerFlowTests` 5 条（`0e37555`），覆盖暂停态直接结束/丢弃/改焦点与「全局最多一个运行会话」。

**两条结构性成本（别按「改个按钮」估工）**：
1. 交互式 Widget 的 intent 在**扩展进程**执行，`Persistence.makeContainer()` 未走 App Group →
   扩展会开自己的空库。要先迁 store 进 App Group，并处理存量迁移与 CloudKit 承接。
2. `matchedGeometryEffect` 跨不过 `fullScreenCover`：Home→Timer 要连续感得先换呈现方式。

**已知遗留**：`startTimer` 换项目时只暂停旧会话不结束，旧会话无入口结算但仍计入累计（数字虚高）。

---

## 三-0、1.2 进展（2026-12-01 落码，commit `6e52cd8`…`61b3f69`）

规划见 `docs/plans/2026-12-01-deeplog-v1.2-experience-plan.md`（第 10 节有实施记录与偏差说明）。已落码：

- **P0 数据可信**：`PracticeSession.leftAppAt`（事实字段）+ `TimerEngine.deepModeDeadline/autoFinishDate/isInterrupted` + `AppModel.autoFinishDeepModeIfNeeded`（ticker / 前台 / 启动三处收尾，裁到承诺时刻）。Deep Mode 到点**真的会结束会话**了，不再靠界面推断。
- **P0 中断**：`handleBackground()` 写 `leftAppAt`，「离开 App 即中断」终于与文案一致；老数据退化为「没练满」兜底。
- **完成态**：`DeepModeCompletionView`，由 `AppModel.justCompletedDeepMode` 驱动（会话已落盘，界面只负责展示）。
- **P1**：到点本地通知 `DeepModeNotifier`（权限在 Deep Mode 配置 sheet 里问）；Live Activity 修 `Date()...end` 倒序必崩 + 四态打磨；桌面组件三尺寸；组件跟随 App 主题（主题镜像到 App Group）；`deeplog://start` 深链。
- **CI**：`widget-compile` job（`scripts/verify-widget-compile.sh`）编 App scheme 并**断言 `PlugIns/DeeplogWidget.appex` 存在**；另有 `archive-check` job 验签名链路（见三-0-B）。
- **完成态视觉**：对勾从 44pt SF Symbol 换成 `CheckmarkShape`（Path，160 画布，笔画 12 与环等宽，占内径约一半）。改字号无效——symbol 的笔画宽度固定，放大后仍只有环一半粗。对勾在环 0.6s 画完后（delay 0.42s）淡入。设计稿 1:1 复用同一组坐标，见 `docs/design/2026-12-01-checkmark-before-after.png`。

### 三-0-C、1.2 第二批（P2 全部 + P3 两项，2026-12-02，commit `48d7ddd`…`49749ee`）

- **里程碑一句话**：`Milestone.crossed` 跨 10/25/50/100/250/500/1000/2500/5000 报一次；手动与自动两条收尾都判定；累计用「结束后 − 本次时长」反推，不另存历史数（独立存储的累计迟早和会话表对不上）。
- **洞察长期视角**：练习天数、本月至今 vs 上月**同期**（不是同号日期，否则拿半个月比整月会得出「在退步」的假结论）、分布行补绝对小时数、全空时不再画零值仪表盘。
- **完成态分享**：`completion-share` → `SharePosterSheet`；里程碑只作 sheet 内说明，**不画进图片**。
- **大字号**：`ImmersiveRing`（`@ScaledMetric` 封顶 340）+ 倒计时/时钟 `@ScaledMetric` + `minimumScaleFactor`，不再写死 280/56/48。
  **覆盖要挂在呈现侧**：`.dynamicTypeSize` 挂在 WindowGroup 根上穿不过 `fullScreenCover`，
  挂在 TimerView 自己的 body 上又读不到它自身的 `@Environment`/`@ScaledMetric`；
  正确位置是 HomeView 的 `fullScreenCover` 里、TimerView 外面（连试三处，靠量字高判定）。
- **性能**：2920 条会话一屏聚合 47 ms（阈值 1 s，防 O(n²)）。
- **两条新走查**：`14-large-text-timer`（AX3 布局）、`15-completion` / `16-completion-share`（完成态与海报）。后者用 `-uiTestCompletion` 造一次已到点的 Deep Mode 并走**真实**收尾路径，断言 `milestone-line` 真的出现。
- **截图抓出的三个真 bug（已修 `49749ee`）**：海报日期永远印 "TODAY"（三处调用点都传 `dayStamp(Date(), now: Date())`）→ 新增 `Format.posterStamp`；"0.4 h" → 不足 1 小时按分钟；进度条与引文撞在一起。另有一个被证据否掉的假问题：09 图分布末行像是被 tab 栏压住，加 09b 滚到底截图后确认完整可见，**没改 padding**。

**仍卡外部条件**：① 本机只有 Command Line Tools，没有 iOS SDK/模拟器，付费链路与通知只能 CI 或真机验；② 真机沙盒四项未验——**判定层已用注入全部机器化（13 条 / 0 skip），缺的只剩「StoreKit 真给不给」这一层**，IAP 已在线上 APPROVED，只缺设备；③ 桌面组件三尺寸已用 `ImageRenderer` 出图并逐张看过（`docs/widget-renders/round2/`），**但灵动岛、真机桌面合成（圆角/壁纸/系统尺寸微调）仍未验**；④ 海报字体与行距只能靠截图粗验，真机上的实际观感仍要看一眼。

> 无真机期间的推进原则：把验收清单里**可判定的**条目翻成机器断言（纯函数已测；待补 `AppModel` 落盘裁剪、限制文案与 `PlanLimits` 一致），渲染与触觉留空等设备。不要为了「有进度」去改不可验的 UI 细节。

### 三-0-A、付费墙与付费链路（2026-12-01）

- 单元测试（`DeeplogTests/StoreKitEntitlementTests`）：**13 通过 / 0 skip**（2026-12-02 起；此前是 5 通过 / 3 skip）。判定层已全部机器化，原因与边界见下节。
- UI 测试（`DeeplogUITests/PaywallTapUITests`）：点 `paywall-buy`，15 秒内任一反馈即通过，落点 `system-sign-in`。
- 真机沙盒必验四项：① 购买成功并解锁 ② 卸载重装「恢复购买」 ③ 试用 3 天到期重新拦住 ④ 退款后 entitlement 变化。

### 三-0-B、widget target 放开 + archive 链路（2026-12-01，commit `cbdf6bc` / `9e66905`）

1.1 把 `DeeplogWidget` 整块注释掉，根因是没有 App ID → archive 拿不到 profile。已在后台补齐：

- **App ID**：`com.rocktier.deeplog.widget`（显式），portal 内部 id `46ZR6XDJ79`，平台按默认全选。
- **App Group**：已分配到 `group.com.rocktier.deeplog`（显示名 `Deeplog Widget Data`）。同账号下另有 `group.com.rileytestut.AltStore.7384875SK5`，**别勾错**。
- **project.yml**：取消全部 `# [1.1 disabled]` 注释；App target 补 `- target: DeeplogWidget / embed: true`（不加则不嵌入 PlugIns）；scheme build targets 补 `DeeplogWidget: all`。
- **脚本**：`verify-widget-compile.sh` 改为直接校验真实配置，不再改写 spec；`patch_widget_spec.py` 已删除。
- **验证**：`archive-check.yml`（`workflow_dispatch`，只 archive 不导出，build 号 99）run `46611311999` 通过 —— `ARCHIVE SUCCEEDED`，archive 里有 `DeeplogWidget.appex`，扩展 `application-identifier` = `7384875SK5.com.rocktier.deeplog.widget`，profile 的 `application-groups` = `[group.com.rocktier.deeplog]`。

⚠️ **保存 App Group 有个坑**：点主表单 `Save` 后会弹 `Modify App Capabilities` 二次确认，必须再点 `Confirm` 才真正提交（`PATCH /services-account/v1/bundleIds/{id}` 200）。只点 Save 就刷新页面，会看到 `Enabled App Groups (0)`，白忙一场。

### 付费链路验证现状（2026-12-01 起，2026-12-02 更新；CI run `46901780257`）

新增 `DeeplogTests`（unit-test，host = DeeplogApp）+ CI `storekit-test` job，跑本地 `Configuration.storekit`，不需要 ASC 沙盒账号。

- ✅ **判定层已全部机器断言**（13 条 / 0 skip）：产品加载与价格（$6.99 / NonConsumable）、新装 trialing、第 3 天边界、4 天 expired、有交易即解锁、别的商品不解锁、冷启动保持、清空本地后靠交易恢复（等价卸载重装）、无交易 + 过期时锁定、退款后撤销、已撤销记录不解锁、试用期内退款回 trialing、1.0 遗留标记仍解锁
- ⚠️ **真机沙盒仍必验四项**：上面验的是「我们怎么判」，没验「StoreKit 在真实环境下会不会把这些记录交给我们」。① 付费墙购买成功并解锁 ② 卸载重装后「恢复购买」解锁 ③ 试用 3 天到期后重新拦住 ④ 退款后 entitlement 变化

**为什么改成注入（`EntitlementSource`）**：`SKTestSession.buyProduct` 在 iOS 26 模拟器抛 `StoreKitError.notEntitled`（Apple 论坛 thread 836842 / FB23566876，工程师确认 iOS 26.6 真机修复）。2026-12-02 又试了一条退路——在 UI 测试进程里建 session、让 App 自己发起 `purchase()`——同样不行，`allTransactions()` 报 `SKInternalErrorDomain Code=3`（run `46840776658`）。**iOS 26 模拟器的 StoreKit 测试子系统整体不可用**，买不了也读不了。造交易做不到，但判定逻辑不该跟着不能测，所以把来源抽成 `EntitlementSource`，生产走 StoreKit，测试注入固定快照。

**顺带修掉一个真 bug**：`purchase()` 曾把「已购」写进 `UserDefaults["proUnlocked"]`，而 `refreshEntitlement()` 拿它当兜底——退款后 `currentEntitlements` 空了、本地标记还在，**用户退款了还能继续用**。现在 `purchase()` 成功后改为 `await refreshEntitlement()`，`state` 只有一个真值来源；`proUnlocked` 降级为 1.0 遗留**只读**标记（老用户不受影响）。注意这个 bug 注入测试抓不到（测试不调 `purchase()`），防护靠代码里那条注释与本记录。

- 另一个坑：`product.purchase()` 在单元测试里会等系统确认 sheet（`disableDialogs` 在 Xcode 26 上没抑制住），挂到 2 分钟超时。所以测试只断言自己的判定逻辑，不驱动 Apple 的 UI；购买弹框那条路要么走 UI 测试，要么真机。

### 组件三尺寸渲染（2026-12-02）

widget 视图（`WidgetEntryView` + Small/Medium/Large/WeekBars/WidgetProgressBar/EmptyWidgetView + `SimpleEntry` + `WidgetTheme`）从 `Sources/DeeplogWidget` 搬到 `Sources/DeeplogShared`——那个目录 App 与扩展都编译，App target 有了同一份代码，`DeeplogTests` 才能 `@testable import DeeplogApp` 拿到它。

`WidgetLayoutRenderTests` 用 `ImageRenderer` 按 170×170 / 364×170 / 364×382 渲 PNG，断言尺寸正确、字节数 > 3KB、明暗跨度 > 0.25（防「字和背景同色」），四张图存进 xcresult attachment，由 `scripts/export-widget-pngs.sh` 导出成 `widget-renders` artifact。

**图确实看过了**（`docs/widget-renders/round2/`，深色 midnight 主题）：小号标题/时长/进度条层级清楚，中号七天气泡 + Start 胶囊正常，大号环、三行统计、RECENT 三条、底部柱状图齐全，空态虚线圆 + 引导语居中。**验的是布局能出图且读得出来，不是桌面合成**——圆角裁切、壁纸、iOS 的尺寸微调、灵动岛仍要真机。

渲染测试必须模拟宿主的两个行为，否则出图是假象（第五次假绿踩在这里）：①`.containerBackground` 只在真实宿主生效，测试要自己垫 `theme.background`——早先垫纯白，等于白字压白底，三张图几乎全白而 CI 一直是绿的；②宿主会给内容加约 16pt 默认 content margins，不补会看到文字顶边被裁，像布局溢出其实真机不会。

判据的盲区要记住：明暗跨度只防「整片同色」。白字白底那版的中号图有黑字 Start 按钮，跨度 0.985 照样能过。所以出图后人得看一眼，别只看绿色对勾。

两个 API 事实（踩过）：`EnvironmentValues.widgetFamily` 和 `.colorScheme` 都是只读的，测试里 `.environment(\.widgetFamily, …)` 编译不过（要 `WritableKeyPath`），所以 `WidgetEntryView` 加了 `familyOverride` / `schemeOverride` 两个显式参数，生产留 nil 走环境。

### 付费墙点击链路（UI，2026-12-01 加，CI run `46602699276`）

`DeeplogUITests/PaywallTapUITests`：开屏直达付费墙（`-uiTestPaywall`）→ 点 `paywall-buy` → 断言 15 秒内出现**任一**可观测反馈且 App 未崩。三选一都算通过：StoreKit 确认框 / 购买失败 alert / 付费墙自己关闭（购买成功会 dismiss）。

**落点实测 `system-sign-in`**：模拟器无 ASC 账号，点了之后弹系统登录框。这顺带证实了一条环境事实——**`xcodebuild test` 走 TestAction，而 scheme 的 `storeKitConfiguration` 挂在 LaunchAction 上，不传给被测 App**，所以 app 进程里 `Product.products(for:)` 拿不到商品，付费墙落到 restore 分支（按钮文案是 "Unlock Deeplog Pro" 而非 "Unlock for $6.99"）。unit test 能读到商品，是因为它自己用 `SKTestSession` 显式加载了配置。

由此：这条测试证明「按钮点得到、点了会进 StoreKit、有用户可见反馈、没崩」，**不证明买到**。真购买仍归下面的真机沙盒四项。购买按钮的文案会随 `store.product` 是否加载而变，所以 `PaywallView` 两个分支都挂了 `accessibilityIdentifier("paywall-buy")`，测试不依赖文案。

## 三-A、当前发布状态（2026-12-01 核实）

**1.0 已过审并上架**：ASC 状态「可分发」，美区 App Store 已上线（`version 1.0`、免费下载、2026-11-30T21:16Z 发布、iOS 17+）；中国区按设计无上架。

**⚠️ 1.0 提交里只有 build 一个项目，IAP 从未进审核。** 实测 `Deeplog Pro` 状态一直是「准备提交」，提交详情只有 `1.0 (3)`。ASC 硬规则：**首个非消耗型 IAP 必须随新 App 版本提交**，1.0 已发布且无草稿版本 → IAP 无法单独提交。结果：1.0 期间 App 免费可用，但付费墙点购买会失败。

**1.1 已正式提审（2026-12-01 10:47）**：提交记录 `iOS 1.1 / 2 个项目 / 等待审核`，左侧栏 `1.1 正在等待审核`；`Deeplog Pro` 同步变「正在等待审核」。组成 = App 版本 1.1（build 4）+ 非消耗型 IAP `com.rocktier.deeplog.pro`。build 4 由 run `46559817520` 上传（ARCHIVE/EXPORT/UPLOAD 全成功）。

**IAP 审核截图已补传**：`11-paywall.png`（1320×2868）已上传并持久化（刷新后 URL 为 mzstatic CDN）。备注与附件现已一致。

**发布方式已核对（2026-12-01，ASC 版本页）**：`App Store 版本发布` = **自动发布此版本**（`AFTER_APPROVAL`），分阶段发布 = **立即向所有用户发布更新**（`UNAVAILABLE`），评分 = **保留现有评分**（`KEEP`）。即 1.1 过审后自动上架，**不需要手动点发布**，1.0 存量用户会自动收到 IAP 修复。

### ⚠️ 提审顺序陷阱（本次最大的坑，务必记住）
ASC 新版「草稿提交」里**只要已经有 App 版本，IAP 的「添加以供审核」就点不动**——点下去只弹一个正文为空的「协议更新」弹窗（`htmlLen: 921`、`<p></p>`、只剩一个「好」按钮），看起来像协议没签，实际**协议/银行/税务全部正常**（`/business` 四项全有效）。官方开发者论坛 thread 841767 里 Apple 工程师给的解法印证了这一点。

**正确顺序（顺序不可颠倒）**：
1. `App 审核` 页打开草稿提交 → 用「删除」把 App 版本**移除**（草稿会被整体清空，版本回到「准备提交」）
2. `App 内购买项目` → 打开 IAP → 「添加以供审核」→ 选「创建新提交内容」→ IAP 进草稿（此时「提交以供审核」是灰的，正常）
3. 回 `App 版本` 页 → 「添加以供审核」→ 选**刚才那个已有草稿**（不要点「创建新提交内容」）
4. 右下角「草稿提交」面板确认 `准备提交项目 (2)` → 点「提交以供审核」

**空弹窗的真相**：那个「协议更新」空壳弹窗其实是**平台选择 / 添加项目**那一步的对话框，中文本地化字符串缺失导致正文空白，不是协议问题。把浏览器 locale 切成 `en-US` 后同一动作直接成功并出现 `Draft Submission` 面板（含 iOS/macOS/tvOS/visionOS 平台下拉）。**以后在 ASC 遇到中文界面弹出空白框，先 `page.cdp("Emulation.setLocaleOverride", {locale:"en-US"})` + 重载再看一眼，不要浪费时间查协议。**

### CI 假绿教训（已修）
`ci.yml` 的 build 步骤原先 `xcodebuild | tail -40` 缺 `set -o pipefail`，编译失败被 tail 的 0 退出码掩盖 → Phase 2 代码长期「假绿」。已加 pipefail 并放宽 tail 到 200。修完后暴露并修复 4 处真实编译错误（LiveActivityController 默认参数/缺参、AppShortcutsProvider 签名、Activity 非 Sendable 的 Swift 6 并发）。

### Widget Extension（1.1 摘掉 → 2026-12-01 恢复）
1.1 期间 `com.rocktier.deeplog.widget` 未在 portal 注册，CI 建不了 profile，archive 报 `No profiles found`，于是把 target 整块注释成 `[1.1 disabled]`。**已注册并恢复**，`archive-check` 验通，详见三-0-B。

### ASC/Ego 经验（今晚实测新增）
- 新 ASC 用 shadow DOM + react-aria：普通 querySelector 找不到元素（快照能穿透）→ 交互前
  用 `page.evaluate` 纯 DOM 状态读写时注意；按钮多行格式 `button [ref=N]\n text "文字"`
- **radio 问卷绝不能盲点**：年龄分级向导逐题解析列头（否/是顺序可反转）+ 三档题
  （NONE/INFREQUENT/FREQUENT），答错会触发「无法在 App Store 提供此 App」
- 对话框按钮点击后 ASC 可能弹 toast 遮罩 → 等 10s 或 force click
- **Ego 页面预算 8 个/空间**：每轮脚本结束必须 `page.close()`（用户已立全局规则）；ASC 重页
  容易崩导致标签"自动关闭"，重要流程单脚本原子化跑完

## 一、这是什么项目

Deeplog——iOS 极简长期投入追踪（deliberate practice timer），海外市场，iOS 17+。
Swift 6 + SwiftUI + SwiftData/CloudKit + StoreKit 2 + WidgetKit + ActivityKit。
产品/技术基线：`docs/PROJECT_BRIEF.md`（唯一事实源）。设计规格：`docs/superpowers/specs/`。

### Phase 2 已落码（1.1 素材，CI 全绿 b10e6ed）
- **分享海报**：SharePosterView（主题化海报卡 600×800@3x，ShareLink + 存相册）；
  入口 = 项目详情页工具栏分享按钮
- **Shortcuts/App Intents**：StartPractice / FinishSession / PracticeToday 三意图 +
  项目实体查询 + Siri 短语；Intent 自建 SwiftDataRepository 实例（独立于 AppModel）
- **Widget Extension 正式进构建**：project.yml app-extension target（CI 全量 xcodegen 支持，
  类型名带连字符！）；@main WidgetBundle = 桌面小组件 + **Deep Mode Live Activity**
  （锁屏 + 灵动岛，Text(timerInterval:) 自走秒，Deep Mode 倒计时/中断态如实显示）
- AppModel 五处会话状态转移挂钩 LiveActivityController；NSSupportsLiveActivities 已声明
- 注意：本机精简版 xcodegen 仍不支持 app-extension——工程再生成只能在 CI 或装全量版

## 二、关键资源与凭据

| 资源 | 值 / 位置 |
|------|----------|
| 仓库 | `github.com/Rocktier/deeplog`（master） |
| Apple Team ID | `7384875SK5`（个人账号，党磊；ASC 登录 danglei328@163.com / 17534106866） |
| Bundle ID | `com.rocktier.deeplog`（资源 id TMJ97JM9V6，已启用 ICLOUD + APP_GROUPS + IN_APP_PURCHASE） |
| App 记录 | 「Deeplog - Practice Timer」，ASC App ID `6840284722`（**名字 Deeplog 全局被占**） |
| iCloud 容器 | `iCloud.com.rocktier.deeplog`（已创建并分配） |
| App Group | `group.com.rocktier.deeplog`（已分配 ✓） |
| IAP | Non-Consumable `com.rocktier.deeplog.pro`，$6.99，销售 174/175（**剔除中国大陆**）。审核截图**未传** |
| ASC API Key | GitHub Secrets 四项：`ASC_KEY_ID`(`72YZB3ALG2`) / `ASC_ISSUER_ID` / `ASC_PRIVATE_KEY` / `ASC_TEAM_ID` |
| ASC 登录态 | 在 Windows Ego Lite profile 里（本会话已登录）；**不跨机器**，新机器需重新登录 |
| TestFlight | Internal Testers 群组已建（测试员 danglei328@163.com 已加，自动分发开启） |

## 三、当前状态（接手第一件事）

**Release 管线已打通且稳定**（两次全绿：build 1 `46159485953`、build 2 `46162364910`）。
Archive → Export(`destination=upload`) → 直传 ASC，全程自动化。

- **build 1.0 (1)**：已被 build 2 取代；卡在「缺出口合规证明」（见下），**无视它即可**（ASC 不能删 build）
- **build 1.0 (2)**：已上传（commit 7c6ba66），**带 `ITSAppUsesNonExemptEncryption=false` 自动合规**；
  截至本卡更新仍在 ASC 处理中 → 处理完自动进 Internal Testers 组（自动分发已开启）
- **出口合规**：ASC 手动问卷选「标准加密 + 法国分发=是」会触发**法国文书上传**（重）；正确解法是
  Info.plist 声明豁免（已做），后续 build 全自动合规

### ASC 元数据（已填，提交前均可改；产品页 = 分发 tab 版本 1.0）
| 字段 | 已填值 |
|------|--------|
| 名称 | Deeplog - Practice Timer |
| 副标题 | Willpower. Practice. Progress. |
| 推广文本/描述/关键词 | 版本 B（意志力主线）——初稿见用户桌面 `deeplog-appstore-copy.md`（待 Grok 优化） |
| 版权 | © 2026 Rocktier（占位） |
| 隐私政策 URL | **专用页已上线**：https://rocktier.com/privacy/deeplog（2026-11-29 验证 200）；`SettingsView.swift:17` 已切到专用页 ✅；**仅剩 ASC「Privacy Policy URL」字段**待切到该地址 |
| 隐私标签 | 未收集数据（CloudKit 私有库按 Apple 定义不算收集）✅ |

### CI 截图链（9 连修 + 1 清尾，全记录见 progress.md）：workflow_dispatch / pipefail / iPhone 17
destination / only-testing 路径 / simctl 显式建模拟器 / 设备类型 identifier 提取 / jq 只筛 iOS runtime /
DeeplogUITests 补 GENERATE_INFOPLIST_FILE / **TEST_RUNNER_ 前缀变量必须放命令前**（放参数尾会被当
构建设置）+ /tmp/deeplog-shots 兜底拷贝 + 去重 Upload 步骤（同名 artifact 409）。
**管线已通**：run `46165504075` 产出 artifact `appstore-screenshots`（6 图，2027-02-26 到期，
`gh run download 46165504075 -n appstore-screenshots`）。

### 截图链：已封版（run 46221514624 / 5258d74，走查 v3）
- 10 图全出 + 08 零残留 + 按钮 HIG 尺寸（主 CTA 50pt/双联 44pt/胶囊 36pt/色点 44pt 命中区）
- 断链真因（run6/7）：Discard 后异步删除未落盘就 terminate → 会话复活。v3 规则：
  破坏性操作后等状态锚点（Home 出现 Start=已落盘）、键盘滑词教学浮层每次唤起都可能
  重弹（先点 Continue）、03-06 连续链、链断软失败保 tab 走查
- 热力图对标 GitHub 贡献图：尾列幽灵格补齐当前周（primary.opacity(0.05)）
- **合规注意**：ci.yml 已切 iPhone 17 Pro Max（6.9" 1320×2868，ASC 只收 6.9"/6.5"）；
  需重 dispatch 一次出上架尺寸套装，旧 6.3" 图勿传 ASC
- App Store 文案定稿 + 隐私政策全文在用户桌面（deeplog-appstore-copy.md /
  deeplog-privacy-policy.md）；**隐私页已贴站**：全文（docs/asc/privacy-policy.md）转成
  rocktier.com/privacy/deeplog，家族页 /privacy 已加反向链接，sitemap 已收录；
  `SettingsView:17` privacyURL 已切到专用页 ✅；
  **剩余待办**：ASC「Privacy Policy URL」字段切到 `https://rocktier.com/privacy/deeplog`

## 四、环境约束（本机 ≠ 新机器）

- **Windows（F:\iOS\DeepLog）**：无 Swift 工具链，一切构建/测试靠 GitHub Actions；git 代理
  socks5://127.0.0.1:1080 已写进仓库本地 config
- 原开发机（M1 MBP，仅 CLT）可用：`swift run --package-path Packages/DeeplogCore CoreTests`（25 绿）/
  `swift run --package-path Packages/DeeplogData DataTests`（26 绿）
- **ASC + Ego Lite 使用经验**（本会话实测）：
  - 页面偶尔只渲染 canvas 空壳 → **reload 一次**就好
  - DOM ref 极易失效 → 每次点击前**现场重新 snapshot**，别跨脚本复用 ref
  - 无 aria-label 的按钮快照格式是 `button [ref=N]\n text "文字"`，要用多行正则匹配
  - SPA 导航别等 `load`（永远到不了），用 `domcontentloaded` + 长等待
- 工程再生成：`xcodegen generate --spec project.yml`（精简版不支持 Widget target；CI brew 装的是
  全量版，理论上可加 app_extension，未试）
- 前瞻：2027-04 起 ASC 要求 iOS 27 SDK → 届时 release.yml runner 改 `xcode-27` 标签

## 五、提审素材与 ASC 操作指引（下个 Agent 照此执行）

**全部素材已入仓 `docs/asc/`，无需任何本机文件：**

| 文件 | 用途 |
|------|------|
| `docs/asc/appstore-copy.md` | ASC 版本 1.0 五字段 + 审核备注（Notes 照抄）+ 审核联系信息 + 年龄分级 4+ + 字段速查 |
| `docs/asc/privacy-policy.md` | 隐私政策全文（贴站 `rocktier.com/privacy/deeplog` 用，markdown 转 HTML） |

**ASC 操作步骤**（登录 danglei328@163.com；ASC 登录态不跨机器）：
1. **贴站**：privacy-policy.md 上线到 `rocktier.com/privacy/deeplog`（需要站点仓库权限——用户做）；
   家族页 /privacy 加一行导航链接
2. **切 URL 两处**：ASC 隐私政策 URL 字段 + `SettingsView.swift:17`（改完跑 release.yml 出新 build）
3. **版本 1.0 页**：挂 build（现有 build 2 可用，或跑 release.yml 出 build 3）→ What's New 填
   `Initial release.` → 审核联系信息（appstore-copy.md 速查区照抄）→ 支持网址
   `https://www.rocktier.com` → 年龄分级 4+
4. **文案五字段**：appstore-copy.md 照抄（Name/Subtitle/Promo/Description/Keywords/版权）
5. **截图上传**：`gh run download 46229244130 -n appstore-screenshots`（**定稿版**，11 屏
   iPhone 17 Pro Max 1320×2868——ASC 只收 6.9"/6.5"，**勿用更早 run 的图**）；
   App Store 截图位传 01/02/03/05/07/09，IAP 审核截图传 `11-paywall.png`
6. **提审**：App + IAP 一起提交（首个非消耗 IAP 必须随版本）——**顺序见「三-A / 提审顺序陷阱」，先 IAP 后版本，颠倒会卡在空壳弹窗**

### 未决小项（用户侧）
- TestFlight 真机装机验证（清单见 README「真机验证清单」）
- 动效：End sheet odometer 已落码；长按 Start 方案已按第一性否决（勿再议）

### 原五节事项状态（全部已解决或并入上表）
截图链**定稿 run 46229244130**（11 屏含 paywall，零残留，合规尺寸）。连修八轮的坑全在
memory：走查锚点规则、trialing bypass（新装=试用中=免费限制全 bypass，付费墙需
`-uiTestTrialExpired` 注入过期试用）、typeText 焦点丢失禁 `\n` 兜底、List 行 hittable 语义。
TestFlight 装机（用户侧）、动效（odometer 已落码，长按方案否决）、Widget（1.1）。
旧「桌面文件」已废弃：素材一律以 `docs/asc/` 仓库版为准。

## 六、关键命令速查

```bash
# 触发发布
gh workflow run release.yml --repo Rocktier/deeplog
# widget 签名链路体检（只 archive 不导出，build 99）
gh workflow run archive-check.yml --repo Rocktier/deeplog
# 看失败真错（工作流已开 pipefail）
gh run view <run-id> --log-failed
# 纯 Swift 测试
swift run --package-path Packages/DeeplogCore CoreTests
swift run --package-path Packages/DeeplogData DataTests
# 付费墙点击 UI 测试（要模拟器；本机无 Xcode 就跑 CI 的 storekit-test job）
xcodebuild test -project Deeplog.xcodeproj -scheme DeeplogApp \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:DeeplogUITests/PaywallTapUITests
# 工程生成（改 project.yml 后必跑）
xcodegen generate --spec project.yml
# 推送（网络不稳时）
git -c http.version=HTTP/1.1 push origin master
# Logo/动效重渲染（改参数后）
swift scripts/make_icon_final.swift Sources/DeeplogApp/Assets.xcassets/AppIcon.appiconset
swift scripts/make_motion_previews.swift docs/design/motion
```

## 七、重要设计决策索引（防重新讨论）

- 商店名「Deeplog - Practice Timer」（Deeplog 被占）；设备名仍 Deeplog
- 8 款 iPhone 配色主题（诗意命名 Blue Hour/Nocturne/Eclipse/Golden Hour/Sage/Dawn/Lamplight/First Blush），默认 Blue Hour；主题 id 稳定勿改
- 会话 focus + note 双层（Ericsson）；Deep Mode 无暂停、离开即中断如实记录；无 streak 羞辱、无徽章墙、无番茄钟
- Home 最近记录 = 一行 caption（Ive 减法）；进度环文字组自动居中
- 分享海报 Phase 2，定调 record for yourself；永远不做 streak
