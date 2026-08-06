# 行动路径顶部 HUD 避让与渐变修复 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 让行动路径页顶部页签、用户信息、今日计划和右侧工具互不遮挡，并让深蓝遮罩自然过渡到天空背景。

**Architecture:** 在 `ActionExpeditionHomeReplica` 内保留现有安全区基准，新增一个只服务顶部 HUD 的 56pt 页签避让量，并让问候区、今日计划及右侧工具共同使用该基准。顶部遮罩改用带明确 stops 的 330pt 深海军蓝渐变，路径人物、晶石节点和底部区域不参与偏移。

**Tech Stack:** SwiftUI、Vitest 源码契约测试、Xcode iOS Debug Build

---

### Task 1: 锁定顶部 HUD 避让与渐变契约

**Files:**
- Modify: `app/action-expedition-route-animation.test.ts`
- Test: `app/action-expedition-route-animation.test.ts`

- [ ] **Step 1: 写入失败测试**

在 `describe("expedition route completion animation", ...)` 中加入：

```ts
it("keeps the expedition HUD below the problem-solver surface switcher", () => {
  expect(routeSource).toContain("private var surfaceSwitcherClearance: CGFloat");
  expect(routeSource).toContain("AEHR.sp(56, width: screenWidth)");
  expect(routeSource).toContain("private var topHUDContentInset: CGFloat");
  expect(routeSource).toContain("topContentInset + surfaceSwitcherClearance");
  expect(routeSource).toContain(".padding(.top, topHUDContentInset)");
  expect(routeSource).toContain("topHUDContentInset + topHeaderBlockHeight");
  expect(routeSource).toContain("y: topHUDContentInset + AEHR.sp(118, width: screenWidth)");
});

it("fades the top navy overlay smoothly into the island sky", () => {
  expect(routeSource).toContain("Gradient(stops:");
  expect(routeSource).toContain("location: 0.00");
  expect(routeSource).toContain("location: 0.36");
  expect(routeSource).toContain("location: 0.72");
  expect(routeSource).toContain("location: 1.00");
  expect(routeSource).toContain("AEHR.sp(330, width: screenWidth) + safeAreaTop");
});
```

- [ ] **Step 2: 运行测试并确认按预期失败**

Run: `npx vitest run app/action-expedition-route-animation.test.ts`

Expected: FAIL，提示缺少 `surfaceSwitcherClearance` 或新的 `Gradient(stops:)`。

### Task 2: 实施统一下移和自然渐变

**Files:**
- Modify: `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift`
- Test: `app/action-expedition-route-animation.test.ts`

- [ ] **Step 1: 新增顶部 HUD 专用基准**

在 `topContentInset` 后加入：

```swift
private var surfaceSwitcherClearance: CGFloat {
    AEHR.sp(56, width: screenWidth)
}

private var topHUDContentInset: CGFloat {
    topContentInset + surfaceSwitcherClearance
}
```

- [ ] **Step 2: 让顶部 HUD 统一使用新基准**

将问候区的顶部 padding、今日计划的顶部 padding、右侧工具的 y 位置分别改为：

```swift
.padding(.top, topHUDContentInset)

.padding(.top, topHUDContentInset + topHeaderBlockHeight + AEHR.sp(8, width: screenWidth))

y: topHUDContentInset + AEHR.sp(118, width: screenWidth)
```

路径人物、晶石位置、飞行动画目标和底部卡片继续使用原有坐标，不改为 `topHUDContentInset`。

- [ ] **Step 3: 替换顶部遮罩渐变**

将顶部 `LinearGradient(colors:)` 改为：

```swift
LinearGradient(
    gradient: Gradient(stops: [
        .init(color: Color(red: 0.005, green: 0.055, blue: 0.12).opacity(0.92), location: 0.00),
        .init(color: Color(red: 0.01, green: 0.09, blue: 0.19).opacity(0.78), location: 0.36),
        .init(color: Color(red: 0.01, green: 0.14, blue: 0.28).opacity(0.38), location: 0.72),
        .init(color: Color.clear, location: 1.00),
    ]),
    startPoint: .top,
    endPoint: .bottom
)
.frame(height: AEHR.sp(330, width: screenWidth) + safeAreaTop)
```

- [ ] **Step 4: 运行定向测试**

Run: `npx vitest run app/action-expedition-route-animation.test.ts`

Expected: PASS。

### Task 3: 完整验证

**Files:**
- Verify: `app/action-expedition-route-animation.test.ts`
- Verify: `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift`

- [ ] **Step 1: 运行全仓测试**

Run: `npx vitest run`

Expected: 0 failed tests。

- [ ] **Step 2: 运行 iOS Debug Build**

Run:

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -sdk iphonesimulator \
  -configuration Debug \
  -derivedDataPath /tmp/codex-action-route-top-hud-derived \
  CODE_SIGNING_ALLOWED=NO \
  ONLY_ACTIVE_ARCH=YES \
  build
```

Expected: `** BUILD SUCCEEDED **`。

- [ ] **Step 3: 检查差异范围**

Run:

```bash
git diff --check -- \
  app/action-expedition-route-animation.test.ts \
  mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift
```

Expected: 无输出且退出码为 0。
