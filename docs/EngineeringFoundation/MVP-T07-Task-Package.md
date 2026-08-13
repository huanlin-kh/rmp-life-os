# MVP-T07 Task Package

Task: **MVP-T07 — Gate 4 Governance Runtime Audit Trail**

Phase: **Phase 0**

Parent Gate: **Gate 4 — Governance Runtime Audit Trail**

Task type: **Runtime governance / append-only audit boundary**

Admission parent: `63eb9d30d35dbd42224b97c81d085d7bebccf96e`

Candidate parent authority: Gate 3 is COMPLETE / FROZEN at Candidate
`2aa335e4fb2f2da0fc6a2ccfb99a6eafbed6df80`. MVP-T07 construction must begin
from a separately verified clean descendant containing the accepted Gate 3
Freeze governance layer.

## Objective

Create one governed Runtime audit trail that lets every admitted critical
business change answer:

- who initiated it;
- when it occurred;
- input version and decision basis;
- accepted/rejected/succeeded/failed/cancelled result;
- error classification; and
- resulting version or recovery/deletion disposition.

The trail must cover these nine minimum event classes:

1. Intent received;
2. Command accepted or rejected;
3. AI generation;
4. Candidate created;
5. Human Decision;
6. Version Commit;
7. Persistence failure;
8. Recovery; and
9. Data deletion.

## Architecture boundary

Contract authority is fixed as:

```text
TypeScript types + closed JSON Schema + TypeScript Validator
→ shared parity Fixture
→ Swift Contract Mirror
→ Application Governance Audit Runtime
```

Swift is never an independent Contract authority. The Audit Local Store is
append-only evidence storage and must not join Planning SwiftData schema,
replace the Planning Repository or become Domain state.

The intended authority chain is:

```text
SwiftUI Intent / Governed Runtime Boundary
→ Application Governance Audit Boundary
→ Redaction and Event Contract Validation
→ Append-only Local Audit Store
→ Read-only Audit Query / Recovery Evidence
```

The audit Runtime observes and records outcomes. It must never authorize a
Command, decide business state, mutate Identity, replace Domain Events, control
AI, commit a Version, perform deletion, or become a second Repository.

`TelemetryTracker` is analytics telemetry and is explicitly excluded as the
Audit Trail authority because it accepts unrestricted properties and stores
them in UserDefaults. Existing Planning events and local AI audit arrays are
evidence sources only; they do not independently satisfy Gate 4.

## Privacy and retention boundary

Audit records may retain identifiers, enum codes, versions, timestamps,
fingerprints, redacted reason codes and outcome metadata. They must reject or
redact full Prompt text, AI raw output, free-form user content, secrets,
credentials, tokens, personal profile bodies and deleted data payloads. Data
deletion audit records may prove that a deletion occurred but may not preserve
the deleted sensitive content.

## MDS execution sequence

An approved construction run must proceed in this order:

1. Contract and privacy rules;
2. failing focused tests;
3. append-only Runtime and local adapter;
4. exact boundary integrations;
5. recovery and deletion evidence;
6. focused/integration/regression tests;
7. TypeScript, governance and iOS Debug Build;
8. Architecture Review;
9. six-part local acceptance and Gate 4 four-dimension pre-review;
10. one Candidate and one Result Human Acceptance Request.

No intermediate success authorizes a later MDS step outside an approved
construction run.

## Completion contract

MVP-T07 may be marked PASS only when:

- all nine event classes have executable Runtime coverage;
- unknown event type and unknown metadata field fail closed;
- records are append-only, ordered, versioned and recoverable;
- redaction tests prove sensitive complete content is not persisted;
- audit failure cannot silently change the business result;
- Gate 1, Gate 2 and Gate 3 Frozen authority remains intact;
- focused tests, applicable profiles, TypeScript and iOS Debug Build pass;
- Exact 57 paths and canonical test identity are reproduced;
- six-part local acceptance and Gate 4 four-dimension pre-review pass; and
- a single Candidate identity and rollback method are recorded.

## Stop conditions

Stop immediately on a 58th path, a tenth new test, an unlisted UI integration path,
any need to store raw sensitive content, destructive migration, data loss risk,
unapproved Frozen semantic change, second audit/persistence authority, test or
Build failure, Candidate drift, M7 unlock, Gate 5/successor activation, or any
need to change the task architecture.

## Current authority ceiling

Human construction authorization and the Contract Authority Manifest
Reconciliation Exception are approved. MVP-T07 is **AUTHORIZED / IN
CONSTRUCTION** under the reconciled Exact 57 paths, including the exact three-path
P1 Swift Harness Dependency Exception, and the Human-approved Gate 1
Audit Error-Propagation Exception; no result is accepted and no successor is
authorized.
