import StoreKit
import StoreKitTest
import XCTest

@testable import DeeplogApp

/// 付费链路实跑：模拟器 + `SKTestSession` 本地 StoreKit 配置，不需要 ASC 沙盒账号。
///
/// 覆盖三条路径（1.2 规划里的 P0「付费可用」）：
/// 1. 购买：`product.purchase()` 走通并落 `proUnlocked`
/// 2. 恢复购买：清掉端内标记后仍能靠 `Transaction.currentEntitlements` 解锁
/// 3. 试用到期：首启日期回拨 4 天 → expired，付费墙恢复拦截
///
/// 为什么放单元测试而不是 UI 测试：StoreManager 的状态机用 `@testable import` 直接调，
/// 断言的是状态而不是界面文案；UI 测试点购买要穿系统确认框，脆且慢。两者互补：
/// 这里保证「钱的事」对，UI 走查保证「看得见」。
///
/// 并发注记：类本身不标 `@MainActor`——`XCTestCase.setUp()` 是 nonisolated，
/// 整体标注会撞「override 的 actor isolation 不一致」。改为每个用例标 `@MainActor`，
/// 在用例内部建 StoreManager。
final class StoreKitEntitlementTests: XCTestCase {

    private var session: SKTestSession!

    private let trialKey = "firstLaunchDate"
    private let unlockKey = "proUnlocked"

    override func setUpWithError() throws {
        try super.setUpWithError()
        resetLocalState()

        // Configuration.storekit 随测试 bundle 打包（project.yml 里列在 resources）
        session = try SKTestSession(configurationFileNamed: "Configuration")
        session.resetToDefaultState()
        session.clearTransactions()
        // 关键：不关掉系统确认框，purchase() 会一直等用户点，测试直接超时
        session.disableDialogs = true
        session.askToBuyEnabled = false
    }

    override func tearDownWithError() throws {
        session?.clearTransactions()
        session = nil
        resetLocalState()
        try super.tearDownWithError()
    }

    // MARK: - 本地配置

    @MainActor
    func testLocalConfigurationExposesProduct() async throws {
        let manager = await makeManager()
        let product = try XCTUnwrap(manager.product, "配置里没读到 \(StoreManager.productID)")
        XCTAssertEqual(product.id, StoreManager.productID)
        XCTAssertEqual(product.type, .nonConsumable)
        XCTAssertTrue(
            product.displayPrice.contains("6.99"),
            "价格应来自 Configuration.storekit，实际 \(product.displayPrice)"
        )
    }

    // MARK: - 试用

    @MainActor
    func testFreshInstallStartsTrialing() async {
        let manager = await makeManager()
        XCTAssertTrue(isTrialing(manager), "新装应为 trialing，实际 \(manager.state)")
        XCTAssertTrue(manager.isUnlocked, "试用期内应放行")
        XCTAssertEqual(manager.trialDaysLeft, 3, "新装剩余整天数应为 3")
    }

    @MainActor
    func testTrialExpiresAfterThreeDays() async {
        // 模拟「装了 4 天没买」：首启日期回拨，其余条件不变
        UserDefaults.standard.set(Date().addingTimeInterval(-4 * 86_400), forKey: trialKey)

        let manager = await makeManager()

        XCTAssertTrue(isExpired(manager), "过了 3 天试用应为 expired，实际 \(manager.state)")
        XCTAssertFalse(manager.isUnlocked, "试用过期后付费墙必须重新拦住")
        XCTAssertNil(manager.trialDaysLeft, "非试用期不应有剩余天数")
    }

    @MainActor
    func testTrialStillValidOnLastDay() async {
        UserDefaults.standard.set(Date().addingTimeInterval(-2.5 * 86_400), forKey: trialKey)

        let manager = await makeManager()

        XCTAssertTrue(isTrialing(manager), "2.5 天仍在试用期内，实际 \(manager.state)")
        XCTAssertEqual(manager.trialDaysLeft, 1, "剩 0.5 天时整天数应为 1")
    }

    // MARK: - 购买

    @MainActor
    func testPurchaseUnlocks() async throws {
        let manager = await makeManager()
        XCTAssertTrue(isTrialing(manager))

        try await manager.purchase()

        XCTAssertTrue(isPurchased(manager), "购买成功后应为 purchased，实际 \(manager.state)")
        XCTAssertTrue(
            UserDefaults.standard.bool(forKey: unlockKey),
            "购买成功后应落本地兜底标记"
        )
    }

    @MainActor
    func testPurchaseSurvivesRelaunch() async throws {
        let manager = await makeManager()
        try await manager.purchase()

        // 模拟冷启动：新实例只靠 StoreKit 交易与本地标记恢复
        let relaunched = await makeManager()

        XCTAssertTrue(
            isPurchased(relaunched),
            "重启后应仍为 purchased，实际 \(relaunched.state)"
        )
        XCTAssertTrue(relaunched.isUnlocked)
    }

    // MARK: - 恢复购买

    @MainActor
    func testRestoreUnlocksAfterReinstall() async throws {
        // 先产生一笔真实交易
        let manager = await makeManager()
        try await manager.purchase()

        // 模拟重装：端内标记全清，只剩 App Store 侧的交易
        resetLocalState()
        let reinstalled = await makeManager()

        XCTAssertTrue(
            isPurchased(reinstalled),
            "重装后应靠 currentEntitlements 恢复解锁，实际 \(reinstalled.state)"
        )
    }

    @MainActor
    func testRestoreWithExistingTransactionViaSync() async throws {
        // 用产品自身的购买路径产生交易（不直接调 session.buyProduct：
        // 那是 async，会把非 Sendable 的 SKTestSession 送出隔离域）
        let buyer = await makeManager()
        try await buyer.purchase()
        resetLocalState()

        let manager = await makeManager()
        do {
            try await manager.restore()
        } catch {
            // 模拟器上 AppStore.sync() 可能返回 StoreKitError.unknown（无真实账号）。
            // 不把它当失败：真机恢复的主路径同样是 sync 后重算 entitlement，
            // 核心断言是下面的「重算后必须解锁」。
            print("[note] AppStore.sync() 抛出 \(error)（模拟器允许）")
        }

        XCTAssertTrue(isPurchased(manager), "有既有交易时恢复购买应解锁，实际 \(manager.state)")
    }

    @MainActor
    func testRestoreWithoutTransactionStaysLocked() async throws {
        // setUp 已 clearTransactions，这里只需让试用也过期
        UserDefaults.standard.set(Date().addingTimeInterval(-10 * 86_400), forKey: trialKey)

        let manager = await makeManager()
        do {
            try await manager.restore()
        } catch {
            print("[note] AppStore.sync() 抛出 \(error)（模拟器允许）")
        }

        XCTAssertFalse(manager.isUnlocked, "无交易且试用过期时应保持锁定，实际 \(manager.state)")
    }

    // MARK: - Helpers

    /// 每个用例要一个全新的 StoreManager（对应一次冷启动）。
    @MainActor
    private func makeManager() async -> StoreManager {
        let manager = StoreManager()
        await manager.configure()
        return manager
    }

    /// 无关联值枚举的比较写成模式匹配，免得为了 `==` 给产品代码加 Equatable。
    @MainActor
    private func isTrialing(_ m: StoreManager) -> Bool {
        if case .trialing = m.state { return true }
        return false
    }

    @MainActor
    private func isExpired(_ m: StoreManager) -> Bool {
        if case .expired = m.state { return true }
        return false
    }

    @MainActor
    private func isPurchased(_ m: StoreManager) -> Bool {
        if case .purchased = m.state { return true }
        return false
    }

    private func resetLocalState() {
        let d = UserDefaults.standard
        d.removeObject(forKey: trialKey)
        d.removeObject(forKey: unlockKey)
    }
}
