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
    }

    static let productID = "com.rocktier.deeplog.pro"

    private(set) var state: Entitlement = .unknown
    private(set) var product: Product?
    private(set) var lastError: String?

    private let trialKey = "firstLaunchDate"
    private let unlockKey = "proUnlocked"

    var isUnlocked: Bool { state == .purchased || state == .trialing }

    /// 试用剩余整天数（trialing 时非 nil）。付费墙一行小字用，不打断。
    var trialDaysLeft: Int? {
        guard state == .trialing else { return nil }
        let first = UserDefaults.standard.object(forKey: trialKey) as? Date ?? Date()
        let remaining = 3 - Int(Date().timeIntervalSince(first) / 86400)
        return max(0, remaining)
    }

    func configure() async {
        do {
            product = try await Product.products(for: [Self.productID]).first
        } catch {
            lastError = error.localizedDescription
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
        if UserDefaults.standard.bool(forKey: unlockKey) {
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
                UserDefaults.standard.set(true, forKey: unlockKey)
                await transaction.finish()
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
