# Growth Path AI Cutover Knowledge Library

Version: growth-path-ai-cutover-knowledge.v1

Status: PASS

Milestone: CBP4-CUTOVER-EX1

This library is the single source of knowledge for replacing only frozen CBP3
`goal_analysis` with the validated CBP4 Growth Path AI adapter. `PlanningCoordinator`
remains the sole orchestration entry and `PlanningMockDomainReducer` the atomic
canonical commit boundary. The accepted candidate and complete internal generation
audit commit together or not at all; provider data never enters public ViewState.

All later responsibilities remain owned by the frozen mock. Provider failure,
cancellation, invalid schema, illegal patch, stale identity, and incomplete audit
produce no canonical write. The governed frozen source scope is exactly the five
paths recorded in the exception policy.
