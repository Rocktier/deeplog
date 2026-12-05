import StoreKit

/// 一条已购记录里判定需要的最小信息。
struct EntitlementRecord: Sendable, Equatable {
    let productID: String
    /// 已退款 / 已撤销。`Transaction.currentEntitlements` 本身不含撤销的交易，
    /// 但把这一位显式带出来，判定就不必依赖「列表里没有它」这种隐含前提——
    /// 谁传进来一条撤销记录，也会被正确判成没买。
    let isRevoked: Bool

    init(productID: String, isRevoked: Bool = false) {
        self.productID = productID
        self.isRevoked = isRevoked
    }
}

/// entitlement 的来源。
///
/// 抽成协议只为一件事：让「有交易 / 没交易 / 交易被撤销」这三种输入在模拟器上
/// 真的能被驱动起来。
///
/// 为什么必须抽这一层：iOS 26 模拟器的 StoreKit 测试子系统整体不可用——
/// `SKTestSession.buyProduct` 抛 `StoreKitError.notEntitled`（Apple FB23566876），
/// 退到 UI 测试进程里建 session，连 `allTransactions()` 都报
/// `SKInternalErrorDomain Code=3`（2026-12-02 CI run 46840776658 实测）。
/// 也就是说「程序化造一笔交易」在 CI 上根本做不到，与我们自己的代码无关。
/// 而 entitlement 判定本身是纯逻辑，不该被这个外部缺陷拖住、只能等真机。
///
/// 边界要说清楚：注入测的是**我们怎么判**，不是**StoreKit 怎么给**。
/// 真机上仍要跑一遍沙盒购买，验的是后者。两者互补，不能互相替代。
protocol EntitlementSource: Sendable {
    func currentEntitlements() async -> [EntitlementRecord]
}

/// 生产实现：StoreKit 2 当前有效的交易。
/// 加 15 秒超时兜底：iOS 18.6 模拟器冷启动 storekitd 时偶发在枚举边界永久挂起，
/// 正常场景毫秒级返回，超时后及时退出避免拖死启动与测试进程。
struct StoreKitEntitlementSource: EntitlementSource {
    func currentEntitlements() async -> [EntitlementRecord] {
        await withTaskGroup(of: [EntitlementRecord]?.self) { group in
            group.addTask {
                var records: [EntitlementRecord] = []
                for await result in Transaction.currentEntitlements {
                    if Task.isCancelled { break }
                    guard case .verified(let transaction) = result else { continue }
                    records.append(
                        EntitlementRecord(
                            productID: transaction.productID,
                            isRevoked: transaction.revocationDate != nil
                        )
                    )
                }
                return records
            }
            group.addTask {
                try? await Task.sleep(nanoseconds: 15_000_000_000)
                return nil
            }
            let first = await group.next() ?? nil
            group.cancelAll()
            return first ?? []
        }
    }
}
