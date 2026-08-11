import Foundation

func require(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

final class FailingProblemArchiveRepository: ProblemArchiveRepository {
    func load() -> ProblemArchiveWorkspaceState { .defaults }
    func save(_ state: ProblemArchiveWorkspaceState) -> Bool { false }
}

@main
struct ProblemSolverActionHomeStateTest {
    static func main() {
        var state = ProblemSolverActionHomeState()
        require(
            ActionHomeSurface.restored(from: ActionHomeSurface.actionRoute.rawValue) == .actionRoute,
            "a second app launch must restore the expedition route before the first render"
        )
        require(
            ActionHomeSurface.restored(from: ActionHomeSurface.problemArchive.rawValue) == .problemArchive,
            "a second app launch must restore the problem archive before the first render"
        )
        require(
            ActionHomeSurface.restored(from: "invalid") == .problemSolver,
            "an invalid persisted surface must fall back to problem solver"
        )
        require(
            ActionHomeSurface.persistenceKey == "problem_solver_action_home_surface_v1",
            "surface persistence must use one shared key"
        )

        state.selectQuickPrompt("我心里很乱")
        state.selectQuickPrompt("卡住了")
        require(state.draft == "卡住了", "a new chip must replace the prior draft")

        state.draft = "   "
        require(state.beginSubmission(id: UUID()) == nil, "whitespace-only input must not submit")

        state.draft = "  我需要做选择  "
        let id = UUID()
        let submission = state.beginSubmission(id: id)
        require(
            submission == ProblemSolverSubmission(id: id, text: "我需要做选择"),
            "submission must be trimmed"
        )
        require(state.beginSubmission(id: UUID()) == nil, "routing must suppress duplicate taps")

        state.finishSubmission(id: UUID())
        require(state.isSubmitting, "a different route acknowledgement must not unlock submit")
        state.finishSubmission(id: id)
        require(!state.isSubmitting, "completion must unlock submit")
        require(
            InsightInitialEntry.text(id: id, text: "x").id == id,
            "route identity must remain stable"
        )

        let archiveSuite = "problem-archive-tests-\(UUID().uuidString)"
        guard let archiveDefaults = UserDefaults(suiteName: archiveSuite) else {
            fputs("FAIL: isolated archive defaults suite must be available\n", stderr)
            exit(1)
        }
        defer { archiveDefaults.removePersistentDomain(forName: archiveSuite) }

        let archiveRepository = UserDefaultsProblemArchiveRepository(defaults: archiveDefaults)
        let archiveStore = ProblemArchiveWorkspaceStore(repository: archiveRepository)
        require(
            archiveStore.state.selectedWorkspaceID == "personal",
            "the first launch must select the personal workbench"
        )
        require(
            archiveStore.modules.map(\.title) == ["电商管理", "学习技能", "自媒体运营", "备孕准备", "货架管理"],
            "the first launch must seed the approved personal modules in order"
        )

        archiveStore.selectWorkspace("water")
        archiveStore.selectLayout(.calendar)
        let created = archiveStore.createModule(
            title: " 喝水提醒 ",
            summary: " 上午 / 下午 / 晚上 "
        )
        require(created?.title == "喝水提醒", "create must trim the module title")
        require(created?.summary == "上午 / 下午 / 晚上", "create must trim the module summary")
        require(
            archiveStore.createModule(title: "   ", summary: "无效") == nil,
            "create must reject a blank title"
        )

        guard let createdID = created?.id else {
            fputs("FAIL: a valid module must return its stable identity\n", stderr)
            exit(1)
        }
        require(
            archiveStore.updateModule(
                id: createdID,
                title: " 每日喝水 ",
                summary: " 目标 / 记录 "
            ),
            "edit must update an existing module"
        )
        require(
            archiveStore.modules.first?.title == "每日喝水",
            "edit must publish the trimmed title immediately"
        )
        require(
            !archiveStore.updateModule(id: UUID(), title: "不存在", summary: ""),
            "editing a missing module must be a no-op"
        )
        require(
            archiveStore.duplicateModule(id: UUID()) == nil,
            "duplicating a missing module must be a no-op"
        )
        require(
            !archiveStore.deleteModule(id: UUID()),
            "deleting a missing module must be a no-op"
        )

        let duplicate = archiveStore.duplicateModule(id: createdID)
        require(duplicate?.title == "每日喝水 副本", "duplicate must use a visible suffix")
        require(archiveStore.modules.count == 2, "duplicate must remain in the selected workspace")
        archiveStore.moveModules(fromOffsets: IndexSet(integer: 1), toOffset: 0)
        require(
            archiveStore.modules.first?.id == duplicate?.id,
            "drag ordering must update the selected workspace"
        )
        archiveStore.moveModule(id: createdID, before: duplicate!.id)
        require(
            archiveStore.modules.first?.id == createdID,
            "grid drag ordering must move a module before its drop target"
        )
        archiveStore.moveModule(id: createdID, before: createdID)
        require(
            archiveStore.modules.first?.id == createdID,
            "dropping a module on itself must be a no-op"
        )
        archiveStore.moveModule(id: createdID, after: duplicate!.id)
        require(
            archiveStore.modules.last?.id == createdID,
            "dropping below the final card must move a module to the end"
        )
        archiveStore.selectWorkspace("personal")
        require(
            archiveStore.modules.map(\.title) == ["电商管理", "学习技能", "自媒体运营", "备孕准备", "货架管理"],
            "sorting one workspace must not reorder another workspace"
        )
        archiveStore.selectWorkspace("water")

        let restoredArchiveStore = ProblemArchiveWorkspaceStore(repository: archiveRepository)
        require(
            restoredArchiveStore.state.selectedWorkspaceID == "water",
            "the selected workspace must survive a second launch"
        )
        require(
            restoredArchiveStore.state.layoutByWorkspace["water"] == .calendar,
            "the selected layout must survive a second launch"
        )
        require(
            restoredArchiveStore.modules.map(\.title) == ["每日喝水 副本", "每日喝水"],
            "module edits and ordering must survive a second launch"
        )
        require(
            restoredArchiveStore.deleteModule(id: createdID),
            "delete must remove an existing module"
        )
        require(
            restoredArchiveStore.modules.map(\.title) == ["每日喝水 副本"],
            "delete must preserve the remaining module"
        )
        require(
            restoredArchiveStore.deleteModule(id: duplicate!.id),
            "deleting the final module must leave an empty workbench"
        )
        require(restoredArchiveStore.modules.isEmpty, "the final deletion must persist")
        require(
            restoredArchiveStore.createModule(title: "重新开始", summary: "") != nil,
            "an emptied workbench must support creating a new module"
        )

        let corruptSuite = "problem-archive-corrupt-tests-\(UUID().uuidString)"
        guard let corruptDefaults = UserDefaults(suiteName: corruptSuite) else {
            fputs("FAIL: isolated corrupt defaults suite must be available\n", stderr)
            exit(1)
        }
        defer { corruptDefaults.removePersistentDomain(forName: corruptSuite) }
        corruptDefaults.set(
            Data("not-json".utf8),
            forKey: UserDefaultsProblemArchiveRepository.storageKey
        )
        let corruptStore = ProblemArchiveWorkspaceStore(
            repository: UserDefaultsProblemArchiveRepository(defaults: corruptDefaults)
        )
        require(
            corruptStore.state == .defaults,
            "corrupt persisted data must recover to the safe default state"
        )

        let failingStore = ProblemArchiveWorkspaceStore(
            repository: FailingProblemArchiveRepository()
        )
        require(
            failingStore.createModule(title: "本地草稿", summary: "") != nil,
            "a save failure must not discard the in-memory user action"
        )
        require(failingStore.saveFailed, "a save failure must be visible to the UI")

        let legacySuite = "problem-archive-legacy-tests-\(UUID().uuidString)"
        guard let legacyDefaults = UserDefaults(suiteName: legacySuite) else {
            fputs("FAIL: isolated legacy defaults suite must be available\n", stderr)
            exit(1)
        }
        defer { legacyDefaults.removePersistentDomain(forName: legacySuite) }
        let unknownLayoutSnapshot = """
        {
          "selectedWorkspaceID": "water",
          "expandedGroupIDs": ["daily"],
          "layoutByWorkspace": { "water": "future-layout" },
          "modules": [
            {
              "id": "00000000-0000-0000-0000-000000000201",
              "workspaceID": "water",
              "title": "用户保留的喝水记录",
              "summary": "不能被默认数据覆盖",
              "symbol": "drop.fill",
              "tintName": "blue"
            }
          ]
        }
        """
        legacyDefaults.set(
            Data(unknownLayoutSnapshot.utf8),
            forKey: UserDefaultsProblemArchiveRepository.storageKey
        )
        let legacyStore = ProblemArchiveWorkspaceStore(
            repository: UserDefaultsProblemArchiveRepository(defaults: legacyDefaults)
        )
        require(
            legacyStore.state.selectedWorkspaceID == "water",
            "an unknown historical layout must not reset the selected workspace"
        )
        require(
            legacyStore.selectedLayout == .freeform,
            "an unknown historical layout must fall back to freeform"
        )
        require(
            legacyStore.modules.first?.title == "用户保留的喝水记录",
            "an unknown historical layout must preserve user modules"
        )

        print("PASS problem solver action home state")
    }
}
