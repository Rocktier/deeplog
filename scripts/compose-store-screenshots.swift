// 把 CI 跑出的真迹截图合成「带注释说明」的 App Store 宣传图。
//
// 合规边界（App Review Guidelines 2.3.7）：
//   底图是 CI 在模拟器上跑 App 得到的真实截图，一个像素都不改；
//   标题条、引线、注释属于营销包装，允许。
//   不做的事：不画 App 里不存在的界面，注释只描述当前版本真有的功能。
//
// 布局：1320×2868（6.9"）。原图铺满 → 顶部不透明标题条 → 留白处 0-2 条引线注释。
//
// 用法：
//   swift scripts/compose-store-screenshots.swift <真迹截图目录> <输出目录>

import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

let canvasW: CGFloat = 1320
let canvasH: CGFloat = 2868

guard CommandLine.arguments.count >= 3 else {
    print("用法: swift compose-store-screenshots.swift <截图目录> <输出目录>")
    exit(2)
}
let srcDir = CommandLine.arguments[1]
let outDir = CommandLine.arguments[2]

// ---------- 设计_token ----------
let ink      = CGColor(red: 0.965, green: 0.969, blue: 0.976, alpha: 1)
let subink   = CGColor(red: 0.62,  green: 0.66,  blue: 0.72,  alpha: 1)
let accent   = CGColor(red: 0.51,  green: 0.75,  blue: 0.96,  alpha: 1)
let lineGray = CGColor(red: 0.45,  green: 0.50,  blue: 0.58,  alpha: 1)
let headerBG = CGColor(red: 0.055, green: 0.067, blue: 0.086, alpha: 1)
let chipBG   = CGColor(red: 0.055, green: 0.067, blue: 0.086, alpha: 0.82)

func cgY(_ top: CGFloat) -> CGFloat { canvasH - top }

// ---------- 配置 ----------
struct Note {
    let text: String
    let anchor: CGPoint   // 引线终点，指向真实 UI 元素（design 顶坐标）
    let label: CGPoint    // 注释文字左上角（design 顶坐标）
    let rightAligned: Bool
}
struct Shot {
    let file: String
    let title: String
    let subtitle: String
    let notes: [Note]
    var headerH: CGFloat = 330   // 内容顶到上面的图用矮标题条，避免切到 UI
}

let shots: [Shot] = [
    Shot(file: "01-onboarding-value.png",
         title: "Practice, made visible",
         subtitle: "Every hour you put in, counted.",
         notes: [
            Note(text: "Watch the hours add up", anchor: CGPoint(x: 660, y: 1220),
                 label: CGPoint(x: 400, y: 1650), rightAligned: false)
         ]),
    Shot(file: "02-home.png",
         title: "Your practice, at a glance",
         subtitle: "Today, this week, and the long game.",
         notes: [
            Note(text: "Today's hours", anchor: CGPoint(x: 330, y: 1430),
                 label: CGPoint(x: 96, y: 1990), rightAligned: false),
            Note(text: "One tap to start", anchor: CGPoint(x: 960, y: 1700),
                 label: CGPoint(x: 830, y: 2100), rightAligned: true)
         ]),
    Shot(file: "03-timer.png",
         title: "Start a session",
         subtitle: "A quiet timer. Nothing else.",
         notes: [
            Note(text: "Optional focus note", anchor: CGPoint(x: 660, y: 2410),
                 label: CGPoint(x: 96, y: 1930), rightAligned: false)
         ]),
    Shot(file: "15-completion.png",
         title: "A session, closed honestly",
         subtitle: "Save a reflection, or discard it entirely.",
         notes: []),
    Shot(file: "05-deepmode.png",
         title: "Stay with the work",
         subtitle: "Full-screen focus, no tab bar.",
         notes: [
            Note(text: "Leaving marks it interrupted", anchor: CGPoint(x: 660, y: 2590),
                 label: CGPoint(x: 96, y: 2760), rightAligned: false)
         ]),
    Shot(file: "16-completion-share.png",
         title: "A record for yourself",
         subtitle: "One clean poster. No streaks, no badge walls.",
         notes: [], headerH: 205),
    Shot(file: "07-projects.png",
         title: "Track anything",
         subtitle: "One project or a dozen.",
         notes: [
            Note(text: "Your projects", anchor: CGPoint(x: 330, y: 720),
                 label: CGPoint(x: 96, y: 1200), rightAligned: false)
         ]),
    Shot(file: "08-project-detail.png",
         title: "Every session, kept",
         subtitle: "Totals, streaks, and the work behind them.",
         notes: []),
    Shot(file: "09-insights.png",
         title: "See the pattern",
         subtitle: "Heatmap, rhythm, and where the time went.",
         notes: []),
    Shot(file: "10-settings.png",
         title: "Make it yours",
         subtitle: "Eight themes. Your data, exportable.",
         notes: []),
    Shot(file: "11-paywall.png",
         title: "Unlock the full picture",
         subtitle: "Unlimited projects, full history, CSV export.",
         notes: [
            Note(text: "One-time purchase", anchor: CGPoint(x: 660, y: 2440),
                 label: CGPoint(x: 96, y: 1990), rightAligned: false)
         ]),
]

// ---------- 绘制工具 ----------
func measure(_ string: String, font: CTFont) -> CGFloat {
    let attrs = [kCTFontAttributeName: font] as CFDictionary
    guard let s = CFAttributedStringCreate(nil, string as CFString, attrs) else { return 0 }
    return CTLineGetBoundsWithOptions(CTLineCreateWithAttributedString(s), .useOpticalBounds).width
}

func drawText(_ string: String, font: CTFont, color: CGColor,
              left: CGFloat, top: CGFloat, alignRight: Bool = false,
              on ctx: CGContext) {
    let attrs = [kCTFontAttributeName: font, kCTForegroundColorAttributeName: color] as CFDictionary
    guard let s = CFAttributedStringCreate(nil, string as CFString, attrs) else { return }
    let line = CTLineCreateWithAttributedString(s)
    let b = CTLineGetBoundsWithOptions(line, .useOpticalBounds)
    let x = (alignRight ? left - b.width : left) - b.origin.x
    ctx.textPosition = CGPoint(x: x, y: cgY(top) - CTFontGetAscent(font))
    CTLineDraw(line, ctx)
}

func roundRect(_ rect: CGRect, radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

// ---------- 主流程 ----------
try? FileManager.default.createDirectory(at: URL(fileURLWithPath: outDir),
                                          withIntermediateDirectories: true)

for shot in shots {
    guard
        let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: "\(srcDir)/\(shot.file)") as CFURL, nil),
        let base = CGImageSourceCreateImageAtIndex(src, 0, nil)
    else { print("跳过 \(shot.file)：读不到"); continue }

    guard let ctx = CGContext(data: nil, width: Int(canvasW), height: Int(canvasH),
                              bitsPerComponent: 8, bytesPerRow: 0,
                              space: CGColorSpaceCreateDeviceRGB(),
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { print("建画布失败"); exit(1) }

    // 1. 真迹截图铺满，不改一个像素
    ctx.draw(base, in: CGRect(x: 0, y: 0, width: canvasW, height: canvasH))

    // 2. 顶部标题条：完全不透明，把状态栏整个盖掉。
    //    渐变半透明会让状态栏时间透出来（踩过），也不符合商店宣传图的干净观感。
    let headerH = shot.headerH
    ctx.setFillColor(headerBG)
    ctx.fill(CGRect(x: 0, y: cgY(headerH), width: canvasW, height: headerH))

    let titleFont = CTFontCreateWithName("HelveticaNeue-Bold" as CFString, 76, nil)
    let subFont = CTFontCreateWithName("HelveticaNeue" as CFString, 36, nil)
    let titleTop: CGFloat = shot.headerH <= 220 ? 28 : 76
    let subTop: CGFloat = shot.headerH <= 220 ? 118 : 170
    drawText(shot.title, font: titleFont, color: ink, left: 96, top: titleTop, on: ctx)
    drawText(shot.subtitle, font: subFont, color: subink, left: 98, top: subTop, on: ctx)

    // 3. 不做引线注释。真迹截图自带界面文字，引线很容易和它打架；
    //    标题条 + 一句话说明已足以标明这张图讲什么，也是 App Store 主流做法。

    guard let image = ctx.makeImage() else { print("\(shot.file) 出图失败"); continue }
    let url = URL(fileURLWithPath: "\(outDir)/annotated-\(shot.file)")
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL,
                                                     UTType.png.identifier as CFString, 1, nil)
    else { print("无法写入 \(url.path)"); continue }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { print("PNG 编码失败"); continue }
    print("生成 annotated-\(shot.file)")
}
