import Foundation
import Combine

enum ProblemArchiveLayout: String, Codable, CaseIterable, Equatable {
    case table
    case list
    case calendar
    case note
    case freeform

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let rawValue = try container.decode(String.self)
        self = ProblemArchiveLayout(rawValue: rawValue) ?? .freeform
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

struct ProblemArchiveModule: Identifiable, Codable, Equatable {
    var id: UUID
    var workspaceID: String
    var title: String
    var summary: String
    var symbol: String
    var tintName: String
}

struct ProblemArchiveWorkspace: Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let symbol: String
}

struct ProblemArchiveSidebarGroup: Identifiable, Equatable {
    let id: String
    let title: String
    let symbol: String
    let landingWorkspaceID: String
    let workspaces: [ProblemArchiveWorkspace]
}

enum ProblemArchiveWorkspaceCatalog {
    static let groups = [
        ProblemArchiveSidebarGroup(
            id: "archive",
            title: "问题档案",
            symbol: "folder",
            landingWorkspaceID: "thesis",
            workspaces: [
                ProblemArchiveWorkspace(id: "thesis", title: "毕业论文拖延", subtitle: "问题分析 / 路线 / 行动", symbol: "doc.text"),
                ProblemArchiveWorkspace(id: "career", title: "转行方向迷茫", subtitle: "方向 / 选择 / 验证", symbol: "location.north"),
                ProblemArchiveWorkspace(id: "beauty", title: "变美提升计划", subtitle: "目标 / 习惯 / 复盘", symbol: "sparkles"),
            ]
        ),
        ProblemArchiveSidebarGroup(
            id: "daily",
            title: "我的日常",
            symbol: "calendar.badge.checkmark",
            landingWorkspaceID: "water",
            workspaces: [
                ProblemArchiveWorkspace(id: "water", title: "喝水打卡", subtitle: "今日 / 日历 / 复盘", symbol: "drop.fill"),
                ProblemArchiveWorkspace(id: "exercise", title: "运动打卡", subtitle: "训练 / 记录 / 恢复", symbol: "figure.run"),
                ProblemArchiveWorkspace(id: "reading", title: "读书打卡", subtitle: "书单 / 摘录 / 复盘", symbol: "book.fill"),
                ProblemArchiveWorkspace(id: "files", title: "整理资料", subtitle: "收集 / 分类 / 归档", symbol: "folder.fill"),
                ProblemArchiveWorkspace(id: "bookkeeping", title: "记账", subtitle: "收入 / 支出 / 预算", symbol: "wallet.pass.fill"),
            ]
        ),
        ProblemArchiveSidebarGroup(
            id: "personal",
            title: "个人工作台",
            symbol: "desktopcomputer",
            landingWorkspaceID: "personal",
            workspaces: [
                ProblemArchiveWorkspace(id: "commerce", title: "电商管理", subtitle: "订单 / 库存 / 选品", symbol: "cart.fill"),
                ProblemArchiveWorkspace(id: "learning", title: "学习技能", subtitle: "课程 / 练习 / 复盘", symbol: "graduationcap.fill"),
                ProblemArchiveWorkspace(id: "media", title: "自媒体运营", subtitle: "选题 / 发布 / 数据", symbol: "play.rectangle.fill"),
                ProblemArchiveWorkspace(id: "fertility", title: "备孕准备", subtitle: "检查 / 饮食 / 记录", symbol: "heart.circle.fill"),
                ProblemArchiveWorkspace(id: "inventory", title: "货架管理", subtitle: "盘点 / 陈列 / 补货", symbol: "shippingbox.fill"),
            ]
        ),
    ]

    static func workspace(id: String) -> ProblemArchiveWorkspace {
        if id == "personal" {
            return ProblemArchiveWorkspace(
                id: "personal",
                title: "个人工作台",
                subtitle: "DIY 任何你的工作内容",
                symbol: "desktopcomputer"
            )
        }
        return groups
            .flatMap(\.workspaces)
            .first(where: { $0.id == id })
            ?? ProblemArchiveWorkspace(
                id: "personal",
                title: "个人工作台",
                subtitle: "DIY 任何你的工作内容",
                symbol: "desktopcomputer"
            )
    }
}

struct ProblemArchiveWorkspaceState: Codable, Equatable {
    var selectedWorkspaceID: String
    var expandedGroupIDs: Set<String>
    var layoutByWorkspace: [String: ProblemArchiveLayout]
    var modules: [ProblemArchiveModule]

    static let defaults = ProblemArchiveWorkspaceState(
        selectedWorkspaceID: "personal",
        expandedGroupIDs: ["archive", "daily", "personal"],
        layoutByWorkspace: ["personal": .freeform],
        modules: [
            ProblemArchiveModule(
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000101")!,
                workspaceID: "personal",
                title: "电商管理",
                summary: "订单 / 库存 / 选品",
                symbol: "bag.fill",
                tintName: "blue"
            ),
            ProblemArchiveModule(
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000102")!,
                workspaceID: "personal",
                title: "学习技能",
                summary: "课程 / 练习 / 复盘",
                symbol: "graduationcap.fill",
                tintName: "mint"
            ),
            ProblemArchiveModule(
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000103")!,
                workspaceID: "personal",
                title: "自媒体运营",
                summary: "选题 / 发布 / 数据",
                symbol: "play.rectangle.fill",
                tintName: "purple"
            ),
            ProblemArchiveModule(
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000104")!,
                workspaceID: "personal",
                title: "备孕准备",
                summary: "检查 / 饮食 / 记录",
                symbol: "heart.circle.fill",
                tintName: "pink"
            ),
            ProblemArchiveModule(
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000105")!,
                workspaceID: "personal",
                title: "货架管理",
                summary: "盘点 / 陈列 / 补货",
                symbol: "shippingbox.fill",
                tintName: "orange"
            ),
        ]
    )
}

protocol ProblemArchiveRepository {
    func load() -> ProblemArchiveWorkspaceState

    @discardableResult
    func save(_ state: ProblemArchiveWorkspaceState) -> Bool
}

struct UserDefaultsProblemArchiveRepository: ProblemArchiveRepository {
    static let storageKey = "problem_archive_workspace_v1"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> ProblemArchiveWorkspaceState {
        guard let data = defaults.data(forKey: Self.storageKey),
              let state = try? JSONDecoder().decode(ProblemArchiveWorkspaceState.self, from: data)
        else {
            return .defaults
        }
        return state
    }

    @discardableResult
    func save(_ state: ProblemArchiveWorkspaceState) -> Bool {
        guard let data = try? JSONEncoder().encode(state) else { return false }
        defaults.set(data, forKey: Self.storageKey)
        return true
    }
}

final class ProblemArchiveWorkspaceStore: ObservableObject {
    @Published private(set) var state: ProblemArchiveWorkspaceState
    @Published private(set) var saveFailed = false

    private let repository: any ProblemArchiveRepository

    init(repository: any ProblemArchiveRepository = UserDefaultsProblemArchiveRepository()) {
        self.repository = repository
        state = repository.load()
    }

    var modules: [ProblemArchiveModule] {
        state.modules.filter { $0.workspaceID == state.selectedWorkspaceID }
    }

    var selectedLayout: ProblemArchiveLayout {
        state.layoutByWorkspace[state.selectedWorkspaceID] ?? .freeform
    }

    func toggleGroup(_ id: String) {
        mutate { state in
            if state.expandedGroupIDs.contains(id) {
                state.expandedGroupIDs.remove(id)
            } else {
                state.expandedGroupIDs.insert(id)
            }
        }
    }

    func selectWorkspace(_ id: String) {
        guard !id.isEmpty, state.selectedWorkspaceID != id else { return }
        mutate { $0.selectedWorkspaceID = id }
    }

    func selectLayout(_ layout: ProblemArchiveLayout) {
        guard selectedLayout != layout else { return }
        mutate { state in
            state.layoutByWorkspace[state.selectedWorkspaceID] = layout
        }
    }

    @discardableResult
    func createModule(title: String, summary: String) -> ProblemArchiveModule? {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty else { return nil }
        let module = ProblemArchiveModule(
            id: UUID(),
            workspaceID: state.selectedWorkspaceID,
            title: cleanTitle,
            summary: summary.trimmingCharacters(in: .whitespacesAndNewlines),
            symbol: "square.grid.2x2.fill",
            tintName: "blue"
        )
        mutate { $0.modules.append(module) }
        return module
    }

    @discardableResult
    func updateModule(id: UUID, title: String, summary: String) -> Bool {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty,
              let index = state.modules.firstIndex(where: { $0.id == id })
        else {
            return false
        }
        mutate { state in
            state.modules[index].title = cleanTitle
            state.modules[index].summary = summary.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return true
    }

    @discardableResult
    func duplicateModule(id: UUID) -> ProblemArchiveModule? {
        guard let sourceIndex = state.modules.firstIndex(where: { $0.id == id }) else {
            return nil
        }
        var copy = state.modules[sourceIndex]
        copy.id = UUID()
        copy.title += " 副本"
        mutate { $0.modules.insert(copy, at: sourceIndex + 1) }
        return copy
    }

    @discardableResult
    func deleteModule(id: UUID) -> Bool {
        guard let index = state.modules.firstIndex(where: { $0.id == id }) else {
            return false
        }
        mutate { $0.modules.remove(at: index) }
        return true
    }

    func moveModules(fromOffsets offsets: IndexSet, toOffset: Int) {
        var selected = modules
        let validOffsets = offsets.filter { selected.indices.contains($0) }
        guard !validOffsets.isEmpty else { return }

        let moving = validOffsets.sorted().map { selected[$0] }
        for index in validOffsets.sorted(by: >) {
            selected.remove(at: index)
        }
        let removedBeforeDestination = validOffsets.filter { $0 < toOffset }.count
        let destination = max(0, min(selected.count, toOffset - removedBeforeDestination))
        selected.insert(contentsOf: moving, at: destination)

        mutate { state in
            var replacementIndex = 0
            for index in state.modules.indices
            where state.modules[index].workspaceID == state.selectedWorkspaceID {
                state.modules[index] = selected[replacementIndex]
                replacementIndex += 1
            }
        }
    }

    func moveModule(id: UUID, before targetID: UUID) {
        moveModule(id: id, relativeTo: targetID, placeAfter: false)
    }

    func moveModule(id: UUID, after targetID: UUID) {
        moveModule(id: id, relativeTo: targetID, placeAfter: true)
    }

    private func moveModule(id: UUID, relativeTo targetID: UUID, placeAfter: Bool) {
        guard id != targetID else { return }
        var selected = modules
        guard let sourceIndex = selected.firstIndex(where: { $0.id == id }),
              selected.contains(where: { $0.id == targetID })
        else {
            return
        }

        let moving = selected.remove(at: sourceIndex)
        guard let destination = selected.firstIndex(where: { $0.id == targetID }) else {
            return
        }
        selected.insert(moving, at: placeAfter ? destination + 1 : destination)

        mutate { state in
            var replacementIndex = 0
            for index in state.modules.indices
            where state.modules[index].workspaceID == state.selectedWorkspaceID {
                state.modules[index] = selected[replacementIndex]
                replacementIndex += 1
            }
        }
    }

    private func mutate(_ body: (inout ProblemArchiveWorkspaceState) -> Void) {
        var next = state
        body(&next)
        state = next
        saveFailed = !repository.save(next)
    }
}
