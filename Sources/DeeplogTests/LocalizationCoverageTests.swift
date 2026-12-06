import Foundation
import XCTest
@testable import DeeplogApp

/// Localizable.xcstrings 的机器闸门。
///
/// 存在的理由：SwiftUI 在**缺 key** 时是静默回退英文原文的——漏翻在 CI 里原本是绿的，
/// 只要界面不崩，没人知道少了一句。只有把打进包里的那份资源读出来逐条校验，
/// 才能在 CI 里证明「译文真的进了包、且覆盖了每一条 key」。
///
/// 两种打包形态都认：
/// - 包里有 `Localizable.xcstrings`：直接校 JSON（信息最全，能看 state）。
/// - Xcode 把它编译成 `<lang>.lproj/Localizable.strings`：校编译产物（证明的就是用户实际拿到的）。
final class LocalizationCoverageTests: XCTestCase {

    /// 允许「译文 == key」的专有名词；除此之外一律算漏翻。
    private static let sameAsKeyAllowed: Set<String> = ["iCloud Sync", "Deeplog", "Deeplog Pro"]

    /// 占位符：%(位置$)?(类型)。类型只认编译器会为 Swift 插值生成的那几种。
    private static let placeholderPattern = #"%(?:(\d+)\$)?(lld|ld|d|@|f|\.\df)"#

    private static let requiredLanguages = ["zh-Hans", "zh-Hant"]

    // MARK: - 被测资源

    /// key → [语言: 译文]
    private struct Shipped {
        let sourceLanguage: String?
        /// true = 读到的是 .xcstrings 原件；false = 读到的是编译后的 .strings 表
        let isCatalogJSON: Bool
        let translations: [String: [String: String]]
        /// .xcstrings 才有的 state（编译后的 .strings 没有这个字段）
        let states: [String: [String: String]]
    }

    private func appBundle() throws -> Bundle {
        // AppModel 编在 App target 里，Bundle(for:) 拿到的就是 DeeplogApp.app
        Bundle(for: AppModel.self)
    }

    private func loadShipped() throws -> Shipped {
        let bundle = try appBundle()

        if let url = bundle.url(forResource: "Localizable", withExtension: "xcstrings") {
            return try loadCatalogJSON(at: url)
        }

        var translations: [String: [String: String]] = [:]
        var sawAnyTable = false
        for language in ["en"] + Self.requiredLanguages {
            guard let path = bundle.path(
                forResource: "Localizable",
                ofType: "strings",
                inDirectory: nil,
                forLocalization: language
            ) else { continue }
            sawAnyTable = true
            let table = (NSDictionary(contentsOfFile: path) as? [String: String]) ?? [:]
            for (key, value) in table {
                translations[key, default: [:]][language] = value
            }
        }

        guard sawAnyTable else {
            XCTFail(
                """
                包里既没有 Localizable.xcstrings，也没有任何 <lang>.lproj/Localizable.strings。
                bundle=\(bundle.bundlePath)
                可用本地化=\(bundle.localizations.sorted())
                相关资源=\(bundle.paths(forResourcesOfType: nil, inDirectory: nil).filter { $0.contains("lproj") || $0.contains("Localizable") })
                多半是 project.yml 里没给 target 声明 Resources/Localizable.xcstrings 资源条目。
                """
            )
            throw XCTSkip("没有本地化资源，后续断言无意义")
        }

        // 编译产物看不出基准语言：用 en 表是否出现间接判断（en 表缺失时不做基准语言断言）
        let sourceLanguage = translations.values.contains { $0["en"] != nil } ? "en" : nil
        return Shipped(
            sourceLanguage: sourceLanguage,
            isCatalogJSON: false,
            translations: translations,
            states: [:]
        )
    }

    private func loadCatalogJSON(at url: URL) throws -> Shipped {
        struct Catalog: Decodable {
            struct Unit: Decodable {
                let state: String?
                let value: String?
            }
            struct Localization: Decodable {
                let stringUnit: Unit?
            }
            struct Entry: Decodable {
                let localizations: [String: Localization]?
            }
            let sourceLanguage: String
            let strings: [String: Entry]
            let version: String
        }

        let data = try Data(contentsOf: url)
        let catalog = try JSONDecoder().decode(Catalog.self, from: data)
        var translations: [String: [String: String]] = [:]
        var states: [String: [String: String]] = [:]
        for (key, entry) in catalog.strings {
            for (language, localization) in entry.localizations ?? [:] {
                guard let unit = localization.stringUnit else { continue }
                translations[key, default: [:]][language] = unit.value ?? ""
                if let state = unit.state {
                    states[key, default: [:]][language] = state
                }
            }
        }
        return Shipped(
            sourceLanguage: catalog.sourceLanguage,
            isCatalogJSON: true,
            translations: translations,
            states: states
        )
    }

    // MARK: - 断言

    func testEveryKeyHasSimplifiedAndTraditionalChinese() throws {
        let shipped = try loadShipped()

        if let sourceLanguage = shipped.sourceLanguage {
            XCTAssertEqual(sourceLanguage, "en", "基准语言必须是 en（英文原文一字不改）")
        }
        XCTAssertGreaterThan(
            shipped.translations.count, 80,
            "目录里只有 \(shipped.translations.count) 条，像是没做完"
        )

        var failures: [String] = []
        for (key, byLanguage) in shipped.translations.sorted(by: { $0.key < $1.key }) {
            let keySpecs = Self.placeholders(in: key)
            if keySpecs.mixedPositional {
                failures.append("[\(key)] 英文 key 里位置参数与隐式参数混用，格式化会错位")
            }
            for language in Self.requiredLanguages {
                guard let value = byLanguage[language] else {
                    failures.append("[\(key)] 缺 \(language)")
                    continue
                }
                if shipped.isCatalogJSON {
                    XCTAssertEqual(
                        shipped.states[key]?[language], "translated",
                        "[\(key)] \(language) state 不是 translated"
                    )
                }
                if value.isEmpty {
                    failures.append("[\(key)] \(language) 译文为空")
                    continue
                }
                if value == key, !Self.sameAsKeyAllowed.contains(key) {
                    failures.append("[\(key)] \(language) 译文与 key 相同（漏翻）")
                }
                let valueSpecs = Self.placeholders(in: value)
                if valueSpecs.mixedPositional {
                    failures.append("[\(key)] \(language) 译文里位置参数与隐式参数混用")
                }
                if valueSpecs.byKind != keySpecs.byKind {
                    failures.append(
                        "[\(key)] \(language) 占位符不一致：key=\(keySpecs.byKind) 译文=\(valueSpecs.byKind)"
                    )
                }
            }
        }

        XCTAssertTrue(failures.isEmpty, "本地化自检失败：\n" + failures.joined(separator: "\n"))
    }

    /// 证明译文在运行时真的取得到（不是只有 JSON 里有字）。
    /// 这条是唯一能区分「目录进了包」与「目录只是躺在仓库里」的断言。
    func testSimplifiedChineseTakesEffectAtRuntime() throws {
        let bundle = try appBundle()
        _ = try loadShipped()

        let simplified = String(
            localized: "Start",
            bundle: bundle,
            locale: Locale(identifier: "zh-Hans")
        )
        XCTAssertNotEqual(simplified, "Start", "zh-Hans 没生效：catalog 没进 bundle，或 key 不存在")
        XCTAssertEqual(simplified, "开始")

        let traditional = String(
            localized: "Start",
            bundle: bundle,
            locale: Locale(identifier: "zh-Hant")
        )
        XCTAssertEqual(traditional, "開始")

        let english = String(localized: "Start", bundle: bundle, locale: Locale(identifier: "en"))
        XCTAssertEqual(english, "Start", "英文必须原样输出（基准语言不能被改）")
    }

    /// Widget 扩展读的是**自己 bundle** 里的那份目录：漏了 project.yml 里扩展的资源条目，
    /// 主 App 全中文、桌面组件仍是英文。扩展没嵌进测试宿主时跳过（不让它假红）。
    func testWidgetExtensionShipsItsOwnCatalog() throws {
        let bundle = try appBundle()
        guard let plugins = bundle.builtInPlugInsURL,
              let widget = Bundle(url: plugins.appendingPathComponent("DeeplogWidget.appex")) else {
            throw XCTSkip("测试宿主里没有嵌入 DeeplogWidget.appex（跳过，不判失败）")
        }
        let shippedHere = widget.url(forResource: "Localizable", withExtension: "xcstrings") != nil
        let compiled = widget.path(
            forResource: "Localizable",
            ofType: "strings",
            inDirectory: nil,
            forLocalization: "zh-Hans"
        ) != nil
        XCTAssertTrue(
            shippedHere || compiled,
            """
            DeeplogWidget.appex 里没有 zh-Hans 的 Localizable：project.yml 的 DeeplogWidget target
            少了一条 Resources/Localizable.xcstrings（buildPhase: resources）。
            """
        )
    }

    // MARK: - 占位符解析

    private struct Placeholders {
        var byKind: [String: Int] = [:]
        var mixedPositional = false
    }

    private static func placeholders(in text: String) -> Placeholders {
        var result = Placeholders()
        let regex = try! NSRegularExpression(pattern: placeholderPattern)
        let range = NSRange(text.startIndex..., in: text)
        var sawPositional = false
        var sawImplicit = false
        for match in regex.matches(in: text, range: range) {
            if match.range(at: 1).location == NSNotFound { sawImplicit = true } else { sawPositional = true }
            let kind = Range(match.range(at: 2), in: text).map { String(text[$0]) } ?? ""
            result.byKind[kind, default: 0] += 1
        }
        result.mixedPositional = sawPositional && sawImplicit
        return result
    }
}
