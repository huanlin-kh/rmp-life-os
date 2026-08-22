# Canonical Client↔Relay Capability, Test, E2E and Release Matrix

| Capability | Local proof | Hosted/Staging proof | Release proof |
| --- | --- | --- | --- |
| Relay-only Client boundary | Contract, security, and Swift compile tests | Zero-secret negative matrix | Candidate identity |
| Authentication and authorization | Relay request/session tests | Staging negative paths | Fail-closed review |
| Correlation UUID | Contract fixtures and adapter tests | Five-system correlation chain | Audit identity check |
| Revocation and replay | Negative matrix | Staging E2E | Duplicate side-effect check |
| Quota, project quota, budget | Negative matrix | Staging E2E | Budget alert drill |
| Kill switch | Security boundary tests | Staging drill | Final state ON |
| Timeout, cancellation, invalid output | Negative matrix | Staging E2E | Recovery state unchanged |
| Necessary UI | Existing UI full regression | Simulator/device state matrix | Accessibility evidence |
| Five-system chain | Integration fixtures | Staging Evidence chain | Append-only and rollback checks |
| Determinism | Full tests and Exact identity | Hosted CI | Clean Replay A/B |

Local proof must pass before a Candidate is pushed. Hosted/Staging and Release columns remain unclaimed until their exact Candidate execution completes.
