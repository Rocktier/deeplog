# HANDOFF · 接手卡

> 新机器 / 新会话冷启动接手用。读完本卡即可继续工作，无需翻全部历史。
> 更新于 2026-11-28。git HEAD：`65da3b3`（+ 本卡与 workflow 修复提交）。

## 一、这是什么项目

Deeplog——iOS 极简长期投入追踪（deliberate practice timer），海外市场，iOS 17+。
Swift 6 + SwiftUI + SwiftData/CloudKit + StoreKit 2 + WidgetKit。
产品/技术基线：`docs/PROJECT_BRIEF.md`（唯一事实源）。设计规格：`docs/superpowers/specs/`。

## 二、关键资源与凭据

| 资源 | 值 / 位置 |
|------|----------|
| 仓库 | `github.com/Rocktier/deeplog`（master） |
| Apple Team ID | `7384875SK5`（个人账号，党磊） |
| Bundle ID | `com.rocktier.deeplog`（资源 id TMJ97JM9V6，已启用 ICLOUD + APP_GROUPS + IN_APP_PURCHASE） |
| App 记录 | 「Deeplog - Practice Timer」，ASC App ID `6840284722`（**名字 Deeplog 全局被占**，占名失败） |
| iCloud 容器 | `iCloud.com.rocktier.deeplog`（已创建并分配） |
| App Group | `group.com.rocktier.deeplog`（用户已在 portal 分配 ✓） |
| IAP | Non-Consumable `com.rocktier.deeplog.pro`，$6.99（美国基准，172 地区），en-US 本地化，销售 174/175（**剔除中国大陆**）。审核截图**未传** |
| ASC API Key | GitHub Secrets 四项：`ASC_KEY_ID`(`72YZB3ALG2`) / `ASC_ISSUER_ID` / `ASC_PRIVATE_KEY` / `ASC_TEAM_ID`——**CI 用，本机不需要** |
| 本机 .p8（仅本机 API 调试用） | `~/.private_keys/AuthKey_72YZB3ALG2.p8`（JWT：ES256 DER→raw r‖s，见 findings.md） |
| ASC 登录态 | 在本机 Ego 浏览器 profile 里，**不跨机器**；新机器需重新登录 |
| TestFlight | 等 Release 管线首个成功 run |

## 三、当前状态（接手第一件事）

**Release run `46155220488` = 失败**，原因已定位：Export 成功但 ipa 文件名是
`DeeplogApp.ipa`（PRODUCT_NAME = target 名），工作流上传步骤写死 `Deeplog.ipa` 找不到。
**修复已在本地（workflow 动态定位 ipa），随本卡一起提交推送。**

接手动作（按序）：
1. `git pull` 确认 HEAD ≥ 本卡提交
2. `gh workflow run release.yml --repo Rocktier/deeplog` 触发 Release
3. `gh run watch <run-id> --exit-status` 看结果：
   - 成功 → TestFlight 处理约 10 分钟 → ASC 后台给内部测试组装机
   - 失败 → `gh run view <run-id> --log-failed` 拿错误（pipefail 已开，真错会现形）
4. 曾见错误池（已修，复现概率低）：能力缺失 / SwiftPM 默认 iOS 12 / frame 重载混用 / 漏 import / try / onMove 类型 / lastError 写权限 / ipa 文件名

## 四、环境约束（本机 ≠ 新机器）

- 本机（2020 M1 MBP）：**无完整 Xcode**，仅 CLT。可跑纯 Swift 测试与部分 typecheck；iOS 编译全靠 CI
- 推送网络不稳：用 `git -c http.version=HTTP/1.1 push`，失败重试（今天多次闪断）
- ASC 新版页面在 Ego 浏览器 canvas 不渲染；开发者后台 Identifiers 页正常
- 测试命令：`swift run --package-path Packages/DeeplogCore CoreTests`（25 绿）/
  `swift run --package-path Packages/DeeplogData DataTests`（26 绿）
- 工程再生成：`xcodegen generate --spec project.yml`（2.46 精简版**不支持 Widget target**——Widget 源码在 `Sources/DeeplogWidget/`，需 Xcode 手动加）

## 五、未决事项（需用户或接手者处理）

1. **TestFlight 包**：Release 首个成功后装包真机验证（清单见 README「真机验证清单」）
2. **IAP 审核截图**：触发 `ci.yml` 的 screenshots job（workflow_dispatch）→ 下载 artifact
   `appstore-screenshots` → 把付费墙截图传到 IAP 的审核信息里（IAP 才能进 Ready to Submit）
3. **动效 GIF 用户确认**：`docs/design/motion/motion-a-odometer.gif`（End sheet 数字滚动）与
   `motion-b-holdstart.gif`（Deep Mode 长按 1.5 秒启动）——用户要求先看动图，**尚未拍板**；
   确认后落码进 SwiftUI（odometer 进 EndSheetView，hold-to-start 进 DeepModeSheet）
4. **App Store 物料**：副标题/关键词/描述/截图（截图 job 产出后拼）
5. **提交审核**：App + IAP 一起提交（首个非消耗 IAP 必须随版本提交）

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
