# Native Problem Archive Workbench Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the raster problem-archive replica with a full-bleed, native SwiftUI, single-page workbench whose navigation, layouts, modules, edits, and ordering persist locally.

**Architecture:** Add a small Codable domain model behind a repository protocol and an observable store; SwiftUI reads and mutates only through the store. Keep the existing `ActionHomeSurface` entry, move the archive UI into its own focused view file, and remove the screenshot destination/hotspot state machine from the action-home file.

**Tech Stack:** Swift 5, SwiftUI, Combine, Foundation/UserDefaults behind Repository, Vitest source guards, standalone `swiftc` state tests, Xcode iOS Debug build.

---

### Task 1: Persistent workbench domain and repository

**Files:**
- Create: `mylifeos/mylifeos/Models/ProblemArchiveWorkspace.swift`
- Modify: `scripts/test-problem-solver-action-home-state.swift`
- Modify: `scripts/run-problem-solver-action-home-state-test.sh`

- [ ] **Step 1: Write failing persistence and mutation tests**

Extend the standalone Swift test with an isolated defaults suite and assertions for defaults, selection, layout, create, edit, duplicate, delete, move, and restart recovery:

```swift
let suite = "problem-archive-tests-\(UUID().uuidString)"
let defaults = UserDefaults(suiteName: suite)!
defer { defaults.removePersistentDomain(forName: suite) }
let repository = UserDefaultsProblemArchiveRepository(defaults: defaults)
let store = ProblemArchiveWorkspaceStore(repository: repository)

require(store.state.selectedWorkspaceID == "personal", "default selection must be personal workbench")
store.selectWorkspace("water")
store.selectLayout(.calendar)
let created = store.createModule(title: "西班牙语", summary: "课程 / 练习 / 复盘")
require(created != nil, "a nonblank module must be created")
require(store.createModule(title: "   ", summary: "x") == nil, "blank title must be rejected")
require(store.updateModule(id: created!.id, title: "英语学习", summary: "听说 / 阅读") == true, "edit must succeed")
let duplicate = store.duplicateModule(id: created!.id)
require(duplicate?.title == "英语学习 副本", "duplicate must use a visible suffix")
store.moveModules(fromOffsets: IndexSet(integer: 1), toOffset: 0)
let restored = ProblemArchiveWorkspaceStore(repository: repository)
require(restored.state.selectedWorkspaceID == "water", "selection must survive restart")
require(restored.state.layoutByWorkspace["water"] == .calendar, "layout must survive restart")
require(restored.modules.contains(where: { $0.title == "英语学习" }), "edits must survive restart")
require(restored.deleteModule(id: created!.id), "delete must succeed")
```

- [ ] **Step 2: Run the state test and verify RED**

Run: `npm run test:problem-solver-action-home-state`

Expected: compilation fails because `UserDefaultsProblemArchiveRepository`, `ProblemArchiveWorkspaceStore`, and the workbench model types do not exist.

- [ ] **Step 3: Add the minimal domain and repository implementation**

Create one focused model file with these public-to-module signatures:

```swift
enum ProblemArchiveLayout: String, Codable, CaseIterable, Equatable {
    case table, list, calendar, note, freeform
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
    let groupID: String
    let title: String
    let subtitle: String
    let symbol: String
}

enum ProblemArchiveWorkspaceCatalog {
    static let workspaces = [
        ProblemArchiveWorkspace(id: "thesis", groupID: "archive", title: "毕业论文拖延", subtitle: "问题分析 / 路线 / 行动", symbol: "doc.text"),
        ProblemArchiveWorkspace(id: "career", groupID: "archive", title: "转行方向迷茫", subtitle: "方向 / 选择 / 验证", symbol: "location.north"),
        ProblemArchiveWorkspace(id: "beauty", groupID: "archive", title: "变美提升计划", subtitle: "目标 / 习惯 / 复盘", symbol: "sparkles"),
        ProblemArchiveWorkspace(id: "water", groupID: "daily", title: "喝水打卡", subtitle: "今日 / 日历 / 复盘", symbol: "drop.fill"),
        ProblemArchiveWorkspace(id: "exercise", groupID: "daily", title: "运动打卡", subtitle: "训练 / 记录 / 恢复", symbol: "figure.run"),
        ProblemArchiveWorkspace(id: "reading", groupID: "daily", title: "读书打卡", subtitle: "书单 / 摘录 / 复盘", symbol: "book.fill"),
        ProblemArchiveWorkspace(id: "files", groupID: "daily", title: "整理资料", subtitle: "收集 / 分类 / 归档", symbol: "folder.fill"),
        ProblemArchiveWorkspace(id: "bookkeeping", groupID: "daily", title: "记账", subtitle: "收入 / 支出 / 预算", symbol: "wallet.pass.fill"),
        ProblemArchiveWorkspace(id: "personal", groupID: "personal", title: "个人工作台", subtitle: "DIY 任何你的工作内容", symbol: "desktopcomputer"),
    ]
}

struct ProblemArchiveWorkspaceState: Codable, Equatable {
    var selectedWorkspaceID: String
    var expandedGroupIDs: Set<String>
    var layoutByWorkspace: [String: ProblemArchiveLayout]
    var modules: [ProblemArchiveModule]
    static let defaults = Self(
        selectedWorkspaceID: "personal",
        expandedGroupIDs: ["archive", "daily", "personal"],
        layoutByWorkspace: ["personal": .freeform],
        modules: [
            .init(id: UUID(uuidString: "00000000-0000-0000-0000-000000000101")!, workspaceID: "personal", title: "电商管理", summary: "订单 / 库存 / 选品", symbol: "bag.fill", tintName: "blue"),
            .init(id: UUID(uuidString: "00000000-0000-0000-0000-000000000102")!, workspaceID: "personal", title: "学习技能", summary: "课程 / 练习 / 复盘", symbol: "graduationcap.fill", tintName: "mint"),
            .init(id: UUID(uuidString: "00000000-0000-0000-0000-000000000103")!, workspaceID: "personal", title: "自媒体运营", summary: "选题 / 发布 / 数据", symbol: "play.rectangle.fill", tintName: "purple"),
            .init(id: UUID(uuidString: "00000000-0000-0000-0000-000000000104")!, workspaceID: "personal", title: "备孕准备", summary: "检查 / 饮食 / 记录", symbol: "heart.circle.fill", tintName: "pink"),
            .init(id: UUID(uuidString: "00000000-0000-0000-0000-000000000105")!, workspaceID: "personal", title: "货架管理", summary: "盘点 / 陈列 / 补货", symbol: "shippingbox.fill", tintName: "orange"),
        ]
    )
}

protocol ProblemArchiveRepository {
    func load() -> ProblemArchiveWorkspaceState
    @discardableResult func save(_ state: ProblemArchiveWorkspaceState) -> Bool
}

struct UserDefaultsProblemArchiveRepository: ProblemArchiveRepository {
    static let storageKey = "problem_archive_workspace_v1"
    let defaults: UserDefaults
    init(defaults: UserDefaults = .standard) { self.defaults = defaults }
    func load() -> ProblemArchiveWorkspaceState {
        guard let data = defaults.data(forKey: Self.storageKey),
              let decoded = try? JSONDecoder().decode(ProblemArchiveWorkspaceState.self, from: data)
        else { return .defaults }
        return decoded
    }
    func save(_ state: ProblemArchiveWorkspaceState) -> Bool {
        guard let data = try? JSONEncoder().encode(state) else { return false }
        defaults.set(data, forKey: Self.storageKey)
        return true
    }
}

final class ProblemArchiveWorkspaceStore: ObservableObject {
    @Published private(set) var state: ProblemArchiveWorkspaceState
    @Published private(set) var saveFailed = false
    var modules: [ProblemArchiveModule] {
        state.modules.filter { $0.workspaceID == state.selectedWorkspaceID }
    }
    func toggleGroup(_ id: String)
    func selectWorkspace(_ id: String)
    func selectLayout(_ layout: ProblemArchiveLayout)
    func createModule(title: String, summary: String) -> ProblemArchiveModule?
    func updateModule(id: UUID, title: String, summary: String) -> Bool
    func duplicateModule(id: UUID) -> ProblemArchiveModule?
    func deleteModule(id: UUID) -> Bool
    func moveModules(fromOffsets: IndexSet, toOffset: Int)
}
```

Use a single private `mutate` helper that changes state, publishes it, and saves through the repository. For non-personal workspaces, create the first module inline when the user chooses “新增模块”; do not seed speculative content, add AI, or add planning dependencies.

- [ ] **Step 4: Include the new model in the standalone compiler command**

Add `mylifeos/mylifeos/Models/ProblemArchiveWorkspace.swift` before the test source in `run-problem-solver-action-home-state-test.sh`.

- [ ] **Step 5: Run the state test and verify GREEN**

Run: `npm run test:problem-solver-action-home-state`

Expected: `PASS problem solver action home state` with exit code 0.

### Task 2: Native single-page SwiftUI workbench

**Files:**
- Create: `mylifeos/mylifeos/Views/ProblemArchiveWorkspacePage.swift`
- Modify: `mylifeos/mylifeos/Views/ProblemSolverActionHomePage.swift`
- Modify: `app/problem-solver-action-home.test.ts`

- [ ] **Step 1: Replace raster expectations with failing native-workbench guards**

Update the Vitest source test to assert:

```typescript
const archiveViewPath = "mylifeos/mylifeos/Views/ProblemArchiveWorkspacePage.swift";
const archive = existsSync(archiveViewPath) ? readFileSync(archiveViewPath, "utf8") : "";
expect(archive).toContain("struct ProblemArchiveWorkspacePage: View");
expect(archive).toContain("@StateObject private var store: ProblemArchiveWorkspaceStore");
expect(archive).toContain(".ignoresSafeArea()");
expect(archive).toContain("store.toggleGroup(");
expect(archive).toContain("store.selectWorkspace(");
expect(archive).toContain("store.selectLayout(");
expect(archive).toContain("store.createModule(");
expect(archive).toContain("store.updateModule(");
expect(archive).toContain("store.duplicateModule(");
expect(archive).toContain("store.deleteModule(");
expect(archive).toContain(".onMove(");
expect(archive).not.toContain("9:41");
expect(archive).not.toMatch(/problemArchiveReference|problemArchiveThesis|problemArchiveWater/);

const host = readFileSync(viewPath, "utf8");
expect(host).toContain("ProblemArchiveWorkspacePage {");
expect(host).not.toContain("ProblemArchiveDestination");
expect(host).not.toContain("archiveHomeHotspots");
expect(host).not.toContain("replicaHotspot");
```

- [ ] **Step 2: Run the focused Vitest and verify RED**

Run: `npx vitest run app/problem-solver-action-home.test.ts`

Expected: fails because the new native view does not exist and the host still contains the raster destination implementation.

- [ ] **Step 3: Build the full-bleed native page**

Create `ProblemArchiveWorkspacePage` with:

```swift
struct ProblemArchiveWorkspacePage: View {
    let onBack: () -> Void
    @StateObject private var store: ProblemArchiveWorkspaceStore
    @State private var editingModuleID: UUID?
    @State private var draftTitle = ""
    @State private var draftSummary = ""
    @State private var showingCreateEditor = false
    @State private var pendingDeleteID: UUID?

    init(repository: any ProblemArchiveRepository = UserDefaultsProblemArchiveRepository(), onBack: @escaping () -> Void) {
        _store = StateObject(wrappedValue: ProblemArchiveWorkspaceStore(repository: repository))
        self.onBack = onBack
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                LinearGradient(colors: [Color.blue, Color.cyan.opacity(0.35)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                HStack(spacing: 0) {
                    sidebar(width: max(106, proxy.size.width * 0.255))
                    workspace
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
    }
}
```

Implement the approved pieces as private focused subviews/functions in the same file: visible return button, character header, collapsible sidebar groups, selectable children, header/status copy, five layout buttons, native cards, inline create/edit forms, context menu, deletion confirmation, and list `onMove`. Every visible button must call a store mutation or a local editor action. Use existing standalone character/island assets only as decorative images; the content surface must remain native shapes and text.

- [ ] **Step 4: Replace the old page at the host boundary**

Change the archive case to:

```swift
case .problemArchive:
    ProblemArchiveWorkspacePage {
        onSelect(.problemSolver)
    }
    .zIndex(1)
```

Delete `ProblemArchiveDestination`, `ArchiveHomeEntry`, `ProblemArchiveReplicaPage`, and all pixel/hotspot helpers from `ProblemSolverActionHomePage.swift`. Do not alter the problem-solver composer or expedition route branches.

- [ ] **Step 5: Run the focused Vitest and verify GREEN**

Run: `npx vitest run app/problem-solver-action-home.test.ts`

Expected: all tests in the file pass with zero raster-route expectations remaining.

### Task 3: Interaction completeness and persistence regression coverage

**Files:**
- Modify: `scripts/test-problem-solver-action-home-state.swift`
- Modify: `app/problem-solver-action-home.test.ts`
- Modify: `mylifeos/mylifeos/Models/ProblemArchiveWorkspace.swift`
- Modify: `mylifeos/mylifeos/Views/ProblemArchiveWorkspacePage.swift`

- [ ] **Step 1: Add failing edge-case tests**

Add assertions that corrupt stored data falls back to defaults, a second launch does not reseed over valid user data, a missing module mutation is a no-op, moving only affects the selected workspace, and deleting the last card leaves an empty collection that can be repopulated.

- [ ] **Step 2: Run both focused test commands and verify RED**

Run:

```bash
npm run test:problem-solver-action-home-state
npx vitest run app/problem-solver-action-home.test.ts
```

Expected: at least one new edge assertion fails for the missing behavior, while test compilation remains valid.

- [ ] **Step 3: Implement only the missing edge behavior and accessibility identifiers**

Use explicit accessibility identifiers for `problem-archive-back`, group headers, sidebar items, layout buttons, module cards, create, edit-save, duplicate, and delete-confirm. Keep save failure non-blocking and expose a small in-page `保存失败，请重试` message whenever the repository returns false.

- [ ] **Step 4: Run both focused test commands and verify GREEN**

Expected: both commands exit 0 and the standalone output ends with `PASS problem solver action home state`.

### Task 4: Build and final verification

**Files:**
- Verify only; do not modify unrelated files.

- [ ] **Step 1: Run the applicable feature tests**

```bash
npm run test:problem-solver-action-home-state
npx vitest run app/problem-solver-action-home.test.ts
```

Expected: all focused state and UI architecture tests pass.

- [ ] **Step 2: Run the iOS Debug build**

Run:

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -configuration Debug -sdk iphonesimulator -derivedDataPath /tmp/mylifeos-problem-archive-derived CODE_SIGNING_ALLOWED=NO build
```

Expected: `** BUILD SUCCEEDED **`, exit code 0.

- [ ] **Step 3: Review the final diff against the approved spec**

Confirm every changed production line maps to full-bleed layout, native interaction, repository persistence, or removal of raster routing. Confirm no M1–M6 Frozen files or planning engine files changed as part of this task.

- [ ] **Step 4: Report evidence**

Report the exact test counts, build result, files changed, and any remaining visual limitation. Do not claim pixel-level completion without a rendered-device comparison.
