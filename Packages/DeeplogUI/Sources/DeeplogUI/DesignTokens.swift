import SwiftUI

// MARK: - App palette（两套克制配色，见 PROJECT_BRIEF 第 3 节）

/// 应用主题。方案 A 冷峻专注（深炭黑 + 冰蓝），方案 B 温润沉淀（暖米白 + 鼠尾草绿）。
/// 全部低饱和，规避高饱和暖金。
public enum Palette: String, CaseIterable, Sendable {
    case glacier
    case sage

    public var background: Color {
        switch self {
        case .glacier: return Color(white: 0.08)
        case .sage:    return Color(red: 0.96, green: 0.95, blue: 0.92)
        }
    }

    public var accent: Color {
        switch self {
        case .glacier: return Color(red: 0.62, green: 0.83, blue: 0.95)
        case .sage:    return Color(red: 0.55, green: 0.68, blue: 0.55)
        }
    }

    public var foreground: Color {
        switch self {
        case .glacier: return .white
        case .sage:    return Color(white: 0.15)
        }
    }

    /// 设置页里的展示名。
    public var label: String {
        switch self {
        case .glacier: return "Charcoal & Glacier"
        case .sage:    return "Warm & Sage"
        }
    }
}

private struct PaletteKey: EnvironmentKey {
    static let defaultValue: Palette = .glacier
}

extension EnvironmentValues {
    public var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

// MARK: - Project accent（Project.accentKey 的取值集合）

/// 每个项目的强调色，与主题无关、全部低饱和。
public enum ProjectAccent: String, CaseIterable, Sendable {
    case sage
    case glacier
    case clay
    case lavender
    case slate

    public var color: Color {
        switch self {
        case .sage:     return Color(red: 0.55, green: 0.68, blue: 0.55)
        case .glacier:  return Color(red: 0.62, green: 0.83, blue: 0.95)
        case .clay:     return Color(red: 0.80, green: 0.62, blue: 0.55)
        case .lavender: return Color(red: 0.65, green: 0.62, blue: 0.82)
        case .slate:    return Color(red: 0.58, green: 0.65, blue: 0.72)
        }
    }

    /// 容错解析：未知 key 回落到默认鼠尾草绿。
    public static func resolved(_ key: String) -> ProjectAccent {
        ProjectAccent(rawValue: key) ?? .sage
    }
}
