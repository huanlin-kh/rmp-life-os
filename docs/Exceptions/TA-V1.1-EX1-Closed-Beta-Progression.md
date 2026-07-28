# TA-V1.1-EX1 — Closed Beta Progression Compatibility

Status: APPROVED AND CLOSED

Date: 2026-07-28

Parent Freeze: `Technical Architecture Specification v1.1`

Trigger: Certified CBP2-EX1 integration advances the generated Dashboard from the broad `Closed Beta Preparation` label to `Growth Path AI (CBP4)`.

User Confirmation: CONFIRMED

Implementation Authority: NONE BEYOND THE CERTIFIED CBP2-EX1 INTEGRATION

## 1. Problem

Technical Architecture v1.1 correctly freezes the rule that Database Design、API Design、M7 and unapproved implementation remain closed. Its initial acceptance regression also asserted the then-current Dashboard text `Closed Beta Preparation`.

The certified `CBP2-EX1` integration completes CBP1、CBP2、CBP3 and CBP2-EX1 and legally advances the generated Dashboard to `Growth Path AI (CBP4)`. The architecture rule remains valid, but the historical literal is no longer the current governed entry.

## 2. Allowed Scope

This exception allows only:

- updating `tests/kernel/technical-architecture-v1.1.acceptance.test.ts` so it accepts the certified `Growth Path AI (CBP4)` entry;
- asserting that the Allowed Next Step does not contain Database Design、API Design or M7;
- adding this Exception, its compatibility review and its compatibility freeze record;
- registering this exception in `docs/FreezePolicy.md`.

## 3. Forbidden Scope

This exception does not allow:

- changing `RMP-Life-OS-Technical-Architecture-Specification-v1.1.md`;
- changing its five-layer architecture、Kernel / CSE、Engine、AI、Projection、Repository、Event or Deployment rules;
- opening Database Design、API Design or M7;
- changing Product Architecture、Personal Evolution Runtime or Kernel semantics;
- adding Growth Path AI implementation beyond the Dashboard state already carried by the certified integration;
- weakening any CBP2-EX1、M1–M6 or Technical Architecture regression.

## 4. Compatibility Decision

The Dashboard label is execution state, not a frozen domain fact. Replacing a historical literal with the current certified CBP entry preserves the higher invariant:

```text
Dashboard chooses the current legal next step
Technical Architecture constrains how that step may be implemented
Database / API / M7 remain closed until separately authorized
```

## 5. Verification

Required:

```bash
npx vitest run tests/kernel/technical-architecture-v1.1.acceptance.test.ts
npm run gate
```

The complete CBP2-EX1 Planning、M1–M6、Golden Dataset and iOS Debug Build evidence remains mandatory before integration completion.
