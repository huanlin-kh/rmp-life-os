# 人生记录库 8f82 顶部横幅实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 将人生记录库顶部替换为素材 `8f82`，移除重复文本绘制，并保留返回与新建记录交互。

**Architecture:** 继续由 `MyWorldLifeRecordPage` 管理当前页面状态，仅替换顶部背景图层。素材承担标题、副标题和加号的视觉呈现，SwiftUI 保留透明加号热区并新增可见的黑色返回按钮。

**Tech Stack:** SwiftUI, XCTest-compatible iOS simulator build, Vitest source regression tests

---

## File Structure

- Modify: `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift` — 替换顶部素材，删除重复标题，保留加号热区，增加返回按钮。
- Modify: `app/my-world-life-track-route.test.ts` — 覆盖素材、文本去重和两个顶部交互。

### Task 1: 为 8f82 横幅和交互编写失败测试

**Files:**
- Modify: `app/my-world-life-track-route.test.ts:135-170`
- Test: `app/my-world-life-track-route.test.ts`

- [ ] **Step 1: Replace the old header assertions with a focused regression test**

Add this source slice beside the existing `recordPageSource` declaration:

```ts
const recordLibraryPlusSource =
  recordPageSource.match(/private func recordLibraryTopRightPlusButton[\s\S]*?private func recordTypeSheet/)?.[0] ?? "";
```

Then replace the old header assertions with:

```ts
it("uses the 8f82 record-library banner without duplicate header copy", () => {
  expect(recordPageSource).toContain('Image("8f82")');
  expect(recordPageSource).not.toContain('Image("3b0")');
  expect(recordPageSource).not.toContain("recordLibraryHeader(scale: s)");
  expect(recordPageSource).not.toContain("private func recordLibraryHeader");
  expect(recordPageSource).not.toContain('Text("\u4eba\u751f\u8bb0\u5f55\u5e93")');
  expect(recordPageSource).not.toContain('Text("\u8bb0\u5f55\u6bcf\u4e00\u4e2a\u77ac\u95f4\uff0c\u89c1\u8bc1\u6210\u957f\u7684\u8db3\u8ff9")');
});

it("keeps the 8f82 banner controls interactive without redrawing its plus icon", () => {
  expect(recordPageSource).toContain("recordLibraryBackButton(scale: s, action: onBack)");
  expect(recordPageSource).toContain('Image(systemName: "chevron.left")');
  expect(recordPageSource).toContain(".foregroundStyle(Color.black)");
  expect(recordLibraryPlusSource).toContain("Button(action: { showRecordTypeSheet = true })");
  expect(recordLibraryPlusSource).toContain("Color.clear");
  expect(recordLibraryPlusSource).not.toContain('Image(systemName: "plus")');
});
```

- [ ] **Step 2: Run the focused test and verify RED**

Run:

```bash
npx vitest run app/my-world-life-track-route.test.ts
```

Expected: FAIL because the page still uses `Image("3b0")`, still draws `recordLibraryHeader`, has no `recordLibraryBackButton`, and still renders a second plus icon.

- [ ] **Step 3: Commit the failing regression test**

```bash
git add app/my-world-life-track-route.test.ts
git commit -m "test: cover record library 8f82 banner"
```

### Task 2: 替换横幅并保留顶部交互

**Files:**
- Modify: `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift:1448-1567`
- Test: `app/my-world-life-track-route.test.ts`

- [ ] **Step 1: Remove the duplicate header call and overlay a real back control**

Inside the `if !showRecordTimelinePage && !showLifeArchivePage` block, place the back button before the plus hit target:

```swift
recordLibraryBackButton(scale: s, action: onBack)
    .position(
        x: max(54 * s, geo.safeAreaInsets.leading + 36 * s),
        y: max(94 * s, geo.safeAreaInsets.top + 72 * s)
    )
    .zIndex(70)
    .allowsHitTesting(true)

recordLibraryTopRightPlusButton(scale: s)
    .position(
        x: w - max(72 * s, geo.safeAreaInsets.trailing + 58 * s),
        y: max(94 * s, geo.safeAreaInsets.top + 72 * s)
    )
    .zIndex(70)
    .allowsHitTesting(true)
```

Delete this line from the scroll-content ZStack:

```swift
recordLibraryHeader(scale: s)
```

- [ ] **Step 2: Replace the background asset and delete the duplicate header helper**

Change the image in `recordLibraryBackground`:

```swift
Image("8f82")
    .renderingMode(.original)
    .resizable()
    .scaledToFill()
    .frame(width: 853 * s, height: 284 * s)
    .clipped()
```

Delete the complete `recordLibraryHeader(scale:)` helper because its title, leaf, and subtitle are already present in `8f82`.

- [ ] **Step 3: Add the black back button and make the plus button a transparent hit target**

```swift
private func recordLibraryBackButton(scale s: CGFloat, action: @escaping () -> Void) -> some View {
    Button(action: action) {
        Image(systemName: "chevron.left")
            .font(.system(size: 34 * s, weight: .bold))
            .foregroundStyle(Color.black)
            .frame(width: max(72 * s, 44), height: max(72 * s, 44))
            .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
}

private func recordLibraryTopRightPlusButton(scale s: CGFloat) -> some View {
    Button(action: { showRecordTypeSheet = true }) {
        Color.clear
            .frame(width: max(101 * s, 44), height: max(101 * s, 44))
            .contentShape(Circle())
    }
    .buttonStyle(.plain)
}
```

- [ ] **Step 4: Run the focused test and verify GREEN**

Run:

```bash
npx vitest run app/my-world-life-track-route.test.ts
```

Expected: PASS with all assertions in `app/my-world-life-track-route.test.ts` green.

- [ ] **Step 5: Commit the implementation**

```bash
git add mylifeos/mylifeos/Views/MyWorldOverviewPage.swift
git commit -m "feat: use 8f82 record library banner"
```

### Task 3: 验证相关回归和 iOS 构建

**Files:**
- Verify: `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift`
- Verify: `app/my-world-life-track-route.test.ts`

- [ ] **Step 1: Run the related source regression suites**

Run:

```bash
npx vitest run app/my-world-life-track-route.test.ts app/archive-sediment-single-screen.test.ts
```

Expected: both test files PASS with no failed assertions.

- [ ] **Step 2: Build the iOS target for the simulator**

Run:

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

Expected: command exits with status 0 and ends with `** BUILD SUCCEEDED **`.

- [ ] **Step 3: Inspect the final diff for scope**

Run:

```bash
git diff --check
git diff -- mylifeos/mylifeos/Views/MyWorldOverviewPage.swift app/my-world-life-track-route.test.ts
```

Expected: no whitespace errors; every production change belongs to the banner replacement, duplicate-copy removal, back button, or plus hit target.
