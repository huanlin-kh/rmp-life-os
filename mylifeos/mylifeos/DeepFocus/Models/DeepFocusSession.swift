import Foundation

struct DeepFocusBlockedApps: Codable, Equatable, Sendable {
    let applicationCount: Int
    let categoryCount: Int
    let webDomainCount: Int

    var totalCount: Int { applicationCount + categoryCount + webDomainCount }
}

struct DeepFocusSession: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    let startTime: Date
    var endTime: Date
    let duration: Int
    let blockedApps: DeepFocusBlockedApps
    var completed: Bool
    var interruptCount: Int
    let taskTitle: String

    init(
        id: UUID = UUID(),
        startTime: Date,
        endTime: Date,
        duration: Int,
        blockedApps: DeepFocusBlockedApps,
        completed: Bool = false,
        interruptCount: Int = 0,
        taskTitle: String
    ) {
        self.id = id
        self.startTime = startTime
        self.endTime = endTime
        self.duration = duration
        self.blockedApps = blockedApps
        self.completed = completed
        self.interruptCount = interruptCount
        self.taskTitle = taskTitle
    }
}

