# Deep Focus Architecture Review

Status: PASS for Closed Beta Preparation

## Scope

- New code is isolated under `mylifeos/mylifeos/DeepFocus`.
- The only existing UI integration is the Action homepage's “开始这一局” callback and one `fullScreenCover`.
- No M1–M6 RMPCore engine, contract, library, or state-transition file is modified.

## Single Entry

The Action homepage callback is the single user entry. It presents
`DeepFocusFlowView`; the view owns one `DeepFocusFlowViewModel` and cannot expose
other app navigation while active.

## State Closure

- Launch: five-second countdown.
- Permission: approved, denied, and revoked states are visible.
- Selection: a non-empty opaque Apple selection is required.
- Active: DeviceActivity schedule and named ManagedSettings shields start as one operation.
- End: the monitor extension and foreground reconciliation both clear only RMP's named store.
- Persistence: draft sessions are saved at start and updated on interruption/completion.

## Apple API Boundary

- Uses only FamilyControls, ManagedSettings, and DeviceActivity.
- Requests `.individual` authorization.
- Does not inspect app names, bundle identifiers, or token internals.
- Does not claim to lock the whole phone.
- Distribution remains gated on Apple's Family Controls Distribution entitlement for both targets.

## Verification

- Knowledge rules test: `scripts/run-deep-focus-knowledge-library-test.sh`
- Session persistence test: `scripts/run-deep-focus-session-store-test.sh`
- Flow integration test: `scripts/run-deep-focus-flow-integration-test.sh`
- Simulator compile: Xcode `mylifeos` scheme with code signing disabled
- Physical behavior: `docs/DeepFocusRealDeviceTestPlan.md`
