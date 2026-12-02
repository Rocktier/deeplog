import SwiftUI
import UIKit
import WidgetKit
import XCTest

import DeeplogData
import DeeplogUI
@testable import DeeplogApp

/// 三尺寸桌面组件的渲染兜底。
///
/// 没有真机就装不了组件，但组件视图本身是纯 SwiftUI——`ImageRenderer` 能直接
/// 把 `WidgetEntryView` 按小/中/大三种画布渲成 PNG。这验的是**布局**：
/// 三种尺寸下都能出图、不是空白、关键区块都在画面内；
/// 验不了的是桌面合成效果（圆角裁切、深浅色壁纸、iOS 的尺寸微调）。
///
/// 视图之所以从扩展 target 搬到 `Sources/DeeplogShared`，就是为了让 App target
/// 也编译同一份代码，单元测试才能 `@testable import DeeplogApp` 拿到它。
final class WidgetLayoutRenderTests: XCTestCase {

    /// 画布尺寸取 Apple 文档里的桌面组件标称值（pt）。
    private let canvases: [(family: WidgetFamily, name: String, size: CGSize)] = [
        (.systemSmall, "small", CGSize(width: 170, height: 170)),
        (.systemMedium, "medium", CGSize(width: 364, height: 170)),
        (.systemLarge, "large", CGSize(width: 364, height: 382)),
    ]

    @MainActor
    func testAllFamiliesRender() throws {
        for canvas in canvases {
            let image = try render(family: canvas.family, size: canvas.size)

            XCTAssertEqual(
                image.size.width, canvas.size.width, accuracy: 1,
                "\(canvas.name) 宽度不对"
            )
            XCTAssertEqual(
                image.size.height, canvas.size.height, accuracy: 1,
                "\(canvas.name) 高度不对"
            )

            let png = try XCTUnwrap(image.pngData(), "\(canvas.name) 转 PNG 失败")
            // 空白画布压缩后只有几百字节；有色块和文字就该上千。
            // 阈值取 3KB：不是精确判据，只用来抓「整片透明」这类硬失败。
            XCTAssertGreaterThan(
                png.count, 3_000,
                "\(canvas.name) 出图过小（\(png.count) 字节），大概率是空白"
            )

            // 字节数挡不住「字和背景一个颜色」：那种图有色块有圆环，照样十几 KB，
            // 但人眼什么都读不出来——这个坑真踩过（白字压白底，CI 一直是绿的）。
            // 实测：修好后四张 0.82–1.00，白字白底 0.22–0.22，取 0.25 分界。
            //
            // **这条断言有明确的盲区**：只要图里有任何一处高对比，跨度就够了。
            // 白字白底那版的中号图因为有黑字 Start 按钮，跨度量到 0.985，
            // 照样逃过判据。所以它只防「整片同色」，不防「局部清楚、主体不可读」。
            // 真正的兜底是出图之后人看一眼——CI 已经把图存成 artifact 了。
            let spread = try luminanceSpread(image)
            XCTAssertGreaterThan(
                spread, 0.25,
                "\(canvas.name) 明暗跨度只有 \(String(format: "%.2f", spread))，文字可能和背景同色"
            )

            let attachment = XCTAttachment(data: png, uniformTypeIdentifier: "public.png")
            attachment.name = "widget-\(canvas.name)"
            attachment.lifetime = .keepAlways
            add(attachment)
        }
    }

    /// 空数据态也要能出图——新用户装上组件时看到的就是它。
    @MainActor
    func testEmptyStateRenders() throws {
        let image = try render(family: .systemMedium, size: CGSize(width: 364, height: 170), snapshot: nil)
        let png = try XCTUnwrap(image.pngData())
        XCTAssertGreaterThan(png.count, 3_000, "空数据态出图过小")

        let spread = try luminanceSpread(image)
        XCTAssertGreaterThan(
            spread, 0.25,
            "空数据态明暗跨度只有 \(String(format: "%.2f", spread))，文字可能和背景同色"
        )

        let attachment = XCTAttachment(data: png, uniformTypeIdentifier: "public.png")
        attachment.name = "widget-medium-empty"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// 桌面宿主替组件做的两件事，脱离宿主必须自己补上，否则出图是假象。
    ///
    /// 1. **背景色**：组件靠 `.containerBackground(for: .widget)` 上色，那个修饰符
    ///    只在真实宿主里生效。默认主题是 midnight（深底 + 近白字），早先这里垫
    ///    纯白，等于白字压白底——三张图几乎全白，只在 CI 日志里看着「字节数够大」。
    ///    现在垫主题自己的 `background`，与组件内部的解析结果同源。
    /// 2. **默认内边距**：iOS 17 起宿主会给 widget 内容加一层默认 content margins
    ///    （约 16pt）。没有它，文字会顶到边界甚至被裁掉半行，看着像布局溢出，
    ///    其实真机上不会。补上 16pt 才对得上真机。
    ///
    /// 两件事都是「宿主行为」，不是组件的逻辑，所以放在测试里模拟，不动生产代码。
    private static let hostContentMargin: CGFloat = 16

    @MainActor
    private func render(
        family: WidgetFamily,
        size: CGSize,
        snapshot: WidgetSnapshot? = .preview
    ) throws -> UIImage {
        let theme = WidgetTheme.resolved(for: .light)

        let content = WidgetEntryView(
            entry: SimpleEntry(date: Date(), snapshot: snapshot),
            familyOverride: family,
            schemeOverride: theme.appearance == .dark ? .dark : .light
        )
            .padding(Self.hostContentMargin)
            .frame(width: size.width, height: size.height)
            .background(theme.background)

        let renderer = ImageRenderer(content: content)
        renderer.scale = 3
        return try XCTUnwrap(renderer.uiImage, "\(family) 渲染返回 nil")
    }

    /// 采样整张图的亮度跨度（最亮 − 最暗，0…1）。
    ///
    /// 按宽高比缩到最长边 320 再统计。**不能缩太狠**：空数据态只有一个小图标
    /// 和一行小字，压到 64×64 时图标只剩三四个像素，颜色被周围背景平均掉，
    /// 量出来 0.32 而被判成「同色」——那是采样精度不足，不是对比度不足。
    ///
    /// 阈值 0.25 的分界：白字压白底那种假图跨度只有 0.02–0.19，
    /// 内容稀疏但正常的空态约 0.5，两边都不挨着。
    @MainActor
    private func luminanceSpread(_ image: UIImage) throws -> Double {
        let cgImage = try XCTUnwrap(image.cgImage, "取不到 CGImage")
        let sourceWidth = Double(cgImage.width)
        let sourceHeight = Double(cgImage.height)
        let scale = min(1, 320 / max(sourceWidth, sourceHeight))
        let width = max(1, Int(sourceWidth * scale))
        let height = max(1, Int(sourceHeight * scale))
        var pixels = [UInt8](repeating: 0, count: width * height * 4)

        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        XCTAssertTrue(drawn, "建 CGContext 失败")

        var darkest = 1.0
        var brightest = 0.0
        for index in stride(from: 0, to: pixels.count, by: 4) {
            let red = Double(pixels[index]) / 255
            let green = Double(pixels[index + 1]) / 255
            let blue = Double(pixels[index + 2]) / 255
            // Rec. 709 亮度权重
            let luminance = 0.2126 * red + 0.7152 * green + 0.0722 * blue
            darkest = min(darkest, luminance)
            brightest = max(brightest, luminance)
        }
        return brightest - darkest
    }
}
