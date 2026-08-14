# MVP-T13 Frozen Impact and Exception Analysis

Status: **EXCEPTION FIXED / NOT APPLIED / CONSTRUCTION NOT AUTHORIZED**

## Required narrow Exceptions

| Frozen authority | Exact paths | Permitted semantic delta only |
| --- | --- | --- |
| MVP-T12 Intent boundary | `ApplicationIntentViewState.swift`, `ApplicationIntentSession.swift`, `ApplicationIntentHandler.swift`, `ApplicationIntentRouter.swift` | add TypeScript-parity state lifecycle, safe mapping and projection while preserving one Session/Handler/Router entry |
| MVP-T12 SwiftUI boundary | Manifest rows 16‑35 | replace feature-local technical/loading/error interpretation with safe ViewState and Retry/Cancel/Resume Intent; no business-flow change |
| Phase 0 product presentation | Manifest rows 12–15 and 27, 29–30 | remove raw technical error display and adopt the same safe Application projection without changing Deep Focus, Starter Guide or Blueprint semantics |
| Validation authority | Manifest rows 44–53 | recognize only the Exact T13 Exception and new canonical tests; retain all other Frozen assertions |

New Contract, mirror, mapper, tests and evidence files do not alter an existing
Frozen byte but remain subject to Exact Manifest and architecture review.

## Explicitly unchanged Frozen assets

- MVP-T12 Intent vocabulary, operation/target semantics and Candidate identity;
- MVP-T11 Composition Root and unique Application Session ownership;
- Gate 1 AI Provider, Prompt, model result and Human Authority semantics;
- Gate 2 Repository, SwiftData, Store, migration, recovery and data keys;
- Gate 3 Legacy containment and unreachable-entry rules;
- Gate 4 append-only Audit, redaction and fail-closed semantics;
- PlanningCoordinator, Domain state machines, historical versions, Human
  Decision and Version Commit rules;
- Phase 0 Candidate, Gate 1–4 Freeze evidence, Registry and Dashboard.

## Architecture preservation

The Exception changes presentation ownership only. Internal failures remain
owned by their existing subsystem; the Application mapper converts them to a
closed safe code and recovery policy. ViewState is a read-only projection, not
a Repository, Domain aggregate, AI result authority or second state machine.
Retry, Cancel and Resume return through the T12 Intent chain and cannot execute
directly from SwiftUI.

## Privacy and security impact

The change reduces exposure. Public ViewState must fail closed if an error is
unknown, contains disallowed fields or cannot be mapped. Tests must inject
stack traces, file paths, database details, provider payloads, Prompt/model
content, tokens, credentials and personal text and prove none reaches SwiftUI,
logs or snapshots. Opaque support references must be non-reversible and carry
no record, user or provider identity.

## Decision

Frozen impact is **CONDITIONALLY ADMISSIBLE** only after Human approval of
Exact 58 and the exact Runtime/validation Exceptions above. Until governance
opening and later construction authorization both complete, MVP-T13 remains
NOT AUTHORIZED and no Exception may be applied.

Stop on a 59th path, any Repository/Schema/Provider/Prompt change, a second
Application entry, raw/sensitive error disclosure, Human Authority drift or
any product-semantic change.
