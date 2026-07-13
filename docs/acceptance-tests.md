# RMP Planning Acceptance Tests

Status: DESIGN APPROVED

## 1. Gate Order

Every implementation phase must pass:

```text
module unit tests
→ module integration tests
→ npm run test:m6
→ npm run test:golden-dataset
→ iOS Debug build
→ architecture review
```

No dependent phase begins while a gate is red.

## 2. Contract Acceptance

- All required entities decode from valid JSON fixtures.
- Missing IDs, invalid statuses, invalid references, duplicate IDs, dependency cycles, and invalid ordering are rejected.
- Swift and TypeScript agree on valid and invalid fixtures.
- UI-only fields cannot enter domain patches.
- AI diagnostic fields cannot enter user-facing DTOs.
- Frozen M1–M6 patch permissions remain unchanged.

## 3. State-Machine Acceptance

- Every documented transition succeeds and every undocumented transition fails without mutation.
- Each successful transition appends one PlanningEvent.
- Expected-version mismatch produces a stale-state failure.
- An active Roadmap always has exactly one current Stage.
- A Goal never has more than one current Quest.
- Milestone and Step completion cannot bypass Evidence validation.

## 4. Persistence Acceptance

- Aggregate and Event writes are atomic.
- Relaunch restores the last legal state.
- Regeneration preserves the active version until confirmation.
- Version activation and rollback preserve history.
- Legacy migration is idempotent and failure leaves legacy data readable.
- Interrupted AI generation remains recoverable or stale.

## 5. Mock UI Acceptance

- The complete Goal-to-Today-Action path works without network access.
- Every applicable screen has loading, content, empty, failure, retry, and back behavior.
- Repeated taps do not create duplicate commands.
- Relaunch resumes the correct screen.
- Pages read ViewState and emit Commands only.
- No reward, pet, battle-report, cottage, alliance, or future-Quest content appears.
- The manual path in `docs/ui-flow.md` is reproducible.

## 6. Growth-Path AI Acceptance

- Stage count is 3–8 and summary count is 3–6.
- All six path types validate.
- Dependencies are acyclic; loop behavior uses loop rules.
- Entry and completion evidence are observable.
- Summary nodes reference real Stages.
- Invalid structured output retries once and then fails without a domain write.
- Model, prompt version, latency, raw response, and validation result are audited.
- At least twenty automated cases from `docs/ai-pipeline.md` pass.

## 7. Positioning Acceptance

- Primary options describe evidence, not percentages.
- None of These is supported.
- Follow-up count is one to three when needed.
- Resolved output contains completed, exactly one current, and upcoming Stage IDs.
- Low confidence cannot create a Quest.
- Stale requests cannot overwrite a new Goal or Roadmap version.

## 8. Quest, Milestone, and Step Acceptance

- Position resolution creates at most one current Quest.
- Quest output containing future Quests is rejected.
- Milestones are three to six verifiable outcomes, not actions.
- Steps are executable and contain criteria, duration, and order.
- Opening one Milestone does not generate Steps for other Milestones.
- Add to Today creates exactly one TodayActionLink and one existing Action item.
- A UI checkbox alone cannot complete Step, Milestone, or Quest.

## 9. Correction and Replanning Acceptance

- Correction creates a record and proposed version.
- Regeneration cannot overwrite accepted data.
- Version comparison identifies changed, added, and removed entities.
- Confirming a version activates it atomically.
- Rollback restores a prior accepted version without deleting later history.
- Completed Evidence remains associated with compatible entities after replan.

## 10. Required Commands

```bash
npm run gate
npm run test:m6
npm run test:golden-dataset
npm test
npm run lint
npx tsc --noEmit
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

The implementation plan may narrow commands during TDD, but phase completion requires the full applicable gate set above.

## 11. Architecture Review Checklist

- Dashboard Allowed Next Step was followed.
- Knowledge Library preceded Contract and implementation.
- PlanningCoordinator remains the only planning entry.
- Engines and AI adapters do not save state.
- Repositories do not contain generation logic.
- Views do not call AI or persistence.
- JSON Schema and state transitions guard every write.
- History and schema versions are complete.
- Existing frozen modules were not modified without an approved exception.
- No out-of-scope product module was changed.
