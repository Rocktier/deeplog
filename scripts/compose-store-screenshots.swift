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
//   swift scripts/compose-store-screenshots.swift <真迹截图目录> <输出目录> [语言码] [--walkthrough]
// 语言码省略 = en；支持 en / zh-Hans / zh-Hant / ja / ko / de / es / pt-BR / fr。
// --walkthrough = 用 CI 本地化走查产出的 5 张关键页（而非正式 11 张），文件名带语言前缀。
// 标题与副标题按语种从本文件顶部的 `copy` 表读取，缺失回落 en。

import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

let canvasW: CGFloat = 1320
let canvasH: CGFloat = 2868

guard CommandLine.arguments.count >= 3 else {
    print("用法: swift compose-store-screenshots.swift <截图目录> <输出目录> [语言码]")
    exit(2)
}
let srcDir = CommandLine.arguments[1]
let outDir = CommandLine.arguments[2]
let lang = CommandLine.arguments.count >= 4 ? CommandLine.arguments[3] : "en"
// 第 4 个参数为 --walkthrough 时用走查 5 张图（CI 本地化 run 产物），否则用正式 11 张。
let walkthrough = CommandLine.arguments.contains("--walkthrough")

// ---------- 多语言文案 ----------
// Card D · 多语言宣传图标题表
// 结构: [语言: [文件名(去掉 .png): (title, subtitle)]]
// 未列出的语言回落到 en；未列出的文件用该语言的通用回落。
let copy: [String: [String: (String, String)]] = [
    "en": [
        "01-onboarding-value": ("Practice, made visible", "Every hour you put in, counted."),
        "02-home": ("Your practice, at a glance", "Today, this week, and the long game."),
        "03-timer": ("Start a session", "A quiet timer. Nothing else."),
        "15-completion": ("A session, closed honestly", "Save a reflection, or discard it entirely."),
        "05-deepmode": ("Stay with the work", "Full-screen focus, no tab bar."),
        "16-completion-share": ("A record for yourself", "One clean poster. No streaks, no badge walls."),
        "07-projects": ("Track anything", "One project or a dozen."),
        "08-project-detail": ("Every session, kept", "Totals, streaks, and the work behind them."),
        "09-insights": ("See the pattern", "Heatmap, rhythm, and where the time went."),
        "10-settings": ("Make it yours", "Eight themes. Your data, exportable."),
        "11-paywall": ("Unlock the full picture", "Unlimited projects, full history, CSV export."),
    ],
    "zh-Hans": [
        "01-onboarding-value": ("让投入看得见", "你付出的每一小时，都算数。"),
        "02-home": ("一眼看清你的练习", "今天、本周，还有更长的路。"),
        "03-timer": ("开始一次练习", "安静的计时器，仅此而已。"),
        "15-completion": ("如实收尾", "写下复盘，或彻底丢弃。"),
        "05-deepmode": ("专注在手头的事", "全屏专注，没有标签栏。"),
        "16-completion-share": ("留给自己的记录", "一张干净的海报，没有连胜和徽章墙。"),
        "07-projects": ("什么都能练", "一个项目，或十几个。"),
        "08-project-detail": ("每一次都留着", "总量、连续天数，和背后的功夫。"),
        "09-insights": ("看见规律", "热力图、节律，以及时间去了哪里。"),
        "10-settings": ("按你的方式来", "八款主题，数据可导出。"),
        "11-paywall": ("解锁完整图景", "无限项目、完整历史、CSV 导出。"),
    ],
    "zh-Hant": [
        "01-onboarding-value": ("讓投入看得見", "你付出的每一小時，都算數。"),
        "02-home": ("一眼看清你的練習", "今天、本週，還有更長的路。"),
        "03-timer": ("開始一次練習", "安靜的計時器，僅此而已。"),
        "15-completion": ("如實收尾", "寫下回顧，或徹底丟棄。"),
        "05-deepmode": ("專注在手頭的事", "全螢幕專注，沒有標籤欄。"),
        "16-completion-share": ("留給自己的記錄", "一張乾淨的海報，沒有連續天數和徽章牆。"),
        "07-projects": ("什麼都能練", "一個專案，或十幾個。"),
        "08-project-detail": ("每一次都留著", "總量、連續天數，和背後的功夫。"),
        "09-insights": ("看見規律", "熱力圖、節律，以及時間去了哪裡。"),
        "10-settings": ("按你的方式來", "八款主題，資料可匯出。"),
        "11-paywall": ("解鎖完整圖景", "無限專案、完整歷史、CSV 匯出。"),
    ],
    "ja": [
        "01-onboarding-value": ("積み上げが見える", "入れた時間は、すべて数えます。"),
        "02-home": ("練習がひと目でわかる", "今日、今週、そして長い先まで。"),
        "03-timer": ("セッションを始める", "静かなタイマー。それだけ。"),
        "15-completion": ("正直に締めくくる", "振り返りを書くか、完全に捨てるか。"),
        "05-deepmode": ("作業に留まる", "全画面の集中。タブバーはありません。"),
        "16-completion-share": ("自分のための記録", "一枚のきれいなポスター。連続記録もバッジもなし。"),
        "07-projects": ("何でも記録", "ひとつでも、十個でも。"),
        "08-project-detail": ("毎回が残る", "合計、継続、そしてその裏の積み上げ。"),
        "09-insights": ("傾向が見える", "ヒートマップ、リズム、時間の行方。"),
        "10-settings": ("自分らしく", "8 つのテーマ。データは書き出せます。"),
        "11-paywall": ("全体像を手にする", "プロジェクト無制限、完全な履歴、CSV 書き出し。"),
    ],
    "ko": [
        "01-onboarding-value": ("쌓임이 보입니다", "들인 시간은 모두 기록됩니다."),
        "02-home": ("연습을 한눈에", "오늘, 이번 주, 그리고 더 긴 미래까지."),
        "03-timer": ("세션 시작", "조용한 타이머. 그게 전부예요."),
        "15-completion": ("정직하게 마무리", "회고를 남기거나 완전히 버리거나."),
        "05-deepmode": ("작업에 머무르기", "전체 화면 집중. 탭 바는 없어요."),
        "16-completion-share": ("나를 위한 기록", "깔끔한 포스터 한 장. 연속 기록도 배지도 없어요."),
        "07-projects": ("무엇이든 기록", "프로젝트 하나든 열 개든."),
        "08-project-detail": ("모든 순간이 남아요", "합계, 꾸준함, 그리고 그 뒤의 노력."),
        "09-insights": ("패턴을 보세요", "히트맵, 리듬, 시간이 어디로 갔는지."),
        "10-settings": ("내 방식대로", "8가지 테마. 데이터 내보내기 가능."),
        "11-paywall": ("전체 그림 보기", "프로젝트 무제한, 전체 기록, CSV 내보내기."),
    ],
    "de": [
        "01-onboarding-value": ("Praxis wird sichtbar", "Jede Stunde zählt, die Sie investieren."),
        "02-home": ("Ihre Praxis auf einen Blick", "Heute, diese Woche und der lange Weg."),
        "03-timer": ("Session starten", "Ein leiser Timer. Sonst nichts."),
        "15-completion": ("Ehrlich abgeschlossen", "Rückblick speichern oder ganz verwerfen."),
        "05-deepmode": ("Bei der Arbeit bleiben", "Vollbild-Fokus, ohne Tab-Leiste."),
        "16-completion-share": ("Ein Log für sich selbst", "Ein sauberes Plakat. Keine Serien, keine Abzeichen."),
        "07-projects": ("Alles verfolgen", "Ein Projekt oder ein Dutzend."),
        "08-project-detail": ("Jede Session bleibt", "Summen, Serien und die Arbeit dahinter."),
        "09-insights": ("Muster erkennen", "Heatmap, Rhythmus und wohin die Zeit ging."),
        "10-settings": ("Machen Sie es zu Ihrem", "Acht Designs. Ihre Daten, exportierbar."),
        "11-paywall": ("Das ganze Bild freischalten", "Unbegrenzte Projekte, voller Verlauf, CSV-Export."),
    ],
    "es": [
        "01-onboarding-value": ("Tu práctica, visible", "Cada hora que inviertes, contada."),
        "02-home": ("Tu práctica de un vistazo", "Hoy, esta semana y el largo plazo."),
        "03-timer": ("Inicia una sesión", "Un temporizador silencioso. Nada más."),
        "15-completion": ("Cerrar con honestidad", "Guarda una reflexión o descártala por completo."),
        "05-deepmode": ("Quédate con el trabajo", "Concentración a pantalla completa, sin barra de pestañas."),
        "16-completion-share": ("Un registro para ti", "Un póster limpio. Sin rachas ni insignias."),
        "07-projects": ("Registra lo que quieras", "Un proyecto o una docena."),
        "08-project-detail": ("Cada sesión, guardada", "Totales, rachas y el trabajo detrás."),
        "09-insights": ("Ve el patrón", "Mapa de calor, ritmo y adónde fue el tiempo."),
        "10-settings": ("Hazlo tuyo", "Ocho temas. Tus datos, exportables."),
        "11-paywall": ("El panorama completo", "Proyectos ilimitados, historial completo, exportación CSV."),
    ],
    "pt-BR": [
        "01-onboarding-value": ("Sua prática, visível", "Cada hora investida, registrada."),
        "02-home": ("Sua prática de relance", "Hoje, esta semana e o longo prazo."),
        "03-timer": ("Inicie uma sessão", "Um cronômetro silencioso. Só isso."),
        "15-completion": ("Encerrar com honestidade", "Salve um registro ou descarte por completo."),
        "05-deepmode": ("Fique com o trabalho", "Foco em tela cheia, sem barra de abas."),
        "16-completion-share": ("Um registro para você", "Um pôster limpo. Sem sequências ou emblemas."),
        "07-projects": ("Registre o que quiser", "Um projeto ou uma dúzia."),
        "08-project-detail": ("Cada sessão, guardada", "Totais, sequências e o trabalho por trás."),
        "09-insights": ("Veja o padrão", "Mapa de calor, ritmo e para onde foi o tempo."),
        "10-settings": ("Faça seu", "Oito temas. Seus dados, exportáveis."),
        "11-paywall": ("O panorama completo", "Projetos ilimitados, histórico completo, exportação CSV."),
    ],
    "fr": [
        "01-onboarding-value": ("Votre pratique, visible", "Chaque heure investie, comptée."),
        "02-home": ("Votre pratique en un coup d’œil", "Aujourd’hui, cette semaine, et le long terme."),
        "03-timer": ("Démarrer une session", "Un chrono silencieux. Rien de plus."),
        "15-completion": ("Clôturer honnêtement", "Enregistrez un retour ou supprimez tout."),
        "05-deepmode": ("Restez avec le travail", "Concentration plein écran, sans barre d’onglets."),
        "16-completion-share": ("Un journal pour vous", "Une affiche nette. Pas de séries, pas de badges."),
        "07-projects": ("Suivez ce que vous voulez", "Un projet ou une douzaine."),
        "08-project-detail": ("Chaque session, conservée", "Totaux, séries et le travail derrière."),
        "09-insights": ("Voyez le motif", "Carte de chaleur, rythme et destination du temps."),
        "10-settings": ("Faites-le vôtre", "Huit thèmes. Vos données, exportables."),
        "11-paywall": ("Le tableau complet", "Projets illimités, historique complet, export CSV."),
    ],
]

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
    let notes: [Note]
    var headerH: CGFloat = 330   // 内容顶到上面的图用矮标题条，避免切到 UI
}

let shots: [Shot] = [
    Shot(file: "01-onboarding-value.png",
         notes: [
            Note(text: "Watch the hours add up", anchor: CGPoint(x: 660, y: 1220),
                 label: CGPoint(x: 400, y: 1650), rightAligned: false)
         ]),
    Shot(file: "02-home.png",
         notes: [
            Note(text: "Today's hours", anchor: CGPoint(x: 330, y: 1430),
                 label: CGPoint(x: 96, y: 1990), rightAligned: false),
            Note(text: "One tap to start", anchor: CGPoint(x: 960, y: 1700),
                 label: CGPoint(x: 830, y: 2100), rightAligned: true)
         ]),
    Shot(file: "03-timer.png",
         notes: [
            Note(text: "Optional focus note", anchor: CGPoint(x: 660, y: 2410),
                 label: CGPoint(x: 96, y: 1930), rightAligned: false)
         ]),
    Shot(file: "15-completion.png",
         notes: []),
    Shot(file: "05-deepmode.png",
         notes: [
            Note(text: "Leaving marks it interrupted", anchor: CGPoint(x: 660, y: 2590),
                 label: CGPoint(x: 96, y: 2760), rightAligned: false)
         ]),
    Shot(file: "16-completion-share.png",
         notes: [], headerH: 205),
    Shot(file: "07-projects.png",
         notes: [
            Note(text: "Your projects", anchor: CGPoint(x: 330, y: 720),
                 label: CGPoint(x: 96, y: 1200), rightAligned: false)
         ]),
    Shot(file: "08-project-detail.png",
         notes: []),
    Shot(file: "09-insights.png",
         notes: []),
    Shot(file: "10-settings.png",
         notes: []),
    Shot(file: "11-paywall.png",
         notes: [
            Note(text: "One-time purchase", anchor: CGPoint(x: 660, y: 2440),
                 label: CGPoint(x: 96, y: 1990), rightAligned: false)
         ]),
]

// 本地化走查（`testCaptureLocalizedScreens`）只截 5 张关键页，命名与正式图不同。
// --walkthrough 模式用这套：走查文件名 → 复用正式图的标题文案（值即正式图文件名）。
let walkthroughCopyKey: [String: String] = [
    "01-completion": "15-completion",
    "02-home": "02-home",
    "03-settings": "10-settings",
    "04-projects": "07-projects",
    "05-insights": "09-insights",
]
let walkthroughShots: [Shot] = [
    Shot(file: "01-completion.png", notes: []),
    Shot(file: "02-home.png", notes: []),
    Shot(file: "03-settings.png", notes: []),
    Shot(file: "04-projects.png", notes: []),
    Shot(file: "05-insights.png", notes: []),
]

// ---------- 绘制工具 ----------
func measure(_ string: String, font: CTFont) -> CGFloat {
    let attrs = [kCTFontAttributeName: font] as CFDictionary
    guard let s = CFAttributedStringCreate(nil, string as CFString, attrs) else { return 0 }
    return CTLineGetBoundsWithOptions(CTLineCreateWithAttributedString(s), .useOpticalBounds).width
}

/// 把字号缩到能塞进 `maxWidth`，保底 `minSize`。
///
/// 标题条是固定 96pt 左右内边距，76pt 的字号对英语刚好，对法语/德语/葡语这类
/// 长词语言就溢出了（"Une session, clôturée honnêtement" 曾直接切到画布外）。
/// 字宽与字号近似线性，按比例先一步算准，再逐步收敛防测量误差。
func fittedFont(_ text: String, name: String, size: CGFloat,
                maxWidth: CGFloat, minSize: CGFloat) -> CTFont {
    var fontSize = size
    var font = CTFontCreateWithName(name as CFString, fontSize, nil)
    var width = measure(text, font: font)
    var guardCount = 0
    while width > maxWidth && fontSize > minSize && guardCount < 24 {
        fontSize = max(minSize, fontSize * (maxWidth / width) * 0.995)
        font = CTFontCreateWithName(name as CFString, fontSize, nil)
        width = measure(text, font: font)
        guardCount += 1
    }
    return font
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

// CI 导出的截图文件名带语言前缀（es-02-home.png / pt-BR-02-home.png），
// 仓库里留存的旧素材则不带。两种都认：先找裸名，再找 `<lang>-<name>`。
func resolveSource(_ file: String) -> String? {
    let fm = FileManager.default
    let plain = "\(srcDir)/\(file)"
    if fm.fileExists(atPath: plain) { return plain }
    let prefixed = "\(srcDir)/\(lang)-\(file)"
    if fm.fileExists(atPath: prefixed) { return prefixed }
    return nil
}

for shot in walkthrough ? walkthroughShots : shots {
    guard let sourcePath = resolveSource(shot.file),
        let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: sourcePath) as CFURL, nil),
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

    // 按语言取文案：先查本语言，缺失回落 en，再缺失用文件名占位（便于发现漏配）
    let baseName = (shot.file as NSString).deletingPathExtension
    // 走查图文件名与正式图不同，先映射到正式图的 key 再查文案
    let copyKey = walkthrough ? (walkthroughCopyKey[baseName] ?? baseName) : baseName
    let pair = copy[lang]?[copyKey] ?? copy["en"]?[copyKey] ?? ("Deeplog", baseName)
    let (title, subtitle) = pair

    // CJK 与拉丁分字体：Helvetica Neue 不含 CJK，CoreText 会回退到系统字体，
    // 但回退字体字重/基线不齐；按语言显式指定才稳。
    // 简体/繁体共用 PingFang（繁体字形由系统负责），日文用 Hiragino Sans，韩文用 Apple SD Gothic Neo。
    let titleFontName: String
    let subFontName: String
    switch lang {
    case "zh-Hans", "zh-Hant":
        titleFontName = "PingFangSC-Semibold"; subFontName = "PingFangSC-Regular"
    case "ja":
        titleFontName = "HiraginoSans-W6"; subFontName = "HiraginoSans-W3"
    case "ko":
        titleFontName = "AppleSDGothicNeo-Bold"; subFontName = "AppleSDGothicNeo-Regular"
    default:
        titleFontName = "HelveticaNeue-Bold"; subFontName = "HelveticaNeue"
    }
    // 标题条左右各留 96pt，可用宽度 1128；留 28pt 余量防最右字形贴边。
    let textMaxWidth: CGFloat = canvasW - 96 * 2 - 28
    let titleFont = fittedFont(title, name: titleFontName, size: 76,
                               maxWidth: textMaxWidth, minSize: 46)
    let subFont = fittedFont(subtitle, name: subFontName, size: 36,
                             maxWidth: textMaxWidth, minSize: 26)
    let titleTop: CGFloat = shot.headerH <= 220 ? 28 : 76
    let subTop: CGFloat = shot.headerH <= 220 ? 118 : 170
    drawText(title, font: titleFont, color: ink, left: 96, top: titleTop, on: ctx)
    drawText(subtitle, font: subFont, color: subink, left: 98, top: subTop, on: ctx)

    // 3. 不做引线注释。真迹截图自带界面文字，引线很容易和它打架；
    //    标题条 + 一句话说明已足以标明这张图讲什么，也是 App Store 主流做法。

    guard let image = ctx.makeImage() else { print("\(shot.file) 出图失败"); continue }
    let prefix = lang == "en" ? "annotated" : "annotated-\(lang)"
    let url = URL(fileURLWithPath: "\(outDir)/\(prefix)-\(shot.file)")
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL,
                                                     UTType.png.identifier as CFString, 1, nil)
    else { print("无法写入 \(url.path)"); continue }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { print("PNG 编码失败"); continue }
    print("生成 annotated-\(shot.file)")
}
