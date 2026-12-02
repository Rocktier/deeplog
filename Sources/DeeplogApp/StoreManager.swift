import StoreKit
import Observation

/// StoreKit 2 非消耗型买断 + 3 天端内试用 + 恢复购买（R2Q5：克制版付费墙的后端）。
/// 试用判断基于首启日期（UserDefaults），买断以 Transaction.currentEntitlements 为准。
@MainActor
@Observable
final class StoreManager {
    enum Entitlement {
        case unknown
        case trialing
        case expired
        case purchased

        /// UI 测试探针用的稳定字面量。**改字符串等于改断言**，
        /// 关联断言在 Sources/DeeplogUITests/StoreFlowUITests.swift。
        var probeName: String {
            switch self {
            case .unknown: return "unknown"
            case .trialing: return "trialing"
            case .expired: return "expired"
            case .purchased: return "purchased"
            }
        }
    }

    static let productID = "com.rocktier.deeplog.pro"

    private(set) var state: Entitlement = .unknown
    private(set) var product: Product?
    private(set) var lastError: String?

    private let trialKey = "firstLaunchDate"
    /// 1.0 遗留的本地解锁标记。**只读不写**，见 `refreshEntitlement()` 里的说明。
    /// key 字面量必须保持 `proUnlocked`，改名就读不到老用户的既有数据了。
    private let legacyUnlockKey = "proUnlocked"

    var isUnlocked: Bool { state == .purchased || state == .trialing }

    /// 试用剩余整天数（trialing 时非 nil）。付费墙一行小字用，不打断。
    var trialDaysLeft: Int? {
        guard state == .trialing else { return nil }
        let first = UserDefaults.standard.object(forKey: trialKey) as? Date ?? Date()
        let remaining = 3 - Int(Date().timeIntervalSince(first) / 86400)
        return max(0, remaining)
    }

    func configure() async {
        // CI 付费链路验证用：把本地状态清干净，模拟「一次全新安装」。
        // 必须在读 trialKey 之前，否则清完立刻又被写回。
        if ProcessInfo.processInfo.arguments.contains("-uiTestResetStore") {
            UserDefaults.standard.removeObject(forKey: trialKey)
            UserDefaults.standard.removeObject(forKey: legacyUnlockKey)
        }
        do {
            product = try await Product.products(for: [Self.productID]).first
        } catch {
            lastError = error.localizedDescription
        }
        // CI 走查注入口：新装 app 默认 trialing（isUnlocked=true，免费限制全 bypass，
        // 付费墙永远弹不出——run17 的 90-d7 实锤）。回拨首启日期即可模拟试用过期
        if ProcessInfo.processInfo.arguments.contains("-uiTestTrialExpired") {
            UserDefaults.standard.set(Date().addingTimeInterval(-4 * 86400), forKey: trialKey)
        }
        await refreshEntitlement()
        // 后台监听购买状态变化（退款 / 家庭共享 / 跨设备同步）
        Task { [weak self] in
            for await update in Transaction.updates {
                guard let self else { return }
                if case .verified(let transaction) = update,
                   transaction.productID == Self.productID {
                    await transaction.finish()
                    await self.refreshEntitlement()
                }
            }
        }
    }

    func refreshEntitlement() async {
        var purchased = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.productID {
                purchased = true
            }
        }
        // 1.0 遗留标记只读：那批用户装的是没有可用 IAP 的版本，App Store 侧
        // 查不到交易，只能靠这个本地标记兜住。但**绝不能在 purchase() 里写它**——
        // 写了就等于把「已购」永久刻在本地，退款（revocationDate 置位、
        // currentEntitlements 变空）也撤不回来。1.1 起新购买一律以 StoreKit 为准。
        if UserDefaults.standard.bool(forKey: legacyUnlockKey) {
            purchased = true
        }
        if purchased {
            state = .purchased
            return
        }
        let first = UserDefaults.standard.object(forKey: trialKey) as? Date ?? {
            let d = Date()
            UserDefaults.standard.set(d, forKey: trialKey)
            return d
        }()
        state = Date().timeIntervalSince(first) < 3 * 86400 ? .trialing : .expired
    }

    func purchase() async throws {
        guard let product else { return }
        let result = try await product.purchase()
        switch result {
        case .success(let verification):
            if case .verified(let transaction) = verification {
                await transaction.finish()
                // 只从当前交易断言一次，不写本地标记：交易本身就是账本，
                // 写本地标记会让退款/撤销永远同步不过来。
                state = .purchased
            }
        case .userCancelled, .pending:
            break
        @unknown default:
            break
        }
    }

    func restore() async throws {
        try await AppStore.sync()
        await refreshEntitlement()
    }
}
