# 固定二维分层角色换装 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 使用 `7bd6` 作为唯一 Base，建立固定 1024×1536 坐标、统一 PNG 图层和实时槽位替换的 SwiftUI 二维换装系统。

**Architecture:** `CharacterWardrobeRig` 是尺寸、中心点、Base 和图层顺序的唯一契约；`CharacterAppearancePreview` 只构建一个固定 `ZStack`。现有 31 个 `wear_*` 资源通过同一个全局变换迁移到 1024×1536，禁止单件资源拥有独立布局。

**Tech Stack:** SwiftUI、Xcode Asset Catalog、Node.js/Sharp、Vitest、Swift Store 测试、xcodebuild。

---

### Task 1: 固定人体与画布契约

**Files:**
- Create: `mylifeos/mylifeos/Views/CharacterWardrobeRig.swift`
- Modify: `app/character-appearance-layer-alignment.test.ts`

- [ ] **Step 1: 写入失败契约测试**

测试必须断言：Base 为 `7bd6`、源画布 1024×1536、预览画布 540×810、中心点 `(270, 425)`、固定层级为 backpack/Base/bottom/top/shoes/accessory/hair。

```ts
expect(rigSource).toContain('static let baseAssetName = "7bd6"');
expect(rigSource).toContain('static let sourceCanvas = CGSize(width: 1024, height: 1536)');
expect(rigSource).toContain('static let previewCanvas = CGSize(width: 540, height: 810)');
expect(rigSource).toContain('static let previewCenter = CGPoint(x: 270, y: 425)');
expect(rigSource).toContain('static let layerOrder: [CharacterAppearanceCategory] = [.back, .pants, .top, .shoes, .accessory, .hair]');
```

- [ ] **Step 2: 运行 RED**

```bash
./node_modules/.bin/vitest run app/character-appearance-layer-alignment.test.ts --reporter=default
```

预期：因 `CharacterWardrobeRig.swift` 不存在而失败。

- [ ] **Step 3: 实现最小固定契约**

```swift
import SwiftUI

enum CharacterWardrobeRig {
    static let baseAssetName = "7bd6"
    static let sourceCanvas = CGSize(width: 1024, height: 1536)
    static let previewViewport = CGSize(width: 540, height: 850)
    static let previewCanvas = CGSize(width: 540, height: 810)
    static let previewCenter = CGPoint(x: 270, y: 425)
    static let layerOrder: [CharacterAppearanceCategory] = [
        .back, .pants, .top, .shoes, .accessory, .hair,
    ]
}
```

- [ ] **Step 4: 运行 GREEN 并提交**

```bash
./node_modules/.bin/vitest run app/character-appearance-layer-alignment.test.ts --reporter=default
git add app/character-appearance-layer-alignment.test.ts mylifeos/mylifeos/Views/CharacterWardrobeRig.swift
git commit -m "feat: define fixed 2d wardrobe rig"
```

### Task 2: 单一 ZStack 实时渲染入口

**Files:**
- Modify: `mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift`
- Modify: `app/character-appearance-layer-alignment.test.ts`
- Modify: `app/action-character-appearance-switching.test.ts`
- Modify: `app/action-character-hair-live-preview.test.ts`
- Modify: `app/action-character-appearance-modal.test.ts`

- [ ] **Step 1: 写入失败渲染测试**

断言预览只使用 `CharacterWardrobeRig`，Base 是 `7bd6`，没有 `character_wardrobe_base_v3`、`wearableShoulderUnderlay`、`bodyVisibleHeight` 或单件布局分支。

```ts
expect(previewSource).toContain('Image(CharacterWardrobeRig.baseAssetName)');
expect(previewSource).toContain('CharacterWardrobeRig.previewCanvas.width');
expect(previewSource).toContain('CharacterWardrobeRig.previewCenter');
expect(previewSource).not.toContain('character_wardrobe_base_v3');
expect(previewSource).not.toContain('wearableShoulderUnderlay');
expect(previewSource).not.toContain('bodyVisibleHeight');
```

- [ ] **Step 2: 运行 RED**

```bash
./node_modules/.bin/vitest run app/character-appearance-layer-alignment.test.ts app/action-character-appearance-switching.test.ts app/action-character-hair-live-preview.test.ts app/action-character-appearance-modal.test.ts --reporter=default
```

预期：旧 Base 和肩部补丁断言失败。

- [ ] **Step 3: 实现统一图层渲染**

```swift
struct CharacterAppearancePreview: View {
    let selection: CharacterAppearanceSelection

    var body: some View {
        ZStack {
            wardrobeLayer(selection.back, category: .back)
            wardrobeLayer(CharacterWardrobeRig.baseAssetName)
            wardrobeLayer(selection.pants, category: .pants)
            wardrobeLayer(selection.top, category: .top)
            wardrobeLayer(selection.shoes, category: .shoes)
            wardrobeLayer(selection.accessory, category: .accessory)
            wardrobeLayer(selection.hair, category: .hair)
        }
        .frame(
            width: CharacterWardrobeRig.previewViewport.width,
            height: CharacterWardrobeRig.previewViewport.height
        )
    }

    private func wardrobeLayer(_ assetName: String) -> some View {
        fixedLayer(Image(assetName))
    }

    private func wardrobeLayer(
        _ assetName: String,
        category: CharacterAppearanceCategory
    ) -> some View {
        fixedLayer(Image(category.wearableAssetName(for: assetName)))
    }

    private func fixedLayer(_ image: Image) -> some View {
        image
            .renderingMode(.original)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(
                width: CharacterWardrobeRig.previewCanvas.width,
                height: CharacterWardrobeRig.previewCanvas.height
            )
            .position(CharacterWardrobeRig.previewCenter)
            .allowsHitTesting(false)
    }
}
```

- [ ] **Step 4: 运行 GREEN 并提交**

```bash
./node_modules/.bin/vitest run app/character-appearance-layer-alignment.test.ts app/action-character-appearance-switching.test.ts app/action-character-hair-live-preview.test.ts app/action-character-appearance-modal.test.ts --reporter=default
git add app/character-appearance-layer-alignment.test.ts app/action-character-appearance-switching.test.ts app/action-character-hair-live-preview.test.ts app/action-character-appearance-modal.test.ts mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift
git commit -m "feat: render wardrobe through one fixed zstack"
```

### Task 3: 将所有穿戴 PNG 迁移到固定画布

**Files:**
- Create: `scripts/normalize-character-wardrobe-assets.mjs`
- Modify: `app/character-appearance-layer-alignment.test.ts`
- Modify: `mylifeos/mylifeos/Assets.xcassets/wear_*.imageset/*.png`

- [ ] **Step 1: 写入失败资源测试**

使用 Sharp 读取 31 个目录资源并断言 1024×1536、PNG、含 alpha、四角透明；排除历史 `wear_underlay_*`。

```ts
const metadata = await sharp(path).metadata();
expect(metadata.format).toBe("png");
expect(metadata.width).toBe(1024);
expect(metadata.height).toBe(1536);
expect(metadata.hasAlpha).toBe(true);
```

- [ ] **Step 2: 运行 RED**

```bash
./node_modules/.bin/vitest run app/character-appearance-layer-alignment.test.ts --reporter=default
```

预期：当前 891×1765 资源尺寸失败。

- [ ] **Step 3: 编写并执行单一全局变换脚本**

脚本只处理 catalog 中的 31 个 `wear_*` 资源，所有文件使用完全相同的变换，避免单件坐标漂移。

```js
await sharp(input)
  .resize(1024, 1536, { fit: "fill", kernel: sharp.kernel.lanczos3 })
  .png()
  .toFile(temporaryOutput);
```

```bash
node scripts/normalize-character-wardrobe-assets.mjs
```

- [ ] **Step 4: 运行 GREEN 并提交**

```bash
./node_modules/.bin/vitest run app/character-appearance-layer-alignment.test.ts --reporter=default
git add scripts/normalize-character-wardrobe-assets.mjs app/character-appearance-layer-alignment.test.ts mylifeos/mylifeos/Assets.xcassets/wear_*.imageset
git commit -m "feat: normalize wardrobe overlays to fixed canvas"
```

### Task 4: 集成回归与 iOS 构建

**Files:**
- Verify: `app/character-appearance-layer-alignment.test.ts`
- Verify: `app/action-character-hair-live-preview.test.ts`
- Verify: `app/action-character-appearance-modal.test.ts`
- Verify: `app/action-character-appearance-switching.test.ts`
- Verify: `app/character-appearance-equipment-sidecard.test.ts`
- Verify: `scripts/run-character-appearance-selection-store-test.sh`

- [ ] **Step 1: 运行完整装扮回归**

```bash
./node_modules/.bin/vitest run \
  app/character-appearance-layer-alignment.test.ts \
  app/action-character-hair-live-preview.test.ts \
  app/action-character-appearance-modal.test.ts \
  app/action-character-appearance-switching.test.ts \
  app/character-appearance-equipment-sidecard.test.ts \
  --reporter=default
```

预期：24 项全部通过。

- [ ] **Step 2: 运行状态闭环测试**

```bash
./scripts/run-character-appearance-selection-store-test.sh
./scripts/run-character-hair-selection-store-test.sh
./scripts/run-app-appearance-store-test.sh
```

预期：三个脚本全部输出 `PASS`。

- [ ] **Step 3: 运行 iOS Debug Build 和差异检查**

```bash
xcodebuild -quiet -project mylifeos/mylifeos.xcodeproj -scheme mylifeos \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/codex-fixed-2d-wardrobe-derived \
  CODE_SIGNING_ALLOWED=NO build
git diff --check
```

预期：build 退出码 0，`git diff --check` 无输出。

- [ ] **Step 4: 最终审查并提交剩余验证修正**

只审查本计划涉及的 rig、预览、31 个资源与相关测试；不得纳入工作区其他改动。
