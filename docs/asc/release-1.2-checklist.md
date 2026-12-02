# Deeplog 1.2 提审清单

> 生成于 2026-12-03。代码 HEAD `87491e0`（CI 验证点，`46919795891` 全绿）。
> 1.1 已 `READY_FOR_SALE`，IAP `APPROVED`。1.2 是功能版本，主打桌面组件。

---

## 阶段 0：提交前核对

| 项 | 值 | 状态 |
|---|---|---|
| `CFBundleShortVersionString` | `1.2` | ✅ 已改（`project.yml:71`） |
| `CFBundleVersion`（build） | **5** | ⬜ ASC 现有 build 1–4（1.1 用 4），1.2 必须从 5 起 |
| 代码 CI | `87491e0` 全绿：单元 13 + 渲染 2 + UI 1，0 skip | ✅ |
| 组件渲染图 | `docs/widget-renders/round2/` 四张已肉眼确认 | ✅ |
| Widget 签名链路 | `archive-check` 验过扩展 profile 带 `application-groups` | ✅ |
| IAP | `com.rocktier.deeplog.pro` 已 `APPROVED`，随版本自动关联 | ✅ |
| 截图中含组件 | **没有** | ❌ 见阶段 2 的缺口说明 |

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

### 缺口：截图里没有桌面组件

1.2 的主打是组件，但现有 11 张截图全是 App 内界面（Onboarding→Home→Timer→Deep Mode→Projects→Insights），**没有一张能看到组件**。审核员和用户都看不出这个版本新增了什么。

三个选项：

| 方案 | 做法 | 代价 |
|---|---|---|
| **A. 真机补拍**（最真实） | 真机装 1.2，长按桌面加组件，截 6.9" 屏 | 要等设备 |
| **B. 用渲染图合成** | 拿 `docs/widget-renders/round2/` 的 PNG 贴到桌面壁纸上，出 1320×2868 | 今天能出；组件内容是真实渲染，但壁纸是合成的，需自建 |
| **C. 先不发截图** | 只写 What's New，截图沿用 1.1 | 零成本；转化与审核理解都吃亏 |

**建议先走 B 把 1.2 发出去**，真机到位后换成 A。B 的关键是别造假：组件内容必须是 `ImageRenderer` 真实渲出来的那一份，不能手画一个更好看的版。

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
