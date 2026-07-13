# Deep Focus Knowledge Library

Status: Step 1 READY

## Purpose

Deep Focus is a closed-beta preparation module built on top of the frozen M6
Action flow. It may protect an action session with Apple's public Screen Time
APIs, but it must not mutate RMP core engines or claim to lock the entire
device.

## Rules

- Supported durations are exactly 15, 30, and 60 minutes.
- A session can start only after individual Family Controls authorization and
  a non-empty opaque `FamilyActivitySelection`.
- RMP never reads or persists bundle identifiers or app names. Apple supplies
  opaque application, category, and web-domain tokens.
- Shields cover only the tokens selected by the user.
- Starting a session applies shields and schedules a non-repeating Device
  Activity interval.
- Ending, cancelling, or recovering an expired session clears only RMP's named
  Managed Settings store.
- Authorization denial, revocation, an empty selection, and schedule failure
  are visible states. The app must not simulate successful blocking.
- `intervalDidEnd` is a cleanup signal, not proof that the callback fires at an
  exact wall-clock instant. The app also performs expiry reconciliation when it
  becomes active.

## Validation

`DeepFocusRules.validateStart` is the single validation entry point for a new
shielding session.

