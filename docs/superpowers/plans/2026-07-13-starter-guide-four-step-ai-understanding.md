# Starter Guide Four-Step AI Understanding Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the goal-entry CTA run the existing AI pipeline in place and navigate directly from step 2/4 to the existing growth-path confirmation screen marked step 3/4.

**Architecture:** Keep `StarterGuidePage` as the sole flow owner. Replace the visible transition to `generatingStepPage` with an in-place submit state that starts Goal Decomposer, automatically chains route publication after decomposition, and only presents the confirmation view after persisted data is valid. Reuse `GoalDecompositionViewState` for busy, retry, and stale-request protection; do not modify frozen RMP engines or prompts.

**Tech Stack:** SwiftUI, Swift Concurrency, Vitest source-contract tests, Xcode/iOS Simulator build

---

### Task 1: Lock the four-step UI and transition contract

**Files:**
- Create: `app/starter-guide-four-step-ai-understanding.test.ts`
- Modify: `app/starter-guide-goal-ui-contract.test.ts`

- [ ] **Step 1: Write the failing contract tests**

Create tests that extract Swift function bodies and assert:

```ts
expect(starterSource).toContain('Text("第 2 步 / 共 4 步")');
expect(starterSource).toContain('Text("AI理解目标")');
expect(confirmationSource).toContain('Text("第 3 步 / 共 4 步")');

const submitBody = swiftFunctionBody(starterSource, "private func understandGoal()");
expect(submitBody).toContain("startGoalDecomposition()");
expect(submitBody).not.toContain("currentStep = 3");

const decompositionBody = swiftFunctionBody(
  starterSource,
  "private func generateGoalDecomposition(",
);
expect(decompositionBody.indexOf("goalDecompositionState = .succeeded(decomposition)"))
  .toBeLessThan(decompositionBody.indexOf("generatePathPlanningMap()"));
```

Update the existing goal UI contract from `生成我的远征路线` to `AI理解目标`.

- [ ] **Step 2: Run the focused tests and verify RED**

Run:

```bash
npx vitest run app/starter-guide-four-step-ai-understanding.test.ts app/starter-guide-goal-ui-contract.test.ts
```

Expected: FAIL because the new step labels, CTA, `understandGoal()` action, and automatic AI chaining are absent.

- [ ] **Step 3: Keep the failing tests unchanged for implementation**

Do not weaken string or function-flow assertions after confirming the expected failure.

### Task 2: Run AI understanding in place on step 2

**Files:**
- Modify: `mylifeos/mylifeos/Views/StarterGuidePage.swift`
- Test: `app/starter-guide-four-step-ai-understanding.test.ts`
- Test: `app/starter-guide-goal-decomposer-flow.test.ts`
- Test: `app/starter-guide-growth-path-compressor.test.ts`

- [ ] **Step 1: Add the in-place submit entry**

Replace the old visible navigation action with one entry that guards invalid or busy submissions and retries the correct failed stage:

```swift
private func understandGoal() {
    guard canGenerateRoute, !goalUnderstandingIsBusy else { return }
    switch goalDecompositionState {
    case .routeFailed:
        generatePathPlanningMap()
    case .idle, .failed:
        startGoalDecomposition()
    case .loading, .succeeded, .generatingRoute:
        break
    }
}
```

The normal submit entry must not assign `currentStep = 3`.

- [ ] **Step 2: Chain the two existing AI stages automatically**

After the successful decomposition state assignment, call the existing route entry:

```swift
goalDecompositionState = .succeeded(decomposition)
generatePathPlanningMap()
```

This preserves persistence, compressor validation, fallback route levels, request IDs, and `presentGrowthPathConfirmation` as the only transition to the confirmation page.

- [ ] **Step 3: Expose busy and retry state on the step-2 CTA**

Add computed state derived from `GoalDecompositionViewState`:

```swift
private var goalUnderstandingIsBusy: Bool {
    switch goalDecompositionState {
    case .loading, .generatingRoute: true
    case .idle, .succeeded, .failed, .routeFailed: false
    }
}

private var goalUnderstandingButtonTitle: String {
    switch goalDecompositionState {
    case .loading, .generatingRoute: "AI正在理解目标..."
    case .failed, .routeFailed: "重新理解目标"
    case .idle, .succeeded: "AI理解目标"
    }
}
```

Render a `ProgressView` while busy, disable the CTA for empty input or busy work, and display the existing failure message above the CTA in a compact single line.

- [ ] **Step 4: Keep request cancellation closed**

Call `cancelGoalGenerationRequests()` before navigating back to direction selection. Keep the existing cancellation in the skip path. Do not cancel the successful publish before `presentGrowthPathConfirmation` completes.

- [ ] **Step 5: Run focused flow tests and verify GREEN**

Run:

```bash
npx vitest run \
  app/starter-guide-four-step-ai-understanding.test.ts \
  app/starter-guide-goal-ui-contract.test.ts \
  app/starter-guide-goal-decomposer-flow.test.ts \
  app/starter-guide-growth-path-compressor.test.ts \
  app/starter-guide-route-generation-latency.test.ts
```

Expected: all tests PASS.

### Task 3: Mark the confirmation screen as step 3/4

**Files:**
- Modify: `mylifeos/mylifeos/Views/StarterGuideGrowthPathConfirmationView.swift`
- Test: `app/starter-guide-four-step-ai-understanding.test.ts`
- Test: `app/starter-guide-growth-path-confirmation.test.ts`

- [ ] **Step 1: Add a compact step pill to the title row**

Keep the existing title and subtitle, and place this compact pill at the top trailing edge:

```swift
Text("第 3 步 / 共 4 步")
    .font(.system(size: 11 * s, weight: .black))
    .foregroundStyle(.white)
    .padding(.horizontal, 10 * s)
    .frame(height: 30 * s)
    .background(Capsule().fill(Color.white.opacity(0.16)))
```

Do not remove or reorder the goal card, compressed growth-path card, next-step card, positioning CTA, or estimated-question footer.

- [ ] **Step 2: Run confirmation tests and verify GREEN**

Run:

```bash
npx vitest run app/starter-guide-four-step-ai-understanding.test.ts app/starter-guide-growth-path-confirmation.test.ts
```

Expected: both test files PASS.

### Task 4: Regression and Xcode verification

**Files:**
- Verify: `mylifeos/mylifeos/Views/StarterGuidePage.swift`
- Verify: `mylifeos/mylifeos/Views/StarterGuideGrowthPathConfirmationView.swift`

- [ ] **Step 1: Run every starter-guide contract test**

Run:

```bash
npx vitest run app/starter-guide-*.test.ts
```

Expected: all starter-guide tests PASS.

- [ ] **Step 2: Check formatting and unintended edits**

Run:

```bash
git diff --check -- \
  app/starter-guide-four-step-ai-understanding.test.ts \
  app/starter-guide-goal-ui-contract.test.ts \
  mylifeos/mylifeos/Views/StarterGuidePage.swift \
  mylifeos/mylifeos/Views/StarterGuideGrowthPathConfirmationView.swift
```

Expected: no output.

- [ ] **Step 3: Build the iOS app**

Run:

```bash
xcodebuild \
  -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/mylifeos-four-step-ai-understanding-derived \
  build CODE_SIGNING_ALLOWED=NO
```

Expected: `** BUILD SUCCEEDED **`.

- [ ] **Step 4: Review only scoped changes**

Run:

```bash
git diff -- \
  app/starter-guide-four-step-ai-understanding.test.ts \
  app/starter-guide-goal-ui-contract.test.ts \
  mylifeos/mylifeos/Views/StarterGuidePage.swift \
  mylifeos/mylifeos/Views/StarterGuideGrowthPathConfirmationView.swift
```

Expected: only the approved four-step flow, in-place busy/retry behavior, and step pill changes are present.
