# MVP-T13 Validation, Recovery and Rollback Plan

Status: **APPROVED PLAN / NOT EXECUTED / CONSTRUCTION NOT AUTHORIZED**

## Test-first sequence

1. Contract tests fail before the eight-state, safe-error and recovery schemas exist.
2. Transition tests fail on illegal direct assignments and unsupported recovery edges.
3. Mapping tests fail while raw infrastructure/AI/Contract errors can escape.
4. Swift parity harness fails before the mirror and fixtures agree.
5. Architecture guards fail while a production View renders raw errors, holds
   writable Domain authority or bypasses Retry/Cancel/Resume Intent.
6. Implement the smallest Contract, mapping, projection and View adoption needed
   to turn each RED slice GREEN.

## Focused validation

- all eight states and every legal/illegal transition;
- missing required field, unknown field, invalid enum and unsupported version;
- TypeScript/JSON Schema/fixture/Swift serialization parity;
- unknown errors map to a generic blocking failure, never raw text;
- Repository, SwiftData, Store, AI Provider, Contract, Schema, parser and Domain
  failures map to allowlisted safe reasons;
- secrets, personal text, Prompt/model output, paths and stack content are redacted;
- support reference is opaque, bounded and non-sensitive;
- Retry is explicit/idempotent and preserves correlation without duplicate commit;
- Cancel suppresses late result delivery;
- Resume uses existing recovery and does not reconstruct Domain state in View;
- empty is distinct from success and failure;
- blocking failure cannot be silently retried;
- Views cannot assign ViewState, interpret technical errors or invoke recovery
  outside the existing Intent entry;
- Human Decision and Version Commit remain impossible from View or AI output.

## Full engineering validation

- Exact 58 focused tests and Swift harness;
- TypeScript typecheck and Contract/Schema/fixture/Swift parity;
- complete production SwiftUI source guard with no raw-error or writable-state bypass;
- T12 Intent, T11 Composition, Application, AI, Persistence, Legacy and Audit boundaries;
- M1–M6 and Gate 1–4 Frozen regressions;
- Validation Profiles P0–P3 with accepted P0/P2 failure sets preserved and visible;
- Golden Dataset and anti-hiding scan;
- Governance Gate, Registry zero dangling, Dashboard parity and generator idempotency;
- iOS Debug Build from fresh DerivedData;
- Exact path/mode/blob audit, `git diff --check`, Candidate identity and formal
  mixed-workspace protection.

Canonical count/SHA are calculated only after the six new TypeScript test files
are final. No timeout, selector, assertion, Profile logic or authoritative
failure set may be changed to obtain PASS. A timeout requires read-only
attribution and an unchanged serial reproduction before any continuation.

## Recovery validation

- `recoverableFailure` exposes only permitted Retry/Cancel operations;
- `blockingFailure` exposes no automatic retry and resumes only through an
  explicitly authorized Resume/new flow;
- cancelled work cannot publish a late success or mutate authoritative state;
- retry cannot repeat a previously committed result;
- recovery failure produces a new safe state without overwriting prior evidence;
- Audit failure remains fail-closed for protected operations;
- App restart restores only persisted authoritative state through existing
  Application/Persistence boundaries, never View memory.

## Rollback

Rollback requires separate Human authorization. Revert only the single T13
Candidate to its admitted parent, remove new T13 Contract/mirror/tests/evidence
and restore modified Exact paths by recorded blobs. Do not clean, reset, stash
or overwrite the formal mixed workspace. Do not delete user data, historical
versions, audit events, migration ledgers or accepted governance evidence.

## Six-part local acceptance

Construction scope, product goal, core capability, engineering validation,
Frozen/architecture boundary and successor foundation must each PASS. A
PARTIAL or BLOCKED result cannot open MVP-T14, Phase 0.5 or M7.
