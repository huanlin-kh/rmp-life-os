# MVP-T08 Exact 8-Path Governance Opening Manifest

Status: **GOVERNANCE OPENING ONLY**

Only these exact paths are authorized for the MVP-T08 governance opening:

1. `docs/EngineeringFoundation/MVP-T08-Governance-Opening-Authorization-Record.md` — ADD.
2. `docs/EngineeringFoundation/MVP-T08-Task-Package.md` — ADD.
3. `docs/EngineeringFoundation/MVP-T08-Full-Validation-and-Clean-Replay-Plan.md` — ADD.
4. `docs/EngineeringFoundation/MVP-T08-Governance-Opening-Manifest.md` — ADD.
5. `docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json` — MODIFY only for MVP-T08 authorization and evidence references.
6. `scripts/check-milestone-gate.ts` — MODIFY only for the new fail-closed governance state and Dashboard projection.
7. `scripts/check-milestone-gate.test.ts` — MODIFY only for focused MVP-T08 opening and successor-prohibition assertions.
8. `docs/MilestoneDashboard.md` — GENERATED only; no manual edits.

No ninth path is authorized. Product Runtime, tests outside the single generator
test, Validation Profile Registry and prior Candidate/Freeze evidence are
read-only.

Rollback is a separately authorized revert of the single governance opening
commit. It does not alter any Gate Candidate or user data.
