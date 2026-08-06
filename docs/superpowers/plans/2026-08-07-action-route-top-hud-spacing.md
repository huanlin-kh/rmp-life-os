# 行动路径顶部页签与渐变修复 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 让行动路径顶部页签符合参考图：选中项纯白并显示 `✨`，未选中项为半透明白色，移除“问题档案”，同时缩短并柔化顶部深蓝渐变。

**Architecture:** 保留 `ActionHomeSurfaceSwitcher` 作为问题解决首页与行动路径的唯一切换入口，仅让页签外观由当前 `ActionHomeSurface` 派生；删除无业务接线的档案占位按钮。行动路径背景继续由 `darkGradientBands` 负责，仅调整顶部遮罩的 stops 和高度，现有 HUD 避让距离与业务状态不变。

**Tech Stack:** SwiftUI、Vitest 源码契约测试、Xcode iOS Debug Build

---

### Task 1: 锁定页签选择态与档案移除契约

**Files:**
- Modify: `app/problem-solver-action-home.test.ts`
- Test: `app/problem-solver-action-home.test.ts`

- [ ] **Step 1: 将旧档案占位断言改为新页签契约**

在 `describe("problem solver action home", ...)` 中加入独立测试：

```ts
it("styles the selected surface in white with a sparkle and removes the archive placeholder", () => {
  const source = readFileSync(viewPath, "utf8");

  expect(source).toContain("let isSelected = surface == target");
  expect(source).toContain("if isSelected");
  expect(source).toContain('Text("✨")');
  expect(source).toContain("Color.white.opacity(isSelected ? 1 : 0.65)");
  expect(source).not.toContain('Text("问题档案")');
  expect(source).not.toContain('Image(systemName: "clock.arrow.circlepath")');
  expect(source).not.toContain('accessibilityLabel("问题档案，暂未开放")');
});
```

同时从 `uses the supplied clean background and real controls` 删除旧的“问题档案”存在性断言。

- [ ] **Step 2: 运行测试并确认按预期失败**

Run: `npx vitest run app/problem-solver-action-home.test.ts`

Expected: FAIL，提示缺少动态 `isSelected` / 白色透明度样式，且源码仍包含“问题档案”。

### Task 2: 实施动态页签外观并移除问题档案

**Files:**
- Modify: `mylifeos/mylifeos/Views/ProblemSolverActionHomePage.swift`
- Test: `app/problem-solver-action-home.test.ts`

- [ ] **Step 1: 移除固定 sparkle 参数与档案按钮**

将两个页签调用改为：

```swift
tabButton(title: "问题解决AI", target: .problemSolver)
Rectangle()
    .fill(Color.white.opacity(0.28))
    .frame(width: 1, height: 17 * scale)
    .padding(.horizontal, 16 * scale)
tabButton(title: "行动路径", target: .actionRoute)
Spacer(minLength: 8 * scale)
```

删除“问题档案”的 `Button`、时钟图标、文字和无障碍标签。

- [ ] **Step 2: 让文字、sparkle 和下划线由选择态派生**

将页签方法改为：

```swift
private func tabButton(title: String, target: ActionHomeSurface) -> some View {
    let isSelected = surface == target

    return Button {
        onSelect(target)
    } label: {
        VStack(spacing: 7 * scale) {
            HStack(spacing: 2 * scale) {
                Text(title)
                    .font(.system(size: 17 * scale, weight: isSelected ? .bold : .semibold))
                if isSelected {
                    Text("✨")
                        .font(.system(size: 11 * scale))
                        .offset(y: -7 * scale)
                }
            }
            .foregroundStyle(Color.white.opacity(isSelected ? 1 : 0.65))

            Capsule()
                .fill(Color(red: 0.05, green: 0.34, blue: 0.94))
                .frame(width: isSelected ? 34 * scale : 0, height: 2.5 * scale)
                .shadow(color: .white.opacity(0.9), radius: 4 * scale)
        }
        .frame(minHeight: 44 * scale)
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(isSelected ? .isSelected : [])
}
```

- [ ] **Step 3: 运行页签定向测试**

Run: `npx vitest run app/problem-solver-action-home.test.ts`

Expected: PASS。

### Task 3: 锁定并实施更短、更自然的顶部渐变

**Files:**
- Modify: `app/action-expedition-route-animation.test.ts`
- Modify: `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift`
- Test: `app/action-expedition-route-animation.test.ts`

- [ ] **Step 1: 先将渐变契约改为新参数**

将顶部渐变测试更新为：

```ts
it("fades the compact top navy overlay smoothly into the island sky", () => {
  expect(routeSource).toContain("Gradient(stops:");
  expect(routeSource).toContain("opacity(0.72), location: 0.00");
  expect(routeSource).toContain("opacity(0.48), location: 0.32");
  expect(routeSource).toContain("opacity(0.18), location: 0.68");
  expect(routeSource).toContain("Color.clear, location: 1.00");
  expect(routeSource).toContain("AEHR.sp(230, width: screenWidth) + safeAreaTop");
  expect(routeSource).not.toContain("AEHR.sp(330, width: screenWidth) + safeAreaTop");
});
```

- [ ] **Step 2: 运行测试并确认按预期失败**

Run: `npx vitest run app/action-expedition-route-animation.test.ts`

Expected: FAIL，源码仍使用 330pt 和旧透明度。

- [ ] **Step 3: 替换顶部渐变参数**

将 `darkGradientBands` 顶部渐变改为：

```swift
LinearGradient(
    gradient: Gradient(stops: [
        .init(color: Color(red: 0.005, green: 0.055, blue: 0.12).opacity(0.72), location: 0.00),
        .init(color: Color(red: 0.01, green: 0.09, blue: 0.19).opacity(0.48), location: 0.32),
        .init(color: Color(red: 0.01, green: 0.14, blue: 0.28).opacity(0.18), location: 0.68),
        .init(color: Color.clear, location: 1.00),
    ]),
    startPoint: .top,
    endPoint: .bottom
)
.frame(height: AEHR.sp(230, width: screenWidth) + safeAreaTop)
```

- [ ] **Step 4: 运行渐变定向测试**

Run: `npx vitest run app/action-expedition-route-animation.test.ts`

Expected: PASS。

### Task 4: 完整验证与范围检查

**Files:**
- Verify: `app/problem-solver-action-home.test.ts`
- Verify: `app/action-expedition-route-animation.test.ts`
- Verify: `mylifeos/mylifeos/Views/ProblemSolverActionHomePage.swift`
- Verify: `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift`

- [ ] **Step 1: 运行两组定向测试**

Run: `npx vitest run app/problem-solver-action-home.test.ts app/action-expedition-route-animation.test.ts`

Expected: 两个测试文件全部 PASS。

- [ ] **Step 2: 运行全仓测试**

Run: `npx vitest run`

Expected: 0 failed tests。

- [ ] **Step 3: 运行 iOS Debug Build**

Run:

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -sdk iphonesimulator \
  -configuration Debug \
  -derivedDataPath /tmp/codex-action-route-top-nav-derived \
  CODE_SIGNING_ALLOWED=NO \
  ONLY_ACTIVE_ARCH=YES \
  build
```

Expected: `** BUILD SUCCEEDED **`。

- [ ] **Step 4: 检查差异范围**

Run:

```bash
git diff --check -- \
  app/problem-solver-action-home.test.ts \
  app/action-expedition-route-animation.test.ts \
  mylifeos/mylifeos/Views/ProblemSolverActionHomePage.swift \
  mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift
```

Expected: 无输出且退出码为 0。当前四个目标文件已有同分支未提交改动，因此不自动创建混合代码提交，只报告本次精确差异与验证结果。
