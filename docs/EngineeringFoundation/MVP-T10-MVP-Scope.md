# RMP Life OS MVP Scope

## Target user and core scenario

The MVP serves an invited adult Closed Beta participant who has a meaningful
personal goal but needs help converting it into the next understandable,
human-approved action. The core scenario is local-first guided planning:
express intent, receive a structured AI candidate through the governed
Application boundary, review or reject it, commit an approved version, execute
the next step, and retain recoverable history and audit evidence.

## Minimum value loop

```text
User intent
→ governed Application/AI candidate
→ Human review and decision
→ versioned planning state
→ one clear next action
→ outcome/evidence capture
→ recoverable and auditable continuation
```

The MVP delivers value only when this loop works end to end without a second AI
entry, persistence writer, legacy authority or audit authority. Action
completion is not Outcome; Outcome is not Evidence; Proposal is not Version
Commit.

## Included product boundary

- SwiftUI is the sole product delivery surface.
- TypeScript remains Contract, Schema and state-machine semantic authority.
- PlanningCoordinator remains the unique planning orchestration entry.
- AI produces Candidate or Proposal only; Human owns the final Decision.
- SwiftData is used through the governed Repository boundary, with migration,
  recovery and immutable historical versions.
- Legacy paths remain classified and isolated.
- Critical changes emit privacy-minimized append-only governance audit events.

## Delivery ceiling

MVP-T10 freezes scope; it does not implement missing capabilities or authorize a
release. Closed Beta requires later formally authorized tasks, all release
Gates, real-device end-to-end validation, privacy/security/deletion/recovery
validation and a separate Human Release Decision.

## Capability classification

| Capability | Classification | Reason |
| --- | --- | --- |
| Application AI boundary | SATISFIED | Gate 1 COMPLETE/FROZEN |
| Persistence authority and recovery | SATISFIED | Gate 2 COMPLETE/FROZEN |
| Legacy classification/isolation | SATISFIED | Gate 3 COMPLETE/FROZEN |
| Governance audit trail | SATISFIED | Gate 4 COMPLETE/FROZEN |
| Phase 0 engineering baseline | SATISFIED | MVP-T08 Human Accepted |
| MVP scope/reuse baseline | NEW BUILD | This Exact 14 documentation task |
| Any later MVP capability | BLOCKED | Missing Formal Task Card and authorization |
| Phase 0.5 capability | BLOCKED | Phase 0.5 NOT AUTHORIZED |
