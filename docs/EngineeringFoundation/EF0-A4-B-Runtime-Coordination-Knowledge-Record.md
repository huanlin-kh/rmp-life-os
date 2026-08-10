# EF0-A4-B Runtime Coordination Knowledge Record

Status: IMPLEMENTATION KNOWLEDGE BASELINE
Date: 2026-08-10 (Asia/Shanghai)
Authority: Human-approved EF0-A4-B Authorization
Scope: Non-activating post-authorization coordination only

## 1. Architectural Question

EF0-A4-B answers one question:

> After the frozen Application entry boundary has returned an authorization result, how is one transient delegation lifecycle closed without acquiring Planning execution authority?

It does not reinterpret Intent, decide entry authorization, execute Planning business behavior, or commit Domain state.

## 2. Authority Map

| Concern | Authority |
| --- | --- |
| Intent vocabulary and semantics | EF0-A2 Contract Authority |
| Entry admission and authorization result | EF0-A3 Session / Handler Authority |
| Dependency creation | EF0-A4-A Composition Authority |
| Post-authorization transient lifecycle | EF0-A4-B Runtime Coordination Authority |
| Planning business execution | Existing unique Planning execution authority |
| Domain state commit | Existing reducer / command authority |
| Product entry | Existing governed SwiftUI path |

EF0-A4-B owns only its transient lifecycle record. It has no product-entry, business-execution, or state-commit authority.

## 3. Lifecycle Knowledge

```text
authorization evidence received
├─ rejected
│  └─ closed without delegation
├─ unavailable
│  └─ closed without delegation
└─ authorized
   └─ delegating at most once
      ├─ completed
      ├─ failed
      └─ cancelled
```

Rules:

1. Request identity and authorization evidence are immutable during coordination.
2. Rejected and unavailable evidence never reaches the abstract delegate.
3. An authorized request enters delegating before the asynchronous call begins.
4. A request ID can invoke the delegate at most once within one coordinator lifetime.
5. Completed, failed, cancelled, and closed are terminal.
6. Re-entry for an in-flight or terminal request fails closed as a duplicate.
7. Failure returns a safe public reason and does not expose delegate details.
8. State is in-memory and transient; no storage or Domain mutation exists.

## 4. Non-Activation Rule

The execution delegate is an abstract seam. EF0-A4-B provides no production implementation and no product call site. Tests may provide a controlled fake solely to prove lifecycle behavior.

Production activation, active flow replacement, and ownership migration require a separate Human-authorized Gate.

## 5. Completion Knowledge

Implementation completion means only that the isolated lifecycle is executable and verified. It does not mean the active application uses EF0-A4-B, and it does not grant Freeze.
