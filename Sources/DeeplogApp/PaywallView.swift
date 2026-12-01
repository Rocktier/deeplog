import SwiftUI
import DeeplogUI
import StoreKit

/// 付费墙（R2Q5 克制版）：价值主张 + 三条对比清单 + 价格按钮 + Restore + 试用细则。
/// 无倒计时、无促销横幅、无施压元素（无焦虑原则）。
struct PaywallView: View {
    @Environment(AppModel.self) private var app
    @Environment(StoreManager.self) private var store
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss

    @State private var purchasing = false
    @State private var errorText: String?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)

            Spacer(minLength: 12)

            VStack(spacing: 8) {
                ZStack {
                    Circle().stroke(theme.accent.opacity(0.3), lineWidth: 8)
                    Circle()
                        .trim(from: 0, to: 0.7)
                        .stroke(theme.accent, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
                .frame(width: 64, height: 64)
                Text("See your practice compound")
                    .font(.title3.weight(.semibold))
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 14) {
                benefitRow(
                    icon: "folder.badge.plus",
                    title: "Unlimited projects",
                    detail: "Free: 1 active project"
                )
                benefitRow(
                    icon: "calendar",
                    title: "Full heatmap & history",
                    detail: "Free: 30-day heatmap · 14-day history"
                )
                benefitRow(
                    icon: "square.and.arrow.up",
                    title: "CSV export",
                    detail: "Free: —"
                )
            }
            .padding(.horizontal, 28)
            .padding(.top, 28)

            Spacer()

            if let product = store.product {
                Button {
                    purchasing = true
                    Task {
                        do {
                            try await store.purchase()
                        } catch {
                            errorText = error.localizedDescription
                        }
                        purchasing = false
                    }
                } label: {
                    HStack {
                        if purchasing {
                            ProgressView().tint(theme.buttonText)
                        }
                        Text("Unlock for \(product.displayPrice)")
                            .font(.headline)
                            .foregroundStyle(theme.buttonText)
                    }
                    .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.borderedProminent)
                .tint(theme.accent)
                .disabled(purchasing)
                // 文案随 product 加载与否在 "Unlock for ¥x" / "Unlock Deeplog Pro"
                // 之间跳，UI 测试只能靠 id 定位（PaywallTapUITests）
                .accessibilityIdentifier("paywall-buy")
            } else {
                Button {
                    purchasing = true
                    Task {
                        do {
                            try await store.restore()
                        } catch {
                            errorText = error.localizedDescription
                        }
                        purchasing = false
                    }
                } label: {
                    Text("Unlock Deeplog Pro")
                        .font(.headline)
                        .foregroundStyle(theme.buttonText)
                        .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.borderedProminent)
                .tint(theme.accent)
                .disabled(purchasing)
                .accessibilityIdentifier("paywall-buy")
            }

            Button("Restore Purchases") {
                Task {
                    do {
                        try await store.restore()
                    } catch {
                        errorText = error.localizedDescription
                    }
                }
            }
            .font(.subheadline.weight(.medium))
            .padding(.top, 12)

            // 试用中：一行小字告知剩余天数（决策点上的相关事实，不打断）
            if let daysLeft = store.trialDaysLeft {
                Text("Free trial — \(daysLeft) day\(daysLeft == 1 ? "" : "s") left")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.top, 8)
            }

            Text("3-day free trial · one-time purchase · yours forever")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .padding(.top, 8)
                .padding(.bottom, 24)
        }
        .background(theme.background)
        .alert("Purchase failed", isPresented: .init(
            get: { errorText != nil },
            set: { if !$0 { errorText = nil } }
        )) {
            Button("OK", role: .cancel) { errorText = nil }
        } message: {
            Text(errorText ?? "")
        }
        .onChange(of: store.state) { _, newState in
            // 购买成功后自动关闭（试用到期→expired 不关，用户可能接着买）
            if newState == .purchased {
                dismiss()
            }
        }
    }

    private func benefitRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(theme.accent)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
    }
}
