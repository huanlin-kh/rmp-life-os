import Foundation

struct PerformanceRecordDisplayModel: Equatable {
    let characterAssetName: String
    let greetingName: String
    let level: Int
    let xpCurrent: Int
    let xpRequired: Int
    let rankIndex: Int
    let totalMatches: Int
    let winRateMatches: Int
    let completedMatches: Int
    let currentWinStreak: Int
    let highestWinStreak: Int
    let recentRounds: [FocusRoundHistoryItem]
    let hasAnyPerfectContractWin: Bool

    init(
        characterAssetName: String,
        greetingName: String,
        level: Int,
        xpCurrent: Int,
        xpRequired: Int,
        rankIndex: Int,
        totalMatches: Int,
        winRateMatches: Int,
        completedMatches: Int,
        currentWinStreak: Int,
        highestWinStreak: Int,
        recentRounds: [FocusRoundHistoryItem],
        hasAnyPerfectContractWin: Bool
    ) {
        self.characterAssetName = characterAssetName
        self.greetingName = greetingName
        self.level = max(1, level)
        self.xpCurrent = max(0, xpCurrent)
        self.xpRequired = max(1, xpRequired)
        self.rankIndex = max(0, rankIndex)
        self.totalMatches = max(0, totalMatches)
        self.winRateMatches = max(0, winRateMatches)
        self.completedMatches = min(max(0, completedMatches), max(0, winRateMatches))
        self.currentWinStreak = max(0, currentWinStreak)
        self.highestWinStreak = max(0, highestWinStreak)
        let sortedRounds = recentRounds.sorted { lhs, rhs in
            if lhs.startedAt == rhs.startedAt { return lhs.roundNumber > rhs.roundNumber }
            return lhs.startedAt > rhs.startedAt
        }
        self.recentRounds = Array(sortedRounds.prefix(4))
        self.hasAnyPerfectContractWin = hasAnyPerfectContractWin
    }

    var winRatePercent: Int {
        FocusRoundStatsRules.winRatePercent(
            completedCount: completedMatches,
            totalCount: winRateMatches
        )
    }

    var winRateLabel: String {
        winRateMatches > 0 ? "\(winRatePercent)%" : "暂无"
    }

    var trophyCount: Int { completedMatches }
    var hasFirstWin: Bool { completedMatches > 0 }
    var hasThreeWinStreak: Bool { highestWinStreak >= 3 }
    var hasPerfectContractWin: Bool { hasAnyPerfectContractWin }
}
