import WidgetKit
import SwiftUI
import DeeplogData

/// 桌面小组件（R1Q11：v1 仅 systemSmall）。
/// 读 App 写入的 WidgetSnapshot 字段级快照（App Group），不再自行聚合。
/// 注意：本 target 不在 XcodeGen 生成范围（2.46 精简版不支持 app_extension），
/// 在 Xcode 里 File > New > Target > Widget Extension 后，用本文件替换其内容，
/// 并把 bundle id 设为 com.rocktier.deeplog.widget、勾选同一 App Group。
struct DeeplogWidget: Widget {
    let kind: String = "DeeplogWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            WidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Deeplog")
        .description("Your long-term progress at a glance.")
        .supportedFamilies([.systemSmall])
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), snapshot: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SimpleEntry>) -> Void) {
        // App 每次会话变化都会 reloadAllTimelines；兜底每 30 分钟刷新一次
        completion(Timeline(entries: [loadEntry()], policy: .after(Date().addingTimeInterval(1800))))
    }

    private func loadEntry() -> SimpleEntry {
        guard let defaults = UserDefaults(suiteName: "group.com.rocktier.deeplog"),
              let data = defaults.data(forKey: "widgetSnapshot"),
              let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) else {
            return SimpleEntry(date: Date(), snapshot: nil)
        }
        return SimpleEntry(date: Date(), snapshot: snapshot)
    }
}

struct WidgetEntryView: View {
    let entry: SimpleEntry

    var body: some View {
        if let snap = entry.snapshot {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    if snap.isRunning {
                        Circle().fill(Color.accentColor).frame(width: 8, height: 8)
                    }
                    Text(snap.projectTitle)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                }
                Text("\(String(format: snap.projectHours < 100 ? "%.1f" : "%.0f", snap.projectHours)) h")
                    .font(.title2.weight(.semibold))
                    .monospacedDigit()
                if let target = snap.targetHours, target > 0 {
                    ProgressView(value: min(1, snap.projectHours / target))
                        .tint(.accentColor)
                    Text("of \(Int(target)) h · today \(String(format: "%.1f", snap.todayHours)) h")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } else {
                    Text("today \(String(format: "%.1f", snap.todayHours)) h")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .padding(12)
        } else {
            Text("Deeplog")
                .font(.caption.weight(.semibold))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
    }
}
