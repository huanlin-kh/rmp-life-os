# EF0-A4-B Runtime Coordination Contract

Contract version: 1.0.0
Status: IMPLEMENTATION CONTRACT BASELINE
Date: 2026-08-10 (Asia/Shanghai)

## 1. Input

`PlanningRuntimeAuthorizationEvidence` is a read-only mirror of the outcome already decided by the frozen entry boundary:

- `authorized(boundaryVersion, requestId, reason)`;
- `rejected(boundaryVersion, requestId, reason)`;
- `unavailable(boundaryVersion, requestId, reason)`.

EF0-A4-B preserves these values and does not upgrade, downgrade, reinterpret, or transform them.

## 2. Delegation Boundary

Only authorized evidence may create `AuthorizedPlanningExecutionRequest` and reach `PlanningExecutionDelegating`.

The protocol is abstract. This construction unit does not supply a production conformer.

```text
AuthorizedPlanningExecutionRequest
→ PlanningExecutionDelegating
→ completed / failed / cancelled
```

## 3. Transient State

`PlanningRuntimeCoordinationState` permits these observable states:

- `delegating`;
- `completed`;
- `failed`;
- `cancelled`;
- `closed`.

The coordinator sets one terminal state per request ID. Re-entry never restores a terminal request to `delegating`.

## 4. Output

`PlanningRuntimeCoordinationOutcome` returns exactly one of:

- `completed(requestId)`;
- `failed(requestId, execution_failed)`;
- `cancelled(requestId)`;
- `closedWithoutDelegation(requestId, rejected | unavailable | duplicate_request)`.

No output contains infrastructure errors, generated business content, persistence identity, or Domain patch data.

## 5. Permission Boundary

Allowed:

- consume immutable authorization evidence;
- coordinate one transient abstract delegation;
- prevent duplicate delegation;
- map delegate completion into a safe terminal outcome;
- expose read-only transient state for verification.

Not permitted:

- Intent interpretation;
- authorization changes;
- production activation;
- business execution implementation;
- product UI integration;
- state commit or persistence;
- ownership migration.

## 6. Validation Rules

1. rejected and unavailable evidence produce zero delegate calls;
2. authorized evidence produces no more than one delegate call per request ID;
3. the delegated request preserves request ID and authorization evidence byte-for-value;
4. duplicate calls fail closed before delegation;
5. terminal state remains terminal;
6. delegate failure maps only to `execution_failed`;
7. cancellation maps only to `cancelled`;
8. no production delegate or application call site is part of this contract.
