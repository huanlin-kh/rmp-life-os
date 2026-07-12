# My World Island Paging Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a two-page, swipeable island area to the native SwiftUI My World screen, with tappable page dots and a display-only Review/Competition second island.

**Architecture:** Keep the existing screen and fixed progress/navigation layers intact. Add local page selection state to `MyWorldOverviewPage`, place only the island labels inside a page-style `TabView`, and bind a custom two-dot control to the same selection. Reuse the existing background asset and pill styling without adding business navigation.

**Tech Stack:** SwiftUI, Swift, Xcode/iOS Simulator, repository Swift source-verification scripts

---

### Task 1: Add a failing source contract for island paging

**Files:**
- Create: `scripts/test-my-world-island-paging.swift`
- Test: `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift`

- [ ] **Step 1: Write the failing verification script**

```swift
import Foundation

let path = "mylifeos/mylifeos/Views/MyWorldOverviewPage.swift"
let text = try String(contentsOfFile: path, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let requiredSnippets = [
    "@State private var selectedIsland = 0",
    "TabView(selection: $selectedIsland)",
    ".tabViewStyle(.page(indexDisplayMode: .never))",
    "islandPageDots(scale: s)",
    "displayModulePill(icon: \"\ud83d\udcdd\", title: \"复盘\"",
    "displayModulePill(icon: \"⚔️\", title: \"竞技\"",
]

for snippet in requiredSnippets where !text.contains(snippet) {
    fail("missing island paging snippet: \(snippet)")
}

print("PASS my world island paging")
```

- [ ] **Step 2: Run the script and verify RED**

Run: `swift scripts/test-my-world-island-paging.swift`

Expected: `FAIL: missing island paging snippet: @State private var selectedIsland = 0`

- [ ] **Step 3: Commit the failing contract**

```bash
git add scripts/test-my-world-island-paging.swift
git commit -m "test: define my world island paging contract"
```

### Task 2: Implement the two island pages

**Files:**
- Modify: `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift:192-370`
- Test: `scripts/test-my-world-island-paging.swift`

- [ ] **Step 1: Add page state**

Add alongside the existing presentation state:

```swift
@State private var selectedIsland = 0
```

- [ ] **Step 2: Replace the four inline module pills with a page container**

In the offset `Group` inside `worldContent`, retain the header chrome and replace only the four island pill calls with:

```swift
islandPager(scale: s)
    .frame(width: MyWorldUI.refW * s, height: 390 * s)
    .position(x: 215 * s, y: 300 * s)
```

Place the dots after the offset `Group`, so they use the same fixed canvas coordinates as the progress cards and remain above the first card:

```swift
islandPageDots(scale: s)
    .position(x: 215 * s, y: 590 * s)
```

The pager implementation must keep the first island's existing coordinates and use a second page with only Review and Competition:

```swift
private func islandPager(scale s: CGFloat) -> some View {
    TabView(selection: $selectedIsland) {
        ZStack {
            modulePill(icon: "\ud83d\uddfa️", title: "蓝图", subtitle: "规划你的未来", scale: s, action: { onOpenSecondaryPage(.blueprint) })
                .position(x: 279 * s, y: 88 * s)
            modulePill(icon: "❤️", title: "认知", subtitle: "升级你的思维", scale: s, action: { onOpenSecondaryPage(.insight) })
                .position(x: 115 * s, y: 181 * s)
            modulePill(icon: "\ud83c\udfc6", title: "荣耀", subtitle: "见证你的成长", scale: s, action: { onOpenSecondaryPage(.honor) })
                .position(x: 349 * s, y: 227 * s)
            modulePill(icon: "\ud83c\udfe0", title: "小屋基地", subtitle: "打造你的家园", scale: s, width: 118, action: { onOpenSecondaryPage(.base) })
                .position(x: 215 * s, y: 302 * s)
        }
        .tag(0)

        ZStack {
            displayModulePill(icon: "\ud83d\udcdd", title: "复盘", subtitle: "回顾你的进步", scale: s)
                .position(x: 130 * s, y: 190 * s)
            displayModulePill(icon: "⚔️", title: "竞技", subtitle: "挑战你的极限", scale: s)
                .position(x: 300 * s, y: 190 * s)
        }
        .tag(1)
    }
    .tabViewStyle(.page(indexDisplayMode: .never))
}
```

- [ ] **Step 3: Add display-only pill and custom dot helpers**

Reuse the existing visual structure without wrapping the second-island labels in `Button`:

```swift
private func displayModulePill(icon: String, title: String, subtitle: String, scale s: CGFloat) -> some View {
    modulePillContent(icon: icon, title: title, subtitle: subtitle, scale: s, width: 118)
}

private func islandPageDots(scale s: CGFloat) -> some View {
    HStack(spacing: 8 * s) {
        ForEach(0..<2, id: \.self) { index in
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { selectedIsland = index }
            } label: {
                Circle()
                    .fill(index == selectedIsland ? MyWorldUI.blue : Color.white.opacity(0.65))
                    .frame(width: 8 * s, height: 8 * s)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("第 \(index + 1) 座岛")
        }
    }
}
```

Extract the existing `modulePill` label body into `modulePillContent(...)` and have the original `Button` wrap that helper, preserving all four callbacks.

- [ ] **Step 4: Run the source contract and verify GREEN**

Run: `swift scripts/test-my-world-island-paging.swift`

Expected: `PASS my world island paging`

- [ ] **Step 5: Commit the implementation**

```bash
git add mylifeos/mylifeos/Views/MyWorldOverviewPage.swift scripts/test-my-world-island-paging.swift
git commit -m "feat: add paged islands to my world"
```

### Task 3: Build and visually verify the native app

**Files:**
- Verify: `mylifeos/mylifeos.xcodeproj`
- Verify: `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift`

- [ ] **Step 1: Build the Xcode scheme with isolated DerivedData**

Run:

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/mylifeos-island-paging-derived build CODE_SIGNING_ALLOWED=NO
```

Expected: `** BUILD SUCCEEDED **`

- [ ] **Step 2: Run both focused regression scripts**

Run:

```bash
swift scripts/test-my-world-island-paging.swift
swift scripts/test-action-expedition-today-plan-progress.swift
```

Expected: both scripts print `PASS`.

- [ ] **Step 3: Inspect the final diff**

Run: `git diff --check && git diff -- mylifeos/mylifeos/Views/MyWorldOverviewPage.swift scripts/test-my-world-island-paging.swift`

Expected: no whitespace errors; changes are limited to the island pager, display pills, dots, and focused test.
