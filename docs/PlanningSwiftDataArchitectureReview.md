# Planning SwiftData Architecture Review

Status: PASS

Milestone: CBP2-EX1 — SwiftData Adapter + Idempotent Legacy Migration

Review baseline: `3ca3c0a07c491b5374811e42962360e58575fe18`

## Review Scope

本审查只覆盖 CBP2-EX1 冻结例外授权范围：SwiftData Repository、历史版本、遗留数据迁移、生产组合根、`.expedition` 写入切换及其失败关闭机制。它不改变 CBP1–CBP3 的规划语义，不实现 CBP4 AI，也不开放 Personal Evolution 或 M7。

## Single Entry and Authority

Architecture Review: PASS

- `PlanningCoordinator` 持有 `PlanningAggregateRepository`，是应用层唯一正式规划写入入口。
- 生产组合通过 `PlanningPersistenceProductionComposition.makeRepository()` 选择已经验证的 SwiftData Repository 或受控降级 Repository。
- SwiftUI 页面不直接导入 SwiftData，也不持有 `ModelContext` 或 `ModelContainer`。
- 活跃 `StarterGuidePage` 进入 `PlanningMockFlowContainer`；完成回调只关闭引导并打开蓝图，不再启动 Home 自有的第二套定位流程。
- `ExpeditionBlueprintStore` 对 `.expedition` 的遗留写入在变更发生前失败关闭；显示兼容仅允许应用 Coordinator 发布的非持久化权威投影。

结论：PlanningCoordinator 保持唯一编排与聚合写入入口，不存在 UI → SwiftData、AI → SwiftData 或遗留 Store → 正式 Planning 的第二写路径。

## Transaction, History, and Idempotency

Architecture Review: PASS

- `PlanningSwiftDataRepository` 是 actor 隔离的 `PlanningAggregateRepository` 实现。
- 每次提交先由冻结的 `PlanningPersistenceEngine.makeCommitPlan` 生成版本化提交计划，再在单个 `modelContext.transaction` 内写入规范实体、事件历史和 Head。
- 每个事务只有一次 `modelContext.save()`；失败执行 rollback，并重新读取当前迁移记录，禁止以内存旧状态伪装成功。
- 乐观版本、不可变事件历史、稳定标识和索引顺序由 Contract、Codec、Repository 与历史集成测试共同约束。
- 重复启动和重复迁移根据 source fingerprint 与 migration ledger 判定，禁止重复导入、静默重置和双写。

## Migration and Relaunch

Architecture Review: PASS

- 迁移来源仅包括已验证的 CBP2 文件聚合和只读 `expedition_blueprint_v1` UserDefaults 快照。
- File 与 UserDefaults 来源分别通过只读 Source Port 进入迁移；UserDefaults Source 不删除或回写遗留数据。
- 准备、导入、验证、完成和清理阶段有独立 ledger 状态；来源变化、冲突、部分导入和清理中断均可确定性恢复。
- SwiftData 只有在完成 ledger 可观察且权威聚合复核成功后才成为正式写入权威。
- 迁移失败时只允许受控 FileRepository 降级、只读恢复或明确拒绝；禁止恢复遗留 UserDefaults 写入。

## Personal Evolution Boundary

本例外只建立 Planning 数据基础，不新增 Personal Evolution Runtime、Life Event Bus、Evolution State 或 Human Governance 实现。Personal Evolution Architecture 仍是当前冻结文档体系的下游设计；后续接入必须通过新的 Dashboard 授权和 MDS 七列流程。

## Frozen Baseline Protection

Architecture Review: PASS

- M1–M6 remain unchanged relative to the certified Closed Beta integration baseline, except for the already closed `CBP-BASELINE-EX1` type-coherence exception.
- CBP1–CBP3 的 Knowledge、Contract、状态机和既有 FileRepository 语义未在本收尾步骤中修改。
- 新手流程冲突按已批准的 Coordinator Cutover Review 解决：测试现在明确拒绝 Home 自有 AI/Store 写入旁路。
- M7 保持 `Not Started`，CBP4 在本例外冻结前保持锁定。

## Verification Evidence

| Evidence | Result |
| --- | --- |
| Planning integrated suites | PASS — 36 files / 397 tests |
| Planning Phase 1 | PASS — 8 files / 90 tests |
| Planning persistence full | PASS — 5 Vitest files / 86 tests plus Swift contract, engine and repository runners |
| Planning mock full | PASS — 7 files / 93 tests plus Swift contract, engine and integration runners |
| Product conflict-adjacent regression | PASS — 18 files / 214 tests |
| Full Vitest suite | PASS — 183 files / 1986 tests |
| TypeScript typecheck | PASS — `npx tsc --noEmit` |
| ESLint | PASS — 0 errors; 26 pre-existing warnings |
| Diff hygiene | PASS — `git diff --check` |
| iOS Debug build | PASS — clean DerivedData, `BUILD SUCCEEDED` |
| Architecture executable checks before documents | PASS — 3/3 runtime boundary checks |

## Review Decision

Architecture Review: PASS

CBP2-EX1 的实现满足唯一入口、原子提交、不可变历史、幂等迁移、失败关闭、可审计恢复和本地优先约束。可以进入 Freeze 步骤；在 Roadmap、FreezePolicy、Milestone 记录和生成式 Dashboard 完成冻结前，不得开始 CBP4。
