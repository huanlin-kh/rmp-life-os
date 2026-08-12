# 问题档案侧栏头像与安全区修复实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 将问题档案侧栏头像替换为白色圆底内的 `bc69`，并让左侧栏目图标在所有安全区环境中完整显示。

**Architecture:** 保持现有单页工作台和状态仓库不变，仅在 `ProblemArchiveWorkspacePage` 的视觉层增加素材头像和 leading safe-area 传递。回归测试继续使用项目现有的 SwiftUI 源码契约方式，验证资源、缩放、圆形裁剪和安全区数据流。

**Tech Stack:** SwiftUI、Asset Catalog、Vitest、Xcode iOS Simulator Debug Build

---

## 文件结构

- 修改 `app/problem-solver-action-home.test.ts`：增加头像和侧栏 leading safe-area 的回归契约。
- 修改 `mylifeos/mylifeos/Views/ProblemArchiveWorkspacePage.swift`：替换头像，并把 `safeAreaInsets.leading` 传入侧栏布局。
- 不修改 `ProblemArchiveWorkspaceStore`、Repository 或工作区业务模型。

### Task 1: 建立头像与侧栏安全区失败回归

**Files:**
- Modify: `app/problem-solver-action-home.test.ts`
- Test: `app/problem-solver-action-home.test.ts`

- [ ] **Step 1: 写入头像回归测试**

在 `describe("problem solver action home")` 中增加：

```ts
it("uses bc69 inside the existing circular coach avatar", () => {
  const archive = readFileSync(archiveViewPath, "utf8");

  expect(archive).toContain('Image("bc69")');
  expect(archive).toContain(".scaledToFit()");
  expect(archive).toContain(".clipShape(Circle())");
  expect(archive).not.toContain('Image(systemName: "cloud.sun.fill")');
});
```

- [ ] **Step 2: 写入 leading safe-area 回归测试**

```ts
it("keeps sidebar icons inside the leading safe area", () => {
  const archive = readFileSync(archiveViewPath, "utf8");

  expect(archive).toContain("leadingInset: proxy.safeAreaInsets.leading");
  expect(archive).toContain("private func sidebar(");
  expect(archive).toContain("leadingInset: CGFloat");
  expect(archive).toContain(".padding(.leading, leadingInset + 7)");
  expect(archive).toContain(".padding(.trailing, 7)");
  expect(archive).toContain(".clipped()");
});
```

- [ ] **Step 3: 运行测试并确认 RED**

Run:

```bash
npx vitest run app/problem-solver-action-home.test.ts --reporter=dot
```

Expected: 新增的两个测试失败，分别提示缺少 `Image("bc69")` 和 `leadingInset` 数据流；已有测试结果保持原状。

- [ ] **Step 4: 提交失败测试**

```bash
git commit --only app/problem-solver-action-home.test.ts -m "test: cover problem archive sidebar polish"
```

### Task 2: 替换教练头像

**Files:**
- Modify: `mylifeos/mylifeos/Views/ProblemArchiveWorkspacePage.swift:143-157`
- Test: `app/problem-solver-action-home.test.ts`

- [ ] **Step 1: 用 bc69 替换天气 SF Symbol**

将头像 `ZStack` 改为：

```swift
ZStack {
    Circle().fill(Color.white.opacity(0.92))
    Image("bc69")
        .resizable()
        .scaledToFit()
        .padding(6)
        .clipShape(Circle())
}
.frame(width: 68, height: 68)
.shadow(color: Color.blue.opacity(0.22), radius: 10, y: 5)
```

- [ ] **Step 2: 运行头像测试并确认 GREEN**

Run:

```bash
npx vitest run app/problem-solver-action-home.test.ts -t "uses bc69 inside the existing circular coach avatar" --reporter=dot
```

Expected: 1 passed。

- [ ] **Step 3: 提交头像修改**

```bash
git commit --only mylifeos/mylifeos/Views/ProblemArchiveWorkspacePage.swift -m "fix: use bc69 for problem archive coach"
```

### Task 3: 修复侧栏 leading safe-area 裁剪

**Files:**
- Modify: `mylifeos/mylifeos/Views/ProblemArchiveWorkspacePage.swift:19-121`
- Test: `app/problem-solver-action-home.test.ts`

- [ ] **Step 1: 从 GeometryReader 传递 leading inset**

将侧栏调用改为：

```swift
sidebar(
    width: max(106, min(132, proxy.size.width * 0.255))
        + proxy.safeAreaInsets.leading,
    leadingInset: proxy.safeAreaInsets.leading,
    topInset: contentTopInset,
    bottomInset: proxy.safeAreaInsets.bottom
)
```

- [ ] **Step 2: 扩展 sidebar 参数并拆分水平内边距**

将函数签名和列表内边距改为：

```swift
private func sidebar(
    width: CGFloat,
    leadingInset: CGFloat,
    topInset: CGFloat,
    bottomInset: CGFloat
) -> some View {
```

```swift
.padding(.leading, leadingInset + 7)
.padding(.trailing, 7)
.padding(.top, topInset + 8)
.padding(.bottom, bottomInset + 18)
```

- [ ] **Step 3: 运行安全区测试并确认 GREEN**

Run:

```bash
npx vitest run app/problem-solver-action-home.test.ts -t "keeps sidebar icons inside the leading safe area" --reporter=dot
```

Expected: 1 passed。

- [ ] **Step 4: 运行问题档案完整专项测试**

Run:

```bash
npx vitest run app/problem-solver-action-home.test.ts --reporter=dot
```

Expected: 文件内测试全部通过；若存在修改前已知失败，必须记录并证明新增两个测试通过且没有新增失败。

- [ ] **Step 5: 提交安全区修改**

```bash
git commit --only mylifeos/mylifeos/Views/ProblemArchiveWorkspacePage.swift -m "fix: respect problem archive leading safe area"
```

### Task 4: 构建与视觉验证

**Files:**
- Verify: `mylifeos/mylifeos/Views/ProblemArchiveWorkspacePage.swift`
- Verify: `mylifeos/mylifeos/Assets.xcassets/bc69.imageset`

- [ ] **Step 1: 运行差异和格式检查**

Run:

```bash
git diff --check -- app/problem-solver-action-home.test.ts mylifeos/mylifeos/Views/ProblemArchiveWorkspacePage.swift
```

Expected: 无输出，退出码 0。

- [ ] **Step 2: 运行 iOS Personal Debug Build**

Run:

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme "mylifeos Personal" -configuration Debug -sdk iphonesimulator -derivedDataPath /tmp/codex-problem-archive-sidebar-build CODE_SIGNING_ALLOWED=NO build
```

Expected: `BUILD SUCCEEDED`；既有警告单独记录。

- [ ] **Step 3: 安装模拟器并截图检查**

在 iPhone 17 Pro Clean 模拟器安装 Debug App，进入“问题档案”，确认：

- 白色圆底中完整显示 `bc69`，没有拉伸或裁掉耳朵。
- 侧栏分组和条目图标左边缘完整。
- 主工作区没有被额外覆盖，侧栏背景没有溢出。

- [ ] **Step 4: 记录验证结果**

在交付说明中列出专项测试、Debug Build、截图检查结果，以及任何与本次范围无关的既有失败或警告。
