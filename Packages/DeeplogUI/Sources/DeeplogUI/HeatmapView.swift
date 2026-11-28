import SwiftUI

/// 类 GitHub 贡献图的投入热力图。
/// 行 = 星期（7 行），列 = 周，从旧到新、自左向右；
/// 首列按系统 firstWeekday 对齐。超过一屏宽度时可横向滚动（年度视图用）。
public struct HeatmapView: View {
    let data: [Date: TimeInterval]
    let accent: Color
    let days: Int
    var cellSize: CGFloat
    var spacing: CGFloat

    public init(
        data: [Date: TimeInterval],
        accent: Color,
        days: Int = 30,
        cellSize: CGFloat = 10,
        spacing: CGFloat = 3
    ) {
        self.data = data
        self.accent = accent
        self.days = days
        self.cellSize = cellSize
        self.spacing = spacing
    }

    /// 强度：1 小时为满格。
    private func intensity(_ seconds: TimeInterval) -> Double {
        min(1, seconds / 3600)
    }

    public var body: some View {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let ordered = (0..<days).reversed().compactMap {
            cal.date(byAdding: .day, value: -$0, to: today)
        }
        // 首列空格数：让第一天落在正确的星期行上
        let leadingBlanks: Int = {
            guard let first = ordered.first else { return 0 }
            return (cal.component(.weekday, from: first) - cal.firstWeekday + 7) % 7
        }()
        let rows = Array(
            repeating: GridItem(.fixed(cellSize), spacing: spacing),
            count: 7
        )
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHGrid(rows: rows, spacing: spacing) {
                ForEach(0..<(leadingBlanks + ordered.count), id: \.self) { i in
                    if i < leadingBlanks {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(.clear)
                            .frame(width: cellSize, height: cellSize)
                    } else {
                        let day = ordered[i - leadingBlanks]
                        RoundedRectangle(cornerRadius: 2)
                            .fill(accent.opacity(0.12 + 0.88 * intensity(data[day] ?? 0)))
                            .frame(width: cellSize, height: cellSize)
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Practice heatmap for the last \(days) days")
    }
}
