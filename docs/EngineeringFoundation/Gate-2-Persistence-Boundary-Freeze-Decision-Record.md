# Gate 2 Persistence Boundary Freeze Decision Record

Decision date: 2026-08-13 (Asia/Shanghai)
Decision: **OPTION A — GATE 2 FREEZE APPROVED**
Authority: **Human Approved**

## Frozen Candidate

```text
Candidate SHA   8070a0a8c19ddeffa0f6689d241a178f0834d5a2
Candidate tree  8efc9570ee762a690a22ded499cf0f916dddaaf4
Sole parent     31a4408a6827496be247f2ab579fb77f76a2361b
Exact paths     180
```

The Freeze protects the accepted Planning persistence boundary: Application and
`PlanningCoordinator` orchestration, Repository Port, SwiftData transaction,
commit-dependent governed Projection, legacy `.expedition` write rejection,
read-only migration/recovery inputs, version conflict, idempotency, immutable
history, and executable validation authority.

Future modification of the frozen boundary requires an explicit Exception Rule,
exact impact analysis, current regression evidence, and Human Approval. The
Freeze does not authorize MVP-T06, Gate 3, M7 unlock, Phase 0 completion,
production activation, cloud persistence, Memory, Personal Model, push, or PR.
