# Character Modal Avatar Downshift Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Move the character artwork down by 90 fixed-canvas pixels while preserving its current size, horizontal position, background, and surrounding modal layout.

**Architecture:** Add one focused source-regression test that isolates the `8d3c` artwork block, then change only its vertical position from `310` to `400`. The production file already contains unrelated uncommitted user changes, so the implementation must remain an unstaged one-line working-tree edit rather than committing those unrelated changes.

**Tech Stack:** Swift 5, SwiftUI, Vitest source-regression tests, Xcode iOS Simulator build tools

---

## File map

- Create `app/character-modal-avatar-position.test.ts`: focused contract for the current avatar size, horizontal position, and requested vertical position.
- Modify `mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift`: change only the `8d3c` position from `(262, 310)` to `(262, 400)`.

### Task 1: Define the requested avatar position

**Files:**
- Create: `app/character-modal-avatar-position.test.ts`
- Test: `app/character-modal-avatar-position.test.ts`

- [ ] **Step 1: Add the focused failing test**

Create:

```ts
import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const modalSource = readFileSync(
  "mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift",
  "utf8",
);

describe("character modal avatar position", () => {
  it("moves the current avatar down without changing its size or horizontal position", () => {
    const start = modalSource.indexOf('asset("8d3c"');
    const end = modalSource.indexOf("Button(action: {})", start);
    const avatarBlock = modalSource.slice(start, end);

    expect(avatarBlock).toContain('asset("8d3c", width: 468, height: 648)');
    expect(avatarBlock).toContain(".position(x: 262, y: 400)");
    expect(avatarBlock).not.toContain(".position(x: 262, y: 310)");
  });
});
```

- [ ] **Step 2: Run the test and verify RED**

Run:

```bash
npx vitest run --exclude '.worktrees/**' --exclude 'tmp/**' app/character-modal-avatar-position.test.ts
```

Expected: FAIL because the current avatar position is `(262, 310)`.

- [ ] **Step 3: Commit only the new regression test**

```bash
git add -- app/character-modal-avatar-position.test.ts
git commit --only app/character-modal-avatar-position.test.ts -m "test: define lower character avatar position"
```

Expected: the new test is committed without staging either existing dirty file.

### Task 2: Apply the one-coordinate downshift

**Files:**
- Modify: `mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift:215`
- Test: `app/character-modal-avatar-position.test.ts`

- [ ] **Step 1: Change only the avatar vertical coordinate**

Change:

```swift
.position(x: 262, y: 310)
```

to:

```swift
.position(x: 262, y: 400)
```

Do not reformat the surrounding block and do not alter the existing `AdventureModalReplica` change.

- [ ] **Step 2: Run the focused test and verify GREEN**

Run:

```bash
npx vitest run --exclude '.worktrees/**' --exclude 'tmp/**' app/character-modal-avatar-position.test.ts
```

Expected: 1 test passes.

- [ ] **Step 3: Review the exact production delta**

Run:

```bash
git diff -U1 -- mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift
```

Expected: among the pre-existing user changes, the only new edit from this task is `y: 310` to `y: 400`.

- [ ] **Step 4: Preserve the overlapping user work**

Do not stage or commit `CharacterInfoModalReplica.swift`, because doing so would also capture the user's existing size, horizontal-position, and adventure-modal changes. Leave the requested one-line adjustment in the working tree.

### Task 3: Verify the modal visually and compile cleanly

**Files:**
- Test: `app/character-modal-avatar-position.test.ts`
- Test: `app/action-character-info-modal.test.ts`
- Verify: `mylifeos/mylifeos.xcodeproj`

- [ ] **Step 1: Run focused and adjacent regressions**

Run:

```bash
npx vitest run --exclude '.worktrees/**' --exclude 'tmp/**' \
  app/character-modal-avatar-position.test.ts \
  app/action-character-info-modal.test.ts \
  app/action-home-real-device-layout.test.ts
```

Expected: all selected tests pass with zero failures.

- [ ] **Step 2: Add a temporary launch-argument preview hook**

At the start of the route home's existing `.onAppear` closure, temporarily add:

```swift
if ProcessInfo.processInfo.arguments.contains("-character-modal-preview") {
    DispatchQueue.main.async {
        showCharacterInfoModal = true
    }
}
```

Do not stage or commit this temporary hook.

- [ ] **Step 3: Build and capture the modal**

Run:

```bash
xcodebuild \
  -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -sdk iphonesimulator \
  -destination 'id=80CE2642-F3CF-4C2A-A4DE-2D596D132A2C' \
  -configuration Debug \
  -derivedDataPath /tmp/codex-character-avatar-downshift-derived \
  CODE_SIGNING_ALLOWED=NO \
  ONLY_ACTIVE_ARCH=YES \
  build
```

Install and launch with `-character-modal-preview`, then capture a screenshot. Expected: the avatar retains its current size and horizontal alignment, with its feet lower on the stone platform and no overlap with the lower information panel.

- [ ] **Step 4: Remove the temporary preview hook**

Delete exactly the launch-argument block from Step 2, then run:

```bash
rg -n "character-modal-preview" mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift
```

Expected: no matches.

- [ ] **Step 5: Run final verification after hook removal**

Run:

```bash
npx vitest run --exclude '.worktrees/**' --exclude 'tmp/**' \
  app/character-modal-avatar-position.test.ts \
  app/action-character-info-modal.test.ts \
  app/action-home-real-device-layout.test.ts

xcodebuild \
  -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -sdk iphonesimulator \
  -destination 'id=80CE2642-F3CF-4C2A-A4DE-2D596D132A2C' \
  -configuration Debug \
  -derivedDataPath /tmp/codex-character-avatar-downshift-derived \
  CODE_SIGNING_ALLOWED=NO \
  ONLY_ACTIVE_ARCH=YES \
  build
```

Expected: all selected tests pass and the final build ends with `** BUILD SUCCEEDED **` after the preview hook is removed.
