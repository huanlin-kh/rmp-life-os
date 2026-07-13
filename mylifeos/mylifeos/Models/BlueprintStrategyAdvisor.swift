import Foundation

enum BlueprintStrategyAdvisor {
    static let strategicSources: [TaskItemSource] = [
        .expedition, .cognitionBreakdown, .taskBreakdown, .reframe,
    ]

    static func createdSources(from createdSourcesStore: String) -> [TaskItemSource] {
        let ids = createdSourcesStore
            .split(separator: ",")
            .map { String($0) }
        return strategicSources.filter { ids.contains($0.rawValue) }
    }

    static func recommendedSource(
        createdSources: [TaskItemSource],
        allTasks: [TaskItem],
        now: Date = Date()
    ) -> TaskItemSource? {
        guard !createdSources.isEmpty else { return nil }
        let nowTs = now.timeIntervalSince1970
        let candidates = createdSources.map { source -> (TaskItemSource, Double) in
            let scoped = allTasks.filter { $0.source == source }
            guard !scoped.isEmpty else { return (source, 1_000) }
            let pending = scoped.filter { $0.status == .pending }.count
            let inProgress = scoped.filter { $0.status == .inProgress }.count
            let done = scoped.filter { $0.status == .completed }
            let latestDone = done.compactMap(\.completedAtTimeInterval).max()
            let days: Int = {
                guard let latestDone else { return 7 }
                return max(0, Int((nowTs - latestDone) / 86_400))
            }()
            let score = Double(days) * 10 + Double(pending) * 3 - Double(inProgress) * 2
            return (source, score)
        }
        return candidates.max(by: { $0.1 < $1.1 })?.0
    }
}
