import Foundation

enum DeepFocusConstants {
    nonisolated static let appGroupID = "group.com.hl.mylifeos.deepfocus"
    nonisolated static let selectionStorageKey = "deepFocus.familyActivitySelection"
    nonisolated static let activeEndDateKey = "deepFocus.activeEndDate"
    nonisolated static let activityName = "rmp.deep-focus.session"
    nonisolated static let storeName = "rmp.deep-focus"
}

enum DeepFocusServiceError: LocalizedError, Equatable {
    case authorizationDenied
    case authorizationFailed(String)
    case emptySelection
    case selectionEncodingFailed
    case selectionDecodingFailed
    case scheduleFailed(String)

    var errorDescription: String? {
        switch self {
        case .authorizationDenied:
            return "未获得屏幕使用时间授权。你仍可使用普通专注模式。"
        case let .authorizationFailed(message):
            return "授权暂时无法完成：\(message)"
        case .emptySelection:
            return "请至少选择一个需要限制的 App、类别或网站。"
        case .selectionEncodingFailed:
            return "无法保存所选限制项目，请重新选择。"
        case .selectionDecodingFailed:
            return "已保存的限制项目无法读取，请重新选择。"
        case let .scheduleFailed(message):
            return "深渊模式未能启动，系统没有应用限制：\(message)"
        }
    }
}

protocol DeepFocusAuthorizationProviding: AnyObject {
    var state: DeepFocusAuthorizationState { get }
    func refresh()
    func requestAuthorization() async throws
}
