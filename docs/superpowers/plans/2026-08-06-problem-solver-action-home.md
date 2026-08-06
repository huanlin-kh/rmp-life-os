# Problem Solver Action Home Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the pixel-matched “问题解决 AI” page the post-onboarding action home, with real text/voice handoff and lossless switching to the existing expedition route.

**Architecture:** Keep `ActionPageContent` mounted as the sole action-state owner and add one local `ActionHomeSurface` selection for the landing/route presentation. A focused landing view renders `b6be` plus real SwiftUI controls; `HomeView` passes a one-shot `InsightInitialEntry` into the existing `InsightPageContent`, which consumes it once and reuses `CognitionViewModel.startTextFlow` / `startVoiceFlow`. The generated Dashboard keeps EF0-A2 active while separately authorizing only `CBP-UI-001`.

**Tech Stack:** SwiftUI, UIKit status-bar bridge, Swift 6, TypeScript, Vitest, Sharp metadata checks, Xcode/iOS Simulator.

---

## Scope and file map

Create:

- `docs/TaskPackages/CBP-UI-001-Problem-Solver-Action-Home-Authorization.md` — exact human authorization, allowlist, restrictions, and verification commands.
- `docs/ClosedBeta/ClosedBetaTaskAuthorizationRegistry.json` — machine-readable single Closed Beta UI work unit.
- `mylifeos/mylifeos/Models/ProblemSolverActionHomeState.swift` — pure surface, draft, and duplicate-submission rules.
- `mylifeos/mylifeos/Models/InsightInitialEntry.swift` — one-shot text/voice route payload.
- `mylifeos/mylifeos/Views/ProblemSolverActionHomePage.swift` — `b6be` composition, shared tabs, input card, chips, microphone, send button.
- `scripts/test-problem-solver-action-home-state.swift` — executable state-rule tests.
- `scripts/run-problem-solver-action-home-state-test.sh` — Swift test runner.
- `app/problem-solver-action-home.test.ts` — source wiring, asset, copy, and boundary regression.

Modify:

- `scripts/check-milestone-gate.test.ts` — red/green coverage for parallel Foundation + Closed Beta authorization and fail-closed cases.
- `scripts/check-milestone-gate.ts` — validate the exact CBP registry and render it alongside EF0-A2.
- `docs/MilestoneDashboard.md` — generated only through `npm run gate`.
- `mylifeos/mylifeos/Views/ActionPageLayout.swift` — own the surface state, keep the expedition route mounted, and emit submit/voice intent callbacks.
- `mylifeos/mylifeos/Views/HomeView.swift` — route the one-shot payload into the existing insight page.
- `mylifeos/mylifeos/Views/InsightPageLayout.swift` — consume the initial route once, enter chat/listening, and call existing view-model methods.
- `mylifeos/mylifeos/Views/GamePageContainer.swift` — allow the landing page to show the real status bar while all existing surfaces remain hidden.
- `mylifeos/mylifeos/ContentView.swift` — forward the same status-bar visibility state at the root.
- `package.json` — add the focused Swift test command.

Do not modify:

- `src/core/**`, `rmp-core/**`, Planning Contract/Coordinator, Repository/SwiftData, AI Service, Prompt, or M1–M6 frozen behavior.
- `mylifeos/mylifeos/Assets.xcassets/b6be.imageset/**`; use the existing asset byte-for-byte.
- `mylifeos/mylifeos.xcodeproj/project.pbxproj` unless the Debug build proves the synchronized group did not include a new Swift file.

## Dirty-worktree rule

`scripts/check-milestone-gate.ts`, its test, and `docs/MilestoneDashboard.md` already contain pre-existing EF0-A2 edits. Preserve them. Before staging any of those paths, inspect both `git diff` and `git diff --cached`; stage only CBP hunks with an interactive/patch stage and verify the cached diff. Never use `git commit --only` on those three overlapping files because that can absorb unrelated EF0-A2 work.

---

### Task 1: Authorize CBP-UI-001 without displacing EF0-A2

**Files:**

- Create: `docs/TaskPackages/CBP-UI-001-Problem-Solver-Action-Home-Authorization.md`
- Create: `docs/ClosedBeta/ClosedBetaTaskAuthorizationRegistry.json`
- Modify: `scripts/check-milestone-gate.test.ts`
- Modify: `scripts/check-milestone-gate.ts`
- Generate: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Add the failing parallel-authorization test**

Add a helper that writes `docs/ClosedBeta/ClosedBetaTaskAuthorizationRegistry.json`, then add this test:

```ts
const AUTHORIZED_CBP_UI_STEP = "CBP-UI-001 Problem Solver Action Home only";

function closedBetaUIWorkUnit(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    id: "CBP-UI-001",
    name: "Problem Solver Action Home",
    track: "Closed Beta Preparation",
    authorizationStatus: "approved",
    allowedStep: "Problem Solver Action Home only",
    restrictions: [
      "No M1-M6 Frozen Core changes",
      "No Planning Contract or Coordinator changes",
      "No Repository or SwiftData changes",
      "No AI Service or Prompt changes",
      "No successor",
    ],
    ...overrides,
  };
}

test("keeps EF0-A2 active while authorizing the exact CBP-UI-001 work unit", () => {
  const root = makeRepo();
  writeFoundationRegistry(root, applicationContractWorkUnit());
  writeClosedBetaRegistry(root, closedBetaUIWorkUnit());

  const result = checkMilestoneGate("M7", {
    cwd: root,
    runCommands: false,
    writeDashboard: true,
  });
  const dashboard = readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8");

  expect(result.foundationAuthorization).toBe(AUTHORIZED_EF0_A2_STEP);
  expect(result.closedBetaAuthorization).toBe(AUTHORIZED_CBP_UI_STEP);
  expect(dashboard).toContain(`## Allowed Next Step\n\n- ${AUTHORIZED_EF0_A2_STEP}\n- ${AUTHORIZED_CBP_UI_STEP}`);
  expect(dashboard).toContain("| M7 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |");
});

test("fails closed for a broadened CBP-UI-001 work unit", () => {
  const root = makeRepo();
  writeFoundationRegistry(root, applicationContractWorkUnit());
  writeClosedBetaRegistry(root, closedBetaUIWorkUnit({ allowedStep: "All UI work" }));

  const result = checkMilestoneGate("M7", { cwd: root, runCommands: false, writeDashboard: false });
  expect(result.closedBetaAuthorization).toBe("NO_AUTHORIZED_CLOSED_BETA_TASK");
});
```

- [ ] **Step 2: Run the gate test and verify RED**

Run:

```bash
npx vitest run scripts/check-milestone-gate.test.ts
```

Expected: FAIL because `closedBetaAuthorization` and `writeClosedBetaRegistry` do not exist.

- [ ] **Step 3: Add the exact registry and authorization record**

Create the JSON with exactly the fields and values from `closedBetaUIWorkUnit()`. The authorization record must list the spec commit `0052328f1`, the exact file map above, the no-Frozen/no-AI/no-Planning restrictions, and these required commands:

```bash
npx vitest run scripts/check-milestone-gate.test.ts app/problem-solver-action-home.test.ts
npm run test:problem-solver-action-home-state
npm run test:m6
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug -derivedDataPath /tmp/codex-problem-solver-home-derived CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=YES build
```

- [ ] **Step 4: Implement the fail-closed CBP registry reader**

Add `ClosedBetaWorkUnit`, `CLOSED_BETA_REGISTRY_PATH`, the two authorization constants, `closedBetaAuthorization` on `MilestoneGateResult`, and an exact-key validator parallel to the Foundation validator. `renderDashboard` must append the CBP line only when the registry matches exactly:

```ts
const allowedSteps = [foundationAuthorization];
if (closedBetaAuthorization !== NO_AUTHORIZED_CLOSED_BETA_TASK) {
  allowedSteps.push(closedBetaAuthorization);
}
lines.push("", "## Allowed Next Step", "", ...allowedSteps.map((step) => `- ${step}`));
```

Do not loosen the existing EF0-A1/A2 validation or M7 lock.

- [ ] **Step 5: Run the gate test and verify GREEN**

Run:

```bash
npx vitest run scripts/check-milestone-gate.test.ts
```

Expected: all gate tests PASS.

- [ ] **Step 6: Generate and inspect the Dashboard**

Run:

```bash
npm run gate
sed -n '/## Engineering Foundation/,$p' docs/MilestoneDashboard.md
```

Expected: M7 remains locked and `Allowed Next Step` contains exactly the EF0-A2 and CBP-UI-001 lines.

- [ ] **Step 7: Stage only CBP governance changes**

Stage both new files normally. Patch-stage only the new CBP hunks in the overlapping gate files and Dashboard; inspect `git diff --cached` before committing. Expected cached scope: no pre-existing EF0-A2 hunk is newly staged.

- [ ] **Step 8: Commit the authorization slice**

```bash
git commit -m "chore: authorize problem solver action home"
```

---

### Task 2: Define testable landing and one-shot route state

**Files:**

- Create: `mylifeos/mylifeos/Models/ProblemSolverActionHomeState.swift`
- Create: `mylifeos/mylifeos/Models/InsightInitialEntry.swift`
- Create: `scripts/test-problem-solver-action-home-state.swift`
- Create: `scripts/run-problem-solver-action-home-state-test.sh`
- Modify: `package.json`

- [ ] **Step 1: Write the failing Swift state test**

Cover default `.problemSolver`, chip replacement, whitespace rejection, trimming, duplicate suppression, completion, and stable route identity:

```swift
import Foundation

func require(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() { fputs("FAIL: \(message)\n", stderr); exit(1) }
}

var state = ProblemSolverActionHomeState()
require(state.surface == .problemSolver, "post-onboarding action home must default to problem solver")
state.selectQuickPrompt("我心里很乱")
state.selectQuickPrompt("卡住了")
require(state.draft == "卡住了", "a new chip must replace the prior draft")
state.draft = "   "
require(state.beginSubmission(id: UUID()) == nil, "whitespace-only input must not submit")
state.draft = "  我需要做选择  "
let id = UUID()
let submission = state.beginSubmission(id: id)
require(submission == ProblemSolverSubmission(id: id, text: "我需要做选择"), "submission must be trimmed")
require(state.beginSubmission(id: UUID()) == nil, "routing must suppress duplicate taps")
state.finishSubmission(id: UUID())
require(state.isSubmitting, "a different route acknowledgement must not unlock submit")
state.finishSubmission(id: id)
require(!state.isSubmitting, "completion must unlock submit")
require(InsightInitialEntry.text(id: id, text: "x").id == id, "route identity must remain stable")
print("PASS problem solver action home state")
```

- [ ] **Step 2: Run the state test and verify RED**

Run:

```bash
xcrun swiftc scripts/test-problem-solver-action-home-state.swift -o /tmp/problem-solver-state-test
```

Expected: compile failure because the types do not exist.

- [ ] **Step 3: Implement the minimal state types**

Use these signatures:

```swift
enum ActionHomeSurface: Equatable { case problemSolver, actionRoute }

struct ProblemSolverSubmission: Identifiable, Equatable {
    let id: UUID
    let text: String
}

struct ProblemSolverActionHomeState: Equatable {
    var surface: ActionHomeSurface = .problemSolver
    var draft = ""
    private(set) var isSubmitting = false
    private(set) var activeSubmissionID: UUID?

    mutating func selectQuickPrompt(_ text: String) { draft = text }

    mutating func beginSubmission(id: UUID = UUID()) -> ProblemSolverSubmission? {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isSubmitting else { return nil }
        isSubmitting = true
        activeSubmissionID = id
        return ProblemSolverSubmission(id: id, text: text)
    }

    mutating func finishSubmission(id: UUID) {
        guard activeSubmissionID == id else { return }
        isSubmitting = false
        activeSubmissionID = nil
    }
}

enum InsightInitialEntry: Identifiable, Equatable {
    case text(id: UUID, text: String)
    case voice(id: UUID)

    var id: UUID {
        switch self { case .text(let id, _), .voice(let id): return id }
    }
}
```

- [ ] **Step 4: Add the focused runner and package command**

The shell runner must compile the test with both model files, run it, and remove its temporary binary through a `trap`. Add:

```json
"test:problem-solver-action-home-state": "./scripts/run-problem-solver-action-home-state-test.sh"
```

- [ ] **Step 5: Run the focused test and verify GREEN**

Run `npm run test:problem-solver-action-home-state`.

Expected: `PASS problem solver action home state`.

- [ ] **Step 6: Commit the state slice**

```bash
git add mylifeos/mylifeos/Models/ProblemSolverActionHomeState.swift mylifeos/mylifeos/Models/InsightInitialEntry.swift scripts/test-problem-solver-action-home-state.swift scripts/run-problem-solver-action-home-state-test.sh package.json
git commit -m "feat: define problem solver home state"
```

---

### Task 3: Build the pixel-calibrated landing view

**Files:**

- Create: `app/problem-solver-action-home.test.ts`
- Create: `mylifeos/mylifeos/Views/ProblemSolverActionHomePage.swift`

- [ ] **Step 1: Write the failing view/asset regression**

The Vitest file must assert:

```ts
expect(existsSync("mylifeos/mylifeos/Views/ProblemSolverActionHomePage.swift")).toBe(true);
expect(source).toContain('Image("b6be")');
expect(source).toContain(".scaledToFill()");
expect(source).toContain('Text("把这件事交给我")');
expect(source).toContain('Text("说出你的困扰，我们一起找到解决办法~")');
expect(source).toContain('Text("安全保密 · 仅你可见")');
expect(source).toContain('accessibilityLabel("问题档案，暂未开放")');
expect(source).toContain("ScrollView(.horizontal, showsIndicators: false)");
expect(source).not.toMatch(/AIService|Repository|SwiftData|UserDefaults|@AppStorage/);
```

Use Sharp to assert `b6be` is 852×1847 and the supplied reference file is 853×1844 when it is locally available; the repository test must not depend on the external QQ path existing.

- [ ] **Step 2: Run the view test and verify RED**

Run `npx vitest run app/problem-solver-action-home.test.ts`.

Expected: FAIL because the view file does not exist.

- [ ] **Step 3: Implement the full-screen composition**

`ProblemSolverActionHomePage` must accept:

```swift
@Binding var state: ProblemSolverActionHomeState
let onSubmit: (ProblemSolverSubmission) -> Void
let onStartVoice: () -> Void
```

Use a `GeometryReader`, `scale = proxy.size.width / 426.5`, `Image("b6be").resizable().scaledToFill().frame(width:height:).clipped().ignoresSafeArea()`, and absolute overlays calibrated from the 853×1844 reference. Build real SwiftUI elements for the title block, input card, four chips, microphone, send, and privacy badge. The page must use `TextField(..., axis: .vertical)`, `@FocusState`, `.submitLabel(.send)`, and a single `submit()` helper:

```swift
private func submit() {
    guard let submission = state.beginSubmission() else { return }
    onSubmit(submission)
}
```

The archive button action is an empty closure by design and its accessibility label must say it is unavailable.

- [ ] **Step 4: Implement the shared tab header in the same focused file**

Add `ActionHomeSurfaceSwitcher` with `@Binding var surface`. Both labels must use buttons, the selected item must draw the blue underline, and “问题解决AI” / “行动路径” must have accessibility selected traits.

- [ ] **Step 5: Run the focused regressions**

Run:

```bash
npx vitest run app/problem-solver-action-home.test.ts
npm run test:problem-solver-action-home-state
```

Expected: PASS.

- [ ] **Step 6: Commit the landing view**

```bash
git add app/problem-solver-action-home.test.ts mylifeos/mylifeos/Views/ProblemSolverActionHomePage.swift
git commit -m "feat: add problem solver action home"
```

---

### Task 4: Mount the landing without resetting the expedition route

**Files:**

- Modify: `app/problem-solver-action-home.test.ts`
- Modify: `mylifeos/mylifeos/Views/ActionPageLayout.swift`

- [ ] **Step 1: Add failing source-wiring assertions**

Require `@State private var problemSolverHomeState = ProblemSolverActionHomeState()`, new `onSubmitProblem` / `onStartProblemVoice` callbacks, an always-mounted `expeditionHomeReplicaMount`, landing opacity/hit-testing rules, and one `ActionHomeSurfaceSwitcher`. Assert there is no second `ActionExpeditionHomeReplica.Model` store.

- [ ] **Step 2: Run the focused test and verify RED**

Run `npx vitest run app/problem-solver-action-home.test.ts`.

Expected: FAIL on missing action-shell wiring.

- [ ] **Step 3: Add the two callbacks and state**

Extend `ActionPageContent.init` with optional closures:

```swift
let onSubmitProblem: ((ProblemSolverSubmission) -> Void)?
let onStartProblemVoice: (() -> Void)?
let consumedProblemSubmissionID: UUID?
@State private var problemSolverHomeState = ProblemSolverActionHomeState()
```

Give all three new initializer parameters defaults (`nil`) so the existing preview call remains source-compatible.

- [ ] **Step 4: Keep the route mounted under the landing page**

In the `.main` expedition-home branch, retain `expeditionHomeReplicaMount(...)` in the ZStack for both surfaces. Use opacity and `allowsHitTesting` instead of an outer `if` so local route state survives tab switching. Overlay `ProblemSolverActionHomePage` only while `.problemSolver`, then overlay `ActionHomeSurfaceSwitcher` for both surfaces.

On submit call the callback without mutating tasks. If no callback exists, call `finishSubmission(id: submission.id)` so previews never remain disabled. On voice call only the voice callback.

- [ ] **Step 5: Include landing state in chrome reconciliation**

When `flow == .main && problemSolverHomeState.surface == .problemSolver`, suppress the container backdrop, bottom bar, and companion orb. When `.actionRoute`, restore the existing expedition-home chrome. Re-run reconciliation on surface changes.

- [ ] **Step 6: Run focused and existing action-home regressions**

```bash
npx vitest run app/problem-solver-action-home.test.ts app/action-home-real-device-layout.test.ts app/action-expedition-route-animation.test.ts
```

Expected: PASS.

- [ ] **Step 7: Commit the action-shell slice**

```bash
git add app/problem-solver-action-home.test.ts mylifeos/mylifeos/Views/ActionPageLayout.swift
git commit -m "feat: switch action home surfaces"
```

---

### Task 5: Route text and voice into the existing insight flow exactly once

**Files:**

- Modify: `app/problem-solver-action-home.test.ts`
- Modify: `mylifeos/mylifeos/Views/HomeView.swift`
- Modify: `mylifeos/mylifeos/Views/InsightPageLayout.swift`

- [ ] **Step 1: Add failing route assertions**

Require HomeView to store `pendingInsightInitialEntry`, pass it into `InsightPageContent`, clear only the matching ID, and open `.insight`. Require `InsightPageContent` to call existing `startTextFlow(opening:)`, `fetchOpeningAssistantReply()`, and route voice to `.listening`; forbid a new AI Service call.

- [ ] **Step 2: Run the focused test and verify RED**

Run `npx vitest run app/problem-solver-action-home.test.ts`.

Expected: FAIL on missing one-shot route wiring.

- [ ] **Step 3: Add the HomeView pending entry**

Add:

```swift
@State private var pendingInsightInitialEntry: InsightInitialEntry?
@State private var consumedProblemSubmissionID: UUID?
```

Wire `ActionPageContent` callbacks to set `.text(id:text:)` or `.voice(id:)`, then call `openSecondaryPage(.insight, source: "problem_solver_home")`. Pass `consumedProblemSubmissionID` into `ActionPageContent`. Pass the pending entry and a matching-ID consume closure into `InsightPageContent`.

- [ ] **Step 4: Add the minimum InsightPageContent input boundary**

Add initializer properties:

```swift
let initialEntry: InsightInitialEntry?
let onInitialEntryConsumed: ((UUID) -> Void)?
@State private var consumedInitialEntryIDs: Set<UUID> = []
```

Provide an explicit initializer whose two parameters default to `nil`, preserving the existing preview and any direct `InsightPageContent()` call.

On appear/change, consume an unseen entry once. For text: bind the main vent session, call `startTextFlow(opening: text)`, set `.chat`, acknowledge the ID, and launch `fetchOpeningAssistantReply()`. For voice: set `.listening` and acknowledge the ID. Do not change `CognitionViewModel` or its prompt.

- [ ] **Step 5: Unlock landing submit after handoff**

When `InsightPageContent` acknowledges a matching text entry, HomeView must set `consumedProblemSubmissionID = id` and clear `pendingInsightInitialEntry` only if its ID still matches. `ActionPageContent` observes the consumed ID and calls `problemSolverHomeState.finishSubmission(id: id)`. Voice acknowledgements clear the pending route but do not alter text submission state. Do not clear or mutate the submitted text inside the chat.

- [ ] **Step 6: Run route and conversation regressions**

```bash
npx vitest run app/problem-solver-action-home.test.ts app/my-world-overview-routing.test.ts tests/e2e/conversation-flow.test.ts
```

Expected: PASS.

- [ ] **Step 7: Commit the route slice**

```bash
git add app/problem-solver-action-home.test.ts mylifeos/mylifeos/Views/HomeView.swift mylifeos/mylifeos/Views/InsightPageLayout.swift
git commit -m "feat: hand off action-home problems to insight"
```

---

### Task 6: Show the real status bar only on the landing surface

**Files:**

- Modify: `app/problem-solver-action-home.test.ts`
- Modify: `mylifeos/mylifeos/ContentView.swift`
- Modify: `mylifeos/mylifeos/Views/GamePageContainer.swift`
- Modify: `mylifeos/mylifeos/Views/ActionPageLayout.swift`

- [ ] **Step 1: Add failing status-bar lifecycle assertions**

Require one `Notification.Name.problemSolverStatusBarHiddenChanged`, root/container state defaulting to hidden, receipt of a Bool payload, landing publication of `false`, and route/disappear publication of `true`.

- [ ] **Step 2: Run the focused test and verify RED**

Run `npx vitest run app/problem-solver-action-home.test.ts`.

Expected: FAIL because status visibility is still hard-coded.

- [ ] **Step 3: Make root/container status visibility state-driven**

Replace hard-coded `.statusBarHidden(true)` / `StatusBarHiddenBridge(hidden: true)` at the root and container with a private `@State` Bool initialized to `true`, updated only from the focused notification. Keep every non-landing page hidden by default.

- [ ] **Step 4: Publish visibility from the action surface lifecycle**

Publish `false` only while `.main + .problemSolver`; publish `true` when switching to the action route, entering an action subflow, leaving the action page, or dismissing HomeView. Apply `.preferredColorScheme(.light)` to the landing so system status content is dark over the sky.

- [ ] **Step 5: Run focused regressions**

```bash
npx vitest run app/problem-solver-action-home.test.ts app/world-map-replica-routing.test.ts app/china-mainland-replica-routing.test.ts
```

Expected: PASS, including existing always-hidden immersive pages.

- [ ] **Step 6: Commit the status-bar slice**

```bash
git add app/problem-solver-action-home.test.ts mylifeos/mylifeos/ContentView.swift mylifeos/mylifeos/Views/GamePageContainer.swift mylifeos/mylifeos/Views/ActionPageLayout.swift
git commit -m "fix: scope status bar to problem solver home"
```

---

### Task 7: Build, launch, and calibrate against the reference

**Files:**

- Modify only if evidence requires: `mylifeos/mylifeos/Views/ProblemSolverActionHomePage.swift`
- Create verification output outside the repository: `/tmp/problem-solver-home-actual.png`, `/tmp/problem-solver-home-overlay.png`

- [ ] **Step 1: Build the Debug app**

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug -derivedDataPath /tmp/codex-problem-solver-home-derived CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=YES build
```

Expected: `BUILD SUCCEEDED`.

- [ ] **Step 2: Boot, install, and prepare the simulator**

Use an available portrait iPhone simulator, install `/tmp/codex-problem-solver-home-derived/Build/Products/Debug-iphonesimulator/mylifeos.app`, and set `hasSeenStarterGuideV3=true` for `com.hl.mylifeos.dev` before launch.

- [ ] **Step 3: Capture the cold-start landing screenshot**

Launch `com.hl.mylifeos.dev`, wait for the first stable frame, and run:

```bash
xcrun simctl io booted screenshot /tmp/problem-solver-home-actual.png
```

Expected: the first post-onboarding surface is “问题解决 AI”, not the expedition route.

- [ ] **Step 4: Create and inspect a normalized overlay**

Use Sharp to resize the simulator screenshot to 853×1844, composite it at 50% opacity over the supplied reference, and write `/tmp/problem-solver-home-overlay.png`. Inspect the overlay for background crop, header baseline, mascot/title gap, input-card bounds, chip row, buttons, and privacy badge.

- [ ] **Step 5: Iterate only measured constants**

If a major center or boundary differs by more than 2pt, adjust only the corresponding layout constant in `ProblemSolverActionHomePage.swift`, re-run the focused test, rebuild, and recapture. Do not change routing or business code during visual calibration.

- [ ] **Step 6: Verify keyboard and action-route behavior manually**

Confirm text entry raises the card above the keyboard, chip selection replaces the draft, send opens chat with the exact first message, microphone opens the listening page, archive stays put, and route switching preserves the expedition page state.

- [ ] **Step 7: Commit measured visual corrections**

```bash
git add mylifeos/mylifeos/Views/ProblemSolverActionHomePage.swift
git commit -m "style: calibrate problem solver home"
```

Skip the commit if no source changed.

---

### Task 8: Run the full authorized verification and audit the boundary

**Files:**

- Modify only if verification finds a defect in the CBP-UI-001 allowlist.

- [ ] **Step 1: Run focused checks**

```bash
npx vitest run scripts/check-milestone-gate.test.ts app/problem-solver-action-home.test.ts
npm run test:problem-solver-action-home-state
```

Expected: all PASS.

- [ ] **Step 2: Run the full required regressions**

```bash
npm run test:m6
npm run test:golden-dataset
```

Expected: all PASS and Golden Dataset remains 970/1000 or better.

- [ ] **Step 3: Run a fresh iOS Debug build**

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug -derivedDataPath /tmp/codex-problem-solver-home-final-derived CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=YES build
```

Expected: `BUILD SUCCEEDED`.

- [ ] **Step 4: Re-run the generated gate**

```bash
npm run gate
sed -n '/## Allowed Next Step/,$p' docs/MilestoneDashboard.md
```

Expected: EF0-A2 and CBP-UI-001 remain authorized; M7 remains locked.

- [ ] **Step 5: Audit the exact diff**

```bash
git diff --check
git status --short
git diff --name-only
```

Expected: every implementation change maps to the CBP-UI-001 file map; no `src/core/**`, `rmp-core/**`, Planning, Repository, SwiftData, AI Service, Prompt, or b6be asset bytes changed.

- [ ] **Step 6: Record final evidence in the handoff**

Report exact test counts, build exit status, screenshot paths, any measured visual deviations, and any unrelated pre-existing dirty files that remain. Do not claim completion unless every command above was run fresh and passed.
