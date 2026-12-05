import XCTest

/// 替代原本标为「待真机」但实际可在模拟器端到端验证的行为用例：
/// 1. 杀进程 / 退后台后的绝对时间戳恢复（TimerEngine 绝对时间差还原）
/// 2. Projects 列表长按 0.45s 触发编辑排序态（验证手势不被 NavigationLink 截获）
final class SimulatorCoverageUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testKillAndRelaunchPreservesRunningTimer() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSkipOnboarding", "-uiTestSeed"]
        app.launch()

        // 1 · 从 Home 开练
        let start = app.buttons["Start"]
        XCTAssertTrue(start.waitForExistence(timeout: 15), "Home 应显示 Start 按钮")
        start.tap()

        // 2 · 确认计时页时钟出现并走几秒
        let clock = app.staticTexts["timer-clock"]
        XCTAssertTrue(clock.waitForExistence(timeout: 10), "计时页应出现时钟")
        Thread.sleep(forTimeInterval: 2.0)

        // 3 · 退到桌面等 4 秒，再强杀进程（模拟系统回收/用户划掉后台）
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 4.0)
        app.terminate()

        // 4 · 冷重启，检查正在进行的会话依然存在且继续累计后台/杀进程期间的时间
        let relaunched = XCUIApplication()
        relaunched.launchArguments += ["-uiTestSkipOnboarding"]
        relaunched.launch()

        let resumeOrTimer = relaunched.buttons["Timer"]
        XCTAssertTrue(
            resumeOrTimer.waitForExistence(timeout: 15),
            "杀进程重启后 Home 应恢复运行中会话（显示 Timer 按钮）"
        )
        resumeOrTimer.tap()

        let clockAfter = relaunched.staticTexts["timer-clock"]
        XCTAssertTrue(clockAfter.waitForExistence(timeout: 10), "重新进入计时页应看到时钟")
        let seconds = Self.parseClockSeconds(clockAfter.label)
        XCTAssertGreaterThanOrEqual(
            seconds, 5,
            "杀进程前后经过至少 6 秒，恢复后应 >= 5 秒，实际 label=\(clockAfter.label)"
        )

        // 5 · 清理测试留下的运行会话（End session → Discard）
        let endBtn = relaunched.buttons["End session"]
        if endBtn.waitForExistence(timeout: 5), endBtn.isHittable {
            endBtn.tap()
            let discard = relaunched.buttons["Discard"]
            if discard.waitForExistence(timeout: 5) {
                discard.tap()
                let confirm = relaunched.buttons["Discard session"]
                if confirm.waitForExistence(timeout: 5) {
                    confirm.tap()
                }
            }
            _ = relaunched.buttons["Start"].waitForExistence(timeout: 8)
        }
    }

    func testLongPressEntersReorderMode() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSkipOnboarding", "-uiTestSeed"]
        app.launch()

        let projectsTab = app.tabBars.buttons["Projects"]
        XCTAssertTrue(projectsTab.waitForExistence(timeout: 15), "底部 Tab 应有 Projects")
        projectsTab.tap()

        let piano = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Piano'")).firstMatch
        XCTAssertTrue(piano.waitForExistence(timeout: 10), "Projects 列表应有种子项目 Piano")

        // 长按触发原生 contextMenu，点击 Reorder projects 进入编辑排序态
        piano.press(forDuration: 1.0)
        let reorderAction = app.buttons["Reorder projects"]
        XCTAssertTrue(
            reorderAction.waitForExistence(timeout: 5),
            "长按项目行应弹出原生上下文菜单 Reorder projects"
        )
        reorderAction.tap()

        let done = app.buttons["projects-reorder-done"]
        XCTAssertTrue(
            done.waitForExistence(timeout: 5),
            "进入排序编辑态后右上角应出现 Done（projects-reorder-done）"
        )
        done.tap()
    }

    /// 把 `mm:ss` 或 `h:mm:ss` 转成秒数。
    private static func parseClockSeconds(_ text: String) -> Int {
        let parts = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .split(separator: ":")
            .compactMap { Int($0) }
        switch parts.count {
        case 2: return parts[0] * 60 + parts[1]
        case 3: return parts[0] * 3600 + parts[1] * 60 + parts[2]
        default: return 0
        }
    }
}
