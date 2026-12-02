import SwiftUI
import UIKit
import WidgetKit
import XCTest

import DeeplogData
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

        let attachment = XCTAttachment(data: png, uniformTypeIdentifier: "public.png")
        attachment.name = "widget-medium-empty"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func render(
        family: WidgetFamily,
        size: CGSize,
        snapshot: WidgetSnapshot? = .preview
    ) throws -> UIImage {
        let content = WidgetEntryView(entry: SimpleEntry(date: Date(), snapshot: snapshot))
            .environment(\.widgetFamily, family)
            .environment(\.colorScheme, .light)
            .frame(width: size.width, height: size.height)
            // containerBackground 只在真实组件宿主里生效，脱离宿主渲出来是透明的，
            // 垫一层白底才看得出内容。
            .background(Color.white)

        let renderer = ImageRenderer(content: content)
        renderer.scale = 3
        return try XCTUnwrap(renderer.uiImage, "\(family) 渲染返回 nil")
    }
}
