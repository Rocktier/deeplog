# Deeplog 1.5 提审清单

> 创建于 2026-12-07。1.5 的核心是「更顺手 + 更全球化」：补录与微调会话、时长改自然格式
> （`2h 12m`）、3 天试用改为按需开启、语种从 6 扩到 9（新增西语 / 巴西葡语 / 法语），
> 并把商店宣传图换成 9 语可复用的「暖纸白」版式。
> 本清单按 `HANDOFF.md` Dispatch A 的五步执行，每步留证据再进下一步。
>
> **1.4 已于 2026-12-07 过审 `READY_FOR_SALE`**（`1.4 | build 7`，`asc-status.yml` run `47777642443`）。

---

## 阶段 0：提交前核对

| 项 | 值 | 状态 |
|---|---|---|
| `CFBundleShortVersionString` | `1.5` | ✅ 已改（`project.yml:85`） |
| `CFBundleVersion`（build） | **8** | ⏳ 待上传（`release.yml -f build_number=8`） |
| 1.5 内容 | Card A（9 语）+ Card D（宣传图流水线）+ Card B（补录/微调）+ Card C（包级 macOS 核查）+ Card E（时长/文案/试用/ASO v3） | ✅ 已合入 `f3ff44d` |
| 单测 | CoreTests **107 passed**；`testManualSessionEntryReachesFormAndSubmits` 通过 | ✅ `47795732635`（`test-and-build`） |
| 语言覆盖 | **9 语**（`en` / `zh-Hans` / `zh-Hant` / `ja` / `ko` / `de` / `es` / `pt-BR` / `fr`），288 词条/语 | ✅ |
| `sync_localizations.py --check` | 9 种语言 288 条一致 | ✅ CI「Check localization tables match the catalog」通过 |
| 截图走查 | `es` / `pt-BR` / `fr` 各 5 张本地化走查，逐张肉眼确认无裁切 | ✅ （`47659524900` / `47661449468` / `47663319145`） |
| IAP `com.rocktier.deeplog.pro` | `APPROVED`（$6.99，174/175 区） | ✅ 无需改动 |
| 商店截图 | ASO v3 暖纸白 10 张 1320×2868（6.9" 槽位） | ✅ 本地就绪 |

---

## 阶段 1：打包上传 build 8

```bash
gh workflow run release.yml --repo Rocktier/deeplog -f build_number=8
```

核实日志三件事（同 1.4）：

1. `scripts/prune_api_dev_certs.py` 只清最旧的 `Created via API` 开发证，个人证书 / DISTRIBUTION / DEVELOPER_ID 不动；
2. `** ARCHIVE SUCCEEDED **`；
3. `Upload succeeded` + `** EXPORT SUCCEEDED **`。

上传后：

```bash
gh workflow run asc-status.yml --repo Rocktier/deeplog
# 期望：build 8 | VALID | expired=False
```

**实测**：⏳ 待填（`release.yml -f build_number=8`）

---

## 阶段 2：ASC 建 1.5 版本页、9 语元数据与 ASO v3 宣传图

入口：`https://appstoreconnect.apple.com/apps/6840284722/distribution` →「添加 iOS App」建 `1.5`。
浏览器操作一律走 `ego-browser`；登录态过期就 handOff 请用户登录 + 2FA，绝不硬绕。

### 主语言 `en-US`

- **What's New**：照抄 `docs/asc/appstore-copy-i18n.md` 的 `### en-US（基线）` 段（1.5 段）。
- **构建版本**：`build 8`
- **发布方式**：`自动发布此版本（AFTER_APPROVAL）`
- 保留现有评分与年龄分级。

### 九个本地化语言

`zh-Hans` / `zh-Hant` / `ja` / `ko` / `de` 沿用 1.4 已填内容，只换 **What's New**（1.5 段）；
`es-ES` / `pt-BR` / `fr-FR` 为新增语种，**六字段全填**：
App Name / Subtitle / Promotional Text / Description / Keywords / What's New，
逐语言从 `docs/asc/appstore-copy-i18n.md` 复制。

### 商店截图（本轮重点）

替换 6.9"（1320×2868，「带灵动岛的 iPhone（大显示屏）」）槽位里的 10 张图为
`/Users/danglei/Downloads/deeplog-v1.5-aso-v3/` 的 ASO v3 暖纸白成品：

```
annotated-01-onboarding-value.png
annotated-02-home.png
annotated-03-timer.png
annotated-07-projects.png
annotated-08-project-detail.png
annotated-09-insights.png
annotated-10-settings.png
annotated-11-paywall.png
annotated-15-completion.png
annotated-16-completion-share.png
```

10 张全部 1320×2868，单槽位上限正好 10 张。上传顺序即展示顺序，按下单顺序传。

### 提交

「保存」→「添加以供审核」→ 抽屉确认 `iOS App 1.5 (8)` →「提交以供审核」。
结束后脚本 `await task.finish({ keep: [] })` 关闭任务空间。

**执行记录**：⏳ 待填

### 文案实测（本轮待跑）

| 字段 | 上限 | 1.5 实测范围 |
|---|---|---|
| App Name | 30 | 待填 |
| Subtitle | 30 | 待填 |
| Promotional Text | 170 | 待填 |
| Keywords | 100 | 待填 |
| What's New | 4000 | 156–442（9 语，最长法语 442） |

---

## 阶段 3：提交后核验

```bash
gh workflow run asc-status.yml --repo Rocktier/deeplog
```

期望：

- `1.5 | IOS | WAITING_FOR_REVIEW | releaseType=AFTER_APPROVAL`
- `1.4 | IOS | READY_FOR_SALE`（新版本过审后才会替换）
- `build 8 | VALID | expired=False`
- `com.rocktier.deeplog.pro | APPROVED`

**实测**：⏳ 待填（`asc-status.yml`）

---

## 1.5 内容清单（写 What's New 与回滚判断时用）

| 卡 | 内容 | 合并提交 |
|---|---|---|
| Card A | 扩语 `es` / `pt-BR` / `fr`（275 → 287 词条，9 语齐备）+ 商店文案 | `43dbccf`（PR #8） |
| Card D | 多语言宣传图合成流水线（标题条自适应、CJK 字体回退、示范套图） | `43dbccf`（PR #8） |
| Card B | 补录加焦点校验 + 历史会话微调与删除（12 词条 × 9 语，287 词条） | `ea6b4ef`（PR #12） |
| Card C | `DeeplogCore` / `DeeplogData` 包级 macOS 兼容核查（早已 `.macOS(.v14)`、零 UIKit，无改动） | 核实结论 |
| Card E | 时长 `Xh Ym` + 英文文案润色 + 按需 3 天试用 + ASO v3 批处理（288 词条） | `f3ff44d`（PR #13） |

---

## 提交前提醒

1. **德语 What's New 全文统一 `Sie`**（1.5 德文段已按 Sie 写）。
2. **推广文案别踩红线**：不写「锁住手机」，不写 streak / 徽章 / 排行榜 / 彩带 / 番茄钟，
   不写「限时」「最后一次」。
3. **试用描述要准确**：1.5 是「首个项目不限、之后按需开启 3 天试用」，
   不要写成「所有功能免费 3 天」或「限时优惠」。
4. **截图槽位**：1320×2868 只能进「带灵动岛的 iPhone（大显示屏）」一格，单槽位上限 10 张。
5. **What's New 只写用户感知得到的变化**：`leftAppAt` 清理、快照同步这类内部改动不写。
6. **真机待验（1.5 上线后）**：Card 4 转场开合手感、浅↔深主题零白闪、德/西/法长词真机裁切、
   CloudKit 双设备同步、StoreKit 真实沙盒购买与恢复。
