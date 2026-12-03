import SwiftUI
import UIKit
import DeeplogUI

/// Settings（R2Q4 七项）：Appearance / iCloud 状态 / Export CSV / Restore /
/// Deep Mode & Guided Access 说明 / Privacy Policy / Version。
struct SettingsView: View {
    @Environment(AppModel.self) private var app
    @Environment(StoreManager.self) private var store
    @Environment(ThemeController.self) private var themeController
    @Environment(\.theme) private var theme

    @State private var iCloudStatus = "Checking…"
    @State private var showGuidedAccess = false
    @State private var csvURL: URL?
    @State private var restoreError: String?

    private let privacyURL = URL(string: "https://rocktier.com/privacy/deeplog")!

    var body: some View {
        Form {
            appearanceSection
            dataSection
            purchaseSection
            aboutSection
        }
        .scrollContentBackground(.hidden)
        .background(theme.background)
        .navigationTitle("Settings")
        .task { await checkiCloud() }
        .sheet(isPresented: $showGuidedAccess) {
            GuidedAccessSheet()
        }
        .sheet(isPresented: .init(
            get: { csvURL != nil },
            set: { if !$0 { csvURL = nil } }
        )) {
            if let csvURL {
                ActivityShareSheet(items: [csvURL])
                    .ignoresSafeArea()
            }
        }
        .alert("Restore failed", isPresented: .init(
            get: { restoreError != nil },
            set: { if !$0 { restoreError = nil } }
        )) {
            Button("OK", role: .cancel) { restoreError = nil }
        } message: {
            Text(restoreError ?? "")
        }
    }

    // MARK: ① Appearance（主题网格 + 跟随系统）

    private var appearanceSection: some View {
        Section {
            ThemePickerGrid(current: theme) { selected in
                themeController.select(selected)
            }
            Toggle(isOn: .init(
                get: { themeController.followSystem },
                set: { themeController.setFollowSystem($0) }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Follow System Appearance")
                    Text("Light & dark switch with your iPhone")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("Appearance")
        }
    }

    // MARK: ② Data：iCloud 状态 + CSV 导出

    private var dataSection: some View {
        Section {
            HStack {
                Text("iCloud Sync")
                Spacer()
                Text(iCloudStatus)
                    .foregroundStyle(.secondary)
            }
            Button {
                exportCSV()
            } label: {
                HStack {
                    Text("Export CSV")
                    Spacer()
                    if !app.isUnlocked {
                        Image(systemName: "lock.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .disabled(app.isUnlocked && app.sessions.isEmpty)
        } header: {
            Text("Data")
        } footer: {
            if !app.isUnlocked {
                Text("CSV export is part of Deeplog Pro.")
            } else if app.sessions.isEmpty {
                Text("No sessions to export yet.")
            }
        }
    }

    // MARK: ③ Purchases：恢复购买

    private var purchaseSection: some View {
        Section {
            Button {
                Task {
                    do {
                        try await store.restore()
                    } catch {
                        restoreError = error.localizedDescription
                    }
                }
            } label: {
                Text("Restore Purchases")
            }
        } header: {
            Text("Purchases")
        }
    }

    // MARK: ④ About：Guided Access / 隐私 / 版本

    private var aboutSection: some View {
        Section {
            Button {
                showGuidedAccess = true
            } label: {
                HStack {
                    Text("Deep Mode & Guided Access")
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Link(destination: privacyURL) {
                HStack {
                    Text("Privacy Policy")
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            HStack {
                Text("Version")
                Spacer()
                Text(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("About")
        }
    }

    // MARK: - Actions

    private func checkiCloud() async {
        do {
            let status = try await CKContainer.default().accountStatus()
            switch status {
            case .available: iCloudStatus = "On"
            case .noAccount: iCloudStatus = "Not signed in"
            default: iCloudStatus = "Unavailable"
            }
        } catch {
            iCloudStatus = "Unavailable"
        }
    }

    /// 导出 CSV 到临时文件（免费版 → 付费墙语境 .export）。
    private func exportCSV() {
        guard app.isUnlocked else {
            app.paywallContext = .export
            return
        }
        let csv = app.exportCSV()
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("Deeplog-\(Date().timeIntervalSince1970).csv")
        do {
            try csv.write(to: url, atomically: true, encoding: .utf8)
            csvURL = url
        } catch {
            app.reportError("Export failed: \(error.localizedDescription)")
        }
    }
}

import CloudKit

/// 直接唤起系统分享面板，避免在 sheet 里套一层孤立的 ShareLink。
private struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

/// Guided Access 说明（真锁机的诚实方案，R2Q4）。
struct GuidedAccessSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("True lock-in on iOS")
                        .font(.headline.weight(.semibold))
                    Text("""
                    iOS doesn't allow apps to lock the device, so Deep Mode is honest: \
                    leaving the app marks the session interrupted — no punishment.
                    """)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    Text("For a true lock-in, use the system's Guided Access:")
                        .font(.subheadline.weight(.medium))
                    VStack(alignment: .leading, spacing: 10) {
                        step("1", "Open Settings → Accessibility → Guided Access and turn it on.")
                        step("2", "Set a passcode so only you can end the session.")
                        step("3", "Triple-click the side button inside Deep Mode to lock the device in.")
                        step("4", "Triple-click again (with your passcode) to exit when done.")
                    }
                    Text("Guided Access + Deep Mode turns your iPhone into a single-purpose practice device.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(24)
            }
            .navigationTitle("Guided Access")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func step(_ number: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(number)
                .font(.caption.weight(.bold))
                .frame(width: 22, height: 22)
                .background(Circle().fill(Color.accentColor.opacity(0.15)))
            Text(text)
                .font(.subheadline)
        }
    }
}
