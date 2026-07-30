import Foundation

/// 专注晶石奖励模式。
enum FocusCrystalMode: String, Codable, Sendable, Equatable {
    /// 普通模式：成功按时长累奖，失败无晶石。
    case normal
    /// 深渊契约：成功 = 普通奖励翻倍；失败扣除押注（押注 = 普通成功奖励）。
    case abyss
}

/// 单次专注结算结果（晶石口径；1 完整 15 分钟 = 1 单位）。
struct FocusCrystalSettlement: Equatable, Sendable {
    let mode: FocusCrystalMode
    let minutes: Int
    /// 普通模式成功应发晶石（亦为深渊押注基准）。
    let unitReward: Int
    /// 深渊模式下的押注晶石；普通模式为 0。
    let stake: Int
    let completed: Bool
    /// 对本局行动晶石余额的增减（可为负）。
    let crystalDelta: Int

    var successRewardPreview: Int {
        switch mode {
        case .normal: return unitReward
        case .abyss: return unitReward * 2
        }
    }

    var failDeltaPreview: Int {
        switch mode {
        case .normal: return 0
        case .abyss: return -stake
        }
    }
}

/// 普通模式 / 深渊契约模式的行动晶石奖励规则（唯一演算入口）。
///
/// 普通：每满 15 分钟成功 +1 晶石；失败 0。
/// 深渊：押注 = 普通成功奖励；成功获得翻倍（2×）；失败扣除押注。
enum FocusCrystalRewardRules {
    static let minutesPerCrystalUnit = 15

    /// 普通模式成功奖励：`floor(minutes / 15)`。
    static func normalSuccessReward(minutes: Int) -> Int {
        let resolved = max(0, minutes)
        return resolved / minutesPerCrystalUnit
    }

    /// 深渊押注晶石（与普通成功奖励相等）。
    static func abyssStake(minutes: Int) -> Int {
        normalSuccessReward(minutes: minutes)
    }

    /// 深渊成功奖励 = 普通奖励 × 2。
    static func abyssSuccessReward(minutes: Int) -> Int {
        normalSuccessReward(minutes: minutes) * 2
    }

    static func settle(
        mode: FocusCrystalMode,
        minutes: Int,
        completed: Bool,
        abyssStakeOverride: Int? = nil
    ) -> FocusCrystalSettlement {
        let unitFromMinutes = normalSuccessReward(minutes: minutes)
        switch mode {
        case .normal:
            return FocusCrystalSettlement(
                mode: .normal,
                minutes: max(0, minutes),
                unitReward: unitFromMinutes,
                stake: 0,
                completed: completed,
                crystalDelta: completed ? unitFromMinutes : 0
            )
        case .abyss:
            let stake = max(0, abyssStakeOverride ?? unitFromMinutes)
            return FocusCrystalSettlement(
                mode: .abyss,
                minutes: max(0, minutes),
                unitReward: stake,
                stake: stake,
                completed: completed,
                crystalDelta: completed ? stake * 2 : -stake
            )
        }
    }
}
