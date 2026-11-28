import SwiftUI
import DeeplogUI
import Observation

/// 主题选择控制器：单一主题 或 跟随系统深浅色（浅/深各记住最近选择）。
/// 持久化键：themeSelected / themeLight / themeDark / themeFollowSystem。
@MainActor
@Observable
final class ThemeController {
    var selected: Theme
    var lightTheme: Theme
    var darkTheme: Theme
    var followSystem: Bool

    init() {
        let d = UserDefaults.standard
        selected = Theme.resolved(d.string(forKey: "themeSelected") ?? "midnight")
        lightTheme = Theme.resolved(d.string(forKey: "themeLight") ?? "green")
        darkTheme = Theme.resolved(d.string(forKey: "themeDark") ?? "midnight")
        followSystem = d.bool(forKey: "themeFollowSystem")
    }

    /// 按系统外观解析当前主题（followSystem 关闭时用 selected）。
    func resolve(for scheme: ColorScheme) -> Theme {
        followSystem ? (scheme == .dark ? darkTheme : lightTheme) : selected
    }

    func select(_ theme: Theme) {
        selected = theme
        UserDefaults.standard.set(theme.id, forKey: "themeSelected")
        if theme.appearance == .light {
            lightTheme = theme
            UserDefaults.standard.set(theme.id, forKey: "themeLight")
        } else {
            darkTheme = theme
            UserDefaults.standard.set(theme.id, forKey: "themeDark")
        }
    }

    func setFollowSystem(_ on: Bool) {
        followSystem = on
        UserDefaults.standard.set(on, forKey: "themeFollowSystem")
    }
}
