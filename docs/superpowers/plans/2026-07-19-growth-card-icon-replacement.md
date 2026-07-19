# 「我的成长」图标素材替换 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 将行动页「我的成长」卡片从左到右的四个图标替换为 `19e9`、`88a7`、`39f2`、`111b`。

**Architecture:** 保持现有 `AEHR` 视觉素材常量作为 SwiftUI 视图的唯一引用入口，只更新四个常量值。新增独立的 Vitest 源码契约测试锁定映射；不覆盖、移动或删除任何 imageset，也不改动布局和交互。

**Tech Stack:** Swift 5、SwiftUI、Xcode Asset Catalog、Vitest、Xcode iOS Simulator Debug build。

---

## 文件结构

- 新建 `app/action-growth-card-assets.test.ts`：验证四个 SwiftUI 素材常量与目标 imageset 的存在性。
- 修改 `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift`：仅替换 `AEHR` 中四个素材常量值。
- 不修改 `mylifeos/mylifeos/Assets.xcassets/{19e9,88a7,39f2,111b}.imageset`：这些素材目录已经存在，实施时只验证其可用性。

### Task 1: 锁定并替换四个素材映射

**Files:**
- Create: `app/action-growth-card-assets.test.ts`
- Modify: `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift:32-35`
- Test: `app/action-growth-card-assets.test.ts`

- [ ] **Step 1: 写入失败的素材映射测试**

```ts
import { existsSync, readFileSync } from "node:fs";

import { describe, expect, it } from "vitest";

const homeSource = readFileSync(
  "mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift",
  "utf8",
);

describe("action growth card assets", () => {
  it.each([
    ["growthFlag", "19e9"],
    ["growthShield", "88a7"],
    ["growthTarget", "39f2"],
    ["growthChart", "111b"],
  ])("maps %s to the requested %s asset", (constantName, assetName) => {
    expect(homeSource).toContain(
      `static let ${constantName} = "${assetName}"`,
    );
    expect(
      existsSync(
        `mylifeos/mylifeos/Assets.xcassets/${assetName}.imageset/Contents.json`,
      ),
    ).toBe(true);
  });
});
```

- [ ] **Step 2: 运行测试并确认旧映射导致失败**

Run:

```bash
npx vitest run app/action-growth-card-assets.test.ts
```

Expected: 4 个用例均因 `ActionExpeditionHomeReplica.swift` 仍引用 `3f30`、`3805`、`dd01`、`0d4b` 而失败；测试不能因文件读取或语法错误失败。

- [ ] **Step 3: 最小化更新四个 Swift 常量**

将 `ActionExpeditionHomeReplica.swift` 中对应代码改为：

```swift
static let growthFlag = "19e9"
static let growthShield = "88a7"
static let growthTarget = "39f2"
static let growthChart = "111b"
```

不修改 `growthStat` 的 `w` / `h` 参数、统计项顺序、文案或按钮行为。

- [ ] **Step 4: 运行定向测试并确认通过**

Run:

```bash
npx vitest run app/action-growth-card-assets.test.ts app/action-growth-detail-sheets.test.ts app/my-growth-live-refresh.test.ts
```

Expected: 所有选中测试通过，0 failed。

- [ ] **Step 5: 运行 iOS Debug Build**

Run:

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -sdk iphonesimulator \
  -configuration Debug \
  -derivedDataPath /tmp/codex-growth-card-icons-derived \
  CODE_SIGNING_ALLOWED=NO \
  ONLY_ACTIVE_ARCH=YES \
  build
```

Expected: 命令退出码为 0，输出包含 `** BUILD SUCCEEDED **`，且无 Asset Catalog 或 `ActionExpeditionHomeReplica.swift` 编译错误。

- [ ] **Step 6: 检查改动范围**

Run:

```bash
git diff --check -- app/action-growth-card-assets.test.ts mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift
git diff -- app/action-growth-card-assets.test.ts mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift
```

Expected: 无空白错误；生产代码 diff 仅包含四个常量值替换，测试 diff 仅包含新契约测试。

- [ ] **Step 7: 提交实现文件**

```bash
git add app/action-growth-card-assets.test.ts mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift
git commit -m "fix: replace growth card icons"
```

Expected: 只提交上述测试和 Swift 文件，不带入工作区其他已有改动。
