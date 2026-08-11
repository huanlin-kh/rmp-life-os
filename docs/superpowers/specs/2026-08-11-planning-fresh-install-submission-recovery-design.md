# Planning Fresh-Install Submission Recovery Design

## Status and authority

- Design date: 2026-08-11
- Human decision: approved in the active Codex task on 2026-08-11
- Exception purpose: repair the frozen Planning persistence and coordination path only where required to make a fresh, empty installation writable and submission failures observable and retryable.
- This exception does not authorize a second Planning entry, direct UI persistence, migration rewrites, schema changes, or unrelated Planning behavior changes.

## Problem statement

The “让 AI 理解目标” control receives the tap and the application entry authorization succeeds. The command reaches `PlanningCoordinator`, but a fresh installation has no legacy source. `PlanningLegacyMigration` correctly returns `.noEligibleSource`; `PlanningPersistenceBootstrap` incorrectly converts that normal empty-install outcome into an unavailable repository with code `NO_ELIGIBLE_SOURCE`. The initial aggregate save therefore fails.

`PlanningCoordinator.send` then catches that error and restores the previously confirmed state without publishing a failure. The page consequently looks as if the button was never tapped. Because the transitional loading state is also not published before asynchronous effects run, repeated taps can cancel or replace in-flight work without visible feedback.

The input-method messages and `Result accumulator timeout` shown in the runtime console are incidental keyboard diagnostics. They are not on the verified tap-to-save failure path.

## Desired behavior

1. A fresh installation with no legacy Planning data treats its empty SwiftData store as the authoritative writable store.
2. Tapping “让 AI 理解目标” immediately publishes a busy state and disables duplicate submission.
3. A successful save continues through the existing `PlanningCoordinator` generation path and advances to goal understanding.
4. A persistence or AI failure stays on the current Planning page, displays a clear error, and offers retry.
5. Retrying an initial save failure repeats the missing create-and-save step before requesting AI generation.
6. Existing migrated, fallback, conflict, recovery, and unavailable outcomes retain their current semantics.
7. Repeated cold launches do not alternate between usable and unusable Planning pages.

## Selected approach

Use a root-cause repair with an explicit state-machine error closure.

`PlanningPersistenceBootstrap` will map `.noEligibleSource` to `.swiftDataReady` with the production SwiftData repository. This is not a migration: it is the empty-store bootstrap case. A deterministic bootstrap marker will distinguish this state without inventing a legacy source.

`PlanningCoordinator` will publish the accepted transition before executing asynchronous effects. This makes `.loading` observable immediately. If an effect throws, the coordinator will convert the error into a failed flow state instead of restoring an indistinguishable prior view.

`PlanningMockFlowEngine.retry` will include `.createGoal` before goal-analysis generation only when the failed goal-analysis request has no persisted aggregate version. This makes retry correct for the initial-save failure while leaving AI-only retries unchanged after a successful initial save.

The existing `PlanningMockStatusOverlay` remains the single error surface. No new alert system or UI-local persistence state is introduced.

## Component boundaries

### Persistence bootstrap

`mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceBootstrap.swift`

- Change only the `.noEligibleSource` resolution.
- Return a valid `.swiftDataReady` state backed by `swiftDataRepository`.
- Preserve `.sourceUnavailable`, `.sourceConflict`, `.failed`, and completed migration behavior byte-for-byte wherever possible.

### Flow coordination

`mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift`

- Publish the accepted transition and its presentation before awaiting effects.
- On thrown persistence/runtime errors, retain the current route and input, publish `.failed`, and attach a retryable user-facing error.
- Do not bypass `PlanningMockFlowEngine`, write SwiftData directly, or invoke the AI service from the view.

### Retry semantics

`mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowEngine.swift`

- For a failed `.goalAnalysis` request with `aggregateVersion == nil`, retry effects are `.createGoal` followed by `.requestGoalAnalysis`.
- For a failed `.goalAnalysis` request with a persisted aggregate version, retry only requests generation.
- Other responsibilities retain their existing retry effects.

### Existing UI and bridge

`PlanningMockGoalInputPage`, `PlanningMockFlowContainer`, and `PlanningExistingFlowBridge` should require no behavior fork. They continue to call the application entry session and coordinator. The existing status overlay displays the coordinator-provided error and invokes `retryActiveRequest`.

If implementation evidence proves that one of these files must change, work stops for a scope review instead of silently expanding this exception.

## State and data flow

### Fresh-install success

1. Production composition creates `PlanningPersistenceBootstrap` around the SwiftData repository.
2. Migration reports `.noEligibleSource`.
3. Bootstrap resolves to writable `.swiftDataReady`.
4. The entry session authorizes the submit request.
5. The flow engine accepts `.submitGoal` and produces loading state plus create/save and generation effects.
6. The coordinator publishes loading, saves the initial aggregate, requests validated AI generation, persists the accepted result, and publishes goal understanding.

### Initial-save failure and retry

1. The coordinator publishes loading.
2. Initial aggregate save throws.
3. The coordinator publishes failed state on the goal-input route with “无法保存目标，请重试。” and `retryable == true`.
4. Retry creates and saves the initial aggregate again, then requests goal analysis.
5. A successful retry advances normally; a repeated failure remains visible and retryable.

### AI failure and retry

Once the aggregate has a stored version, retry does not recreate the goal. It repeats only the active AI request using the existing fingerprint/state-machine rules.

## Error handling

- Persistence bootstrap/save failures use a persistence-specific message and remain retryable when a retry can change the result.
- AI timeout, empty response, stale response, and validation failure retain their existing mapped flow errors.
- Contract failures remain fail-closed; they must not be disguised as empty fresh installs.
- Cancellation must not be reported as success or silently navigate.
- No raw database path, provider response, or private user content is placed in the visible error message.

## Concurrency and duplicate taps

The coordinator publishes `.loading` before its first suspension point. The goal-input presenter therefore returns `canSubmit == false`, disabling the primary button during the active operation. The flow engine continues to reject non-retry commands while loading or retrying. This provides both UI-level and state-machine-level duplicate protection.

## Test strategy

Regression validation must demonstrate red-green behavior for the actual failure path:

1. Bootstrap test: `.noEligibleSource` initially fails because the repository is unavailable; after the repair it reports `.swiftDataReady` and delegates save/list/load to the supplied SwiftData repository.
2. Bootstrap preservation tests: completed migration, file fallback, read-only recovery, source conflict, source unavailable, and invalid evidence retain their current states and repository capabilities.
3. Coordinator test: accepted submission publishes loading before a suspended repository/generator completes.
4. Coordinator test: initial save failure publishes a retryable failed state instead of restoring silent content.
5. Retry-engine test: missing aggregate version prepends `.createGoal`; an existing aggregate version does not.
6. Recovery test: after one forced save failure, retry saves once and advances through goal analysis without duplicate stored goals.
7. Product source-contract test: the goal page remains wired through the application entry session and `PlanningCoordinator`; no direct repository or AI dependency is introduced.
8. iOS Debug build.
9. Simulator acceptance: uninstall, install, submit successfully, terminate and cold-launch at least four times, and verify each launch can submit or resume consistently. Repeat with one injected persistence failure and one injected AI failure to verify visible retry.
10. Full repository validation, reporting pre-existing failures separately from regressions.

## Exact implementation scope

Authorized production files:

1. `mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceBootstrap.swift`
2. `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift`
3. `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowEngine.swift`

Authorized validation additions or modifications:

4. A focused Swift regression harness and runner under `scripts/` for bootstrap, coordinator, and retry behavior.
5. A focused source-contract test under `app/` only if needed to lock the unique-entry wiring.

Authorized governance artifacts:

6. This design, its implementation plan, and a bounded Exception authorization/verification record.

No schema, migration-source, SwiftData record, production composition, view, bridge, asset, Action Expedition, M1–M6 contract, or AI prompt file is authorized by this exception.

## Acceptance criteria

- On a clean install, one tap produces observable loading and either advances or displays a retryable error.
- An empty store is writable and no longer produces `NO_ELIGIBLE_SOURCE`.
- Initial-save retry repeats persistence before AI generation.
- AI retry does not create a duplicate goal.
- Four consecutive cold launches have consistent Planning switching and submission behavior.
- Existing legacy migration and recovery semantics pass their regression coverage.
- Applicable tests and iOS Debug Build pass, with no new full-repository failures.

## Rollback

Rollback is limited to the three production deltas and their focused tests. No user data migration or schema rollback is required because the design changes only empty-store bootstrap selection and observable flow-state handling.
