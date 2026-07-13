# Deep Focus Contract

Status: Step 2 READY

## Inputs

- Family Controls authorization status
- A user-confirmed `FamilyActivitySelection`
- One allowed duration: 15, 30, or 60 minutes
- A task title supplied by the existing M6 Action flow

## Outputs

- Authorization state: not determined, denied, or approved
- Persisted opaque selection
- Active named Managed Settings shields
- A non-repeating Device Activity schedule
- Explicit failure when any prerequisite or system operation fails

## Permissions

- Request only `.individual` Family Controls authorization.
- Use only FamilyControls, ManagedSettings, and DeviceActivity public APIs.
- Never infer app identity from opaque tokens.

## State Lifecycle

`idle → requestingAuthorization → selecting → ready → active → completed`

Any failure returns to a visible recoverable state. Revoked permission or expiry
reconciliation clears RMP's shields and active schedule.

