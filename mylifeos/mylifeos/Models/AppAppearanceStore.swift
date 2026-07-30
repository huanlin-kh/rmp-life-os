import SwiftUI

/// 应用外观模式（仅作用于成长详情弹层等显式订阅方）。
enum AppAppearanceMode: String, Equatable, CaseIterable {
    case dark
    case day

    var title: String {
        switch self {
        case .dark: return "暗黑模式"
        case .day: return "白天模式"
        }
    }
}

enum AppAppearanceStore {
    static let modeKey = "appearance_mode_v1"

    static func mode(in defaults: UserDefaults = .standard) -> AppAppearanceMode {
        guard let raw = defaults.string(forKey: modeKey),
              let mode = AppAppearanceMode(rawValue: raw)
        else { return .dark }
        return mode
    }

    static func setMode(_ mode: AppAppearanceMode, in defaults: UserDefaults = .standard) {
        defaults.set(mode.rawValue, forKey: modeKey)
    }
}

/// 成长详情弹层色板（暗黑 = 现网；白天 = 仿深渊设置浅色卡）。
struct GrowthDetailAppearanceTokens: Equatable {
    var sheetBackground: Color
    var cardFill: Color
    var primaryText: Color
    var secondaryText: Color
    var ctaFill: Color
    var selectedChipFill: Color
    var selectedChipText: Color
    var unselectedChipFill: Color
    var unselectedChipText: Color
    var successStatus: Color
    var unfinishedStatus: Color
    var divider: Color

    static func tokens(for mode: AppAppearanceMode) -> GrowthDetailAppearanceTokens {
        switch mode {
        case .dark:
            return GrowthDetailAppearanceTokens(
                sheetBackground: Color(red: 0.10, green: 0.12, blue: 0.16).opacity(0.92),
                cardFill: Color.white.opacity(0.08),
                primaryText: .white,
                secondaryText: Color.white.opacity(0.72),
                ctaFill: Color(red: 0.20, green: 0.52, blue: 0.94),
                selectedChipFill: Color(red: 0.55, green: 0.82, blue: 1.0),
                selectedChipText: Color.black.opacity(0.88),
                unselectedChipFill: Color.white.opacity(0.10),
                unselectedChipText: Color(red: 0.55, green: 0.82, blue: 1.0),
                successStatus: Color(red: 0.42, green: 0.92, blue: 0.72),
                unfinishedStatus: Color.white.opacity(0.72),
                divider: Color.white.opacity(0.12)
            )
        case .day:
            return GrowthDetailAppearanceTokens(
                sheetBackground: Color(red: 0.94, green: 0.96, blue: 0.98),
                cardFill: Color.white,
                primaryText: Color(red: 0.12, green: 0.14, blue: 0.18),
                secondaryText: Color(red: 0.45, green: 0.48, blue: 0.55),
                ctaFill: Color(red: 0.20, green: 0.52, blue: 0.94),
                selectedChipFill: Color(red: 0.55, green: 0.40, blue: 0.92),
                selectedChipText: .white,
                unselectedChipFill: Color(red: 0.90, green: 0.93, blue: 0.96),
                unselectedChipText: Color(red: 0.28, green: 0.32, blue: 0.38),
                successStatus: Color(red: 0.18, green: 0.68, blue: 0.42),
                unfinishedStatus: Color(red: 0.55, green: 0.58, blue: 0.64),
                divider: Color.black.opacity(0.08)
            )
        }
    }
}
