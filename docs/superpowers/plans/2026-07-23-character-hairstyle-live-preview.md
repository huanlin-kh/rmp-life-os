# Character Hairstyle Live Preview Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make unlocked hairstyle taps update the character preview immediately, while persisting only a validated hairstyle when the user presses “保存装扮”.

**Architecture:** Add a small `CharacterHairSelectionStore` as the only persistence boundary, keep the modal’s selected hairstyle as draft `@State`, and pass the saved value and save command through `CharacterInfoModalReplica`. Render the selected transparent hairstyle asset as a calibrated layer over the existing `8d3c` character without changing the preview viewport or unrelated tabs.

**Tech Stack:** Swift 6, SwiftUI, Foundation `UserDefaults`, shell-driven Swift unit tests, Vitest source integration tests, Xcode/iOS Simulator.

**Spec:** `docs/superpowers/specs/2026-07-23-character-hairstyle-live-preview-design.md`

---

## File map

- Create `mylifeos/mylifeos/Models/CharacterHairSelectionStore.swift`: versioned persistence key, allowlist validation, default fallback, and the sole write entry point.
- Create `scripts/test-character-hair-selection-store.swift`: executable Swift unit tests for defaulting, validation, persistence, and locked-ID rejection.
- Create `scripts/run-character-hair-selection-store-test.sh`: isolated compiler/test runner for the Store.
- Create `app/action-character-hair-live-preview.test.ts`: focused source-integration regression for draft state, preview rendering, locked selection, and save routing.
- Modify `mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift`: accept the saved value, keep a draft selection, render the selected transparent layer, and pass the draft to save.
- Modify `mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift`: load the committed selection and route the modal save command through the Store.
- Verify only `mylifeos/mylifeos.xcodeproj`: the synchronized source group should include the new Swift model automatically; do not edit the project file unless the build proves otherwise.

### Task 1: Add the validated hairstyle persistence boundary

**Files:**
- Create: `scripts/test-character-hair-selection-store.swift`
- Create: `scripts/run-character-hair-selection-store-test.sh`
- Create: `mylifeos/mylifeos/Models/CharacterHairSelectionStore.swift`

- [ ] **Step 1: Write the failing Store unit test**

Create `scripts/test-character-hair-selection-store.swift`:

```swift
import Foundation

func require(_ condition: @autoclosure () -> Bool, _ message: String) {
    guard condition() else {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

@main
enum CharacterHairSelectionStoreTest {
    static func main() {
        let suiteName = "CharacterHairSelectionStoreTest"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        require(
            CharacterHairSelectionStore.storageKey == "character_appearance_hair_v1",
            "uses the versioned storage key"
        )
        require(
            CharacterHairSelectionStore.selectedHairAsset(in: defaults) == "0205",
            "defaults to adventure short hair"
        )

        defaults.set("6b8a", forKey: CharacterHairSelectionStore.storageKey)
        require(
            CharacterHairSelectionStore.selectedHairAsset(in: defaults) == "6b8a",
            "loads an allowed saved hairstyle"
        )

        require(
            CharacterHairSelectionStore.save("8fca", in: defaults),
            "accepts an unlocked hairstyle"
        )
        require(
            defaults.string(forKey: CharacterHairSelectionStore.storageKey) == "8fca",
            "persists the accepted hairstyle"
        )

        defaults.set("unknown", forKey: CharacterHairSelectionStore.storageKey)
        require(
            CharacterHairSelectionStore.selectedHairAsset(in: defaults) == "0205",
            "falls back when stored data is invalid"
        )

        defaults.set("6176", forKey: CharacterHairSelectionStore.storageKey)
        require(
            !CharacterHairSelectionStore.save("cc6c", in: defaults),
            "rejects a locked hairstyle"
        )
        require(
            defaults.string(forKey: CharacterHairSelectionStore.storageKey) == "6176",
            "a rejected save preserves the committed hairstyle"
        )

        print("PASS CharacterHairSelectionStore")
    }
}
```

- [ ] **Step 2: Add the isolated Swift test runner**

Create `scripts/run-character-hair-selection-store-test.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
OUT="$(mktemp -t character-hair-selection-store.XXXXXX)"
trap 'rm -f "$OUT"' EXIT

xcrun swiftc -parse-as-library \
  scripts/test-character-hair-selection-store.swift \
  mylifeos/mylifeos/Models/CharacterHairSelectionStore.swift \
  -o "$OUT"
"$OUT"
```

Make it executable:

```bash
chmod +x scripts/run-character-hair-selection-store-test.sh
```

- [ ] **Step 3: Run the new unit test and verify RED**

Run:

```bash
./scripts/run-character-hair-selection-store-test.sh
```

Expected: FAIL because `mylifeos/mylifeos/Models/CharacterHairSelectionStore.swift` does not exist yet.

- [ ] **Step 4: Implement the minimal validated Store**

Create `mylifeos/mylifeos/Models/CharacterHairSelectionStore.swift`:

```swift
import Foundation

enum CharacterHairSelectionStore {
    static let storageKey = "character_appearance_hair_v1"
    static let defaultHairAsset = "0205"
    static let availableHairAssets: Set<String> = ["0205", "6b8a", "8fca", "6176"]

    static func normalizedHairAsset(_ assetName: String?) -> String {
        guard let assetName, availableHairAssets.contains(assetName) else {
            return defaultHairAsset
        }
        return assetName
    }

    static func selectedHairAsset(in defaults: UserDefaults = .standard) -> String {
        normalizedHairAsset(defaults.string(forKey: storageKey))
    }

    @discardableResult
    static func save(_ assetName: String, in defaults: UserDefaults = .standard) -> Bool {
        guard availableHairAssets.contains(assetName) else { return false }
        defaults.set(assetName, forKey: storageKey)
        return true
    }
}
```

- [ ] **Step 5: Run the Store unit test and verify GREEN**

Run:

```bash
./scripts/run-character-hair-selection-store-test.sh
```

Expected: `PASS CharacterHairSelectionStore`.

- [ ] **Step 6: Commit the Store boundary**

```bash
git add \
  scripts/test-character-hair-selection-store.swift \
  scripts/run-character-hair-selection-store-test.sh \
  mylifeos/mylifeos/Models/CharacterHairSelectionStore.swift
git commit --only \
  scripts/test-character-hair-selection-store.swift \
  scripts/run-character-hair-selection-store-test.sh \
  mylifeos/mylifeos/Models/CharacterHairSelectionStore.swift \
  -m "feat: add character hairstyle persistence"
```

### Task 2: Specify draft selection, live rendering, and save routing

**Files:**
- Create: `app/action-character-hair-live-preview.test.ts`
- Inspect: `mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift`
- Inspect: `mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift`

- [ ] **Step 1: Write the failing source-integration regression**

Create `app/action-character-hair-live-preview.test.ts`:

```ts
import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const appearanceSource = readFileSync(
  "mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift",
  "utf8"
);
const characterSource = readFileSync(
  "mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift",
  "utf8"
);

describe("character hairstyle live preview", () => {
  it("initializes a modal draft from the committed hairstyle", () => {
    expect(appearanceSource).toContain("init(initialHairAsset: String");
    expect(appearanceSource).toContain(
      "CharacterHairSelectionStore.normalizedHairAsset(initialHairAsset)"
    );
    expect(characterSource).toContain(
      "@State private var savedHairAsset = CharacterHairSelectionStore.selectedHairAsset()"
    );
    expect(characterSource).toContain("initialHairAsset: savedHairAsset");
  });

  it("renders the selected transparent hairstyle in the character preview", () => {
    expect(appearanceSource).toContain("private var selectedHairItem: HairItem");
    expect(appearanceSource).toContain(
      "appearanceAsset(selectedHairItem.assetName"
    );
    expect(appearanceSource).toContain(
      ".position(x: selectedHairItem.previewX, y: selectedHairItem.previewY)"
    );
    expect(appearanceSource).toContain("let previewWidth: CGFloat");
    expect(appearanceSource).toContain("let previewHeight: CGFloat");
  });

  it("keeps locked choices inert and sends only the current draft to save", () => {
    expect(appearanceSource).toContain("guard !item.locked else { return }");
    expect(appearanceSource).toContain("selectedHairAsset = item.assetName");
    expect(appearanceSource).toContain("onSave(selectedHairAsset)");
  });

  it("commits through the Store while close remains a discard path", () => {
    expect(characterSource).toContain(
      "guard CharacterHairSelectionStore.save(hairAsset) else { return }"
    );
    expect(characterSource).toContain("savedHairAsset = hairAsset");
    expect(appearanceSource).toContain("Button(action: onClose)");
    expect(characterSource).toContain("onClose: onClose");
  });
});
```

- [ ] **Step 2: Run the integration regression and verify RED**

Run:

```bash
npx vitest run app/action-character-hair-live-preview.test.ts
```

Expected: FAIL because the modal has no initial-hair initializer, selected preview layer, or value-carrying save callback, and the parent has no committed hairstyle state.

### Task 3: Wire the draft state into the character preview and save command

**Files:**
- Modify: `mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift:4-37,123-158,418-440`
- Modify: `mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift:34-38,104-114`
- Test: `app/action-character-hair-live-preview.test.ts`

- [ ] **Step 1: Extend each hairstyle with preview placement and initialize draft state**

In `CharacterAppearanceModalReplica.swift`, replace the current `HairItem`, callbacks, selected state, and `hairItems` declarations with:

```swift
private struct HairItem: Identifiable {
    let assetName: String
    let title: String
    let rating: Int
    let locked: Bool
    let previewWidth: CGFloat
    let previewHeight: CGFloat
    let previewX: CGFloat
    let previewY: CGFloat

    var id: String { assetName }
}

let onClose: () -> Void
let onSave: (String) -> Void

@State private var selectedCategory = "发型"
@State private var selectedHairAsset: String

init(
    initialHairAsset: String,
    onClose: @escaping () -> Void,
    onSave: @escaping (String) -> Void
) {
    self.onClose = onClose
    self.onSave = onSave
    _selectedHairAsset = State(
        initialValue: CharacterHairSelectionStore.normalizedHairAsset(initialHairAsset)
    )
}

private let hairItems = [
    HairItem(assetName: "0205", title: "冒险短发", rating: 4, locked: false, previewWidth: 176, previewHeight: 164, previewX: 273, previewY: 246),
    HairItem(assetName: "6b8a", title: "海风中分", rating: 4, locked: false, previewWidth: 202, previewHeight: 174, previewX: 273, previewY: 246),
    HairItem(assetName: "8fca", title: "勇者精神", rating: 4, locked: false, previewWidth: 176, previewHeight: 190, previewX: 273, previewY: 246),
    HairItem(assetName: "6176", title: "阳光少年", rating: 4, locked: false, previewWidth: 205, previewHeight: 178, previewX: 273, previewY: 246),
    HairItem(assetName: "cc6c", title: "风语凌乱", rating: 0, locked: true, previewWidth: 176, previewHeight: 148, previewX: 273, previewY: 246),
    HairItem(assetName: "c2c1", title: "潮流背头", rating: 0, locked: true, previewWidth: 170, previewHeight: 161, previewX: 273, previewY: 246),
]

private var selectedHairItem: HairItem {
    hairItems.first { $0.assetName == selectedHairAsset } ?? hairItems[0]
}
```

Keep the existing color constants directly between the initializer and `hairItems`; do not change their values.

- [ ] **Step 2: Render the selected hairstyle over the full character**

In `previewPanel`, keep the existing background, gradient, and `Image("8d3c")` unchanged. Immediately after the `Image("8d3c")` modifier chain, add:

```swift
appearanceAsset(
    selectedHairItem.assetName,
    width: selectedHairItem.previewWidth,
    height: selectedHairItem.previewHeight
)
.position(x: selectedHairItem.previewX, y: selectedHairItem.previewY)
.allowsHitTesting(false)
.accessibilityHidden(true)
```

This layer must remain inside the existing `ZStack` and before its closing brace so a `selectedHairAsset` change redraws the preview without changing the `522 × 952` viewport.

- [ ] **Step 3: Send the modal draft through the save callback**

In `actionButtons`, replace:

```swift
Button(action: onSave) {
```

with:

```swift
Button {
    onSave(selectedHairAsset)
} label: {
```

Keep the existing button label, styling, and accessibility identifier unchanged.

- [ ] **Step 4: Route committed state through the parent and Store**

In `CharacterInfoModalReplica.swift`, add alongside the existing modal state:

```swift
@State private var savedHairAsset = CharacterHairSelectionStore.selectedHairAsset()
```

Replace the existing appearance modal construction with:

```swift
CharacterAppearanceModalReplica(
    initialHairAsset: savedHairAsset,
    onClose: onClose,
    onSave: { hairAsset in
        guard CharacterHairSelectionStore.save(hairAsset) else { return }
        savedHairAsset = hairAsset
        isAppearancePresented = false
    }
)
```

Do not call the Store from the close callback. `onClose` remains the discard path.

- [ ] **Step 5: Run the focused integration regression and verify GREEN**

Run:

```bash
npx vitest run app/action-character-hair-live-preview.test.ts
```

Expected: 4 tests PASS.

- [ ] **Step 6: Run the Store and existing appearance regressions**

Run:

```bash
./scripts/run-character-hair-selection-store-test.sh
npx vitest run \
  app/action-character-hair-live-preview.test.ts \
  app/action-character-appearance-modal.test.ts \
  app/action-character-info-modal.test.ts
```

Expected: Store prints `PASS CharacterHairSelectionStore`; all selected Vitest files PASS with no warnings.

- [ ] **Step 7: Commit the live-preview behavior**

```bash
git add \
  app/action-character-hair-live-preview.test.ts \
  mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift \
  mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift
git commit --only \
  app/action-character-hair-live-preview.test.ts \
  mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift \
  mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift \
  -m "feat: preview selected character hairstyle"
```

### Task 4: Build and verify the integrated change

**Files:**
- Verify: `mylifeos/mylifeos.xcodeproj`
- Verify: all files changed in Tasks 1–3

- [ ] **Step 1: Run TypeScript type checking**

Run:

```bash
npx tsc --noEmit
```

Expected: exit code 0 with no TypeScript diagnostics.

- [ ] **Step 2: Run the complete focused automated suite**

Run:

```bash
./scripts/run-character-hair-selection-store-test.sh
npx vitest run \
  app/action-character-hair-live-preview.test.ts \
  app/action-character-appearance-modal.test.ts \
  app/action-character-info-modal.test.ts \
  app/action-character-modal-four-tabs.test.ts
```

Expected: the Swift runner prints PASS and every Vitest test passes.

- [ ] **Step 3: Run an iOS Debug build**

Run:

```bash
xcodebuild \
  -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -configuration Debug \
  -destination 'platform=iOS Simulator,id=80CE2642-F3CF-4C2A-A4DE-2D596D132A2C' \
  -derivedDataPath /tmp/codex-character-hairstyle-derived \
  CODE_SIGNING_ALLOWED=NO \
  ONLY_ACTIVE_ARCH=YES \
  build
```

Expected: `** BUILD SUCCEEDED **`. Because the project uses synchronized source groups, `CharacterHairSelectionStore.swift` should compile without a `.pbxproj` edit.

- [ ] **Step 4: Check the exact diff for scope and whitespace errors**

Run:

```bash
git diff --check HEAD~2..HEAD -- \
  mylifeos/mylifeos/Models/CharacterHairSelectionStore.swift \
  mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift \
  mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift \
  scripts/test-character-hair-selection-store.swift \
  scripts/run-character-hair-selection-store-test.sh \
  app/action-character-hair-live-preview.test.ts
git status --short
```

Expected: no `git diff --check` output. Confirm that unrelated pre-existing dirty files remain untouched and are not part of either feature commit.

### Task 5: Perform simulator acceptance and calibrate only the hairstyle layer

**Files:**
- Modify only if acceptance fails: `mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift`
- Test: `app/action-character-hair-live-preview.test.ts`

- [ ] **Step 1: Install and launch the verified Debug build**

Run:

```bash
xcrun simctl install \
  80CE2642-F3CF-4C2A-A4DE-2D596D132A2C \
  /tmp/codex-character-hairstyle-derived/Build/Products/Debug-iphonesimulator/mylifeos.app
xcrun simctl launch \
  80CE2642-F3CF-4C2A-A4DE-2D596D132A2C \
  com.hl.mylifeos.dev
```

Expected: the app launches on the booted iPhone Air simulator.

- [ ] **Step 2: Verify draft selection and locked-item behavior**

From the action-home screen, open the character modal, tap “更换装扮”, then tap `0205`, `6b8a`, `8fca`, and `6176` in sequence.

Expected for every unlocked item:

- the blue selection border and green check move to the tapped card;
- the hairstyle layer changes in the same interaction;
- the layer remains centered on the head and does not cover either eye;
- there is no obvious detached or double-hair edge.

Then tap `cc6c` and `c2c1`.

Expected: the selected card and character preview remain unchanged.

- [ ] **Step 3: Verify discard and commit lifecycles**

Discard path:

1. Note the currently saved hairstyle.
2. Select a different unlocked hairstyle.
3. Tap the red close button.
4. Reopen the character and appearance modals.

Expected: the previously saved hairstyle is selected and rendered.

Commit path:

1. Select a different unlocked hairstyle.
2. Tap “保存装扮”.
3. Reopen the appearance modal.

Expected: the newly saved hairstyle is selected and rendered.

- [ ] **Step 4: If alignment fails, change only the failing item’s four preview constants**

Keep the base character frame, preview viewport, panels, and other hairstyle constants unchanged. Adjust only that `HairItem` entry’s `previewWidth`, `previewHeight`, `previewX`, and `previewY`, then repeat Tasks 4 Step 2, Task 4 Step 3, and Task 5 Step 2.

- [ ] **Step 5: Commit visual calibration only when numeric placement changed**

```bash
git add mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift
git commit --only \
  mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift \
  -m "fix: calibrate character hairstyle layers"
```

Expected: create this commit only if Step 4 changed placement values; otherwise leave the already verified implementation commits unchanged.
