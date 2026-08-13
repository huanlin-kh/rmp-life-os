# MVP-T07 Validation and Recovery Plan

## TDD order

1. TypeScript Contract, closed JSON Schema, schema version, unknown-field and
   shared Swift Fixture parity tests.
2. Redaction and sensitive-input rejection tests.
3. Append-only, duplicate ID, idempotency, ordering and hash-chain tests.
4. Application Intent/Command and Human Authority tests.
5. AI, Candidate, Version Commit, failure, recovery and deletion integration.
6. Interruption/resume and audit-write fail-closed tests.
7. Frozen boundary, UI/Telemetry separation and no-Domain-mutation guards.

Each test group must be observed RED before the minimum implementation is
written, then GREEN without weakening assertions.

## Focused acceptance

The nine Exact Test Manifest files must cover:

- happy path and every required field;
- missing/unknown field, invalid enum and unsupported version rejection;
- deterministic serialization and Swift mirror parity;
- duplicate event ID, idempotent retry, append-only overwrite rejection;
- ordering, correlation, causation and previous hash continuity;
- Human-only Decision, Proposal preservation and no automatic commit;
- AI generation success/failure/cancellation without raw content;
- persistence failure, recovery success/failure and content-free deletion;
- app interruption and incomplete-flow resume evidence;
- UI cannot access the Store, Legacy cannot bypass the Runtime, and Audit cannot
  mutate Domain State.

## Full validation

Run in this order:

1. nine MVP-T07 focused suites;
2. Contract/Schema/Swift parity and unknown-field rejection;
3. TypeScript typecheck;
4. Application, AI, Persistence and Legacy boundary regressions;
5. M1–M6 and Gate 1–3 Frozen regressions;
6. full serial P1;
7. authoritative serial P0 and exact accepted classification comparison;
8. authoritative P2 and exact accepted classification comparison;
9. P3;
10. Golden Dataset;
11. structured governance and Dashboard generator parity;
12. iOS Debug Build with independent fresh DerivedData;
13. anti-hiding scan, `git diff --check`, Exact 57 path/mode/blob audit;
14. six-part local acceptance and Gate 4 four-dimension pre-review;
15. single-parent Candidate construction and post-commit replay.

The admitted canonical universe is 207 files /
`e1c954196fd214cc09457766683dd057b76076010e141d0b4bb69c578f1cc014`.
After all nine approved tests are final, the resulting 216-file identity must
be calculated from the actual canonical list; no hash may be preselected.
Construction may update it only through the two Validation Authority Exception
paths, and the delta must be exactly the nine approved MVP-T07 tests. P0/P2
non-zero results must remain visible and must not be forced green.

Parallel timeout requires read-only attribution and exact serial reproduction;
timeouts, filters and assertions may not be changed to obtain green.

## Audit write failure policy

Critical event recording is part of the governed operation boundary. If the
Audit Runtime cannot validate or append the required event, the integrating
Application operation must return an explicit audit failure before reporting a
successful protected outcome. Audit failure never rolls back or mutates Domain
State on its own and can never fabricate a business failure after an already
committed transaction; integrations must record commit/failure atomically at
the existing result boundary or fail closed before claiming success.

## Recovery and rollback

- Runtime rollback: separately authorized revert of the single Candidate.
- Audit bytes: preserve as read-only evidence; never silently delete history.
- Incomplete flow: detect received/accepted events lacking a terminal correlated
  event and append a recovery outcome rather than overwriting the prior record.
- Duplicate retry: identical event ID and canonical bytes are idempotent;
  different bytes with the same ID fail closed.
- Store recovery: verify the complete hash chain; quarantine corruption and
  expose a failure/recovery record through a fresh valid chain only under a
  separately defined recovery reference.
- Product rollback must not delete user data, Domain history, versions,
  migration ledgers, audit records or recovery evidence.

## Candidate ceiling

Only all-pass validation permits one Candidate with sole parent equal to the
admitted construction HEAD and exactly 57 paths. Candidate failure or a 58th
path stops before commit.

The reconciled Contract/Runtime set replaces PlanningLegacyMigration,
PlanningSwiftDataRecords, PlanningSwiftDataSchema and PlanningSwiftDataCodec
with TypeScript types, JSON Schema, TypeScript validator and one shared fixture.
Those removed paths must remain byte-identical to the admitted parent.

The Human-approved Gate 1 Audit Error-Propagation Exception adds only
ApplicationAIComposition and five active SwiftUI surfaces. All thirteen
nonthrowing AI operations return a structured Application result; an Audit
append failure maps to `auditUnavailable` and must not deliver the operation's
successful output. Views may present safe failure state but may not access the
Audit Store, retry the AI operation automatically or crash.
