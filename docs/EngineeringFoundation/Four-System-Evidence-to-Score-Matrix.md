# Relay Four-System Component Evidence-to-Score Matrix

Status: **LAYER 1 ONLY / COMPLETE / REPRODUCIBLE / 80 OF 80 PASS**

## Material identity

- Repository path: `docs/EngineeringFoundation/Four-System-Evidence-to-Score-Matrix.md`
- Final SHA-256, bytes and lines are bound by the corrected Candidate Tree and reported externally after Candidate creation.

## Immutable Evidence catalog

Every row below records an Evidence ID. The ID is an exact reference to the following absolute path and SHA-256; therefore each scored check has an absolute Evidence path and SHA identity without copying the same long value into every row.

| ID | Absolute path | SHA-256 | Bound conclusion |
|---|---|---|---|
| E1 | `/Volumes/SSD/MacDefaultStorage/Temp/rmp-supabase-cli-2.114.0/V3-Exact78-Local-Database-Isolation-Revalidation-Evidence.md` | `d17e6918197a6da4ff463a6bf753581a89c224701bfefc89e5de75f3a82a943a` | Local database, RLS, concurrency, replay, revocation, quota/budget, kill switch, Audit and rollback gates pass. |
| E2 | `/Volumes/SSD/MacDefaultStorage/Temp/rmp-supabase-cli-2.114.0/V4-Exact78-Runtime-and-Provider-Isolation-Validation-Evidence.md` | `54cbefc93e752ae4c7171bae8d0202a424db5d1423dd7510b97efab56d3b6e0c` | Offline runtime/provider isolation baseline. |
| E3 | `/Volumes/SSD/MacDefaultStorage/Temp/rmp-supabase-cli-2.114.0/V5-Evidence-Systems-Validation-Evidence.md` | `291b5708aa3bcd06ab378ace60db1b1e28bd5895409c46b2ec3305b99cd7dfa6` | Evidence systems baseline and correlation validation. |
| E4 | `/Volumes/SSD/MacDefaultStorage/Temp/rmp-v431-consolidated-technical-closure-20260820/V4-Runtime-Consolidated-Human-Acceptance-Decision-Record.md` | `aad90865a1bb650ab260c7991f49ad82ed6ef31ca4408dfd582cbb74c6951fe5` | V4 Runtime 31/31, RED-3/RED-5 and strict production-chain semantics Human Accepted. |
| E5 | `/Volumes/SSD/MacDefaultStorage/Temp/rmp-v6-candidate-artifact-identity-closure-20260820/Exact-79-V6-Candidate-and-Artifact-Identity-Closure-Evidence.md` | `b10bd9f6342b1ceb01ffe2162a588772f27a9a1d85df4959d2956c2628880c29` | V1 PASS, V2 55/55, V3 95/95, V4 31/31, V5 65/65, full 89/89 and deterministic artifacts. |
| E6 | `/Volumes/SSD/MacDefaultStorage/Temp/rmp-v6-candidate-artifact-identity-closure-20260820/Exact-79-V6-Clean-Candidate-Validation-Evidence.md` | `0a05a743e4d924edcd949705d3e4067d4ccdd25f0a3dfab8d3201145e9ea77f0` | Clean Candidate repeats all gates; Provider, remote, Secret and unexpected Domain writes remain zero. |
| E7 | `/Volumes/SSD/MacDefaultStorage/Temp/rmp-v6-candidate-artifact-identity-closure-20260820/Exact-79-V6-Candidate-and-Artifact-Identity-Closure-Human-Acceptance-Decision-Record.md` | `24ea152e6173c596f9e8b986acd0cead634d1d4e15eabdfe506241bc47342b7b` | V6 Candidate and artifact identity Human Accepted with external boundaries retained. |
| E8 | `/Volumes/SSD/MacDefaultStorage/Temp/rmp-v6-candidate-artifact-identity-closure-20260820/Exact-79-Candidate-Identity.json` | `ec97099148feefb903c04a28cad82be96850717f0f5188a935b16d5100719a38` | Exact 79 Commit/Tree/Parent, test and artifact identity. |
| E9 | `/Volumes/SSD/MacDefaultStorage/Temp/rmp-v5-red4-authorization-evidence-chain-validation-20260820/RED-4-V5-Authorization-Evidence-Chain-Validation-Evidence.md` | `324be3e658f84bfe262bbafdfc847b9caa503decdc62abc9a00b783828276957` | Authorization denial chain, classification, recovery and zero side effects. |
| E10 | `/Volumes/SSD/MacDefaultStorage/Temp/rmp-v5-red2-revocation-evidence-chain-validation-20260820/RED-2-V5-Revocation-Evidence-Chain-Validation-Evidence.md` | `326ed3c6975450a0d5833ca74c777e0c884aaa6618e708d479f3324086cfae6c` | User/session/JTI revocation chain and fail-closed query behavior. |
| E11 | `/Volumes/SSD/MacDefaultStorage/Temp/rmp-v3-red3-canonical-path-admission-replay-evidence-20260820/RED-3-V3-Canonical-Path-Admission-Replay-Validation-Evidence.md` | `9f299180ff491fb6da1a5925484a61875bcab8faba22271e86139ddfb88856e2` | Persistent replay atomicity and duplicate side-effect protection. |

No Evidence item is scored for mere existence. Every row is limited to `rmp-ai-relay`; no App, SwiftUI, Exact 80 or product-integration conclusion is implied.

## Security — 100/100

| Check | Max | Score | Status | Evidence | Specific conclusion | Missing-score reason |
|---|---:|---:|---|---|---|---|
| SEC-A1.1 | 5 | 5 | PASS | E4,E5 | Strict public error/HTTP Contract identities are accepted. | None |
| SEC-A1.2 | 5 | 5 | PASS | E4 | Authentication→Provider ordering and forbidden bypasses are fixed. | None |
| SEC-A1.3 | 5 | 5 | PASS | E5,E9,E10 | Unknown, unauthorized and repository failures fail closed without sensitive output. | None |
| SEC-A2.1 | 5 | 5 | PASS | E4,E5 | Production entry invokes the unique Security chain. | None |
| SEC-A2.2 | 5 | 5 | PASS | E4 | Allowed requests preserve existing production semantics. | None |
| SEC-A2.3 | 5 | 5 | PASS | E9,E10 | Authorization and revocation deny before Provider/Domain effects. | None |
| SEC-A2.4 | 5 | 5 | PASS | E4,E5 | Repository/transaction and mapping failures fail closed. | None |
| SEC-A2.5 | 5 | 5 | PASS | E11,E5 | Replay reaches persistent deterministic safe terminal results. | None |
| SEC-A3.1 | 5 | 5 | PASS | E5 | Contract/schema positive and negative suites pass. | None |
| SEC-A3.2 | 5 | 5 | PASS | E5 | Focused Security unit suites pass. | None |
| SEC-A3.3 | 5 | 5 | PASS | E4,E5 | V4 production-chain runtime matrix is 31/31. | None |
| SEC-A3.4 | 5 | 5 | PASS | E1,E11 | Database, RLS, concurrency, revocation and replay gates pass. | None |
| SEC-A3.5 | 5 | 5 | PASS | E5,E6 | Full 89/89 and clean replay pass without skip/todo. | None |
| SEC-A4.1 | 5 | 5 | PASS | E9,E10 | Security denials start one correlation chain. | None |
| SEC-A4.2 | 5 | 5 | PASS | E3,E9,E10 | Audit/Observability/Evaluation preserve causation and classification. | None |
| SEC-A4.3 | 5 | 5 | PASS | E9,E10 | Recovery is bounded `STATE_UNCHANGED`. | None |
| SEC-A4.4 | 5 | 5 | PASS | E5,E6 | Provider, remote, Secret and unexpected Domain writes are zero. | None |
| SEC-A5.1 | 5 | 5 | PASS | E8 | Exact 79 Candidate/Tree/Parent identities are frozen. | None |
| SEC-A5.2 | 5 | 5 | PASS | E5,E6 | Clean replay and three A/B deterministic artifact classes pass. | None |
| SEC-A5.3 | 5 | 5 | PASS | E7 | Human authority and retained rollback/release prohibitions are fixed. | None |

## Audit — 100/100

| Check | Max | Score | Status | Evidence | Specific conclusion | Missing-score reason |
|---|---:|---:|---|---|---|---|
| AUD-A1.1 | 5 | 5 | PASS | E3,E4 | Append-only `AUDIT_RECORDED` authority is strict and distinct. | None |
| AUD-A1.2 | 5 | 5 | PASS | E4,E9 | Parent/causation and correlation boundaries are explicit. | None |
| AUD-A1.3 | 5 | 5 | PASS | E3,E5 | Audit failure and sensitive-field handling fail closed. | None |
| AUD-A2.1 | 5 | 5 | PASS | E4,E5 | Runtime paths invoke Audit in the fixed production chain. | None |
| AUD-A2.2 | 5 | 5 | PASS | E3,E5 | Valid events append with the accepted identity. | None |
| AUD-A2.3 | 5 | 5 | PASS | E9,E10 | Denials create causal Audit before completion. | None |
| AUD-A2.4 | 5 | 5 | PASS | E3,E5 | Audit append/repository failure fails closed. | None |
| AUD-A2.5 | 5 | 5 | PASS | E11,E5 | Duplicate replay does not create contradictory chains. | None |
| AUD-A3.1 | 5 | 5 | PASS | E5 | Audit Contract/schema tests pass. | None |
| AUD-A3.2 | 5 | 5 | PASS | E5 | Focused Audit and redaction tests pass. | None |
| AUD-A3.3 | 5 | 5 | PASS | E4,E5 | V4 validates Audit ordering across all reached outcomes. | None |
| AUD-A3.4 | 5 | 5 | PASS | E1 | Database Audit append-only/RLS/rollback checks pass. | None |
| AUD-A3.5 | 5 | 5 | PASS | E5,E6 | Full and Clean Candidate regressions pass. | None |
| AUD-A4.1 | 5 | 5 | PASS | E9,E10 | Security events bind a single Audit child. | None |
| AUD-A4.2 | 5 | 5 | PASS | E3,E5 | Observability and Evaluation retain the same correlation. | None |
| AUD-A4.3 | 5 | 5 | PASS | E9,E10 | Recovery preserves the causal Audit result and state. | None |
| AUD-A4.4 | 5 | 5 | PASS | E5,E6 | Sensitive Evidence and forbidden side effects are zero. | None |
| AUD-A5.1 | 5 | 5 | PASS | E5,E8 | Candidate and Formal Audit authority identities are frozen. | None |
| AUD-A5.2 | 5 | 5 | PASS | E5,E6 | Clean replay preserves Audit results and artifacts. | None |
| AUD-A5.3 | 5 | 5 | PASS | E7 | Governance acceptance retains Formal Audit read-only. | None |

## Evaluation — 100/100

| Check | Max | Score | Status | Evidence | Specific conclusion | Missing-score reason |
|---|---:|---:|---|---|---|---|
| EVA-A1.1 | 5 | 5 | PASS | E4,E5 | Structured Evaluation classifications are Contract-defined. | None |
| EVA-A1.2 | 5 | 5 | PASS | E4 | Evaluation follows Security/Audit/Observability and cannot bypass them. | None |
| EVA-A1.3 | 5 | 5 | PASS | E5,E9,E10 | Unknown or mismatched classifications fail closed. | None |
| EVA-A2.1 | 5 | 5 | PASS | E4,E5 | Production entry reaches the structured Evaluation stage. | None |
| EVA-A2.2 | 5 | 5 | PASS | E4,E5 | Valid outcome classes are emitted deterministically. | None |
| EVA-A2.3 | 5 | 5 | PASS | E9,E10 | Authorization/revocation failures receive dedicated classes. | None |
| EVA-A2.4 | 5 | 5 | PASS | E4,E5 | Mapping/repository failures fail closed without raw errors. | None |
| EVA-A2.5 | 5 | 5 | PASS | E11,E5 | Duplicate safe results preserve the original classification. | None |
| EVA-A3.1 | 5 | 5 | PASS | E5 | Evaluation Contract/schema negative tests pass. | None |
| EVA-A3.2 | 5 | 5 | PASS | E5 | Focused classification tests pass. | None |
| EVA-A3.3 | 5 | 5 | PASS | E4,E5 | V4 covers all 31 fixed production outcomes. | None |
| EVA-A3.4 | 5 | 5 | PASS | E1,E11 | Persistent replay keeps classification atomic. | None |
| EVA-A3.5 | 5 | 5 | PASS | E5,E6 | Full and clean regression suites pass. | None |
| EVA-A4.1 | 5 | 5 | PASS | E9,E10 | Evaluation consumes the same correlation chain. | None |
| EVA-A4.2 | 5 | 5 | PASS | E3,E5 | Causation and structured failure category are preserved. | None |
| EVA-A4.3 | 5 | 5 | PASS | E9,E10 | Evaluation leads to bounded Recovery, not Human Decision. | None |
| EVA-A4.4 | 5 | 5 | PASS | E5,E6 | Raw Provider errors, sensitive data and side effects remain zero. | None |
| EVA-A5.1 | 5 | 5 | PASS | E8 | Exact Candidate and artifact identities bind evaluated code. | None |
| EVA-A5.2 | 5 | 5 | PASS | E5,E6 | Canonical test results are independently byte-identical. | None |
| EVA-A5.3 | 5 | 5 | PASS | E7 | Governance records separate local classification from real-Provider readiness. | None |

## Recovery — 100/100

| Check | Max | Score | Status | Evidence | Specific conclusion | Missing-score reason |
|---|---:|---:|---|---|---|---|
| REC-A1.1 | 5 | 5 | PASS | E4,E5 | Recovery Contract fixes bounded `STATE_UNCHANGED`. | None |
| REC-A1.2 | 5 | 5 | PASS | E4 | Recovery follows Evaluation and cannot create Human authority. | None |
| REC-A1.3 | 5 | 5 | PASS | E5,E9,E10 | Unknown, corrupt and dependency failures fail closed. | None |
| REC-A2.1 | 5 | 5 | PASS | E4,E5 | Production chain invokes Recovery on safe failures. | None |
| REC-A2.2 | 5 | 5 | PASS | E1,E5 | Rollback and unchanged-state behavior are implemented. | None |
| REC-A2.3 | 5 | 5 | PASS | E9,E10 | Denials cannot mutate Domain state or auto-recover. | None |
| REC-A2.4 | 5 | 5 | PASS | E1,E5 | Repository/transaction failures remain bounded. | None |
| REC-A2.5 | 5 | 5 | PASS | E11,E5 | Safe replay terminal results are persistent and deterministic. | None |
| REC-A3.1 | 5 | 5 | PASS | E5 | Recovery Contract/schema negative tests pass. | None |
| REC-A3.2 | 5 | 5 | PASS | E5 | Focused recovery/rollback tests pass. | None |
| REC-A3.3 | 5 | 5 | PASS | E4,E5 | V4 exercises timeout, cancellation and denial recovery paths. | None |
| REC-A3.4 | 5 | 5 | PASS | E1,E11 | Database rollback, atomicity and replay checks pass. | None |
| REC-A3.5 | 5 | 5 | PASS | E5,E6 | Full and clean regression suites pass. | None |
| REC-A4.1 | 5 | 5 | PASS | E9,E10 | Recovery closes the same correlation chain. | None |
| REC-A4.2 | 5 | 5 | PASS | E3,E5 | Audit/Observability/Evaluation causation remains intact. | None |
| REC-A4.3 | 5 | 5 | PASS | E9,E10 | Result is `STATE_UNCHANGED`; no automatic Human Decision. | None |
| REC-A4.4 | 5 | 5 | PASS | E5,E6 | Duplicate Provider/consumption/Domain writes remain zero. | None |
| REC-A5.1 | 5 | 5 | PASS | E8 | Candidate and migration identities are frozen. | None |
| REC-A5.2 | 5 | 5 | PASS | E5,E6 | Clean replay reproduces Recovery and artifacts. | None |
| REC-A5.3 | 5 | 5 | PASS | E7 | Rollback and release prohibitions remain Human-governed. | None |

## Calculation

Each Relay system has exactly twenty PASS checks × five points = 100. The 51 product failures are outside this matrix and are charged to `Phase-0-0.5-Product-Integration-Maturity-Assessment.md`. Layer 3 is calculated only in `Independent-Release-Readiness-Assessment-Report.md`.
