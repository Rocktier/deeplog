# Deeplog 1.3 提审清单

> 创建于 2026-12-05。基于 `93b6c4e` 全量 5-job CI 绿灯（run `47481653577`）切入发版。
> 上一版本 1.2 已 `READY_FOR_SALE`，build 已用到 5，1.3 从 **build 6** 起。

---

## 阶段 0：提交前核对

| 项 | 值 | 状态 |
|---|---|---|
| `CFBundleShortVersionString` | `1.3` | ✅ 已改（`project.yml:71`） |
| `CFBundleVersion`（build） | **6** | ⬜ ASC 现有 build 1–5（1.2 用 5），1.3 从 6 起 |
| 基线 CI | `47481653577` 5-job 全绿（Core 96 / Data 84 / StoreKit 23 / UI 3 / Live 3 / Widget 编译 / 截图走查） | ✅ |
| 版本号改动后 CI | `project.yml` 修改后重跑验证工程生成与编译/测试 | ⬜ |
| IAP | `com.rocktier.deeplog.pro` 已 `APPROVED` | ✅ |
| 商店截图 | 沿用 1.2 已上传的 10 张 1320×2868（6.9" 大屏槽位） | ✅ |

---

## 阶段 1：打包上传

```bash
gh workflow run release.yml --repo Rocktier/deeplog -f build_number=6
```

- `release.yml` 在 `macos-26` runner 执行 archive → export → `destination=upload` 直传 ASC。
- 上传后通过 `gh workflow run asc-status.yml --repo Rocktier/deeplog` 确认 `build 6 | VALID`。

---

## 阶段 2：ASC 建版本页与元数据

1. App Store Connect → Deeplog → **+ 版本 1.3**
2. **构建版本**：选择 `build 6`
3. **What's New**：照抄 `docs/asc/appstore-copy.md` 的 1.3 段（en-US 主语言；若已有简中本地化填 zh-Hans）
4. **发布方式**：沿用 `AFTER_APPROVAL`
5. **截图**：继承 1.2 的 10 张 6.9" 图；如后续补充新图，注意每槽位上限 10 张且仅传 1320×2868 至「带灵动岛的 iPhone（大显示屏）」
6. **提交前提醒**：1.3 引入了 App Group 共享库迁库逻辑（含失败退回旧库），若条件允许建议先通过 TestFlight 真机安装覆盖 1.2 验一眼旧数据承接与 CloudKit 同步。
