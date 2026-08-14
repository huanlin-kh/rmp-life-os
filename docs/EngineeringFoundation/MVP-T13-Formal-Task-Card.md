# MVP-T13 Formal Task Card

Task ID: **MVP-T13**

Name: **Application ViewState and Safe Error Mapping**

Chinese name: **Application ViewState与安全错误映射**

Status: **AUTHORIZED / NOT STARTED / CONSTRUCTION NOT AUTHORIZED**

Phase contribution: **Phase 0.5 pre-construction only**

## Goal

Establish one Application-owned ViewState and safe-error boundary on top of the
Human-accepted MVP-T12 Intent entry:

```text
SwiftUI Intent
→ ApplicationIntentSession / Handler / Router
→ Application ViewState
→ SwiftUI rendering
→ Retry / Cancel / Resume Intent
```

Every production-reachable SwiftUI surface may only send Application Intent,
consume presentation-safe Application ViewState and render Application-provided
recovery actions. A View must never receive or display Repository, SwiftData,
Store, AI Provider, Contract, Schema or parser errors; writable Domain state;
technical exceptions or stack data; secrets; or raw model output.

## Required state contract

The closed state vocabulary is:

- `idle`;
- `loading`;
- `success`;
- `empty`;
- `recoverableFailure`;
- `blockingFailure`;
- `retrying`;
- `cancelled`.

Failure ViewState contains only a stable safe reason code, presentation keys,
an opaque support reference where required and a closed set of permitted
recovery operations. Raw `Error`, `NSError`, `localizedDescription`, provider
payload, database details, Contract/Schema diagnostics and sensitive metadata
cannot cross the Application boundary.

## Preconditions

- Phase 0 remains COMPLETE / FROZEN / GREEN.
- MVP-T01–T12 remain PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE.
- MVP-T12 Candidate `9129e7a0ba9b9056101838131011152841b611d3`
  and governance synchronization `f84876bb79d070ec2a89fc91ceb523f2c0a12e17`
  remain reachable and byte-identical.
- Dashboard explicitly authorizes MVP-T13 construction.
- Exact 58 Construction Manifest and every Runtime/Frozen Exception receive
  separate Human approval.
- M7 remains LOCKED and Phase 0.5 remains NOT AUTHORIZED.

## Construction scope

- TypeScript Contract, JSON Schema, Validator, state-transition semantics and
  fixtures are the only semantic authority.
- Swift is a mirror plus Application-owned mapping/projection Runtime.
- The existing T12 Session, Handler and Router remain the sole execution chain.
- All production SwiftUI paths named by the Exact Manifest remove raw error and
  writable-authority exposure without UI-flow or business-result changes.
- Retry, Cancel and Resume reuse the existing T12 Intent vocabulary; no second
  recovery entry is created.
- Tests first, full validation, six-part local acceptance, Phase 0.5
  contribution pre-review and one Candidate.

## Non-goals

- No Repository, SwiftData, Store, Domain model or persistence-schema change.
- No AI Provider, Prompt, model output or business-result change.
- No UI redesign, navigation redesign or copy-system redesign.
- No new Intent operation, Application entry or writable View authority.
- No Human Decision or Version Commit semantic change.
- No Personal Model, Memory, Evolution Loop, MVP-T14, Phase 0.5 activation or
  M7 unlock.

## Completion standard

1. All eight states are closed-schema, validated and parity-tested.
2. State transitions are legal only through Application processing of an
   existing T12 Intent.
3. Every infrastructure/AI/Contract/Domain failure is mapped to a safe reason
   and never leaks raw or sensitive data to SwiftUI.
4. Every Manifest View consumes safe ViewState and issues Retry, Cancel or
   Resume Intent for recovery; no View performs technical error interpretation.
5. Source guards across the production SwiftUI target find no raw error display,
   writable Domain exposure or direct recovery bypass.
6. Human Authority, Repository semantics, AI results, T12 Intent authority and
   all unexcepted Frozen assets remain unchanged.
7. Exact 58, focused tests, Contract parity, TypeScript, P0–P3, Golden,
   governance and iOS Debug Build satisfy the Validation Plan.
8. Six-part local acceptance is 6/6 PASS; Phase 0.5 remains unauthorized.

Any 59th path, sensitive disclosure, second Application entry, unapproved
Frozen change, business-semantic drift or validation failure is fail-closed.
