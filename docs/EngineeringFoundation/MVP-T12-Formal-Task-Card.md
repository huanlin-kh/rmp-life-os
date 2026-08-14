# MVP-T12 Formal Task Card

Task ID: **MVP-T12**

Name: **SwiftUI Intent Unified Entry**

Status: **PROPOSED / NOT AUTHORIZED / NOT STARTED**

Phase contribution: **Phase 0.5 pre-construction only**

## Goal

Replace direct business execution from the fixed core SwiftUI surface set with
one typed, application-owned Intent entry:

```text
SwiftUI gesture
→ SwiftUIIntent
→ ApplicationIntentSession
→ ApplicationIntentHandler
→ existing specialized Application boundary
→ safe ViewState/result
```

The closed intent vocabulary must include Start, Submit, Confirm, Retry,
Cancel, Resume and Delete. Views may hold presentation-only draft state, but
may not call AI, Repository, persistence, business Service or Domain Engine;
mutate authoritative Domain State; or decide a Version Commit.

## Preconditions

- Phase 0 remains COMPLETE / FROZEN / GREEN.
- MVP-T10 and MVP-T11 remain PASS / HUMAN ACCEPTED.
- Candidate `558e00bc3e83ac35e9fd98e70d107165712fed74` and T11 evidence remain reachable.
- Dashboard explicitly authorizes MVP-T12 construction.
- Exact 55-path Manifest and every listed Frozen Exception receive Human approval.
- M7 and Phase 0.5 remain locked/not authorized as independent lifecycle states.

## Construction scope

- TypeScript Contract, JSON Schema, validator and fixtures are the semantic authority.
- A single Swift mirror, Session, Handler, Router and safe ViewState projection.
- One App-owned dependency graph; no View-owned service or repository construction.
- Migration of the Exact 16 core SwiftUI files listed in the Manifest.
- Existing AI, Planning, Persistence, Legacy and Audit boundaries are delegated to,
  not copied or replaced.
- Tests first, full engineering validation, six-part local acceptance and one Candidate.

## Non-goals

- No UI redesign, navigation redesign or product-copy rewrite.
- No new AI capability, Prompt, Provider, Repository or persistence schema.
- No Personal Model, Memory, Evolution Loop, cloud sync, M7 or MVP-T13.
- No migration of unreachable `LegacyStarterGuidePage`.
- No change to Human Decision, Version Commit or historical-version semantics.
- No Phase 0.5 activation or release decision.

## Completion standard

1. The seven required Intent operations are closed-schema, validated and parity-tested.
2. Every Exact core View sends typed Intent and consumes safe ViewState/result only.
3. Source guards find no direct AI/Repository/Service/Engine/Domain-authority access
   inside the Exact core View set.
4. Human Decision and Version Commit cannot be constructed by a View or AI result.
5. Cancel prevents result delivery; Retry is idempotent; Resume uses governed recovery;
   Delete is confirmed, audited, recoverable where policy requires and never bypasses
   the persistence boundary.
6. Exact 55, Frozen regressions, TypeScript, P0–P3, Golden and iOS Debug Build satisfy
   the Validation Plan.
7. Six-part local acceptance is 6/6 PASS and no successor is activated.

Any 56th path, unapproved Frozen change, second UI entry, silent failure, data-loss
risk or validation failure is fail-closed.
