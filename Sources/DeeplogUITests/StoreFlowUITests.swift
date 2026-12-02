import StoreKitTest
import XCTest

/// 付费链路端到端验证：**不依赖真机、不依赖 ASC 沙盒账号**。
///
/// 突破点在于「谁发起购买」。`SKTestSession.buyProduct` 是测试进程程序化造交易，
/// 在 Xcode 26 / iOS 26 模拟器上抛 `StoreKitError.notEntitled`（Apple FB23566876），
/// 所以 DeeplogTests 里那三条用例一直是 XCTSkip。
/// 但如果反过来——**在 UI 测试进程里建 SKTestSession 建立本地 StoreKit 环境，
/// 让被测 App 自己走 `product.purchase()`**——就是不碰那条坏掉的 API：
/// 交易由 App 进程正常发起，`disableDialogs` 让确认框自动确认，
/// 测试进程再回头读 `allTransactions()` 验证「真的买到了」。
///
/// 一条用例覆盖三个待验项：
/// ① 购买解锁 ② 卸载重装恢复 ④ 退款后撤销
/// ③ 试用 3 天到期由 DeeplogTests 的纯逻辑用例覆盖，这里只顺带确认付费墙拦得住。
///
/// 关于 ②：本版 entitlement 只信 StoreKit，本地不留任何「已购」标记
/// （1.0 遗留的 `proUnlocked` 只读不写），所以「清空本地 + 冷启动」在判定上
/// 等价于卸载重装。这既是验证手段，也是这个设计值得保留的理由。
final class StoreFlowUITests: XCTestCase {

    private let productID = "com.rocktier.deeplog.pro"

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testBuyUnlocksSurvivesReinstallAndRefundRevokes() throws {
        let session = try SKTestSession(configurationFileNamed: "Configuration")
        // resetToDefaultState 会把 disableDialogs 一起重置，所以它必须排在最前
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        session.askToBuyEnabled = false
        session.storefront = "USA"
        XCTAssertEqual(session.allTransactions().count, 0, "起点不该有任何交易")

        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTestSkipOnboarding",
            "-uiTestResetStore",
            "-uiTestTrialExpired",
            "-uiTestPaywall",
            "-uiTestEntitlementProbe",
        ]
        app.launch()

        // ① 前置：试用过期，必须锁着
        XCTAssertEqual(entitlement(app), "expired", "试用过期后应付费墙拦住")
        let buy = app.buttons["paywall-buy"]
        XCTAssertTrue(buy.waitForExistence(timeout: 20), "付费墙没出现")

        // ① 购买：点 App 里的按钮，让 App 进程自己发起 purchase
        buy.tap()
        let transaction = waitForTransaction(in: session, app: app, timeout: 90)
        let bought = try XCTUnwrap(
            transaction,
            """
            点了购买，但本地 StoreKit 环境里没有产生交易。
            说明 SKTestSession 没有作用到被测 App 上（可能仍走了真实 StoreKit，
            弹了 Apple ID 登录）。当前界面状态：\(app.debugDescription.prefix(1200))
            """
        )
        XCTAssertEqual(bought.productIdentifier, productID)

        // ① 断言：交易 → 解锁
        XCTAssertEqual(
            entitlement(app), "purchased",
            "已有交易，entitlement 却不是 purchased（UI 层拿到的值是 \(entitlement(app))）"
        )
        XCTAssertFalse(buy.exists, "purchased 之后付费墙应自动关闭")

        // ② 重装：清掉全部本地状态后冷启动，只剩 App Store 侧的交易
        app.terminate()
        app.launchArguments = [
            "-uiTestSkipOnboarding",
            "-uiTestResetStore",
            "-uiTestTrialExpired",
            "-uiTestEntitlementProbe",
        ]
        app.launch()
        XCTAssertEqual(
            entitlement(app), "purchased",
            "清空本地后应靠 currentEntitlements 恢复解锁"
        )

        // ④ 退款：撤销交易，App 应通过 Transaction.updates 把状态翻回去
        try session.refundTransaction(identifier: bought.identifier)
        XCTAssertTrue(
            waitForEntitlement("expired", app: app, timeout: 45),
            """
            退款后仍显示 \(entitlement(app))，没有撤销解锁。
            常见原因：本地写了「已购」兜底标记，导致 currentEntitlements
            清空后依然判定为 purchased。
            """
        )
    }

    // MARK: - Helpers

    /// 读探针。探针是 DeeplogApp 里挂了 `entitlement-state` 标识的静态文本，
    /// 视觉上不可见（opacity 0.01），只在带 `-uiTestEntitlementProbe` 时渲染。
    private func entitlement(_ app: XCUIApplication) -> String {
        let probe = app.staticTexts["entitlement-state"]
        guard probe.waitForExistence(timeout: 15) else { return "probe-missing" }
        return probe.label
    }

    private func waitForEntitlement(
        _ expected: String,
        app: XCUIApplication,
        timeout: TimeInterval
    ) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if entitlement(app) == expected { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(1))
        }
        return false
    }

    /// 轮询本地 StoreKit 环境的交易表。这是「买到了」唯一的硬证据——
    /// 界面上「付费墙关了」可能只是 sheet 被别的路径关掉，不算数。
    private func waitForTransaction(
        in session: SKTestSession,
        app: XCUIApplication,
        timeout: TimeInterval
    ) -> SKTestTransaction? {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if let tx = session.allTransactions().first(where: {
                $0.productIdentifier == productID
            }) {
                return tx
            }
            RunLoop.current.run(until: Date().addingTimeInterval(1))
        }
        return nil
    }
}
