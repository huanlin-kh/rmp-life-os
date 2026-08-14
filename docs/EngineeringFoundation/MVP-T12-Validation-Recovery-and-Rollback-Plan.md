# MVP-T12 Validation, Recovery and Rollback Plan

## Test-first sequence

1. Contract tests fail before types/schema/validator exist.
2. Handler/Session tests fail before seven-operation policy and deduplication exist.
3. Swift harness fails before mirror parity and safe result mapping exist.
4. Architecture source guard fails while an Exact core View directly references
   Application AI, Repository, business Service/Engine or authoritative Domain mutation.
5. Implement the smallest Contract, boundary and View migration to turn each test green.

## Focused coverage

- Start, Submit, Confirm, Retry, Cancel, Resume and Delete happy paths.
- Missing field, unknown field, invalid enum and unsupported schema version rejection.
- TypeScript/JSON Schema/fixture/Swift serialization parity.
- duplicate request and idempotent retry;
- cancellation suppresses late results and does not duplicate AI execution;
- Human confirmation cannot be synthesized by AI or View;
- Delete requires confirmation, audit evidence and governed persistence handling;
- Resume uses existing recovery; failure becomes safe ViewState;
- no View imports/constructs AI, Repository, Store, Coordinator, Handler or Domain Engine;
- no View creates Version Commit or directly mutates authoritative Domain State;
- unreachable Legacy cannot construct the new entry or become active.

## Full validation

- Exact 55 focused tests and Swift harness;
- TypeScript typecheck and Contract/Schema/fixture/Swift parity;
- Application, AI, Persistence, Legacy and Governance Audit boundaries;
- T11 Composition lifecycle regression;
- M1–M6 and Gate 1–4 Frozen regressions;
- Validation Profiles P0–P3 with accepted P0/P2 classifications preserved;
- Golden Dataset and anti-hiding scan;
- Governance Gate, Registry zero dangling and Dashboard parity;
- iOS Debug Build from a new DerivedData directory;
- Exact path/mode/blob audit, `git diff --check` and formal mixed-workspace protection.

No timeout, selector, assertion or authoritative failure set may be changed to
obtain PASS. Any timeout receives read-only attribution before a separately
authorized unchanged serial reproduction.

## Runtime recovery

- Session maintains request/correlation identity and never replays a cancelled result.
- Retry is explicit and idempotent; it cannot repeat an already committed operation.
- Resume delegates to existing persisted recovery and never reconstructs Domain state in View.
- Delete failure leaves authoritative data intact and returns a safe retryable/non-retryable result.
- Handler/Audit failure is fail-closed for protected operations.

## Rollback

Rollback requires Human authorization and reverts only the single T12 Candidate
to its admitted parent. New T12 files are removed and modified Exact paths are
restored by recorded blobs. No clean/reset/stash of the formal mixed workspace,
no user-data deletion and no audit-history removal are permitted.

## Six-part acceptance

Construction scope, product goal, core capability, engineering validation,
Frozen/architecture boundary and successor foundation must each PASS. A PARTIAL
or BLOCKED result cannot open MVP-T13 or Phase 0.5.
