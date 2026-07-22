# 战绩弹窗头像素材替换 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 将战绩弹窗左侧头像区域替换为唯一素材 `1cfe1`，并移除该区域原有背景与动态角色素材。

**Architecture:** 保持现有弹窗、数据模型和布局坐标不变，只收敛 `leftIdentityPanel` 中的头像视图层。通过源码契约测试约束该区域引用固定素材且不再依赖 `model.characterAssetName`。

**Tech Stack:** SwiftUI、Xcode Asset Catalog、Vitest、xcodebuild

---

### Task 1: 锁定头像区域素材契约

**Files:**
- Modify: `app/action-performance-record-modal.test.ts`
- Test: `app/action-performance-record-modal.test.ts`

- [ ] **Step 1: 写入失败测试**

在现有 `describe` 中加入：

```ts
it("uses 1cfe1 as the only portrait artwork", () => {
  expect(performanceSource).toContain('asset("1cfe1", width: 300, height: 300)');
  expect(performanceSource).not.toContain("asset(model.characterAssetName");
});
```

- [ ] **Step 2: 运行测试并确认失败**

Run:

```bash
npx vitest run app/action-performance-record-modal.test.ts --exclude '**/.worktrees/**' --exclude '**/.pnpm-store/**' --exclude 'tmp/**'
```

Expected: FAIL，因为当前头像仍引用 `model.characterAssetName`，且没有以 300 × 300 显示 `1cfe1`。

- [ ] **Step 3: 提交测试**

```bash
git add app/action-performance-record-modal.test.ts
git commit -m "test: require fixed performance avatar artwork"
```

### Task 2: 替换头像视图层

**Files:**
- Modify: `mylifeos/mylifeos/Views/PerformanceRecordModalReplica.swift:143-158`
- Test: `app/action-performance-record-modal.test.ts`

- [ ] **Step 1: 写入最小实现**

删除头像区域原有 `Circle` 背景和 `asset(model.characterAssetName, ...)` 图层，替换为：

```swift
asset("1cfe1", width: 300, height: 300)
    .clipShape(Circle())
    .position(x: 209, y: 225)
```

- [ ] **Step 2: 运行测试并确认通过**

Run:

```bash
npx vitest run app/action-performance-record-modal.test.ts --exclude '**/.worktrees/**' --exclude '**/.pnpm-store/**' --exclude 'tmp/**'
```

Expected: PASS。

- [ ] **Step 3: 提交实现**

```bash
git add mylifeos/mylifeos/Views/PerformanceRecordModalReplica.swift
git commit -m "fix: replace performance avatar artwork"
```

### Task 3: 回归与构建验证

**Files:**
- Verify: `app/action-performance-record-modal.test.ts`
- Verify: `mylifeos/mylifeos/Views/PerformanceRecordModalReplica.swift`
- Verify: `mylifeos/mylifeos/Assets.xcassets/1cfe1.imageset`

- [ ] **Step 1: 运行相关回归测试**

Run:

```bash
npx vitest run app/action-performance-record-modal.test.ts app/action-character-info-modal.test.ts app/action-win-rate-integration.test.ts app/focus-round-stats-rules.test.ts --exclude '**/.worktrees/**' --exclude '**/.pnpm-store/**' --exclude 'tmp/**'
```

Expected: 全部 PASS。

- [ ] **Step 2: 运行 Swift 数据规则测试**

Run:

```bash
./scripts/run-performance-record-display-rules-test.sh
```

Expected: 输出 `performance record display rules passed`。

- [ ] **Step 3: 运行 iOS Debug Build**

Run:

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug -derivedDataPath /tmp/codex-performance-avatar-derived CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=YES build
```

Expected: 输出 `** BUILD SUCCEEDED **`。

- [ ] **Step 4: 检查变更边界**

Run:

```bash
git diff --check
git status --short -- app/action-performance-record-modal.test.ts mylifeos/mylifeos/Views/PerformanceRecordModalReplica.swift mylifeos/mylifeos/Assets.xcassets/1cfe1.imageset
```

Expected: 无空白错误；只报告本任务文件以及用户原先暂存的 `1cfe1` 素材状态。
