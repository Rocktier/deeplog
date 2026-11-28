import XCTest

/// CI 截图走查（用户拍板：截图由 GitHub CI 模拟器生成）。
/// 种子数据经 -uiTestSeed 注入；产物写入 SCREENSHOTS_DIR（CI 里上传 artifact）。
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

    func testCaptureAllScreens() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeed"]
        app.launch()
        sleep(2)

        // 01 · Onboarding 价值页（未跳过 onboarding 的首启画面）
        snap("01-onboarding-value")

        // 重启并跳过 onboarding（种子数据）
        app.terminate()
        app.launchArguments += ["-uiTestSkipOnboarding"]
        app.launch()
        sleep(2)

        // 02 · Home（Blue Hour 深色 + 渐变环 + 种子数据）
        snap("02-home")

        // 03 · 计时页（点环进入）
        let ring = app.buttons["home-ring-button"]
        if ring.waitForExistence(timeout: 5) {
            ring.tap()
            sleep(2)
            snap("03-timer")

            // 04 · Deep Mode 配置 sheet
            let dmEntry = app.buttons["deepmode-entry"]
            if dmEntry.waitForExistence(timeout: 5) {
                dmEntry.tap()
                sleep(2)
                snap("04-deepmode-sheet")

                // 05 · Deep Mode 全屏（45 分钟承诺）
                let start = app.buttons["Start Deep Mode"]
                if start.exists {
                    start.tap()
                    sleep(3)
                    snap("05-deepmode")

                    // 06 · End early → End sheet
                    let endEarly = app.staticTexts["End early"]
                    if endEarly.exists { endEarly.tap() }
                    sleep(2)
                    snap("06-endsheet")

                    // 关闭 sheet（Keep timing），退回
                    if app.buttons["Keep timing"].exists {
                        app.buttons["Keep timing"].tap()
                        sleep(1)
                    }
                }
            }
            // 离开计时页
            app.swipeDown()
            sleep(1)
        }

        // 07 · Projects
        let projectsTab = app.tabBars.buttons["Projects"]
        if projectsTab.exists {
            projectsTab.tap()
            sleep(2)
            snap("07-projects")

            // 08 · 项目详情
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Piano'")).firstMatch
            if row.exists {
                row.tap()
                sleep(2)
                snap("08-project-detail")
                app.navigationBars.buttons.element(boundBy: 0).tap()
                sleep(1)
            }
        }

        // 09 · Insights
        let insightsTab = app.tabBars.buttons["Insights"]
        if insightsTab.exists {
            insightsTab.tap()
            sleep(2)
            snap("09-insights")
        }

        // 10 · Settings（Home 齿轮进入，含主题网格）
        app.tabBars.buttons["Home"].tap()
        sleep(1)
        let gear = app.buttons["settings-gear"]
        if gear.waitForExistence(timeout: 5) {
            gear.tap()
            sleep(2)
            snap("10-settings")
        }
    }
}
