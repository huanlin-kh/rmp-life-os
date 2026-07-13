//
//  ExpeditionModels.swift
//  mylifeos
//

import Foundation
import SwiftUI

enum TaskLineType: String, CaseIterable, Identifiable {
    case mainLine = "主线"
    case sideLine = "支线"
    var id: String { rawValue }
}

struct ExpeditionTask: Identifiable, Equatable {
    let id: String
    let type: TaskLineType
    let title: String
    let subtitle: String
    let durationMinutes: String
    let cost: Int
    /// 与设计稿一致的「+x% 成长」短标签。
    let growthLabel: String
    let illustration: TaskIllustration
}

enum TaskIllustration: Equatable {
    case clipboardInField
    case cottageHill
    case archeryTarget
    /// 任务卡右侧切图（Assets 名称）。
    case asset(String)
}

struct TodayResults {
    var totalFocusMinutes: Int = 85
    var lootMultiplier: String = "x1.5"
}

enum MainTab: Int, CaseIterable, Identifiable {
    case blueprint = 0
    case insight = 1
    case action = 2
    case honor = 3
    case alliance = 4
    case base = 5

    var id: Int { rawValue }
    var title: String {
        switch self {
        case .blueprint: return "蓝图"
        case .insight: return "认知"
        case .action: return "行动"
        case .honor: return "荣耀"
        case .alliance: return "联盟"
        case .base: return "基地"
        }
    }
    var subtitleEN: String {
        switch self {
        case .blueprint: return "BLUEPRINT"
        case .insight: return "INSIGHT"
        case .action: return "START"
        case .honor: return "HONOR"
        case .alliance: return "ALLIANCE"
        case .base: return "BASE"
        }
    }
    var systemImage: String {
        switch self {
        case .blueprint: return "map"
        case .insight: return "book.fill"
        case .action: return "bolt.fill"
        case .honor: return "shield.fill"
        case .alliance: return "person.3.fill"
        case .base: return "building.2.fill"
        }
    }
    var accent: Color {
        switch self {
        case .blueprint: return Color(red: 0.45, green: 0.55, blue: 0.65)
        case .insight: return AppTheme.actionBlue
        case .action: return Color(red: 0.15, green: 0.65, blue: 0.35)
        case .honor: return Color(red: 0.88, green: 0.65, blue: 0.18)
        case .alliance: return Color(red: 0.55, green: 0.35, blue: 0.95)
        case .base: return Color(red: 0.82, green: 0.52, blue: 0.22)
        }
    }

    /// 仅此 Tab 一页一张完整全屏插画（含状态栏/Home Indicator）；禁止与其它页面共用“兜底草地”顶替。
    var fullScreenBackgroundAssetName: String {
        switch self {
        case .blueprint: return "img_bg_main"
        case .insight: return "9f9"
        case .action: return "0Volu"
        case .honor: return "0c9f"
        case .alliance: return "2cb2"
        case .base: return "73a"
        }
    }

    /// 若切图底部仍画有旧 TabBar，从底边裁掉若干 pt（只作用于底图图层）。联盟与蓝图需裁掉插画里「假底栏」，避免与真实 `BottomNavigationView` 叠成双栏。
    var fullScreenBackgroundBottomPaintedTabBarCrop: CGFloat {
        switch self {
        case .blueprint: return 0
        /// 联盟：`2cb2` 为整页插画，无底图假 TabBar；裁剪为 0 避免误裁插画。
        case .alliance, .base: return 0
        case .insight, .action, .honor: return 0
        }
    }

    /// 全屏底图垂直微调（负值 = 整体上移，仅作用于 `GamePageContainer` 背景层）。
    var fullScreenBackgroundVerticalOffset: CGFloat {
        switch self {
        case .action: return -20
        case .base: return -18
        default: return 0
        }
    }
}
