import Foundation

func require(_ condition: @autoclosure () -> Bool, _ message: String) {
    guard condition() else {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

private func round(
    id: String,
    startedAt: TimeInterval,
    succeeded: Bool,
    settled: Bool = true,
    isAbyssContract: Bool = false
) -> FocusRoundHistoryItem {
    FocusRoundHistoryItem(
        id: id,
        roundNumber: Int(startedAt),
        taskTitle: "任务 \(id)",
        plannedMinutes: 25,
        succeeded: succeeded,
        settled: settled,
        dayKey: "2026-07-22",
        dateLabel: "今天",
        isAbyssContract: isAbyssContract,
        startedAt: startedAt
    )
}

@main
enum PerformanceRecordDisplayRulesTest {
    static func main() {
        let model = PerformanceRecordDisplayModel(
            characterAssetName: "8d3c",
            greetingName: "探索者小R",
            level: 5,
            xpCurrent: 1280,
            xpRequired: 2000,
            rankIndex: 4,
            totalMatches: 7,
            winRateMatches: 4,
            completedMatches: 2,
            currentWinStreak: 1,
            highestWinStreak: 3,
            recentRounds: [
                round(id: "failure", startedAt: 2, succeeded: false),
                round(id: "oldest", startedAt: 1, succeeded: true),
                round(id: "fifth", startedAt: 0, succeeded: false),
                round(id: "newest", startedAt: 4, succeeded: false, settled: false),
                round(id: "abyss", startedAt: 3, succeeded: true, isAbyssContract: true),
            ],
            hasAnyPerfectContractWin: true
        )

        require(model.winRatePercent == 50, "win rate uses completed divided by total")
        require(model.winRateLabel == "50%", "sampled win rate label")
        require(model.totalMatches == 7, "total matches keeps the persisted start count")
        require(model.trophyCount == 2, "one trophy per successful settlement")
        require(
            model.recentRounds.map(\.id) == ["newest", "abyss", "failure", "oldest"],
            "recent rounds are newest first and capped at four"
        )
        require(model.hasFirstWin, "first win medal")
        require(model.hasThreeWinStreak, "three-win medal uses historical highest")
        require(model.hasPerfectContractWin, "perfect contract medal uses all history")

        let empty = PerformanceRecordDisplayModel(
            characterAssetName: "8d3c",
            greetingName: "",
            level: -1,
            xpCurrent: -10,
            xpRequired: 0,
            rankIndex: -2,
            totalMatches: -4,
            winRateMatches: -2,
            completedMatches: -3,
            currentWinStreak: -2,
            highestWinStreak: -1,
            recentRounds: [],
            hasAnyPerfectContractWin: false
        )
        require(empty.winRateLabel == "暂无", "empty sample label")
        require(empty.totalMatches == 0, "negative total clamps to zero")
        require(empty.trophyCount == 0, "negative success count clamps to zero")
        require(empty.level == 1 && empty.xpRequired == 1, "level and XP denominator are safe")
        require(!empty.hasFirstWin && !empty.hasThreeWinStreak, "empty medals stay locked")

        print("performance record display rules passed")
    }
}
