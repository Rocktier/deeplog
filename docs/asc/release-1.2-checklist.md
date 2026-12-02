# Deeplog 1.2 提审清单

> 生成于 2026-12-03。版本号改成 1.2 后由 CI `46929758562` 全量复验通过
> （`test-and-build` / `widget-compile` / `storekit-test` 全绿）。
> 1.1 已 `READY_FOR_SALE`，IAP `APPROVED`。1.2 是功能版本，主打桌面组件。

---

## 阶段 0：提交前核对

| 项 | 值 | 状态 |
|---|---|---|
| `CFBundleShortVersionString` | `1.2` | ✅ 已改（`project.yml:71`） |
| `CFBundleVersion`（build） | **5** | ⬜ ASC 现有 build 1–4（1.1 用 4），1.2 必须从 5 起 |
| 代码 CI | 改版本号后 `46929758562` 三 job 全绿；此前 `87491e0` 的 15 单测 + 1 UI，0 skip | ✅ |
| 组件渲染图 | `docs/widget-renders/round2/` 四张已肉眼确认 | ✅ |
| Widget 签名链路 | `archive-check` 验过扩展 profile 带 `application-groups` | ✅ |
| IAP | `com.rocktier.deeplog.pro` 已 `APPROVED`，随版本自动关联 | ✅ |
| 截图中含组件 | `docs/asc/screenshots/12-widgets-annotated-demo.png` 示范完成 | ⏳ 全套 10 张待做 |

改版本号之后要跑一次 CI 再上传——`project.yml` 变了，必须确认 XcodeGen 仍能生成且编译通过。

---

## 阶段 1：打包上传

```bash
gh workflow run release.yml -f build_number=5
```

- `release.yml` 会 archive → 导出 → `destination=upload` 直传 ASC（TestFlight）
- runner 必须 `macos-26`（ASC 要求 iOS 26 SDK）
- build 号必须递增：ASC 对同一 App 全局判重，用过的号不能复用
- 上传后等处理完成（几分钟到二十分钟），用阶段 4 的命令确认 `VALID`

如果上传失败在签名环节，先看 `archive-check.yml` 是否仍绿——它只 archive 不导出，能分清是 archive 还是导出/上传的问题。

---

## 阶段 2：ASC 填元数据

在 App Store Connect → Deeplog → **1.2 版本页**（版本页不存在就先「+ 版本」建 1.2）：

1. **构建版本**：选 build 5（处理完成后才出现）
2. **What's New**：照抄 `docs/asc/appstore-copy.md` 的 1.2 段
   - en-US 那段是主语言
   - zh-Hans 那段只在 ASC 已建简中本地化时填
3. **Promotional Text**：已改成组件主打（该字段免审，可随时改）
4. **截图**：见下方缺口
5. **审核备注**：1.1 那段仍适用，建议补一句组件说明（见下）

### 截图：方案已改为「全套带注释宣传图」（2026-12-03 用户拍板）

> **状态：只完成 1 张组件示范，其余 10 张待做。** 明天接着做，见下方待办。
>
> 原方案 B（一张纯组件展示图 + 11 张裸截图）已废弃。用户判断带注释的宣传图更吸引人，
> 也是 App Store 效率类应用的主流做法（Notion / Things / Bear 都是）。全套 11 张都改成
> 真实界面 + 注释引线 + 特性文案。

**合规红线（必须守住）**：

- **底图必须真实**——ImageRenderer 渲的组件图、CI 跑的模拟器截图都算；不能手画界面
- **注释、标题、引线、高亮属于营销包装，允许**——Apple 不限制
- **不能画 App 里不存在的界面，不能用注释暗示不存在的功能**——这是被拒的通常原因

示范图 `docs/asc/screenshots/12-widgets-annotated-demo.png`（1320×2868）由
`scripts/compose-annotated-shot.swift` 生成，四句注释（Today's hours / Start a session /
Progress ring / Recent sessions）全是 1.2 真有的功能。第一版注释压在组件上，已改成全放外侧。

**明天待办**：

1. 等 `46933384742` 的 `screenshots` job 跑完，下载 `appstore-screenshots` artifact（当前代码真迹）
2. 逐张写特性文案与引线位置，复用 `compose-annotated-shot.swift` 的绘制函数
3. 逐张看图走查：无遮挡、无裁切、文字可读、注释不暗示不存在的功能
4. 全套完成再上传 ASC

1.2 的主打是组件，但现有 11 张截图全是 App 内界面，**没有一张能看到组件**。审核员和用户都看不出这个版本新增了什么。

已生成 `docs/asc/screenshots/12-widgets.png`（1320×2868），由 `scripts/compose-widget-shot.swift` 合成：

- 组件内容来自 `docs/widget-renders/round2/`，是 `ImageRenderer` 走线上同一份 `WidgetEntryView` 渲出来的，**没有手画或美化**
- 背景渐变与标题文案是营销版式，不是伪造桌面（不放壁纸、Dock、其他 App 图标——那些都是假的，也不符合产品调性）
- 版式：标题 → 中 → 大 → 小，三张 1:1 原尺寸（3x），圆角 66px 带投影

**放在第 2 张**，首图仍用 `02-home`（App 主界面当主视觉，组件作功能补充，是 App Store 的常见排法）。

**11 张主截图不在仓库里**，由 `ci.yml` 的 `screenshots` job（`workflow_dispatch` 手动触发）跑出来，
产物名 `appstore-screenshots`。上次成功产物在 run `46829870142`，但那之后又改了完成态/海报/大字号，
所以用当前代码重跑了一次（`46931073433`）。提审前把该 run 的 `appstore-screenshots` 下载下来，
再加上仓库里的 `12-widgets.png`，按 ASC 要求补齐 6.9" 那一组。

已知不足，等真机到位后换掉：
1. **中号与大号组件内部空白偏多**（就是待补的那两处）。合成图把这个放大了，但改图不改产品等于掩盖，所以照实呈现。
2. 真机截图会带状态栏、桌面壁纸、圆角裁切的真实效果，比合成图可信。
3. 大号卡片的 RECENT 与柱状图之间空了约 250px，这是 `Spacer` 吃掉的剩余空间。

换图时只要重跑同一条命令，或直接替换 PNG：

```bash
swift scripts/compose-widget-shot.swift docs/widget-renders/round2 docs/asc/screenshots/12-widgets.png
```

### 审核备注补充建议

在 1.1 那段后面加：

```
- New in 1.2: Home Screen widgets (small / medium / large) read the same local data as
  the app and follow the app's theme. The widget's Start button opens the app via the
  deeplog:// URL scheme. No additional permission is required.
```

---

## 阶段 3：提交审核

- 发布方式沿用 `AFTER_APPROVAL`（过审自动上线，无需手动点发布）
- 「此版本有什么新内容」必须填，否则不能提交
- 提交后 IAP 会自动跟着走（已 APPROVED，不需要重新提）

---

## 阶段 4：提交后核对

```bash
gh workflow run asc-status.yml
# 等它跑完（ubuntu runner，约 1 分钟）
gh run list --workflow=asc-status.yml --limit 1
```

看到这三行就说明进入队列了：

```
1.2 | IOS | WAITING_FOR_REVIEW
build 5 | VALID
com.rocktier.deeplog.pro | ... | APPROVED
```

状态推进依次是 `WAITING_FOR_REVIEW` → `IN_REVIEW` → `PENDING_DEVELOPER_RELEASE`（若是自动发布则直接 `READY_FOR_SALE`）。

---

## 已知风险

1. **`macos-26` runner 排队**：实测最长等 22 分钟，`storekit-test` 单 job 约 10 分钟。上传前先确认没有别的 run 在抢槽位。
2. **纯文档提交也会触发全量 CI**：`ci.yml` 没配 `paths-ignore`，改个 md 也要排一次队。发版期间最好别夹文档提交。
3. **真机四项沙盒未验**：购买解锁、卸载重装、试用到期、退款撤销，判定层已机器化，但「StoreKit 真给不给」没验过。1.1 线上已有真实用户，出问题影响面比 1.0 大——如果能在提审前借到一台设备跑一遍，值得。
4. **组件桌面合成未验**：圆角裁切、壁纸叠色、iOS 尺寸微调、灵动岛，都只有真机能看。1.2 主打组件，这块属于「发了才知道」，风险偏高。

---

## 一页版（照着做）

```bash
# 1. 上传 build 5
gh workflow run release.yml -f build_number=5

# 2. 等处理完，确认 VALID
gh workflow run asc-status.yml && sleep 90 && gh run view --workflow=asc-status.yml --log | grep -E "1\.2|build 5"

# 3. ASC 网页：建 1.2 版本 → 选 build 5 → 贴 What's New → 处理截图 → 提交审核

# 4. 核对状态
gh workflow run asc-status.yml
```
