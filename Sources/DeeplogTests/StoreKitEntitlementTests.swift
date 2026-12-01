import StoreKit
import StoreKitTest
import XCTest

@testable import DeeplogApp

/// Deeplog Pro 的引号 ID。写成文件级常量，避免从 nonisolated 上下文
/// 访问 `StoreManager`（@MainActor）的静态成员。
private let deeplogProID = "com.rocktier.deeplog.pro"

/// 付费链路实跑：模拟器 + `SKTestSession` 本地 StoreKit 配置，不需要 ASC 沙盒账号。
///
/// **测的是我们自己的判定逻辑，不是 Apple 的弹框。** 断言「有一笔既有交易时
/// 状态应该是 purchased」「没有交易且试用过期时应该锁回去」，而不是去点系统购买确认框。
///
/// 为什么不直接调 `product.purchase()`：2026-12-01 首次 CI 实测（run 46588348498），
/// `disableDialogs = true` 在 Xcode 26 上没抑制住 purchase 的确认 sheet，
/// 测试挂到 2 分钟超时。那个 sheet 是 Apple 的 UI，用它来判定「付费链路是否可用」
/// 既脆又慢；`AppStore.sync()` 同理（无账号模拟器可能弹登录框）。
/// 这两个方法留给真机沙盒验证，1.1 过审后做。
///
/// 并发注记：类本身不标 `@MainActor`（`XCTestCase.setUp()` 是 nonisolated，
/// 整体标注会撞「override 的 actor isolation 不一致」）。SKTestSession 一律在方法内
/// 用完即弃，不存成属性——它是非 Sendable，跨隔离域传递会触发 Swift 6 的 sending 检查。
final class StoreKitEntitlementTests: XCTestCase {

    private let trialKey = "firstLaunchDate"
    private let unlockKey = "proUnlocked"

    override func setUpWithError() throws {
        try super.setUpWithError()
        resetLocalState()
        // 每个用例从「没买过、没装过」开始
        let session = try SKTestSession(configurationFileNamed: "Configuration")
        session.resetToDefaultState()
        session.clearTransactions()
    }

    override func tearDownWithError() throws {
        let session = try? SKTestSession(configurationFileNamed: "Configuration")
        session?.clearTransactions()
        resetLocalState()
        try super.tearDownWithError()
    }

    // MARK: - 本地配置

    @MainActor
    func testLocalConfigurationExposesProduct() async throws {
        let manager = await makeManager()
        let product = try XCTUnwrap(manager.product, "配置里没读到 \(deeplogProID)")
        XCTAssertEqual(product.id, deeplogProID)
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

    // MARK: - 购买后的解锁（用预置交易代替点确认框）

    @MainActor
    func testExistingPurchaseUnlocks() async throws {
        try await Self.seedPurchase()

        let manager = await makeManager()

        XCTAssertTrue(isPurchased(manager), "有既有交易应为 purchased，实际 \(manager.state)")
        XCTAssertTrue(manager.isUnlocked)
        XCTAssertNil(manager.trialDaysLeft, "已购买不应再显示试用剩余天数")
    }

    @MainActor
    func testExistingPurchaseSurvivesRelaunch() async throws {
        try await Self.seedPurchase()

        // 两次冷启动，第二次不再有任何内存状态
        let first = await makeManager()
        XCTAssertTrue(isPurchased(first))

        let second = await makeManager()
        XCTAssertTrue(
            isPurchased(second),
            "重启后应仍为 purchased，实际 \(second.state)"
        )
    }

    /// 重装：端内标记全清，只剩 App Store 侧的交易。
    /// 这条是 1.0 那批用户的真实处境——他们装了没 IAP 的版本，1.1 修好后
    /// 只要 App Store 侧有交易，重装/升级都该自动解锁。
    @MainActor
    func testReinstallRecoversPurchase() async throws {
        try await Self.seedPurchase()
        resetLocalState()

        let reinstalled = await makeManager()

        XCTAssertTrue(
            isPurchased(reinstalled),
            "重装后应靠 currentEntitlements 恢复解锁，实际 \(reinstalled.state)"
        )
        XCTAssertTrue(
            UserDefaults.standard.bool(forKey: unlockKey) == false,
            "这条用例不应依赖本地兜底标记，靠的必须是 StoreKit 交易"
        )
    }

    @MainActor
    func testNoTransactionWithExpiredTrialStaysLocked() async {
        // setUp 已清空交易，这里让试用也过期
        UserDefaults.standard.set(Date().addingTimeInterval(-10 * 86_400), forKey: trialKey)

        let manager = await makeManager()

        XCTAssertFalse(manager.isUnlocked, "无交易且试用过期时应保持锁定，实际 \(manager.state)")
        XCTAssertTrue(isExpired(manager))
    }

    // MARK: - Helpers

    /// 预置一笔购买。放在 nonisolated static 方法里：SKTestSession 非 Sendable，
    /// 这样它整条生命周期都在同一个隔离域内，不会触发 sending 检查。
    ///
    /// ⚠️ 已知工具链缺陷（2026-12-01 实测）：`SKTestSession.buyProduct` 在
    /// Xcode 26 / iOS 26 模拟器上抛 `StoreKitError.notEntitled`。Apple 论坛
    /// thread 836842 与反馈 FB23566876 记录同一问题，工程师确认在 iOS 26.6
    /// **真机**上修复、模拟器仍不行。产品加载正常（那条用例通过），说明
    /// `.storekit` 配置本身没问题，卡的是「程序化造一笔交易」这一步。
    ///
    /// 所以这里抛 XCTSkip 而不是硬失败：这两条是「未验」，不是「通过」，
    /// 也不是「坏了」。真机沙盒是它们的正解，见 HANDOFF 待验项。
    private static func seedPurchase() async throws {
        let session = try SKTestSession(configurationFileNamed: "Configuration")
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        session.askToBuyEnabled = false
        do {
            _ = try await session.buyProduct(identifier: deeplogProID)
        } catch {
            throw XCTSkip(
                "模拟器无法程序化造交易（SKTestSession.buyProduct 抛 \(error)，"
                + "Apple FB23566876，真机 iOS 26.6 已修）。留待真机沙盒验证。"
            )
        }
    }

    /// 每次调用对应一次冷启动。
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
