# Expedition Rank Detail Entry Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the current-rank chip on the expedition home screen open the existing live `ActionRankDetailPage`.

**Architecture:** Keep `ActionPageLayout` as the single navigation owner and `GameState` as the single rank-data source. Add one intent callback to `ActionExpeditionHomeReplica`, render its existing chip as a button, and connect the callback to the already-present `showActionRankDetailSheet` full-screen cover.

**Tech Stack:** SwiftUI, Swift 5, Vitest source-contract tests, Xcode project compilation

---

## File Map

- Modify `app/action-expedition-route-animation.test.ts`: specify the rank chip button and navigation callback contract.
- Modify `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift`: expose `onOpenRankDetail` and turn the existing chip into an accessible button without changing its visual content.
- Modify `mylifeos/mylifeos/Views/ActionPageLayout.swift`: connect the replica callback to the existing full-screen rank-detail state.

### Task 1: Specify the clickable rank entry

**Files:**
- Modify: `app/action-expedition-route-animation.test.ts`
- Test: `app/action-expedition-route-animation.test.ts`

- [ ] **Step 1: Write the failing source-contract test**

Extend the existing `shows the current rank badge in the expedition home header` test with these assertions:

```ts
expect(routeSource).toContain("let onOpenRankDetail: () -> Void");
expect(routeSource).toContain("Button(action: onOpenRankDetail)");
expect(routeSource).toContain('accessibilityLabel("\u6253\u5f00\u6bb5\u4f4d\u8be6\u60c5\uff0c\u5f53\u524d\u6bb5\u4f4d\uff1a\\(display.title)")');

const mountBody = swiftFunctionBody(
  layoutSource,
  "private func expeditionHomeReplicaMount("
);
expect(mountBody).toContain("onOpenRankDetail:");
expect(mountBody).toContain("showLevelSystemPage = false");
expect(mountBody).toContain("pendingPromotionChallengeAfterRankDetailDismiss = false");
expect(mountBody).toContain("showActionRankDetailSheet = true");
```

- [ ] **Step 2: Run the focused test and verify RED**

Run:

```bash
npx vitest run app/action-expedition-route-animation.test.ts -t "shows the current rank badge"
```

Expected: FAIL because `ActionExpeditionHomeReplica` has no `onOpenRankDetail` callback and `rankBadgeChip` is not a button.

- [ ] **Step 3: Commit the red test**

```bash
git add app/action-expedition-route-animation.test.ts
git commit -m "test: require expedition rank detail entry"
```

### Task 2: Add the rank-chip intent callback

**Files:**
- Modify: `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift`
- Test: `app/action-expedition-route-animation.test.ts`

- [ ] **Step 1: Add the callback to the replica interface**

Add the callback beside the other home navigation intents:

```swift
let onOpenRankDetail: () -> Void
let onOpenActionCard: () -> Void
```

- [ ] **Step 2: Give the existing chip button semantics**

Wrap the unchanged rank chip label in a button:

```swift
private var rankBadgeChip: some View {
    let display = rankDisplay(forRankIndex: model.rankIndex)

    return Button(action: onOpenRankDetail) {
        HStack(spacing: AEHR.pt(4, width: screenWidth)) {
            Image(rankBadgeAsset(forRankIndex: model.rankIndex))
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(width: AEHR.pt(38, width: screenWidth), height: AEHR.pt(38, width: screenWidth))

            Text(display.title)
                .font(.system(size: AEHR.fz(10, width: screenWidth), weight: .black))
                .foregroundStyle(Color.white.opacity(0.94))
                .lineLimit(1)
                .minimumScaleFactor(0.82)
        }
        .padding(.leading, AEHR.pt(3, width: screenWidth))
        .padding(.trailing, AEHR.pt(7, width: screenWidth))
        .padding(.vertical, AEHR.pt(3, width: screenWidth))
        .background(
            Capsule()
                .fill(Color(red: 0.03, green: 0.16, blue: 0.28).opacity(0.72))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
                .shadow(color: .black.opacity(0.22), radius: AEHR.pt(7, width: screenWidth), y: AEHR.pt(3, width: screenWidth))
        )
    }
    .buttonStyle(AEHRPressStyle())
    .accessibilityLabel("\u6253\u5f00\u6bb5\u4f4d\u8be6\u60c5\uff0c\u5f53\u524d\u6bb5\u4f4d\uff1a\(display.title)")
}
```

- [ ] **Step 3: Run the focused test and confirm it still fails only at the mount wiring**

Run:

```bash
npx vitest run app/action-expedition-route-animation.test.ts -t "shows the current rank badge"
```

Expected: FAIL because `ActionPageLayout.expeditionHomeReplicaMount` does not yet pass `onOpenRankDetail`.

### Task 3: Wire the existing full-screen detail page

**Files:**
- Modify: `mylifeos/mylifeos/Views/ActionPageLayout.swift`
- Test: `app/action-expedition-route-animation.test.ts`

- [ ] **Step 1: Connect the callback at the single navigation owner**

Insert this closure in the `ActionExpeditionHomeReplica` initializer before `onOpenActionCard`:

```swift
onOpenRankDetail: {
    showLevelSystemPage = false
    pendingPromotionChallengeAfterRankDetailDismiss = false
    showActionRankDetailSheet = true
},
```

This reuses the existing `fullScreenCover(isPresented: $showActionRankDetailSheet)` and its `ActionRankDetailPage(...).environmentObject(gameState)` content.

- [ ] **Step 2: Run the focused test and verify GREEN**

Run:

```bash
npx vitest run app/action-expedition-route-animation.test.ts -t "shows the current rank badge"
```

Expected: PASS.

- [ ] **Step 3: Run the complete expedition route contract suite**

Run:

```bash
npx vitest run app/action-expedition-route-animation.test.ts
```

Expected: all tests PASS with no warnings or unhandled errors.

- [ ] **Step 4: Commit the implementation**

```bash
git add mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift mylifeos/mylifeos/Views/ActionPageLayout.swift
git commit -m "feat: open rank details from expedition home"
```

### Task 4: Verify integration and regression safety

**Files:**
- Verify: `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift`
- Verify: `mylifeos/mylifeos/Views/ActionPageLayout.swift`
- Test: `app/action-expedition-route-animation.test.ts`

- [ ] **Step 1: Run relevant navigation and home regression tests**

Run:

```bash
npx vitest run app/action-expedition-route-animation.test.ts app/action-open-world-route.test.ts app/my-world-overview-routing.test.ts
```

Expected: all tests PASS.

- [ ] **Step 2: Compile the iOS app target**

Run:

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

Expected: `** BUILD SUCCEEDED **`.

- [ ] **Step 3: Confirm no unrelated files were changed by this implementation**

Run:

```bash
git status --short
git diff --check
```

Expected: no whitespace errors; implementation changes are limited to the test and two SwiftUI files, while pre-existing user changes remain untouched.
