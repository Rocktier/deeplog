import XCTest

/// CI 截图走查（用户拍板：截图由 GitHub CI 模拟器生成）。
/// 种子数据经 -uiTestSeed 注入；产物写入 SCREENSHOTS_DIR（CI 里上传 artifact）。
///
/// 走查规则（2026-11-29 重写，修 03/07/09/10 黑帧 + 04-06/08 跳过）：
/// 1. 每个 tap 之后必须 waitForExistence 目标屏的锚点元素再 snap，禁止裸 sleep；
/// 2. 进计时页要走 Start 按钮（启动会话）——点 home-ring-button 打开的 TimerView
///    会因无运行会话在 onAppear 立即自我 dismiss（TimerView.swift 空态分支），
///    这正是上一轮 03 黑帧、deepmode-entry 永远找不到的根因；
/// 3. "End early" 是 Button 不是 staticText（DeepModeView）。
final class DeeplogScreenshotUITests: XCTestCase {
    private var shotsDir: URL {
        let base = ProcessInfo.processInfo.environment["SCREENSHOTS_DIR"] ?? "/tmp/deeplog-shots"
        return URL(fileURLWithPath: base)
    }

    override func setUpWithError() throws {
        try? FileManager.default.createDirectory(at: shotsDir, withIntermediateDirectories: true)
        continueAfterFailure = true
    }

    @discardableResult
    private func snap(_ name: String) -> Data {
        let png = XCUIScreen.main.screenshot().pngRepresentation
        try? png.write(to: shotsDir.appendingPathComponent("\(name).png"))
        return png
    }

    /// 等锚点元素出现（转场完成的信号），超时返回 false。
    private func waitAnchor(_ element: XCUIElement, timeout: TimeInterval = 8) -> Bool {
        element.waitForExistence(timeout: timeout) && element.isHittable
    }

    func testCaptureAllScreens() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeed"]
        app.launch()

        // 01 · Onboarding 价值页（未跳过 onboarding 的首启画面）
        waitAnchor(app.staticTexts["See your practice compound."], timeout: 10)
        sleep(1)
        snap("01-onboarding-value")

        // 重启并跳过 onboarding（种子数据）
        app.terminate()
        app.launchArguments += ["-uiTestSkipOnboarding"]
        app.launch()

        // 02 · Home（Blue Hour 深色 + 渐变环 + 种子数据）
        waitAnchor(app.buttons["home-ring-button"], timeout: 10)
        sleep(1)
        snap("02-home")

        // 03 · 计时页：Start 启动会话并进入（ring 不带会话会闪退回 Home）
        let start = app.buttons["Start"]
        guard waitAnchor(start, timeout: 5) else { return }
        start.tap()

        // 等键盘弹出（TimerView 自动聚焦 focus 行），填 focus 让截图更真实；
        // 只有键盘确实在屏时才 typeText（无键盘 typeText 会抛异常中断整个走查）
        //
        // 坑（run 46215710971 实锤）：iOS 模拟器首启键盘带「滑词输入」教学浮层
        // （"Speed up your typing… Continue"），盖住键盘与底部按钮——必须先点 Continue
        let tutorial = app.buttons["Continue"]
        if tutorial.waitForExistence(timeout: 3), tutorial.isHittable {
            tutorial.tap()
        }
        let focusField = app.textFields["Session focus"]
        let keyboard = app.keyboards.element
        if waitAnchor(focusField, timeout: 8), keyboard.waitForExistence(timeout: 5) {
            sleep(1)
            focusField.typeText("Chopin Nocturnes")
            let done = app.keyboards.buttons["done"]
            if done.exists, done.isHittable {
                done.tap()
            } else {
                focusField.typeText("\n")
            }
            // 键盘没收（return 键被浮层挡过等）→ 下滑兜底，否则盖住 deepmode-entry
            if keyboard.exists {
                keyboard.swipeDown()
            }
        }
        sleep(1)
        // 计时页锚点：Deep Mode 入口
        waitAnchor(app.buttons["deepmode-entry"], timeout: 8)
        sleep(1)
        snap("03-timer")

        // 清理残留（run5 的 08 实锤：走查会话以 "0 min interrupted" 落进种子库
        // 出现在商店截图里）：03 的普通会话走 Discard 真删，而非 Save
        let endBtn = app.buttons["End session"]
        if waitAnchor(endBtn, timeout: 5) {
            endBtn.tap()
            let discardBtn = app.buttons["Discard"]
            if waitAnchor(discardBtn, timeout: 8) {
                discardBtn.tap()
                let confirm = app.buttons["Discard session"]
                if waitAnchor(confirm, timeout: 5) {
                    confirm.tap()
                }
            }
        }
        // sheet+cover 双层 dismiss 不指望（run4 实锤），restart 兜底回 Home
        app.terminate()
        app.launch()
        waitAnchor(app.buttons["home-ring-button"], timeout: 10)
        sleep(1)
        // 重新 Start 进计时页（deepmode-entry 只在计时页）
        let startBtn = app.buttons["Start"]
        if waitAnchor(startBtn, timeout: 8) {
            startBtn.tap()
        }
        // 教学浮层每次键盘唤起都可能重弹（run6 实锤 launch3 复现，盖住 deepmode-entry）
        let tut2 = app.buttons["Continue"]
        if tut2.waitForExistence(timeout: 3), tut2.isHittable {
            tut2.tap()
        }
        if app.keyboards.element.exists {
            app.keyboards.element.swipeDown()
        }

        // 04 · Deep Mode 配置 sheet（软失败：这链断了也要保住 07-10 的 tab 走查；
        // 内层各有锚点自守，链断时只会多等超时不会误拍）
        let dmEntry = app.buttons["deepmode-entry"]
        if waitAnchor(dmEntry, timeout: 5) {
            dmEntry.tap()
        }
        if waitAnchor(app.buttons["Start Deep Mode"], timeout: 8) {
            sleep(1)
            snap("04-deepmode-sheet")

            // 05 · Deep Mode 全屏（45 分钟承诺倒计时）
            let startDM = app.buttons["Start Deep Mode"]
            startDM.tap()
            if waitAnchor(app.buttons["End early"], timeout: 8) {
                sleep(1)
                snap("05-deepmode")

                // 06 · End early → End sheet
                let endEarly = app.buttons["End early"]
                endEarly.tap()
                if waitAnchor(app.staticTexts["Great session"], timeout: 8) {
                    sleep(1)
                    snap("06-endsheet")

                    // 收尾：同样 Discard 真删，保持种子库无走查残留
                    let discardBtn = app.buttons["Discard"]
                    if waitAnchor(discardBtn, timeout: 5) {
                        discardBtn.tap()
                        let confirm = app.buttons["Discard session"]
                        if waitAnchor(confirm, timeout: 5) {
                            confirm.tap()
                        }
                    }
                }
            }
        }
        // 坑（run 46216918409 实锤）：sheet + fullScreenCover 双层 dismiss 链不稳，
        // 07-10 因此全断。直接重启（-uiTestSeed 幂等：projects 非空不重复种），
        // 干净回 Home 再走 tab 走查
        app.terminate()
        app.launch()
        waitAnchor(app.buttons["home-ring-button"], timeout: 10)
        sleep(1)

        // 清最后一条残留：startDeepMode 会暂停当时的普通会话（产品行为），
        // deep 会话已 Discard，但 paused 普通会话落库为 0 min（run6 的 08 实锤）。
        // Home 显示 Resume → 恢复 → Timer 进页 → End → Discard 真删
        let resumeHome = app.buttons["Resume"]
        if waitAnchor(resumeHome, timeout: 5) {
            resumeHome.tap()
            let timerBtn = app.buttons["Timer"]
            if waitAnchor(timerBtn, timeout: 5) {
                timerBtn.tap()
                let endBtn = app.buttons["End session"]
                if waitAnchor(endBtn, timeout: 5) {
                    endBtn.tap()
                    let d = app.buttons["Discard"]
                    if waitAnchor(d, timeout: 5) {
                        d.tap()
                        let c = app.buttons["Discard session"]
                        if waitAnchor(c, timeout: 5) {
                            c.tap()
                        }
                    }
                }
            }
        }
        // 再 restart 兜底回干净 Home
        app.terminate()
        app.launch()
        waitAnchor(app.buttons["home-ring-button"], timeout: 10)
        sleep(1)

        // 07 · Projects
        let projectsTab = app.tabBars.buttons["Projects"]
        guard waitAnchor(projectsTab, timeout: 8) else { return }
        projectsTab.tap()
        if waitAnchor(app.navigationBars["Projects"], timeout: 8) {
            sleep(1)
            snap("07-projects")

            // 08 · 项目详情（种子项目 Piano）
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Piano'")).firstMatch
            if waitAnchor(row, timeout: 8) {
                row.tap()
                if waitAnchor(app.navigationBars["Piano"], timeout: 8) {
                    sleep(1)
                    snap("08-project-detail")
                }
                let back = app.navigationBars.buttons.element(boundBy: 0)
                if waitAnchor(back, timeout: 5) {
                    back.tap()
                    waitAnchor(app.navigationBars["Projects"], timeout: 5)
                }
            }
        }

        // 09 · Insights
        let insightsTab = app.tabBars.buttons["Insights"]
        guard waitAnchor(insightsTab, timeout: 8) else { return }
        insightsTab.tap()
        waitAnchor(app.navigationBars["Insights"], timeout: 8)
        sleep(1)
        snap("09-insights")

        // 10 · Settings（Home 齿轮进入，含主题网格）
        let homeTab = app.tabBars.buttons["Home"]
        guard waitAnchor(homeTab, timeout: 8) else { return }
        homeTab.tap()
        let gear = app.buttons["settings-gear"]
        guard waitAnchor(gear, timeout: 8) else { return }
        gear.tap()
        waitAnchor(app.navigationBars["Settings"], timeout: 8)
        sleep(1)
        snap("10-settings")
    }
}
