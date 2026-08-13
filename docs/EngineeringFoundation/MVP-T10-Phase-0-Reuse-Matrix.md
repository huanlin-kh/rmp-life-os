# MVP-T10 Phase 0 Reuse Matrix

Frozen baseline: Candidate `56b196977867f3da0e82676c1e3e96aa07e209ab`,
Tree `ed326ac53e66d289887237cf2c2d4a3e0c67a461`.

| Asset | Class | Formal evidence | Authority owner | Required reuse / prohibited duplication | Validation and rollback |
| --- | --- | --- | --- | --- | --- |
| Workspace ownership and recovery | REUSE | `MVP-T01-Current-Construction-State-Report.md`; `MVP-T02-Recovery-Plan.md` | Engineering governance | Preserve user-owned/mixed assets; no clean/reset/stash | Scope audit; restore only authorized governance bytes |
| Application AI boundary | REUSE | Gate 1 Exact 32 Manifest and Final Freeze Closure | Application capability/composition | Use unique AI entry; no View/Provider/Prompt authority | Gate 1 frozen regression; Frozen Exception required |
| Persistence boundary | REUSE | `Gate-2-Persistence-Boundary-Final-Freeze-Closure-Report.md` | Repository/SwiftData boundary | One write authority; no direct Store/UserDefaults business writer | Persistence guard/recovery; restore Candidate bytes |
| Legacy containment | REUSE | `Gate-3-Final-Freeze-Closure-Report.md` | Compatibility boundary | Keep classified writers isolated; do not reactivate Legacy | Legacy guard/migration recovery |
| Governance Audit | REUSE | `Gate-4-Final-Freeze-Closure-Report.md` | Application-injected Audit boundary | Append-only/minimized evidence; no second Store/Analytics authority | Audit frozen regression; preserve event evidence |
| TypeScript semantic authority | REUSE | Phase 0 Architecture Review and Contract parity evidence | TypeScript Contract/Schema | Swift is mirror; Next.js test/preview/mock only | Typecheck and parity; revert unauthorized mirror drift |
| Human decision and version history | REUSE | Phase 0 Formal Architecture Acceptance | Human Authority / governed commands | Proposal is not commit; no overwrite or AI acceptance | Authority and history regression |
| Engineering validation baseline | REUSE | `Phase-0-Engineering-Evidence-Report.md` | Validation Profile Registry | Preserve P0/P2 classifications, P1/P3, Golden and Build evidence | Profile parity; no hiding/filtering |
| Phase 0 final identity | REUSE | `Phase-0-Final-Freeze-Report.md` | Human Freeze | Candidate and Frozen semantics immutable | SHA/Tree and zero-diff check |
| MVP product scope baseline | NEW BUILD | MVP-T10 Exact 14 deliverables | Human scope authority | Later tasks consume; may not silently broaden | T10 local acceptance; separate Human acceptance |

No row is classified `UPGRADE` because no upgrade Task Card is authorized.
Later capabilities remain `BLOCKED` until their formal Task Cards exist.
