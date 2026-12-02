import SwiftUI
import UIKit
import DeeplogCore
import DeeplogUI

/// 分享海报（Phase 2，定调 record for yourself）：
/// 把一段长期投入渲染成图片卡——只有数字与记录，没有炫耀性文案。
/// 渲染尺寸 600×800（scale 3 → 1800×2400），内容全部来自真实聚合数据。
struct PosterView: View {
    let theme: Theme
    let title: String
    let hours: Double
    let targetHours: Double?
    let focusLine: String?
    let dateText: String

    var body: some View {
        ZStack {
            theme.background
            VStack(alignment: .leading, spacing: 0) {
                Text(dateText.uppercased())
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(theme.accent)
                    .kerning(3)
                Spacer(minLength: 60)
                Text(title)
                    .font(.system(size: 64, weight: .bold))
                    .foregroundStyle(theme.foreground)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text("\(Format.hours(hours)) h")
                        .font(.system(size: 120, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(theme.foreground)
                    if let target = targetHours, target > 0 {
                        Text("of \(Int(target)) h")
                            .font(.system(size: 34, weight: .medium))
                            .foregroundStyle(theme.foreground.opacity(0.55))
                    }
                }
                if let target = targetHours, target > 0 {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(theme.foreground.opacity(0.15))
                            Capsule()
                                .fill(theme.accent)
                                .frame(width: geo.size.width * min(1, hours / target))
                        }
                    }
                    .frame(height: 14)
                }
                if let focusLine, !focusLine.isEmpty {
                    Text("“\(focusLine)”")
                        .font(.system(size: 30, weight: .medium).italic())
                        .foregroundStyle(theme.foreground.opacity(0.75))
                        .lineLimit(2)
                }
                Spacer(minLength: 40)
                Rectangle()
                    .fill(theme.foreground.opacity(0.18))
                    .frame(height: 1)
                HStack {
                    Text("DEEPLOG")
                        .font(.system(size: 26, weight: .semibold))
                        .kerning(6)
                        .foregroundStyle(theme.foreground.opacity(0.85))
                    Spacer()
                    Text("record for yourself")
                        .font(.system(size: 26, weight: .medium).italic())
                        .foregroundStyle(theme.foreground.opacity(0.55))
                }
                .padding(.top, 24)
            }
            .padding(56)
        }
        .frame(width: 600, height: 800)
    }
}

/// 海报分享 sheet：预览 + ShareLink + 存入相册。
@MainActor
struct SharePosterSheet: View {
    @Environment(\.dismiss) private var dismiss
    let theme: Theme
    let title: String
    let hours: Double
    let targetHours: Double?
    let focusLine: String?
    let dateText: String
    /// 里程碑一句话（跨过 10/25/50/100… 小时时才有）。
    /// 只显示在 sheet 里、**不画进海报图片**——分享出去的是这次练习，
    /// 不是一张成就证书。
    var milestoneLine: String? = nil

    @State private var posterImage: UIImage?
    @State private var saveState: SaveState = .idle

    private enum SaveState {
        case idle, saved
    }

    var body: some View {
        NavigationStack {
            Group {
                if let image = posterImage {
                    VStack(spacing: 20) {
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                            .shadow(color: .black.opacity(0.25), radius: 18, y: 8)
                            .accessibilityLabel("Practice poster preview")

                        if let milestoneLine {
                            Text(milestoneLine)
                                .font(.footnote)
                                .foregroundStyle(theme.foreground.opacity(0.75))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 24)
                                // 与完成态那一行同名会让 UI 测试同时命中两个元素
                                // （sheet 盖住完成态，但元素树里两个都还在），故分开命名
                                .accessibilityIdentifier("poster-milestone-line")
                        }

                        HStack(spacing: 16) {
                            if let image = posterImage {
                                ShareLink(
                                    item: Image(uiImage: image),
                                    preview: SharePreview("Deeplog — \(title)", image: Image(uiImage: image))
                                ) {
                                    Label("Share", systemImage: "square.and.arrow.up")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(theme.accent)
                                Button {
                                    saveToPhotos(image)
                                } label: {
                                    Label(saveState == .saved ? "Saved" : "Save", systemImage: saveState == .saved ? "checkmark" : "square.and.arrow.down")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.bordered)
                                .tint(theme.accent)
                            }
                        }
                        .controlSize(.large)
                        .font(.body.weight(.semibold))
                        .padding(.horizontal, 20)
                    }
                    .padding(.vertical, 24)
                } else {
                    ProgressView()
                }
            }
            .background(theme.background)
            .navigationTitle("Share poster")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear { renderPoster() }
        }
        .preferredColorScheme(theme.appearance == .dark ? .dark : .light)
    }

    private func renderPoster() {
        guard posterImage == nil else { return }
        let renderer = ImageRenderer(
            content: PosterView(
                theme: theme,
                title: title,
                hours: hours,
                targetHours: targetHours,
                focusLine: focusLine,
                dateText: dateText
            )
        )
        renderer.scale = 3
        posterImage = renderer.uiImage
    }

    private func saveToPhotos(_ image: UIImage) {
        UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
        saveState = .saved
    }
}
