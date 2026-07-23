# Native 3D Character Wardrobe Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the two-dimensional avatar-layer preview with a real-time SceneKit character whose anatomical body, clothes, pants, shoes, hair, accessories, and back items are three-dimensional geometry.

**Architecture:** `CharacterAppearancePreview` remains the single SwiftUI entry point and delegates to a SceneKit-backed `Character3DPreview`. A scene controller owns camera and lights, a body factory creates visible anatomical meshes according to coverage rules, and an outfit factory creates fitted garment shells from a typed style catalog. Existing PNGs remain catalog thumbnails only.

**Tech Stack:** SwiftUI, UIKit, SceneKit, XCTest-compatible Swift contracts, Vitest source/architecture tests, Xcode 26.3 iOS Simulator build.

---

## File Map

- Create `mylifeos/mylifeos/Views/Character3D/Character3DStyleCatalog.swift`: typed 3D dimensions, colors, and coverage rules for every selectable asset.
- Create `mylifeos/mylifeos/Views/Character3D/Character3DGeometry.swift`: small SceneKit geometry/material helpers.
- Create `mylifeos/mylifeos/Views/Character3D/Character3DBodyFactory.swift`: anatomical mesh hierarchy and clothing-aware body visibility.
- Create `mylifeos/mylifeos/Views/Character3D/Character3DOutfitFactory.swift`: fitted 3D hair, garment, pants, shoes, accessory, and back nodes.
- Create `mylifeos/mylifeos/Views/Character3D/Character3DSceneController.swift`: scene, camera, lights, node replacement, and selection updates.
- Create `mylifeos/mylifeos/Views/Character3D/Character3DPreview.swift`: `UIViewRepresentable` bridge for `SCNView`.
- Modify `mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift`: replace the 2D `CharacterAppearancePreview` implementation with the 3D entry point.
- Create `app/character-3d-wardrobe.test.ts`: architecture, catalog completeness, geometry, coverage, and no-2D-fallback tests.
- Modify existing character appearance tests only where they currently assert the obsolete 2D layer implementation.

### Task 1: Lock the 3D rendering contract

**Files:**
- Create: `app/character-3d-wardrobe.test.ts`
- Modify: `app/character-appearance-layer-alignment.test.ts`

- [ ] **Step 1: Write the failing architecture test**

```ts
import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const root = "mylifeos/mylifeos/Views/Character3D";
const preview = readFileSync(
  "mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift",
  "utf8",
);

describe("native 3D character wardrobe", () => {
  it("uses SceneKit as the only avatar renderer", () => {
    expect(existsSync(`${root}/Character3DPreview.swift`)).toBe(true);
    expect(preview).toContain("Character3DPreview(selection: selection)");
    expect(preview).not.toContain("wearableLayer(");
    expect(preview).not.toContain("wardrobeBody");
  });
});
```

- [ ] **Step 2: Run the test and verify RED**

Run:

```bash
./node_modules/.bin/vitest run app/character-3d-wardrobe.test.ts --reporter=dot
```

Expected: FAIL because the SceneKit files and `Character3DPreview` integration do not exist.

- [ ] **Step 3: Remove obsolete 2D-specific expectations from the alignment test**

Replace PNG canvas, alpha, and `wearableLayer` assertions with assertions that the shared entry point uses `Character3DPreview` and contains no avatar `Image` rendering.

- [ ] **Step 4: Commit the red contract tests**

```bash
git add app/character-3d-wardrobe.test.ts app/character-appearance-layer-alignment.test.ts
git commit -m "test: define native 3d wardrobe contract"
```

### Task 2: Define the complete 3D style catalog

**Files:**
- Create: `mylifeos/mylifeos/Views/Character3D/Character3DStyleCatalog.swift`
- Modify: `app/character-3d-wardrobe.test.ts`

- [ ] **Step 1: Add a failing completeness test**

The test must read `CharacterAppearanceCatalog.swift` and require every listed asset name in the matching dictionary of `Character3DStyleCatalog.swift`. It must cover 6 hair, 5 tops, 5 pants, 5 shoes, 5 accessories, and 5 back items.

- [ ] **Step 2: Run the test and verify RED**

Expected: FAIL because no 3D style catalog exists.

- [ ] **Step 3: Implement typed style definitions**

```swift
import SceneKit
import UIKit

enum Character3DArmCoverage { case full, forearmVisible }
enum Character3DLegCoverage { case shorts, cropped }
enum Character3DFootCoverage { case low, boot }

struct Character3DTopStyle {
    let color: UIColor
    let trim: UIColor
    let torsoWidth: CGFloat
    let torsoLength: CGFloat
    let sleeveRadius: CGFloat
    let armCoverage: Character3DArmCoverage
}

struct Character3DPantsStyle {
    let color: UIColor
    let hipWidth: CGFloat
    let legRadius: CGFloat
    let legCoverage: Character3DLegCoverage
}

struct Character3DShoeStyle {
    let color: UIColor
    let sole: UIColor
    let width: CGFloat
    let height: CGFloat
    let depth: CGFloat
    let footCoverage: Character3DFootCoverage
}

enum Character3DStyleCatalog {
    static let tops: [String: Character3DTopStyle] = [
        "01_gree": .init(color: .systemGreen, trim: .brown, torsoWidth: 1.52, torsoLength: 2.35, sleeveRadius: 0.27, armCoverage: .full),
        "02_bro": .init(color: .brown, trim: .white, torsoWidth: 1.42, torsoLength: 2.10, sleeveRadius: 0.24, armCoverage: .full),
        "03_b": .init(color: .systemBlue, trim: .white, torsoWidth: 1.40, torsoLength: 1.85, sleeveRadius: 0.25, armCoverage: .forearmVisible),
        "09_teal": .init(color: .systemTeal, trim: .systemYellow, torsoWidth: 1.48, torsoLength: 2.32, sleeveRadius: 0.26, armCoverage: .full),
        "11_or": .init(color: .systemOrange, trim: .white, torsoWidth: 1.48, torsoLength: 2.12, sleeveRadius: 0.28, armCoverage: .forearmVisible),
    ]
}
```

Use explicit entries for every current catalog item. Do not add a PNG fallback.

- [ ] **Step 4: Run the completeness test and verify GREEN**

- [ ] **Step 5: Commit**

```bash
git add mylifeos/mylifeos/Views/Character3D/Character3DStyleCatalog.swift app/character-3d-wardrobe.test.ts
git commit -m "feat: add complete 3d wardrobe style catalog"
```

### Task 3: Build reusable 3D geometry and the anatomical body

**Files:**
- Create: `mylifeos/mylifeos/Views/Character3D/Character3DGeometry.swift`
- Create: `mylifeos/mylifeos/Views/Character3D/Character3DBodyFactory.swift`
- Modify: `app/character-3d-wardrobe.test.ts`

- [ ] **Step 1: Add failing body-node tests**

Require named nodes for `head`, `neck`, `chest`, `hips`, both upper/lower arms, both hands, both thighs, both shins, and both feet. Require `SCNSphere`, `SCNCapsule`, `SCNCylinder`, or `SCNBox` creation and prohibit `SCNPlane` for the body.

- [ ] **Step 2: Run and verify RED**

- [ ] **Step 3: Implement focused geometry helpers**

```swift
import SceneKit

enum Character3DGeometry {
    static func material(_ color: UIColor, roughness: CGFloat = 0.58) -> SCNMaterial {
        let material = SCNMaterial()
        material.lightingModel = .physicallyBased
        material.diffuse.contents = color
        material.roughness.contents = roughness
        material.metalness.contents = 0.0
        return material
    }

    static func capsule(
        name: String,
        radius: CGFloat,
        height: CGFloat,
        color: UIColor,
        position: SCNVector3
    ) -> SCNNode {
        let geometry = SCNCapsule(capRadius: radius, height: height)
        geometry.segmentCount = 24
        geometry.materials = [material(color)]
        let node = SCNNode(geometry: geometry)
        node.name = name
        node.position = position
        return node
    }
}
```

- [ ] **Step 4: Implement clothing-aware body creation**

`Character3DBodyFactory.makeBody(selection:)` must create the head, face, neck, hands, and only the anatomical limb portions that remain visible for the chosen sleeves, pants, and shoes. Covered torso, arm, leg, foot, and shin surfaces must be omitted rather than allowed to intersect clothing.

- [ ] **Step 5: Run the body tests and verify GREEN**

- [ ] **Step 6: Commit**

```bash
git add mylifeos/mylifeos/Views/Character3D/Character3DGeometry.swift mylifeos/mylifeos/Views/Character3D/Character3DBodyFactory.swift app/character-3d-wardrobe.test.ts
git commit -m "feat: build anatomical 3d character body"
```

### Task 4: Build fitted garment, pants, and shoe meshes

**Files:**
- Create: `mylifeos/mylifeos/Views/Character3D/Character3DOutfitFactory.swift`
- Modify: `app/character-3d-wardrobe.test.ts`

- [ ] **Step 1: Add failing fitted-geometry tests**

Assert the implementation builds:

- a torso shell, two sleeve shells, and a collar for every top;
- a hip shell and two independent leg shells for every pair of pants;
- two shoe roots containing toe, upper, and sole geometry;
- shoe center positions equal to the left/right foot centers;
- shoe width, height, and depth greater than the hidden foot geometry bounds.

- [ ] **Step 2: Run and verify RED**

- [ ] **Step 3: Implement top geometry**

Use a chamfered `SCNBox` for the torso shell, fitted `SCNCapsule` sleeve shells, and `SCNTorus` collar geometry. Sleeves share the arm centerline; they are not placed in front of the body.

- [ ] **Step 4: Implement pants geometry**

Use a chamfered hip shell plus left/right capsule or tapered-cylinder leg shells. All pieces share the same hip and leg anchors as the anatomical body.

- [ ] **Step 5: Implement shoe geometry**

Each shoe root must contain a rounded upper, a toe volume, and a sole. Place it at the matching foot center with the sole at `Character3DBodyMetrics.groundY`. Boots extend upward around the shin while low shoes end below the ankle.

- [ ] **Step 6: Implement 3D hair, accessories, and back items**

Use grouped spheres/capsules for hair volume, torus/cylinder nodes for glasses and necklaces, and chamfered boxes/cylinders for backpacks. Attach every node to its body anchor and preserve depth ordering through actual Z coordinates.

- [ ] **Step 7: Run fitted-geometry tests and verify GREEN**

- [ ] **Step 8: Commit**

```bash
git add mylifeos/mylifeos/Views/Character3D/Character3DOutfitFactory.swift app/character-3d-wardrobe.test.ts
git commit -m "feat: add fitted 3d outfit meshes"
```

### Task 5: Create the SceneKit scene and SwiftUI bridge

**Files:**
- Create: `mylifeos/mylifeos/Views/Character3D/Character3DSceneController.swift`
- Create: `mylifeos/mylifeos/Views/Character3D/Character3DPreview.swift`
- Modify: `app/character-3d-wardrobe.test.ts`

- [ ] **Step 1: Add failing scene tests**

Require an orthographic camera, key/fill/rim lights, transparent `SCNView`, antialiasing, and an `update(selection:)` path that rebuilds body coverage and replaces the six outfit roots.

- [ ] **Step 2: Run and verify RED**

- [ ] **Step 3: Implement scene ownership**

```swift
import SceneKit

final class Character3DSceneController {
    let scene = SCNScene()
    let characterRoot = SCNNode()

    init() {
        characterRoot.name = "characterRoot"
        scene.rootNode.addChildNode(characterRoot)
        configureCamera()
        configureLights()
    }

    func update(selection: CharacterAppearanceSelection) {
        characterRoot.childNodes.forEach { $0.removeFromParentNode() }
        characterRoot.addChildNode(Character3DBodyFactory.makeBody(selection: selection))
        Character3DOutfitFactory.makeOutfit(selection: selection)
            .forEach(characterRoot.addChildNode)
    }
}
```

- [ ] **Step 4: Implement the SwiftUI bridge**

`Character3DPreview` creates an `SCNView`, sets transparent background, `.multisampling4X`, camera control disabled, and updates the controller in `updateUIView`. The coordinator stores the controller so state changes do not recreate camera and lighting.

- [ ] **Step 5: Run scene tests and verify GREEN**

- [ ] **Step 6: Commit**

```bash
git add mylifeos/mylifeos/Views/Character3D/Character3DSceneController.swift mylifeos/mylifeos/Views/Character3D/Character3DPreview.swift app/character-3d-wardrobe.test.ts
git commit -m "feat: add SceneKit character preview"
```

### Task 6: Replace the 2D avatar preview without changing product state

**Files:**
- Modify: `mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift`
- Modify: `app/character-appearance-layer-alignment.test.ts`
- Modify: `app/action-character-hair-live-preview.test.ts`
- Modify: `app/action-character-appearance-modal.test.ts`
- Modify: `app/action-character-appearance-switching.test.ts`

- [ ] **Step 1: Add failing integration expectations**

Require `CharacterAppearancePreview` to contain only:

```swift
struct CharacterAppearancePreview: View {
    let selection: CharacterAppearanceSelection

    var body: some View {
        Character3DPreview(selection: selection)
            .frame(width: 540, height: 850)
    }
}
```

The tests must reject `wearableLayer`, `wardrobeBody`, `wear_underlay_top_`, and `character_wardrobe_base_v3` within the preview implementation.

- [ ] **Step 2: Run and verify RED**

- [ ] **Step 3: Replace the preview implementation**

Keep `CharacterAppearanceSelection`, catalog data, persistence, product cards, and both call sites unchanged. Remove only the obsolete two-dimensional avatar helper functions from `CharacterAppearancePreview`.

- [ ] **Step 4: Run integration tests and verify GREEN**

```bash
./node_modules/.bin/vitest run \
  app/character-3d-wardrobe.test.ts \
  app/character-appearance-layer-alignment.test.ts \
  app/action-character-hair-live-preview.test.ts \
  app/action-character-appearance-modal.test.ts \
  app/action-character-appearance-switching.test.ts \
  --reporter=dot
```

- [ ] **Step 5: Commit**

```bash
git add mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift app/character-appearance-layer-alignment.test.ts app/action-character-hair-live-preview.test.ts app/action-character-appearance-modal.test.ts app/action-character-appearance-switching.test.ts
git commit -m "feat: switch wardrobe preview to native 3d"
```

### Task 7: Verify geometry, interaction, and iOS build

**Files:**
- Modify only files created by this plan if verification exposes a defect.

- [ ] **Step 1: Run all targeted wardrobe tests**

```bash
./node_modules/.bin/vitest run \
  app/character-3d-wardrobe.test.ts \
  app/character-appearance-layer-alignment.test.ts \
  app/action-character-hair-live-preview.test.ts \
  app/action-character-appearance-modal.test.ts \
  app/action-character-appearance-switching.test.ts \
  app/character-appearance-equipment-sidecard.test.ts \
  --reporter=dot
```

Expected: all tests pass.

- [ ] **Step 2: Build the iOS Debug simulator target**

```bash
xcodebuild -quiet \
  -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -configuration Debug \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/codex-native-3d-wardrobe-derived \
  CODE_SIGNING_ALLOWED=NO \
  build
```

Expected: build succeeds. Existing unrelated `tmp_` generated-asset symbol warnings may remain; no new SceneKit or Swift errors are allowed.

- [ ] **Step 3: Perform visual acceptance on five mixed outfits**

Verify front and slight-side views for:

1. green jacket + beige shorts + brown boots;
2. brown vest + brown pants + deck shoes;
3. blue shirt + plaid shorts + buckle shoes;
4. teal jacket + tool pants + dress shoes;
5. orange vest + dark shorts + metal-toe boots.

For every outfit, confirm neck inside collar, shoulders inside top shell, complete legs, feet inside shoes, stable ground line, and no 2D avatar image.

- [ ] **Step 4: Final architecture scan**

```bash
rg -n 'wearableLayer|wardrobeBody|character_wardrobe_base_v3|wear_underlay_top_' \
  mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift \
  mylifeos/mylifeos/Views/Character3D
```

Expected: no matches.
