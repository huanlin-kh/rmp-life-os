# Starter Guide Growth Path Background Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the step 3/4 growth-path confirmation background with asset `5aa` and remove its dark blue overlay without changing page content or interaction.

**Architecture:** Keep the existing `StarterGuideGrowthPathConfirmationView` composition and sizing. Make one surgical change inside `growthPathBackground`: render `Image("5aa")` with the existing full-screen aspect-fill pipeline and remove the `LinearGradient` layer.

**Tech Stack:** SwiftUI, Xcode iOS Simulator build, Vitest source-contract tests

---

### Task 1: Lock the background contract

**Files:**
- Modify: `app/starter-guide-growth-path-confirmation.test.ts`
- Test: `app/starter-guide-growth-path-confirmation.test.ts`

- [ ] **Step 1: Update the background regression test**

Replace the existing `Image("0c9f")` assertion with a function-body assertion that checks the selected asset and forbids the overlay:

```ts
const backgroundBody = swiftFunctionBody(
  viewSource,
  "private func growthPathBackground(",
);
expect(backgroundBody).toContain('Image("5aa")');
expect(backgroundBody).toContain(".scaledToFill()");
expect(backgroundBody).not.toContain("LinearGradient(");
expect(backgroundBody).not.toContain('Image("0c9f")');
```

- [ ] **Step 2: Run the focused test and verify red state**

Run:

```bash
npx vitest run app/starter-guide-growth-path-confirmation.test.ts
```

Expected: FAIL because the view still references `Image("0c9f")` and contains `LinearGradient`.

- [ ] **Step 3: Commit the test contract together with implementation in Task 2**

Do not create a red-test-only commit. Keep this test change unstaged until the minimal SwiftUI edit passes.

### Task 2: Replace the SwiftUI background

**Files:**
- Modify: `mylifeos/mylifeos/Views/StarterGuideGrowthPathConfirmationView.swift:60-81`
- Test: `app/starter-guide-growth-path-confirmation.test.ts`

- [ ] **Step 1: Implement the minimal background function**

Replace `growthPathBackground` with:

```swift
private func growthPathBackground(width: CGFloat, height: CGFloat) -> some View {
    Image("5aa")
        .resizable()
        .scaledToFill()
        .frame(width: width, height: height)
        .clipped()
        .ignoresSafeArea()
}
```

- [ ] **Step 2: Run the focused test and verify green state**

Run:

```bash
npx vitest run app/starter-guide-growth-path-confirmation.test.ts
```

Expected: the test file passes with zero failures.

- [ ] **Step 3: Run all starter-guide regression tests**

Run:

```bash
files=($(rg --files app | rg '/starter-guide-.*\\.test\\.ts$')); npx vitest run $files
```

Expected: all starter-guide test files pass with zero failures.

- [ ] **Step 4: Build the Xcode project**

Run:

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -destination 'platform=iOS Simulator,id=039AE157-DDFA-4989-8BB8-F415F51250C7' -derivedDataPath tmp/DerivedData-starter-background build CODE_SIGNING_ALLOWED=NO -quiet
```

Expected: exit code 0. Existing unrelated compiler warnings are permitted.

- [ ] **Step 5: Install the verified simulator build**

Run:

```bash
xcrun simctl install 039AE157-DDFA-4989-8BB8-F415F51250C7 tmp/DerivedData-starter-background/Build/Products/Debug-iphonesimulator/mylifeos.app
```

Expected: exit code 0.

- [ ] **Step 6: Commit the surgical change**

```bash
git add app/starter-guide-growth-path-confirmation.test.ts mylifeos/mylifeos/Views/StarterGuideGrowthPathConfirmationView.swift
git commit -m "feat: replace starter growth path background"
```
