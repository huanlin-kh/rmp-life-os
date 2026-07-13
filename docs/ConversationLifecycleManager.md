# Conversation Lifecycle Manager

## Position

Conversation Lifecycle Manager (CLM) belongs to Kernel.

It is not Engine.

It is not Prompt.

It is not AI.

CLM owns the lifecycle of a Conversation Session and prevents closed or archived sessions from polluting the active conversation.

## Responsibilities

- Create Session
- Complete Session
- Close Session
- Archive Session
- Restore only through read-only history, never by reactivating archived sessions
- Manage the current Active Session
- Manage Goal lifecycle boundaries through Session lifecycle
- Validate that the runtime never has more than one Running Session

## Lifecycle

Every Conversation Session follows:

```text
created
↓
running
↓
completed
↓
closed
↓
archived
```

Sessions must not stay running forever.

## Session Contract

```ts
interface ConversationSession {
  sessionId: string;
  goalId: string;
  status: "created" | "running" | "completed" | "closed" | "archived";
  createdAt: number;
  updatedAt: number;
  completedAt?: number;
  closedAt?: number;
  archivedAt?: number;
}
```

## Result Clarification Exit

When Result Clarification is confirmed, the active Session becomes `completed`.

When Verification starts, the completed Session becomes `closed`.

Closed and archived Sessions are not visible to Engines as active context.

## Goal Switch

Goal Switch is Session lifecycle, not a Goal.

When a new goal creates a new Session:

- CLM creates the new Session as `running`.
- CLM closes the previous `running` Session.
- The old Session can no longer participate in Result Clarification, Verification, or later conversation steps.

## Isolation Rule

Any Engine may only read the Active Session returned by CLM.

Engines must not read `completed`, `closed`, or `archived` Sessions as active context.

## Validation

At any time, there may be zero or one `running` Session.

More than one `running` Session is invalid and returns `MULTIPLE_RUNNING_SESSION`.

## Errors

- `SESSION_NOT_FOUND`
- `MULTIPLE_RUNNING_SESSION`
- `SESSION_ALREADY_CLOSED`
- `INVALID_SESSION_STATE`

## Final Principle

Conversation Lifecycle is Kernel responsibility.

It is not AI responsibility.

It is not Engine responsibility.
