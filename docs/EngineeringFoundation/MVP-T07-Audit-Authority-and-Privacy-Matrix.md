# MVP-T07 Audit Authority and Privacy Matrix

## Authority rule

Domain State remains business truth. The Audit Trail is append-only evidence of
attempts and outcomes and may never cause, authorize, reverse or accept a
business transition.

## Event map

| Event type | Source boundary | Actor authority | Required result/version evidence | Forbidden content |
| --- | --- | --- | --- | --- |
| `intent_received` | Planning Application entry | user/system reference | input version, request/correlation | full user text |
| `command_accepted` | Runtime coordinator | existing command authority | accepted, causation | command payload |
| `command_rejected` | Entry/coordinator/Legacy boundary | existing policy authority | rejected, reason code | rejected raw input |
| `ai_generation` | Application AI Boundary | AI actor only | succeeded/failed/cancelled | Prompt and raw AI output |
| `candidate_created` | Application flow | system actor | candidate reference/version | candidate body |
| `human_decision` | explicit Human Decision entry | human actor only | accepted/rejected/modified | free-form rationale/body |
| `version_commit` | Gate 2 Repository result | system actor after authority | input/output version, fingerprint | aggregate body |
| `persistence_failure` | Gate 2 Repository/Bootstrap | system actor | failure code, input version | database details or secrets |
| `recovery` | Bootstrap/Migration/Repository | system/human reference | recovered/failed, versions | recovered payload |
| `data_deletion` | Repository result | human/system reference | deleted reference/count/hash | deleted content |

`command_accepted` and `command_rejected` share the Command event family but
are distinct enum values and cannot be inferred only from free text.

## Contract

Every event contains exactly:

`eventId`, `eventType`, `occurredAt`, `recordedAt`, `actorType`,
`actorReference`, `sessionId`, `requestId`, `correlationId`, `causationId`,
`contractVersion`, `inputVersion`, `outputVersion`, `resultStatus`,
`reasonCode`, `source`, `metadata`, `schemaVersion`, `previousEventHash`.

`metadata` is an exact allowlisted string dictionary. Permitted keys are:

- `capability`, `entityType`, `entityReference`, `operation`, `recordCount`,
  `redactionResult`, `resultFingerprint`, `versionReference`.

Unknown top-level or metadata fields reject the event. Identifiers and reason
codes are bounded opaque references, not arbitrary user content.

## Enums

- Actor: `user`, `human`, `ai`, `system`.
- Result: `received`, `accepted`, `rejected`, `succeeded`, `failed`,
  `cancelled`, `recovered`, `deleted`, `modified`.
- Redaction result: `not_required`, `redacted`, `rejected`.
- Schema and contract version: `1.0.0` only.

Human Decision requires actor `human`. AI Generation requires actor `ai` and
cannot use result `accepted`, `modified` or `deleted`. Version Commit requires a
causation reference and an output version. Rejected commands must not have an
output version. Data deletion stores only controlled references, counts and
fingerprints.

## Redaction and security

Keys or values indicating Prompt, message/chat text, raw AI output, password,
token, API key, secret, Personal Model, database key or deletion payload are
rejected before persistence. Free-form content is never automatically hashed
and retained because a hash can still create unnecessary sensitive linkage.
Only caller-provided, contract-approved fingerprints and controlled references
may be stored.

## Existing asset classification

- `TelemetryTracker`: Analytics/Debug telemetry; not reusable as authority.
- Planning Domain events: business state/history authority; evidence source,
  not cross-boundary Audit Trail.
- `ApplicationAIAuditEvent`: Gate 1 in-memory minimum result evidence; reusable
  source but insufficient persistence/privacy contract.
- Gate 2 receipts and recovery results: reusable outcome/version sources.
- Gate 3 `LegacyRuntimeBoundaryError`: reusable rejection reason source.
- Result clarification content/convergence auditors: content-policy engines,
  unrelated to Runtime governance evidence.

## Frozen Exceptions

The only approved Frozen integrations are those in the reconciled Exact 57
Manifest. They
may emit or accept Audit metadata but must not change provider, Prompt,
Application authorization, PlanningCoordinator, Repository transaction,
recovery, deletion or Legacy policy semantics.

TypeScript types, JSON Schema and Validator are the only Contract semantic
authority. The Swift Contract is a parity-tested mirror. Planning SwiftData
Records, Schema, Codec and Legacy Migration are not modified; the append-only
Audit Local Store cannot store or mutate Domain state.
