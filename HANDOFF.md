# HANDOFF · 接手卡

> 新机器 / 新会话冷启动接手用。读完本卡即可继续工作，无需翻全部历史。
> 更新于 2026-11-28 深夜（Windows 接手会话结束时）。git HEAD：`c2f99a5` 及之后。

## 一、这是什么项目

Deeplog——iOS 极简长期投入追踪（deliberate practice timer），海外市场，iOS 17+。
Swift 6 + SwiftUI + SwiftData/CloudKit + StoreKit 2 + WidgetKit。
产品/技术基线：`docs/PROJECT_BRIEF.md`（唯一事实源）。设计规格：`docs/superpowers/specs/`。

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
| 隐私政策 URL | https://www.rocktier.com/privacy（**占位！提审前必须确认页面真实存在**） |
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
  deeplog-privacy-policy.md）；隐私页待贴站（/privacy/deeplog），上线后
  SettingsView:17 privacyURL + ASC 字段同步切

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

## 五、未决事项（接手者/用户处理）

1. **TestFlight 装机**：build 2 处理完成后，iPhone 装 TestFlight App 用 danglei328@163.com 接受邀请
   → 真机验证（清单见 README「真机验证清单」）
2. **截图产物**：artifact 已到手（run `46165504075`，见「截图质量现状」）；**真活 = 修走查后半段
   黑屏**（waitForExistence 替换 sleep）→ 重跑产出全套 10 图 → App Store 截图 + IAP 审核截图
3. **版本 1.0 挂 build**：版本页「添加构建版本」选 build 2 → 挂上后 **What's New 字段才会出现**（填
   `Initial release.`）；还需补：审核联系信息（联系人/电话/邮箱）、支持网址、年龄分级问卷
4. **文案定稿**：用户桌面 `deeplog-appstore-copy.md` 交 Grok 优化（意志力主线），定稿后替换 ASC 字段
5. **IAP 审核截图**：截图 artifact 里的付费墙截图传到 IAP 审核信息
6. **提交审核**：App + IAP 一起提交（首个非消耗 IAP 必须随版本提交）——**提审前必须用户点头**
7. **动效 GIF**：odometer / hold-to-start 两图（docs/design/motion/）用户尚未拍板；落码后进
   EndSheetView / DeepModeSheet
8. **Widget**：1.0 不带（文案已刻意不提）；1.1 补 app_extension target

## 六、关键命令速查

```bash
# 触发发布
gh workflow run release.yml --repo Rocktier/deeplog
# 看失败真错（工作流已开 pipefail）
gh run view <run-id> --log-failed
# 纯 Swift 测试
swift run --package-path Packages/DeeplogCore CoreTests
swift run --package-path Packages/DeeplogData DataTests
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
