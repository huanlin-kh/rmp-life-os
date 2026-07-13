# Player Level-Up SFX Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Play `shenxiao1.mp3` exactly once whenever the player's experience level increases through the normal level-up celebration flow.

**Architecture:** Add a focused `PlayerLevelUpSFX` support type that owns the audio player, then call it from the existing `handleLevelUp(from:to:xpGainForDisplay:)` single entry point. Include the MP3 in the main app bundle while keeping it excluded from the monitor extension.

**Tech Stack:** Swift 5, SwiftUI, AVFoundation, AudioToolbox, Xcode file-system-synchronized groups, Swift source-inspection regression test.

---

### Task 1: Add a failing level-up sound regression test

**Files:**
- Create: `scripts/test-player-level-up-sfx.swift`
- Inspect: `mylifeos/mylifeos/Views/ActionPageLayout.swift`
- Inspect: `mylifeos/mylifeos.xcodeproj/project.pbxproj`

- [ ] **Step 1: Write the failing test**

Create a Swift script that asserts the MP3 exists, the support file defines `PlayerLevelUpSFX.play()`, `handleLevelUp` guards a real upward transition and calls it once, no rank/cottage source calls it, and the main app target does not exclude `shenxiao1.mp3` while the monitor target does.

- [ ] **Step 2: Run test to verify it fails**

Run: `swift scripts/test-player-level-up-sfx.swift`

Expected: FAIL because `PlayerLevelUpSFX.swift` and the call from `handleLevelUp` do not exist, and the app target currently excludes the MP3.

### Task 2: Implement the dedicated sound player

**Files:**
- Create: `mylifeos/mylifeos/Support/PlayerLevelUpSFX.swift`

- [ ] **Step 1: Add the minimal player implementation**

Define a `@MainActor enum PlayerLevelUpSFX` with a static `AVAudioPlayer?`. `play()` loads `shenxiao1.mp3`, prepares and plays at volume `1`, and falls back to `AudioServicesPlaySystemSound(1025)` if loading or initialization fails.

- [ ] **Step 2: Run the regression test**

Run: `swift scripts/test-player-level-up-sfx.swift`

Expected: still FAIL because the upgrade entry point and resource membership are not wired yet.

### Task 3: Wire the single level-up entry and resource membership

**Files:**
- Modify: `mylifeos/mylifeos/Views/ActionPageLayout.swift:6337`
- Modify: `mylifeos/mylifeos.xcodeproj/project.pbxproj:40-60`

- [ ] **Step 1: Wire only real upward transitions**

At the start of `handleLevelUp`, add `guard newLevel > oldLevel else { return }`, followed by one `PlayerLevelUpSFX.play()` call. Do not touch rank promotion, cottage upgrade, or direct debug level-jump paths.

- [ ] **Step 2: Include the MP3 only in the main app**

Remove `shenxiao1.mp3` from the main app target's file-system-synchronized membership exceptions. Keep it in the `DeepFocusMonitor` target's exceptions.

- [ ] **Step 3: Run the regression test**

Run: `swift scripts/test-player-level-up-sfx.swift`

Expected: `PASS player level-up sfx`.

### Task 4: Verify integration

**Files:**
- Test: `scripts/test-player-level-up-sfx.swift`

- [ ] **Step 1: Verify the focused regression**

Run: `swift scripts/test-player-level-up-sfx.swift`

Expected: `PASS player level-up sfx`.

- [ ] **Step 2: Build the app with a clean isolated DerivedData path**

Run: `xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug -derivedDataPath /tmp/codex-player-level-up-sfx-derived-data CODE_SIGNING_ALLOWED=NO build`

Expected: `** BUILD SUCCEEDED **` and the built app bundle contains `shenxiao1.mp3`.

- [ ] **Step 3: Verify the bundle resource**

Run: `test -f /tmp/codex-player-level-up-sfx-derived-data/Build/Products/Debug-iphonesimulator/mylifeos.app/shenxiao1.mp3`

Expected: exit code `0`.
