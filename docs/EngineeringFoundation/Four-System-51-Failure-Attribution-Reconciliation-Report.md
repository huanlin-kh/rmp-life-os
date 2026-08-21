# Four-System 51-Failure Attribution Reconciliation Report

Status: **51/51 ATTRIBUTED / ZERO UNATTRIBUTED**

## Evidence identity

- Current structured run: `/Volumes/SSD/MacDefaultStorage/Temp/four-system-51-failure-attribution-20260821.json`
- SHA-256: `57a1c8b70f6ed23903e5ce3c5bcdc6145253ba4eaa6e15fc357eda3f11608ef3`
- Size: `816136` bytes
- Result: `501` suites, `2117` tests, `2067` pass, `50` fail.
- Prior 51-failure boundary: `/Volumes/SSD/MacDefaultStorage/Temp/four-system-canonical-rubric-correction-20260821/Corrected-Governance-Material-Identity-Report.md`, SHA-256 `b0bc7a341ba1240033e70cc55ae6f6e4e5e9029aa4c236c6d48adcc4146d2ced`.
- Reconciliation: the prior-only P0-profile timeout passed in the current full run; isolated replay of six timeout candidates passed `5/6`, and MVP-T14 passed with a 15-second ceiling. This establishes six F4 rows rather than leaving the count unexplained.

## Classification summary

| Class | Count | Meaning |
|---|---:|---|
| F1 | 0 | Candidate-introduced regression |
| F2 | 45 | Stable real product/UI failure already present in the formal Parent |
| F3 | 0 | Sandbox/permission restriction in the authoritative out-of-sandbox run |
| F4 | 6 | Full-suite concurrency or five-second timeout instability |
| F5 | 0 | Concurrent user bytes are present in the protected primary worktree, but were not used as the formal failure cause or authority |
| F6 | 0 | No obsolete-test/governance-identity conclusion proven |
| F7 | 0 | Unattributed |

All 51 tests are outside `rmp-ai-relay`, Relay Exact 79, V1–V6 and the frozen Relay Evidence paths. They do not deduct Layer 1. They are mandatory Layer 2 evidence and therefore prevent Layer 2 from reaching 95 or 100.

## Row legend

- `L1/L2`: membership in Relay Component Capability / Phase 0–0.5 Product Integration.
- `Impact`: direct effect on Relay Security/Audit/Evaluation/Recovery. `None` means no Relay path or Evidence identity is touched.
- `Priority`: P1 because each row blocks deterministic product integration but no row demonstrates a live production security incident.
- `Score`: `L2−` deducts Layer 2; `L1=0` means no Layer 1 deduction.
- Evidence `J50` is the structured JSON above; `ISO` is the isolated six-test replay and MVP-T14 15-second replay recorded during this reconciliation.

## 51-row attribution matrix

| # | Test name | Failure path | Module | Class | L1/L2 | Impact | Priority | Stable | Evidence | Score |
|---:|---|---|---|---|---|---|---|---|---|---|
| 1 | opens enabled appearance button | `app/action-character-appearance-modal.test.ts` | Character appearance UI | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 2 | fixed appearance canvas/assets | `app/action-character-appearance-modal.test.ts` | Character appearance UI | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 3 | hair selection/bottom actions | `app/action-character-appearance-modal.test.ts` | Character appearance UI | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 4 | registers 33 appearance items | `app/action-character-appearance-switching.test.ts` | Character catalog | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 5 | fixed 49b/six top states | `app/action-character-appearance-switching.test.ts` | Character catalog | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 6 | saves committed appearance | `app/action-character-appearance-switching.test.ts` | Character persistence UI | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 7 | normalized appearance draft | `app/action-character-hair-live-preview.test.ts` | Hair preview | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 8 | all hairstyles selectable | `app/action-character-hair-live-preview.test.ts` | Hair catalog | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 9 | one parent save coordinator | `app/action-character-hair-live-preview.test.ts` | Hair save flow | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 10 | close discards draft | `app/action-character-hair-live-preview.test.ts` | Hair lifecycle | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 11 | assembles character progress | `app/action-character-info-modal.test.ts` | Character info | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 12 | hides global companion | `app/action-character-info-modal.test.ts` | Character modal lifecycle | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 13 | debug promotion celebration | `app/action-expedition-route-animation.test.ts` | Expedition animation | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 14 | captured promotion target | `app/action-expedition-route-animation.test.ts` | Expedition state | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 15 | explicit completion token | `app/action-expedition-route-animation.test.ts` | Expedition lifecycle | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 16 | route visible before animation | `app/action-expedition-route-animation.test.ts` | Expedition rendering | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 17 | cap plan steps to nodes | `app/action-expedition-route-animation.test.ts` | Expedition bounds | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 18 | first task maps first crystal | `app/action-expedition-route-animation.test.ts` | Expedition mapping | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 19 | collected crystals survive remount | `app/action-expedition-route-animation.test.ts` | Expedition persistence | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 20 | crystal total uses persisted balance | `app/action-expedition-route-animation.test.ts` | Expedition balance UI | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 21 | main-goal plan card | `app/action-expedition-route-animation.test.ts` | Expedition UI | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 22 | immersive route mode | `app/action-expedition-route-animation.test.ts` | Expedition UI | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 23 | visible crystal nodes | `app/action-expedition-route-animation.test.ts` | Expedition UI | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 24 | first-step action dialog | `app/action-expedition-route-animation.test.ts` | Expedition action entry | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 25 | opens growth detail sheets | `app/action-growth-detail-sheets.test.ts` | Growth UI | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 26 | formats growth duration | `app/action-growth-detail-sheets.test.ts` | Growth UI | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 27 | sediment single-screen spacing | `app/archive-sediment-single-screen.test.ts` | Archive UI | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 28 | shared appearance preview | `app/character-appearance-layer-alignment.test.ts` | Character layers | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 29 | fixed head/neck alignment | `app/character-appearance-layer-alignment.test.ts` | Character layers | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 30 | avatar fixed position/size | `app/character-modal-avatar-position.test.ts` | Character layout | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 31 | compact sediment route | `app/my-world-life-track-route.test.ts` | My World navigation | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 32 | island/safe-area layout | `app/my-world-overview-safe-area.test.ts` | My World UI | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 33 | map action overlay | `app/my-world-overview-safe-area.test.ts` | My World UI | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 34 | stable home tab hit targets | `app/problem-solver-action-home.test.ts` | Action Home UI | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 35 | exactly one home surface | `app/problem-solver-action-home.test.ts` | Action Home lifecycle | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 36 | resign composer on switch | `app/problem-solver-action-home.test.ts` | Action Home input | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 37 | observable surface store | `app/problem-solver-action-home.test.ts` | Action Home state | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 38 | hide movable companion | `app/problem-solver-action-home.test.ts` | Action Home UI | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 39 | align crystal/rank badge | `app/problem-solver-action-home.test.ts` | Action Home UI | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 40 | restore selected surface | `app/problem-solver-action-home.test.ts` | Action Home persistence | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 41 | restore before view creation | `app/problem-solver-action-home.test.ts` | Action Home lifecycle | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 42 | route text/voice to insight | `app/problem-solver-action-home.test.ts` | Action→Insight integration | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 43 | real status bar boundary | `app/problem-solver-action-home.test.ts` | Action Home UI | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 44 | sediment 03c artwork | `app/sediment-hero-banner.test.ts` | Archive asset/UI | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 45 | settlement elapsed seconds | `tests/ios/action-focus-step-settlement.test.ts` | Focus settlement integration | F2 | N/Y | None | P1 | Yes | J50 | L2−; L1=0 |
| 46 | MVP-T12 Swift mirror | `tests/kernel/mvp-t12-swiftui-intent-swift.test.ts` | Swift intent integration | F4 | N/Y | None | P1 | No; isolated PASS | J50,ISO | L2−; L1=0 |
| 47 | MVP-T13 Swift mirror | `tests/kernel/mvp-t13-application-view-state-swift.test.ts` | Swift view-state integration | F4 | N/Y | None | P1 | No; isolated PASS | J50,ISO | L2−; L1=0 |
| 48 | MVP-T14 production-flow Swift | `tests/kernel/mvp-t14-production-flow-swift.test.ts` | Swift production flow | F4 | N/Y | None | P1 | 5s FAIL; 15s PASS | J50,ISO | L2−; L1=0 |
| 49 | persistence architecture exception | `tests/kernel/planning-persistence-architecture.acceptance.test.ts` | Persistence governance | F4 | N/Y | None | P1 | No; isolated PASS | J50,ISO | L2−; L1=0 |
| 50 | SwiftData store guard | `tests/kernel/planning-swiftdata-store-guard.acceptance.test.ts` | Persistence guard | F4 | N/Y | None | P1 | No; isolated PASS | J50,ISO | L2−; L1=0 |
| 51 | P0 canonical test universe plan | `tests/kernel/phase-0-closure-validation-profiles/validation-profiles.acceptance.test.ts` | Validation profile | F4 | N/Y | None | P1 | Prior-only; current PASS | Prior report,ISO | L2−; L1=0 |

## Conclusions

- Candidate-introduced failures: `0` because the old Candidate changes only governance documents, Registry, Dashboard generator and its tests; none of the 51 paths or their asserted Swift sources are in its Exact 16.
- Layer 1 failures: `0/51`; no row executes or inspects Relay Exact 79.
- Layer 2 failures: `51/51`; 45 are stable missing product/UI bytes and six make the mandatory integration suite non-deterministic.
- Unattributed: `0`; therefore the corrected Candidate is eligible for Human review, but Layer 2 and Closed Beta remain blocked.
