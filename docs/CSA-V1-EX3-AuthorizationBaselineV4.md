# CSA-V1-EX3 Authorization Baseline V4

Status: CHECKPOINTED

Architecture Exception: PASS

Implementation Authority: NONE

Parent Authorization Commit: 1c1fc4aa49fa806e59219cd04815a201bdbaea73

Historical AuthorizationBaseline V1 SHA-256: 1be6887855161f16e26b1b61a8a6cd1612bacf2f2045a506b16030cbb3bb6c38

Historical AuthorizationBaseline V1 Blob: ddd70cc5d997cae8ea442dd0888a22f8387aae61

Historical AuthorizationBaseline V2 SHA-256: b471209483e919e919a663ed1f13b7b4887bcfb430e3c13a23fb379828719eae

Historical AuthorizationBaseline V2 Blob: c2ea36e88d0c75b932f2a2eb6d3ced33d732a9f6

Historical AuthorizationBaseline V3 SHA-256: 9935c12126ec56bd9006a1d74ee4e2148104248c5816eaffd6aafca51b9505c6

Historical AuthorizationBaseline V3 Blob: 35b4f4600c67c18c39a8f630c5b5b3adabbc0ad8

Final EX3 Exception SHA-256: abb5ae7970d99269202374c3c88ce2ae535005b1aeb430de2803b18e1117b481

Final EX3 Plan SHA-256: 87fd8c803e26c1dbb880063703ad05d0b62b96f69ef5b982914d43ccd79b1aed

Final FreezePolicy EX3 Section SHA-256: adad6ae3a20f3d32a7a0dd6d4dd08d00cfbc51fab18511053219ed0e99da59a7

Final FreezePolicy EX3 Body SHA-256: 78572ab3a5b5c0513f7bd87e9ed5258e9af2dfa451983225673e852b05cd8f6d

Final Roadmap EX3 Section SHA-256: a153e0914e955204ec67130d5c1b6b4b5c4f2181601c1226135d456cf85ebfff

Final Roadmap EX3 Body SHA-256: 6d203b80ab4e95428099ef57563dd86c3be883f54cb3d457fcea858d4c504e11

Final V4 EX2 Lifecycle Test Blob: 6640c09bb02dde50378ff5efb4d7f7f3d05d9bb0

Final V4 EX2 Lifecycle Test SHA-256: 6251db569ec3e67df45f3b8874818025c1a71f5e264bca9ca79ec665e5515a7e

## Exact V4 Checkpoint Paths

```text
docs/CSA-V1-EX3-AuthorizationBaselineV4.md
docs/Exceptions/CSA-V1-EX3-Refreeze-Governance-Evidence-Correction.md
docs/superpowers/plans/2026-07-29-csa-v1-ex3-refreeze-governance-evidence-correction.md
tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts
docs/FreezePolicy.md
docs/RMP-Roadmap.md
tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts
```

## Sole Current Authority Rule

V1, V2, and V3 are immutable historical checkpoints only. Their record blobs and SHA-256 values remain evidence, but none has present authority over the exception, plan, EX3 Policy/Roadmap bodies, or old EX2 lifecycle test.

While EX3 remains `APPROVED`, the complete current exception and plan, exact FreezePolicy and Roadmap EX3 bodies, existing EX2 lifecycle test, and immutable V1/V2/V3/V4 record blobs and hashes must match the V4 evidence recorded here.

The later mechanical ReviewBaseline commit must inherit every V4-protected blob. It may only first-add the ReviewBaseline record and modify the dedicated EX3 test. The confirmed closure parent must be resolved from the unique ReviewBaseline first-add commit; no authorization record may define that closure parent.

AuthorizationBaselineV4 is the sole FINAL CURRENT preconfirmation authorization baseline. Any future V5 requires fresh explicit user authorization; no V5 may be created silently.

Status remains `APPROVED`, Implementation Authority remains `NONE`, and `Growth Path AI (CBP4)` remains the only Allowed Next Step. This record grants no canonical, governance-correction application, source, dependency, product, or implementation authority before exact final confirmation.
