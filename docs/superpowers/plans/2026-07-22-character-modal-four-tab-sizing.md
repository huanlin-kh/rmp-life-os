# 角色弹窗四页尺寸统一 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 让角色、战绩、冒险、无尽之塔四页共用角色面板的实际显示尺寸，并支持四个底部页签互相切换。

**Architecture:** `CharacterInfoModalReplica` 继续作为唯一弹窗入口、唯一页签状态持有者和四页共享缩放壳层。角色、战绩与占位页只输出固定 1166 × 1349 画布；底部导航提升到入口层统一渲染，从结构上保证四页尺寸与切换行为一致。

**Tech Stack:** SwiftUI、Vitest、xcodebuild

---

### Task 1: 锁定共享尺寸与四页切换契约

**Files:**
- Create: `app/action-character-modal-four-tabs.test.ts`
- Modify: `app/action-performance-record-modal.test.ts`

- [ ] **Step 1: 写入失败测试**

创建源码契约测试，读取 `CharacterInfoModalReplica.swift`、`PerformanceRecordModalReplica.swift` 和尚未创建的 `CharacterFeaturePlaceholderModalReplica.swift`，包含以下断言：

```ts
it("keeps one presentation shell for all four pages", () => {
  expect(characterSource).toContain("private var selectedCanvas: some View");
  for (const tab of ["character", "performance", "adventure", "tower"]) {
    expect(characterSource).toContain(`case .${tab}:`);
  }
  expect(performanceSource).not.toContain("GeometryReader");
  expect(placeholderSource).not.toContain("GeometryReader");
});

it("supports all four tabs inside the existing modal state", () => {
  expect(characterSource).toContain("case adventure");
  expect(characterSource).toContain("case tower");
  expect(characterSource).toContain("selectedTab = tab");
  for (const id of ["characterTab", "performanceTab", "adventureTab", "towerTab"]) {
    expect(characterSource).toContain(`action.characterInfoModal.${id}`);
  }
});

it("shows sized placeholder canvases for unfinished pages", () => {
  expect(characterSource).toContain('title: "冒险"');
  expect(characterSource).toContain('title: "无尽之塔"');
  expect(placeholderSource).toContain('Text("功能开发中")');
  expect(placeholderSource).toContain("CharacterInfoModalReplica.referenceSize");
});
```

更新战绩测试：统一入口应包含 `selectedTab = tab`；战绩页不再包含 `onSelectCharacter`；角色和战绩页签标识都从 `CharacterInfoModalReplica` 读取。

- [ ] **Step 2: 运行测试并确认失败**

```bash
npx vitest run app/action-character-modal-four-tabs.test.ts app/action-performance-record-modal.test.ts --exclude '**/.worktrees/**' --exclude '**/.pnpm-store/**' --exclude 'tmp/**'
```

Expected: FAIL，因为共享壳层、四页状态和占位页尚未实现。

- [ ] **Step 3: 提交测试**

```bash
git add app/action-character-modal-four-tabs.test.ts app/action-performance-record-modal.test.ts
git commit -m "test: define four-tab character modal sizing"
```

### Task 2: 将战绩页收敛为固定尺寸画布

**Files:**
- Modify: `mylifeos/mylifeos/Views/PerformanceRecordModalReplica.swift`

- [ ] **Step 1: 删除战绩页独立缩放壳层**

将 `body` 改为：

```swift
var body: some View {
    canvas
        .accessibilityElement(children: .contain)
        .accessibilityLabel("战绩")
        .accessibilityIdentifier("action.performanceRecordModal")
}
```

删除 `onSelectCharacter` 属性、`canvas` 中的 `bottomNavigation` 调用，以及战绩页私有的 `bottomNavigation` 和 `bottomTab`。保留 `onClose` 和全部真实战绩内容。

- [ ] **Step 2: 运行测试确认战绩画布契约通过**

```bash
npx vitest run app/action-character-modal-four-tabs.test.ts app/action-performance-record-modal.test.ts --exclude '**/.worktrees/**' --exclude '**/.pnpm-store/**' --exclude 'tmp/**'
```

Expected: 战绩页不含 `GeometryReader` 和 `onSelectCharacter`；四页入口相关断言仍 FAIL。

- [ ] **Step 3: 提交战绩画布改造**

```bash
git add mylifeos/mylifeos/Views/PerformanceRecordModalReplica.swift
git commit -m "refactor: use parent sizing for performance panel"
```

### Task 3: 新增冒险与无尽之塔占位画布

**Files:**
- Create: `mylifeos/mylifeos/Views/CharacterFeaturePlaceholderModalReplica.swift`

- [ ] **Step 1: 实现共享占位组件**

组件接受 `title` 和 `onClose`，使用与其他页面相同的固定画布：

```swift
struct CharacterFeaturePlaceholderModalReplica: View {
    let title: String
    let onClose: () -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(Color(red: 0.95, green: 0.89, blue: 0.81))
                .frame(width: 1142, height: 1326)
                .position(x: 583, y: 674)
            Text("功能开发中")
                .font(.system(size: 50, weight: .black, design: .rounded))
                .frame(width: 700, height: 200)
                .position(x: 583, y: 650)
            placeholderTitleBar
        }
        .frame(
            width: CharacterInfoModalReplica.referenceSize.width,
            height: CharacterInfoModalReplica.referenceSize.height,
            alignment: .topLeading
        )
        .clipped()
    }
}
```

`placeholderTitleBar` 使用 1142 × 96 的蓝色标题栏，中央显示 `title`；右上角关闭按钮调用 `onClose` 并提供“关闭 + 标题”的可访问性标签。

- [ ] **Step 2: 运行占位页源码测试**

```bash
npx vitest run app/action-character-modal-four-tabs.test.ts --exclude '**/.worktrees/**' --exclude '**/.pnpm-store/**' --exclude 'tmp/**'
```

Expected: 占位画布断言通过；入口页签断言仍 FAIL。

- [ ] **Step 3: 提交占位页**

```bash
git add mylifeos/mylifeos/Views/CharacterFeaturePlaceholderModalReplica.swift
git commit -m "feat: add character modal placeholder panels"
```

### Task 4: 在唯一入口统一四页尺寸与导航

**Files:**
- Modify: `mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift`

- [ ] **Step 1: 扩展页签状态**

```swift
private enum ModalTab {
    case character
    case performance
    case adventure
    case tower

    var accessibilitySuffix: String {
        switch self {
        case .character: "characterTab"
        case .performance: "performanceTab"
        case .adventure: "adventureTab"
        case .tower: "towerTab"
        }
    }
}
```

- [ ] **Step 2: 让唯一缩放壳层承载当前画布**

`body` 始终返回现有 `characterPage`。在缩放壳层中将 `canvas` 替换为 `selectedCanvas`，并保持角色页当前的 `requestedScale`、宽高限制、`verticalScale` 和 `.scaleEffect(x:y:)` 不变。

```swift
private var selectedCanvas: some View {
    ZStack(alignment: .topLeading) {
        switch selectedTab {
        case .character:
            canvas
        case .performance:
            PerformanceRecordModalReplica(model: performanceModel, onClose: onClose)
        case .adventure:
            CharacterFeaturePlaceholderModalReplica(title: "冒险", onClose: onClose)
        case .tower:
            CharacterFeaturePlaceholderModalReplica(title: "无尽之塔", onClose: onClose)
        }
        bottomNavigation
    }
    .frame(width: Self.referenceSize.width, height: Self.referenceSize.height, alignment: .topLeading)
}
```

- [ ] **Step 3: 将底部导航改为四个统一按钮**

四个按钮分别调用同一个方法：

```swift
private func modalTabButton(
    _ tab: ModalTab,
    assetName: String,
    title: String,
    imageSize: CGSize
) -> some View {
    Button {
        selectedTab = tab
    } label: {
        bottomTab(
            assetName: assetName,
            title: title,
            selected: selectedTab == tab,
            imageSize: imageSize
        )
    }
    .buttonStyle(.plain)
    .accessibilityLabel("打开\(title)")
    .accessibilityIdentifier("action.characterInfoModal.\(tab.accessibilitySuffix)")
}
```

`bottomNavigation` 使用该方法创建角色、战绩、冒险、无尽之塔四个按钮，并保留现有 1142 × 108 的位置和样式。

- [ ] **Step 4: 运行四页测试并确认通过**

```bash
npx vitest run app/action-character-modal-four-tabs.test.ts app/action-character-info-modal.test.ts app/action-performance-record-modal.test.ts --exclude '**/.worktrees/**' --exclude '**/.pnpm-store/**' --exclude 'tmp/**'
```

Expected: 全部 PASS。

- [ ] **Step 5: 提交统一入口改造**

```bash
git add mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift
git commit -m "feat: unify character modal tabs and sizing"
```

### Task 5: 回归、构建与边界验证

**Files:**
- Verify: `app/action-character-modal-four-tabs.test.ts`
- Verify: `app/action-character-info-modal.test.ts`
- Verify: `app/action-performance-record-modal.test.ts`
- Verify: `mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift`
- Verify: `mylifeos/mylifeos/Views/PerformanceRecordModalReplica.swift`
- Verify: `mylifeos/mylifeos/Views/CharacterFeaturePlaceholderModalReplica.swift`

- [ ] **Step 1: 运行相关回归测试**

```bash
npx vitest run app/action-character-modal-four-tabs.test.ts app/action-character-info-modal.test.ts app/action-performance-record-modal.test.ts app/action-win-rate-integration.test.ts app/focus-round-stats-rules.test.ts --exclude '**/.worktrees/**' --exclude '**/.pnpm-store/**' --exclude 'tmp/**'
```

Expected: 全部 PASS。

- [ ] **Step 2: 运行 Swift 规则测试**

```bash
./scripts/run-performance-record-display-rules-test.sh
```

Expected: 输出 `performance record display rules passed`。

- [ ] **Step 3: 运行 iOS Debug Build**

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug -derivedDataPath /tmp/codex-character-modal-tabs-derived CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=YES build
```

Expected: 输出 `** BUILD SUCCEEDED **`。

- [ ] **Step 4: 检查变更边界**

```bash
git diff --check
git status --short -- app/action-character-modal-four-tabs.test.ts app/action-performance-record-modal.test.ts mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift mylifeos/mylifeos/Views/PerformanceRecordModalReplica.swift mylifeos/mylifeos/Views/CharacterFeaturePlaceholderModalReplica.swift
```

Expected: 无空白错误；本任务文件没有未提交修改。
