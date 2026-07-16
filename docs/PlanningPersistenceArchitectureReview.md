# Planning Persistence Architecture Review

Status: PASS

Review date: 2026-07-14

CBP1 authority baseline: `0672f1f4` (`docs: freeze planning phase 1 foundation`)

M1–M6 authority baseline: `38e660f7` (`chore: establish complete repository baseline`)

## MDS sequence evidence

| MDS item | Result | Evidence |
| --- | --- | --- |
| Knowledge Library | PASS | `PlanningPersistenceKnowledgeLibrary.md` and `src/core/planning-persistence-knowledge-library` define the deeply frozen policy, canonical layout, encoding, integrity, protection, recovery, error, and warning rules. The focused Library tests pass. |
| Contract | PASS | `PlanningPersistenceContract.md`, TypeScript DTOs, five Draft 2020-12 schemas, business validation, Swift mirrors, and the shared five-valid/ten-invalid fixture set pass both TypeScript and Swift Contract runners. |
| Engine | PASS | `PlanningPersistenceEngine.makeCommitPlan` is a pure Engine that consumes validated bytes and a stored head and returns a typed Commit Plan. The exact Swift Engine runner passes 14 cases. |
| Unit Test | PASS | Engine tests cover first and sequential commits, version conflicts, deterministic hashes, Aggregate and Event validation, schema and size bounds, Goal agreement, and safe paths. |
| Integration Test | PASS | The real-filesystem Repository runner passes exactly 17 cases and all 10 deterministic failure points with no mixed commit state. |
| Architecture Review | PASS | `planning-persistence-architecture.acceptance.test.ts` verifies ownership, prohibited dependencies, frozen baselines, Contract redaction and Sendable synthesis, iOS target membership, runner output and timeout, and this decision record. |

## Mandatory architecture decisions

- Knowledge Library authority: the TypeScript Planning Persistence Knowledge Library is the single source for storage layout, canonical Goal encoding, commit limits, SHA-256 integrity, `.complete` protection, recovery order, quarantine behavior, byte limits, errors, and warnings. Swift is a compact implementation mirror guarded by shared fixtures and acceptance tests; it does not become a competing policy source.
- pure Engine: `PlanningPersistenceEngine` validates the complete Save Request and deterministic encoded Aggregate/Event delta and returns a Commit Plan. It has no `FileManager`, write, move, replace, UI, provider, database, or network operation and does not save state.
- only Repository I/O: `PlanningFileRepository` is an actor, is the only Planning Persistence source containing `FileManager`, and calls `PlanningPersistenceEngine.makeCommitPlan` before executing a commit. Encoding, validation, Engine, Contract, and index codec stay free of filesystem ownership.
- legal and redacted Contract: public values contain typed requests, descriptors, plans, receipts, results, stable codes, and canonical relative artifact identifiers only. Safe context is limited to `goalId`, relative `artifactId`, expected/actual versions, and recovered version. It exposes no absolute path, `absolutePath`, `underlyingError`, raw bytes, raw contents, transaction/staging identifier, error message, or UI field.
- ConversationState and CBP1 semantics are not polluted: Persistence consumes the frozen Planning Aggregate and Events without changing ConversationState, CBP1 schemas, fields, declaration order, enum raw values, defaults, commands, transitions, fixtures, validators, or state-machine behavior. The sole reviewed CBP1 Frozen Exception contains concurrency annotations only: exact allowlists cover 13 type-level `nonisolated` markers and synthesized `Sendable` conformances on all 22 immutable enum/DTO declarations in `PlanningContractModels.swift`. An acceptance test removes only those reviewed annotations and requires the remaining bytes to equal `0672f1f4`.
- No LLM, network, UI, or database integration exists in CBP2. Persistence source contains no OpenAI, Anthropic, Gemini, URLSession, SwiftUI, SwiftData, UserDefaults, `PlanningCoordinator`, or `ExpeditionBlueprintStore` dependency.
- The iOS-target slice + project membership gate compiles CBP1 and every Planning Persistence Swift source with the active iPhone Simulator SDK, an `arm64-apple-ios<SDK>-simulator` target, Swift 5, MainActor default isolation, all six Xcode upcoming features, and warnings as errors. The reviewed effective-driver fingerprint is `DisableOutwardActorInference`, `InferSendableFromCaptures`, `GlobalActorIsolatedTypesUsability`, `MemberImportVisibility`, `InferIsolatedConformances`, and `NonisolatedNonsendingByDefault`, under `Xcode 26.3 / Build version 17C529`. The acceptance gate resolves the `mylifeos` native target's own configuration list and requires both Debug and Release to retain Swift 5, MainActor default isolation, Approachable Concurrency, Member Import Visibility, and no disabled upcoming-feature override; it also pins the toolchain fingerprint so a toolchain or app-target setting drift requires renewed review. Separately, it proves that the `mylifeos` app target owns the `mylifeos` `PBXFileSystemSynchronizedRootGroup`, that the Planning Persistence directory exists, and that no membership exception removes it. This focused slice is not represented as a substitute for the final clean `xcodebuild` of the complete app target.
- The production repository runner uses a deadline controller with `subprocess.Popen(start_new_session=True)`. A timeout sends TERM to the process group, waits one second, escalates to KILL, and returns status 124 before Vitest's outer timeout. The architecture hang smoke invokes that production runner with a TERM-resistant child, observes the exact `TERM` then `KILL` audit sequence, and verifies the shell EXIT trap removes its temporary build and filesystem roots.

## History and integrity closure

Every successful commit retains the complete Aggregate snapshot and the new contiguous Event delta together in an immutable version directory. Historical commit directories remain present; confirmed user data is never overwritten in place, silently reset, or deleted.

The hash history is complete: metadata records the exact encoded Aggregate hash and Event delta hash, the commit hash, and the prior Aggregate version/commit hash. `HEAD.json` and the rebuildable index point to the validated commit identity. Load and recovery validate Goal identity, exact bytes, Event range, version continuity, hashes, and parent linkage before returning data. Recovery checks primary head, backup head, and descending historical commits in order, quarantines corrupt artifacts, and returns `STORE_CORRUPTED` rather than manufacturing an empty replacement.

## Version closure

- aggregate version is explicit on the Aggregate, Events, head, metadata, plan, index entry, receipt, and recovery result; target version is exactly stored version plus one.
- commit version is explicit as the canonical `v########` directory and agrees with head, metadata, plan, and index identity.
- schema version is explicit on the frozen CBP1 Aggregate and persisted metadata and is rejected when unsupported.
- storage format version is explicitly `1` on the Knowledge rules and every persisted descriptor that owns storage format.

Stale writers receive `VERSION_CONFLICT`; Event versions are contiguous and end at the target Aggregate version. The deterministic runner demonstrates that interrupted writes resolve to a complete previous or new version, never a mixed Aggregate/Event state.

## Frozen boundaries and Baseline exceptions

- CBP1 Frozen Exception trigger evidence: the Xcode-equivalent Swift 5/MainActor compile gate and a clean Debug build proved that the frozen `PlanningContractAggregate` and `PlanningJSONValue` Codable conformances were actor-isolated, producing Planning Persistence warnings and preventing `-warnings-as-errors` acceptance. A CBP2 extension cannot reclassify an already-declared CBP1 conformance.
- Exception scope is exactly `mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift`, limited to compiler-proven concurrency annotations: type-level `nonisolated` and synthesized `Sendable` on immutable values. There is no semantic change to fields, order, enum raw values, default values, Codable logic, validation, commands, Events, JSON Schema, or state transitions. CBP2 Persistence Contract values use synthesized `Sendable`; `@unchecked Sendable` is prohibited.
- The CBP1 regression requirement remains the complete 90-test Contract/state-machine suite plus byte-for-byte comparison with `0672f1f4` after stripping only the two exact approved annotation allowlists. Every other CBP1 frozen file must remain unchanged.
- M1–M6 frozen Conversation, Verification, Stage, Position, Blueprint, and Action source roots are unchanged from `38e660f7`.
- The accepted repository-wide baseline remains 15 unrelated full-suite Vitest failures, 11 unrelated TypeScript diagnostics, 26 lint warnings, and 7 lockfile audit findings. CBP2 adds no Planning diagnostic and does not expand those counts.
- Until MDS Step 7 Freeze is created, `gate:planning:persistence` intentionally exits `1` with only the CBP2 Freeze item yellow. The Allowed Next Step remains `CBP2: Planning Local Persistence`.

## Planning product-rule compatibility

CBP2 persists the approved hierarchy `Goal → Stage → Quest → Milestone → Step` without adding Boss, chapter, ability-tree, task-tree, or another competing term. It does not alter generation timing: initial planning remains Goal/Roadmap/Stage skeleton only; positioning yields the current single Quest; entering that Quest yields Milestones; entering one Milestone yields Steps. Persistence stores the accepted Aggregate history and does not eagerly generate future detail.

The runtime ownership remains unchanged: SwiftUI is the product delivery surface, TypeScript RMP Core remains the protocol/JSON Schema/state-machine authority, and Next.js remains test/preview/Mock only. The Planning Coordinator remains the unique future planning orchestration entry. The CBP2 File Repository is the approved local persistence boundary beneath that runtime chain; it is not a second product entry and cannot be called a product-planning orchestrator.

## Explicitly deferred scope

Coordinator wiring, product UI and ViewModels, real AI/LLM adapters and prompts, remote sync, delete and retention cleanup, legacy migration, application-layer encryption/Keychain management, import/export, multi-process writers, and dynamic replanning remain deferred to separately approved work. CBP2 introduces none of them.
