# MVP-T13 Task Package

Status: **GOVERNANCE OPEN / CONSTRUCTION NOT AUTHORIZED**

## Read-only asset audit

The audit used the Human-accepted T12 Candidate and current formal governance
parent. Existing `ApplicationIntentViewState` exposes only `isWorking` plus an
optional message, while individual Views still own incompatible loading/error
flags and several production-reachable paths render `localizedDescription`.
The missing capability is therefore a unified state lifecycle and safe mapping
authority, not another execution boundary.

| Asset | Classification | T13 disposition |
| --- | --- | --- |
| T12 Contract, Session, Handler and Router | REUSE / FROZEN | remain the sole Intent execution chain |
| `ApplicationIntentViewState` | UPGRADE / T12 EXCEPTION | become the Swift projection of the TypeScript-authoritative state contract |
| raw `localizedDescription` and feature-local error strings | UPGRADE / PHASE 0 EXCEPTION | replace with safe Application ViewState |
| existing `ApplicationIntentFailure` | UPGRADE / T12 EXCEPTION | internal input to mapper; never a View-owned display authority |
| Planning public ViewState/error contract | REUSE / FROZEN | remain specialized downstream authority; no semantic rewrite |
| Repository, SwiftData, Store and AI errors | FROZEN / INTERNAL | mapped inside Application; never exposed to View |
| View presentation-only draft, animation and sheet state | REUSE | remains legal local UI state |
| T12 Human Authority and Version Commit rules | REUSE / FROZEN | unchanged |
| Personal Model, Memory and Evolution Loop | BLOCKED | outside T13 |

## Chosen architecture

The approved approach extends the existing T12 single entry with one common
ViewState envelope and one safe-error mapper. It was selected over per-feature
ViewState error enums, which would create fragmented authorities, and over
string-only sanitization, which would not close lifecycle or recovery state.

TypeScript defines the eight states, safe error codes, recovery actions and
legal transitions. JSON Schema and fixtures make the boundary portable. Swift
mirrors that Contract, maps internal failures at the Application layer and
publishes feature-scoped display payloads through the existing Router. Views
never parse raw errors and recover only by sending existing Retry, Cancel or
Resume Intent through the same Session and Handler.

## State and recovery rules

| Current state | Permitted next states | Trigger authority |
| --- | --- | --- |
| `idle` | `loading`, `cancelled` | Start/Submit or Cancel Intent |
| `loading` | `success`, `empty`, `recoverableFailure`, `blockingFailure`, `cancelled` | Application result mapping |
| `success` | `loading`, `idle` | new Intent or presentation acknowledgement |
| `empty` | `loading`, `idle` | Retry/Resume/new Intent |
| `recoverableFailure` | `retrying`, `cancelled` | Retry or Cancel Intent |
| `retrying` | `success`, `empty`, `recoverableFailure`, `blockingFailure`, `cancelled` | Application result mapping |
| `blockingFailure` | `loading`, `idle` | explicit Resume/new authorized flow |
| `cancelled` | `idle`, `loading` | acknowledgement or explicit Resume/new Intent |

No View may assign these states directly. Late results after cancellation are
discarded by the existing Session. Retry preserves correlation identity and
must not duplicate a committed operation.

## Safe-error rules

The public error surface is allowlisted, versioned and minimal. It may expose:

- a stable safe reason code;
- localized presentation keys or already-approved safe copy;
- `retry`, `cancel` and/or `resume` as permitted recovery actions;
- an opaque support reference that cannot reveal provider, record or user data.

It must reject or redact raw exception text, stack traces, file paths, database
details, model/provider identifiers, Prompt or response bodies, Contract/Schema
diagnostics, tokens, credentials and personal content.

## MDS sequence

1. Knowledge: reuse the Phase 0 authority catalog and record the T13 state/error rules.
2. Contract: TypeScript types, Schema, Validator, transition semantics and fixture.
3. Runtime: Swift mirror, safe mapper and exact Session/Handler/Router integration.
4. Unit tests: state legality, mapping, redaction, unknown-field and parity tests.
5. Integration tests: Intent → result → ViewState → recovery Intent closure.
6. Architecture Review: unique entry, safe presentation and Frozen Exception audit.
7. Freeze preparation only: one Candidate and Human Result Acceptance Request.

## Six-part local acceptance

1. Construction scope: Exact 58 only; no 59th path or successor activation.
2. Product goal: production SwiftUI consumes only safe Application ViewState.
3. Core capability: eight-state lifecycle, safe mapping and recovery Intent loop close.
4. Engineering validation: focused, parity, profiles, regression and Build pass.
5. Frozen/architecture boundary: only exact Exceptions; no second authority.
6. Successor foundation: later screens can adopt one stable state/error boundary.

All six must PASS. PARTIAL or BLOCKED cannot open MVP-T14 or Phase 0.5.

## Phase 0.5 contribution ceiling

| Dimension | T13 contribution | Ceiling |
| --- | --- | --- |
| Product architecture | one ViewState/error boundary behind the T12 Intent entry | does not approve all Phase 0.5 architecture |
| Core system | complete UI operation-state and recovery loop | adds no Personal Model, Memory or Evolution Loop |
| Engineering domain | parity, redaction, transition, regression and Build evidence | does not replace Phase-wide regression |
| Lifecycle | safe retry/cancel/resume and bounded support evidence | does not authorize release or Phase activation |

Phase 0.5 remains NOT AUTHORIZED after governance opening or task completion.
