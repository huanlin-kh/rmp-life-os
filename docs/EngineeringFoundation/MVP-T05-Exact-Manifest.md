# MVP-T05 Exact Construction Manifest

Status: IMPLEMENTED / HUMAN-AUTHORIZED AMENDMENTS BOUND

## Authority

- Parent SHA: `31a4408a6827496be247f2ab579fb77f76a2361b`
- Parent tree: `89365863d59509b9fd1b3975b8e845ef49bce6c3`
- Allowed Next Step: `MVP-T05 Gate 2 Persistence Boundary Closure only`
- Construction workspace: isolated `codex/mvp-t05-persistence-boundary`

## Reuse rule

All existing Planning Persistence and Planning SwiftData Runtime files are REUSE AS-IS and are outside the writable manifest. The restored test and Contract assets come from the last verified complete Planning persistence lineage `c92fe6e66`; only the already-approved compatibility symbol rename `PlanningGoalSummary` → `PlanningStoredGoalSummary` may be applied to restored text.

## Exact 88-path allowlist

1. `docs/EngineeringFoundation/Gate-2-Persistence-Current-State-Audit.md` — ADD; non-Frozen; MVP-T05 audit, design, boundary validation, or completion evidence
2. `docs/EngineeringFoundation/MVP-T05-Architecture-Review.md` — ADD; non-Frozen; MVP-T05 audit, design, boundary validation, or completion evidence
3. `docs/EngineeringFoundation/MVP-T05-Completion-Report.md` — ADD; non-Frozen; MVP-T05 audit, design, boundary validation, or completion evidence
4. `docs/EngineeringFoundation/MVP-T05-Exact-Manifest.md` — ADD; non-Frozen; MVP-T05 audit, design, boundary validation, or completion evidence
5. `docs/EngineeringFoundation/MVP-T05-Persistence-Authority-Map.md` — ADD; non-Frozen; MVP-T05 audit, design, boundary validation, or completion evidence
6. `docs/EngineeringFoundation/MVP-T05-Repository-Port-Contract.md` — ADD; non-Frozen; MVP-T05 audit, design, boundary validation, or completion evidence
7. `docs/EngineeringFoundation/MVP-T05-Result-Human-Acceptance-Request.md` — ADD; non-Frozen; MVP-T05 audit, design, boundary validation, or completion evidence
8. `docs/EngineeringFoundation/MVP-T05-Validation-Evidence-Report.md` — ADD; non-Frozen; MVP-T05 audit, design, boundary validation, or completion evidence
9. `docs/PlanningPersistenceContract.md` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
10. `docs/superpowers/specs/2026-08-12-mvp-t05-persistence-boundary-design.md` — ADD; non-Frozen; MVP-T05 audit, design, boundary validation, or completion evidence
11. `scripts/compile-planning-persistence-engine.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
12. `scripts/run-planning-legacy-file-source-swiftc.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
13. `scripts/run-planning-legacy-file-source-tests.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
14. `scripts/run-planning-legacy-migration-swiftc.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
15. `scripts/run-planning-legacy-migration-tests.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
16. `scripts/run-planning-legacy-userdefaults-swiftc.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
17. `scripts/run-planning-legacy-userdefaults-tests.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
18. `scripts/run-planning-persistence-contract-tests.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
19. `scripts/run-planning-persistence-engine-tests.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
20. `scripts/run-planning-persistence-repository-tests.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
21. `scripts/run-planning-swiftdata-bootstrap-swiftc.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
22. `scripts/run-planning-swiftdata-bootstrap-tests.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
23. `scripts/run-planning-swiftdata-codec-swiftc.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
24. `scripts/run-planning-swiftdata-codec-tests.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
25. `scripts/run-planning-swiftdata-contract-tests.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
26. `scripts/run-planning-swiftdata-coordinator-composition-tests.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
27. `scripts/run-planning-swiftdata-history-swiftc.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
28. `scripts/run-planning-swiftdata-history-tests.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
29. `scripts/run-planning-swiftdata-record-swiftc.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
30. `scripts/run-planning-swiftdata-record-tests.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
31. `scripts/run-planning-swiftdata-repository-swiftc.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
32. `scripts/run-planning-swiftdata-repository-tests.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
33. `scripts/run-planning-swiftdata-store-guard-tests.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
34. `scripts/run-planning-swiftdata-swiftc.sh` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
35. `scripts/test-planning-legacy-file-source.swift` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
36. `scripts/test-planning-legacy-migration.swift` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
37. `scripts/test-planning-legacy-userdefaults.swift` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
38. `scripts/test-planning-persistence-bootstrap.swift` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
39. `scripts/test-planning-persistence-contract-fixtures.swift` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
40. `scripts/test-planning-persistence-engine.swift` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
41. `scripts/test-planning-persistence-repository.swift` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
42. `scripts/test-planning-swiftdata-codec.swift` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
43. `scripts/test-planning-swiftdata-contract.swift` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
44. `scripts/test-planning-swiftdata-coordinator-composition.swift` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
45. `scripts/test-planning-swiftdata-history.swift` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
46. `scripts/test-planning-swiftdata-records.swift` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
47. `scripts/test-planning-swiftdata-repository.swift` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
48. `scripts/test-planning-swiftdata-store-guard.swift` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
49. `src/core/planning-persistence-contract/index.ts` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
50. `src/core/planning-persistence-contract/schema-registry.ts` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
51. `src/core/planning-persistence-contract/schemas/persistence-common.schema.json` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
52. `src/core/planning-persistence-contract/schemas/persistence-fixture.schema.json` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
53. `src/core/planning-persistence-contract/schemas/persistence-head.schema.json` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
54. `src/core/planning-persistence-contract/schemas/persistence-index.schema.json` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
55. `src/core/planning-persistence-contract/schemas/persistence-metadata.schema.json` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
56. `src/core/planning-persistence-contract/types.ts` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
57. `src/core/planning-persistence-contract/validate-persistence-fixture.ts` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
58. `src/core/planning-persistence-contract/validate-schema.ts` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
59. `tests/fixtures/planning-persistence/invalid/absolute-public-path.json` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
60. `tests/fixtures/planning-persistence/invalid/duplicate-index-goal.json` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
61. `tests/fixtures/planning-persistence/invalid/event-gap.json` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
62. `tests/fixtures/planning-persistence/invalid/goal-mismatch.json` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
63. `tests/fixtures/planning-persistence/invalid/malformed-hash.json` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
64. `tests/fixtures/planning-persistence/invalid/silent-reset-recovery.json` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
65. `tests/fixtures/planning-persistence/invalid/unsafe-path.json` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
66. `tests/fixtures/planning-persistence/invalid/unsorted-index.json` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
67. `tests/fixtures/planning-persistence/invalid/unsupported-format.json` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
68. `tests/fixtures/planning-persistence/invalid/version-gap.json` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
69. `tests/fixtures/planning-persistence/valid/first-commit.json` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
70. `tests/fixtures/planning-persistence/valid/recovered-load.json` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
71. `tests/fixtures/planning-persistence/valid/sequential-commit.json` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
72. `tests/fixtures/planning-persistence/valid/two-goal-sorted-index.json` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
73. `tests/fixtures/planning-persistence/valid/version-conflict-error.json` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
74. `tests/kernel/mvp-t05-persistence-boundary.acceptance.test.ts` — ADD; non-Frozen; MVP-T05 audit, design, boundary validation, or completion evidence
75. `tests/kernel/planning-legacy-migration.integration.test.ts` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
76. `tests/kernel/planning-persistence-architecture.acceptance.test.ts` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
77. `tests/kernel/planning-persistence-contract.acceptance.test.ts` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
78. `tests/kernel/planning-persistence-engine.acceptance.test.ts` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
79. `tests/kernel/planning-persistence-repository.integration.test.ts` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
80. `tests/kernel/planning-swiftdata-bootstrap.integration.test.ts` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
81. `tests/kernel/planning-swiftdata-codec.acceptance.test.ts` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
82. `tests/kernel/planning-swiftdata-contract.acceptance.test.ts` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
83. `tests/kernel/planning-swiftdata-coordinator-composition.integration.test.ts` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
84. `tests/kernel/planning-swiftdata-cutover-source-audit.test.ts` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
85. `tests/kernel/planning-swiftdata-engine.acceptance.test.ts` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
86. `tests/kernel/planning-swiftdata-history.integration.test.ts` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
87. `tests/kernel/planning-swiftdata-repository.integration.test.ts` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename
88. `tests/kernel/planning-swiftdata-store-guard.acceptance.test.ts` — ADD; non-Frozen; restore validated persistence authority/test evidence from c92fe6e66 with approved PlanningStoredGoalSummary compatibility rename

## Explicit exclusions

- No existing product or Runtime file modification.
- No Coordinator, Application Session, SwiftUI View, Xcode project, Registry, generator, or Dashboard modification.
- No M1–M6, EF0-A2/A3/A4, Gate 1 Candidate, Freeze, or Promotion asset modification.
- No Memory, Personal Model, cloud, Gate 3, Gate 4, M7, or successor Phase implementation.

Any required path outside this exact list is a fail-closed dependency discovery.

## Human-authorized amendments

The original Exact 88 remains preserved above as the starting construction
package. Subsequent Human decisions explicitly and cumulatively authorized:

- the Exact 6 Runtime Cutover and EF0-A3 Exception;
- the Exact 82 Current-Parent dependency restoration from `c92fe6e66`;
- `package.json` and `package-lock.json` with direct `ajv@8.20.0`;
- pure type compatibility in the two restored test paths;
- precise Architecture and scope-baseline corrections in the named T05 tests;
- the Exact 5 validation-authority correction and Canonical Universe update;
- the single CBP-UI historical-authority test correction;
- Completion, Validation, Architecture Review, and Result Human Acceptance
  evidence already named in the original Exact 88.

The effective Candidate scope is the deduplicated union of those approvals. It
does not authorize any additional Runtime file, Dashboard/Registry task-state
change, Schema change, test weakening, Gate 3, or MVP-T06 work.
