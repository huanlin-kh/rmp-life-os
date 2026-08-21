# Three-Layer Score Scope Reconciliation Report

Status: **PASS / SCOPES SEPARATED**

## Layer 1 — Relay Four-System Component Capability

Scope is exclusively `rmp-ai-relay`: Exact 79, V1–V6, V4 31/31, Contract, local Runtime, database isolation and causal Evidence. It does not describe the SwiftUI App, Phase 0–0.5 product integration or release readiness.

```text
Security: 100/100
Audit: 100/100
Evaluation: 100/100
Recovery: 100/100
Relay four systems >=95: YES
```

All mandatory Layer 1 checks pass and the 51 product-repository failures have zero Relay path overlap. Keeping 100 is therefore an explicit scope result, not an inherited-failure exemption.

## Layer 2 — Phase 0–0.5 Product Integration Maturity

This layer includes the SwiftUI delivery client, planning chain, necessary UI/Core functions, Exact 80 boundary, client↔Relay integration and mandatory product-suite reproducibility.

```text
Security Integration: 50/100
Audit Integration: 50/100
Evaluation Integration: 50/100
Recovery Integration: 40/100
Necessary UI and Core Function Completion: 40/100
End-to-End Integration: 20/100
Arithmetic mean: 250 / 6 = 41.666..., rounded to 42/100
Phase 0–0.5 overall >=95: NO
```

The 45 stable F2 failures and six F4 reproducibility failures are all counted here. Exact 80, real client↔Relay E2E and a fully green mandatory product suite remain unexecuted.

## Layer 3 — Release Readiness

```text
Hosted GitHub CI: 0/20
Zero-secret Staging: 0/20
Secret / real Provider validation: 0/20
Exact 80 client artifact: 0/20
Release operations: 5/20
Total: 5/100 / BLOCKED
Closed Beta eligible: NO
```

## Candidate disposition

- `efe83fffccab02bddd2302d27320f43034ad2a8b`: superseded / not Human accepted.
- `b1b22b7f2eb7d7f4bbbda52da00ccc1d910fbcd5`: superseded / not Human acceptable because its title leaves whole-product scope ambiguous and omits Layer 2.
- This reconciliation may create one replacement single-parent governance Candidate after validation.
