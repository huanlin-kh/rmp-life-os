import Foundation
import Combine

enum ProblemArchiveLayout: String, Codable, CaseIterable, Equatable {
    case table
    case list
    case calendar
    case note
    case freeform
}

struct ProblemArchiveModule: Identifiable, Codable, Equatable {
    var id: UUID
    var workspaceID: String
    var title: String
    var summary: String
    var symbol: String
    var tintName: String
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

    private func mutate(_ body: (inout ProblemArchiveWorkspaceState) -> Void) {
        var next = state
        body(&next)
        state = next
        saveFailed = !repository.save(next)
    }
}
