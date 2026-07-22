# Performance Record Modal Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the existing character-information modal switch to a reference-proportioned performance page whose summary, recent rounds, trophies, rank, and medals all come from live persisted gameplay data.

**Architecture:** Keep `ActionExpeditionHomeReplica` as the only presentation entry and let `CharacterInfoModalReplica` own one local character/performance tab state. Build a focused `PerformanceRecordModalReplica` that receives an immutable display model assembled from the route view's existing read-only `@AppStorage` subscriptions and `FocusRoundStatsStore` summaries; it never writes gameplay state.

**Tech Stack:** Swift 5, SwiftUI, existing `FocusRoundStatsStore` and `GrowthWinRateSummary`, Vitest source-contract tests, standalone Swift rule tests, xcodebuild.

---

## File map

- Create `mylifeos/mylifeos/Models/PerformanceRecordDisplayModel.swift`: immutable display model and safe derived values without SwiftUI dependencies.
- Create `mylifeos/mylifeos/Views/PerformanceRecordModalReplica.swift`: fixed-coordinate战绩 canvas, recent-round rows, medals, empty state, and tab callbacks.
- Modify `mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift`: own the character/performance tab state and make the existing “战绩” tab interactive.
- Modify `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift`: assemble a live performance display model from existing store-backed values and pass it through the single modal entry.
- Create `app/action-performance-record-modal.test.ts`: source contracts for single-entry tab routing, asset use, real-data assembly, accessibility, and no hard-coded reference results.
- Create `scripts/test-performance-record-display-rules.swift`: executable tests for the display model's clamps, win rate, recent-four ordering, trophy count, and medal gates.
- Create `scripts/run-performance-record-display-rules-test.sh`: compile and run the Swift rule test with the project sources it needs.

### Task 1: Establish failing interaction and data contracts

**Files:**
- Create: `app/action-performance-record-modal.test.ts`
- Test: `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift`
- Test: `mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift`
- Test: `mylifeos/mylifeos/Views/PerformanceRecordModalReplica.swift`

- [ ] **Step 1: Write the failing source-contract test**

Require one existing modal visibility state, a local tab enum, both tab callbacks, a dedicated performance view, the seven approved assets, live-store assembly, empty-state copy, and accessibility identifiers:

```ts
import { describe, expect, it } from "vitest";
import { existsSync, readFileSync } from "node:fs";

const route = readFileSync("mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift", "utf8");
const character = readFileSync("mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift", "utf8");
const performancePath = "mylifeos/mylifeos/Views/PerformanceRecordModalReplica.swift";
const performance = existsSync(performancePath) ? readFileSync(performancePath, "utf8") : "";

describe("action performance record modal", () => {
  it("switches inside the existing character modal", () => {
    expect(route).toContain("@State private var showCharacterInfoModal = false");
    expect(route).not.toContain("showPerformanceRecordModal");
    expect(character).toContain("@State private var selectedTab: ModalTab = .character");
    expect(character).toContain("PerformanceRecordModalReplica(");
    expect(character).toContain("selectedTab = .performance");
    expect(performance).toContain("onSelectCharacter");
  });

  it("uses the approved assets and live display fields", () => {
    for (const asset of ["6393", "c99", "44ea", "2407", "82dd", "2e25", "09d2"]) {
      expect(performance).toContain(`\"${asset}\"`);
    }
    expect(route).toContain("livePerformanceRecordModel");
    expect(route).toContain("liveRoundHistory");
    expect(route).toContain("liveConsecutiveRounds");
    expect(route).toContain("liveHighestConsecutiveRounds");
    expect(route).toContain("liveAllTimeWinRateSnapshot");
    expect(performance).toContain("暂无战绩");
  });

  it("exposes stable controls without reference demo results", () => {
    expect(performance).toContain('accessibilityIdentifier("action.performanceRecordModal")');
    expect(performance).toContain('accessibilityIdentifier("action.performanceRecordModal.close")');
    expect(performance).toContain('accessibilityIdentifier("action.performanceRecordModal.characterTab")');
    expect(character).toContain('accessibilityIdentifier("action.characterInfoModal.performanceTab")');
    expect(performance).not.toContain('Text("68%")');
    expect(performance).not.toContain('Text("42")');
    expect(performance).not.toContain('Text("1280")');
  });
});
```

- [ ] **Step 2: Run the test and verify RED**

Run:

```bash
npx vitest run app/action-performance-record-modal.test.ts
```

Expected: FAIL because the performance view, local tab state, and live display-model assembly do not exist.

- [ ] **Step 3: Commit the failing contract**

```bash
git add app/action-performance-record-modal.test.ts
git commit -m "test: define performance record modal contracts"
```

### Task 2: Define and verify safe display derivations

**Files:**
- Create: `mylifeos/mylifeos/Views/PerformanceRecordModalReplica.swift`
- Create: `mylifeos/mylifeos/Models/PerformanceRecordDisplayModel.swift`
- Create: `scripts/test-performance-record-display-rules.swift`
- Create: `scripts/run-performance-record-display-rules-test.sh`

- [ ] **Step 1: Write failing Swift tests for the immutable display model**

Create settled successes, failures, an in-progress round, and a successful abyss round. Assert that `PerformanceRecordModalReplica.Model`:

```swift
precondition(model.winRatePercent == 50)
precondition(model.totalMatches == 4)
precondition(model.trophyCount == 2)
precondition(model.recentRounds.map(\.id) == ["newest", "abyss", "failure", "oldest"])
precondition(model.hasFirstWin)
precondition(model.hasThreeWinStreak)
precondition(model.hasPerfectContractWin)
precondition(empty.winRateLabel == "暂无")
```

The test model must be initialized only with explicit values and `[FocusRoundHistoryItem]`; no `UserDefaults` writes are allowed.

- [ ] **Step 2: Run the Swift test and verify RED**

Run:

```bash
./scripts/run-performance-record-display-rules-test.sh
```

Expected: FAIL because `PerformanceRecordModalReplica.Model` does not exist.

- [ ] **Step 3: Add the minimal immutable model and derivations**

Define the model in `PerformanceRecordDisplayModel.swift`:

```swift
struct PerformanceRecordDisplayModel: Equatable {
    var characterAssetName: String
    var greetingName: String
    var level: Int
    var xpCurrent: Int
    var xpRequired: Int
    var rankIndex: Int
    var totalMatches: Int
    var completedMatches: Int
    var currentWinStreak: Int
    var highestWinStreak: Int
    var recentRounds: [FocusRoundHistoryItem]

    var winRatePercent: Int {
        FocusRoundStatsRules.winRatePercent(
            completedCount: max(0, completedMatches),
            totalCount: max(0, totalMatches)
        )
    }
    var winRateLabel: String { totalMatches > 0 ? "\(winRatePercent)%" : "暂无" }
    var trophyCount: Int { max(0, completedMatches) }
    var hasFirstWin: Bool { completedMatches > 0 }
    var hasThreeWinStreak: Bool { highestWinStreak >= 3 }
    var hasPerfectContractWin: Bool {
        recentRounds.contains { $0.isAbyssContract && $0.settled && $0.succeeded }
    }
}
```

Normalize `recentRounds` to newest-first and at most four items in the initializer. Accept a separate `hasAnyPerfectContractWin` Boolean so the medal is based on all history rather than the four displayed rows. Add `typealias Model = PerformanceRecordDisplayModel` inside `PerformanceRecordModalReplica` to keep the view call site concise.

- [ ] **Step 4: Run the Swift test and verify GREEN**

Run `./scripts/run-performance-record-display-rules-test.sh`.

Expected: PASS with `performance record display rules passed`.

- [ ] **Step 5: Commit the tested display model**

```bash
git add mylifeos/mylifeos/Models/PerformanceRecordDisplayModel.swift mylifeos/mylifeos/Views/PerformanceRecordModalReplica.swift scripts/test-performance-record-display-rules.swift scripts/run-performance-record-display-rules-test.sh
git commit -m "feat: add performance record display model"
```

### Task 3: Close the live data path through the single route entry

**Files:**
- Modify: `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift`
- Modify: `mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift`
- Test: `app/action-performance-record-modal.test.ts`

- [ ] **Step 1: Assemble the live immutable model**

Add a computed property in `ActionExpeditionHomeReplica` that reads existing live summaries:

```swift
private var livePerformanceRecordModel: PerformanceRecordModalReplica.Model {
    let allTime = liveAllTimeWinRateSnapshot
    let history = liveRoundHistory
    return .init(
        characterAssetName: "8d3c",
        greetingName: model.greetingName,
        level: model.level,
        xpCurrent: model.xpCurrent,
        xpRequired: model.xpRequired,
        rankIndex: model.rankIndex,
        totalMatches: allTime.focusTotal + allTime.contractTotal,
        completedMatches: allTime.focusCompleted + allTime.contractCompleted,
        currentWinStreak: liveConsecutiveRounds,
        highestWinStreak: liveHighestConsecutiveRounds,
        recentRounds: history,
        hasAnyPerfectContractWin: history.contains {
            $0.isAbyssContract && $0.settled && $0.succeeded
        }
    )
}
```

Pass this model into the existing `CharacterInfoModalReplica` call. Keep `showCharacterInfoModal` as the only outer visibility state.

- [ ] **Step 2: Add local tab ownership to the character modal**

Add:

```swift
private enum ModalTab { case character, performance }
@State private var selectedTab: ModalTab = .character
```

When `.performance`, render `PerformanceRecordModalReplica(model:onClose:onSelectCharacter:)`. Wrap the existing “战绩” bottom item in a plain button that sets `.performance`; keep “角色” selected on the character canvas.

- [ ] **Step 3: Run the source contract and adjacent character test**

Run:

```bash
npx vitest run app/action-performance-record-modal.test.ts app/action-character-info-modal.test.ts
```

Expected: data-path and tab assertions PASS; visual-layer assertions remain failing until Task 4 only if the focused contract intentionally requires unfinished canvas strings.

- [ ] **Step 4: Commit the live data path**

```bash
git add mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift app/action-performance-record-modal.test.ts
git commit -m "feat: route live performance data into character modal"
```

### Task 4: Build the reference-proportioned performance canvas

**Files:**
- Modify: `mylifeos/mylifeos/Views/PerformanceRecordModalReplica.swift`
- Test: `app/action-performance-record-modal.test.ts`

- [ ] **Step 1: Add the fixed canvas and shared close behavior**

Use the same `1166 × 1349` reference size and geometry scaling contract as the character page. Render the blue title bar with “战绩”, the shared red close badge, parchment frame, and a dimmed full-screen backdrop. The close button calls only `onClose`.

- [ ] **Step 2: Build the left identity and trophy panel**

Render the existing character image, real name, level/XP, current rank badge/title, and current success state. Add the `2407` trophy asset and `model.trophyCount` below; all integer displays clamp to non-negative values.

- [ ] **Step 3: Build the real-data season summary**

Create four equal summary cells using `6393`, `c99`, `44ea`, and the existing rank badge. Bind them to `winRateLabel`, `totalMatches`, `currentWinStreak`, and current rank title. Label the section “战绩总览” because no season boundary exists.

- [ ] **Step 4: Build recent challenge rows and empty state**

For up to four real rows, use `c99`, task title, normal/contract label, date, planned minutes, and status. Map settled success to green “成功”, settled failure to red “失败”, and unsettled to amber “进行中”. If rows are empty, render “暂无战绩” and “完成一次专注后，这里会记录你的真实战绩”。

- [ ] **Step 5: Build medal states and bottom tabs**

Use `82dd`, `2e25`, and `09d2`. Full color means the real gate is met; otherwise apply grayscale and reduced opacity. Add buttons for “角色” and selected “战绩”; preserve non-interactive “冒险”和“无尽之塔”.

- [ ] **Step 6: Run focused tests and verify GREEN**

Run:

```bash
npx vitest run app/action-performance-record-modal.test.ts app/action-character-info-modal.test.ts
./scripts/run-performance-record-display-rules-test.sh
```

Expected: all tests PASS.

- [ ] **Step 7: Commit the canvas**

```bash
git add mylifeos/mylifeos/Views/PerformanceRecordModalReplica.swift app/action-performance-record-modal.test.ts
git commit -m "feat: add live performance record modal"
```

### Task 5: Regression, build, and visual verification

**Files:**
- Verify: `app/action-performance-record-modal.test.ts`
- Verify: `app/action-character-info-modal.test.ts`
- Verify: `app/action-expedition-route-animation.test.ts`
- Verify: `mylifeos/mylifeos.xcodeproj`

- [ ] **Step 1: Run focused and adjacent regression tests**

```bash
npx vitest run app/action-performance-record-modal.test.ts app/action-character-info-modal.test.ts app/action-expedition-route-animation.test.ts app/action-win-rate-integration.test.ts app/focus-round-stats-rules.test.ts
```

Expected: PASS.

- [ ] **Step 2: Run the iOS Debug Build**

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug -derivedDataPath /tmp/codex-performance-record-derived CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=YES build
```

Expected: `BUILD SUCCEEDED`.

- [ ] **Step 3: Verify the real interaction in Simulator**

Install the built app, enter the action-expedition route, open the character modal, tap “战绩”, tap “角色”, reopen “战绩”, then close. Capture the战绩 page and compare its title bar, left/right split, four summary cells, four-row maximum, medals, bottom selected tab, and outer aspect ratio with the supplied reference.

- [ ] **Step 4: Review only the scoped diff**

```bash
git diff --check
git diff -- app/action-performance-record-modal.test.ts scripts/test-performance-record-display-rules.swift scripts/run-performance-record-display-rules-test.sh mylifeos/mylifeos/Views/PerformanceRecordModalReplica.swift mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift
```

Expected: no whitespace errors and no unrelated edits introduced by this feature.
