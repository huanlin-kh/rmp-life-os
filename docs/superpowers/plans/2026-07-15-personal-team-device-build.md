# Personal Team Device Build Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 新增一个不嵌入 Screen Time 扩展、不要求受限 entitlement，并能由免费 Personal Team 安装到真机的 iOS App Target。

**Architecture:** 保留原 `mylifeos` Target 和 `DeepFocusMonitor` 依赖图不变，新增独立 `mylifeosPersonal` Target 复用同一个 file-system-synchronized SwiftUI 源码组。Personal Target 只有 Sources、Frameworks 和 Resources build phases，不声明 entitlements，也不依赖或嵌入 `DeepFocusMonitor.appex`。

**Tech Stack:** Xcode 26 project format, SwiftUI, zsh/bash regression script, `xcodebuild`, `xcrun devicectl`, Apple automatic signing.

---

### Task 1: Add a failing Xcode project-structure regression

**Files:**
- Create: `scripts/test-personal-team-xcode-configuration.sh`

- [ ] **Step 1: Write the failing regression script**

```bash
#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PBX="$ROOT/mylifeos/mylifeos.xcodeproj/project.pbxproj"
SCHEME="$ROOT/mylifeos/mylifeos.xcodeproj/xcshareddata/xcschemes/mylifeos Personal.xcscheme"

grep -q 'mylifeosPersonal' "$PBX"
grep -q 'PRODUCT_BUNDLE_IDENTIFIER = com.hl.mylifeos.personal;' "$PBX"
grep -q 'SWIFT_ACTIVE_COMPILATION_CONDITIONS = "PERSONAL_TEAM \$(inherited)";' "$PBX"
test -f "$SCHEME"
grep -q 'BlueprintName = "mylifeosPersonal"' "$SCHEME"
if grep -q 'DeepFocusMonitor' "$SCHEME"; then
  echo 'FAIL: Personal scheme must not reference DeepFocusMonitor' >&2
  exit 1
fi

echo 'PASS Personal Team Xcode configuration'
```

- [ ] **Step 2: Run the regression and verify RED**

Run: `bash scripts/test-personal-team-xcode-configuration.sh`

Expected: FAIL because `mylifeosPersonal` and its shared scheme do not exist.

- [ ] **Step 3: Commit only the test**

```bash
git add scripts/test-personal-team-xcode-configuration.sh
git commit --only scripts/test-personal-team-xcode-configuration.sh -m "test: require Personal Team app target"
```

### Task 2: Add the isolated Personal Team target

**Files:**
- Modify: `mylifeos/mylifeos.xcodeproj/project.pbxproj`
- Create: `mylifeos/mylifeos.xcodeproj/xcshareddata/xcschemes/mylifeos Personal.xcscheme`

- [ ] **Step 1: Add the Personal product and target graph**

Add one `wrapper.application` product reference named `mylifeosPersonal.app`, three empty build phases (Sources, Frameworks, Resources), and a `PBXNativeTarget` named `mylifeosPersonal`. Associate the existing synchronized root group `9A69472E2F9E182400FBBB7A /* mylifeos */` with the new target. Its `dependencies` array must be empty, and it must not contain an Embed App Extensions phase.

- [ ] **Step 2: Add target build configurations**

Add Debug and Release configurations with these relevant settings in both configurations:

```text
ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
CODE_SIGN_STYLE = Automatic;
CURRENT_PROJECT_VERSION = 1;
DEVELOPMENT_TEAM = UNN3YH7GFV;
GENERATE_INFOPLIST_FILE = YES;
INFOPLIST_KEY_CFBundleDisplayName = "人生OS Personal";
MARKETING_VERSION = 1.0;
PRODUCT_BUNDLE_IDENTIFIER = com.hl.mylifeos.personal;
PRODUCT_NAME = "$(TARGET_NAME)";
SWIFT_ACTIVE_COMPILATION_CONDITIONS = "PERSONAL_TEAM $(inherited)";
SWIFT_APPROACHABLE_CONCURRENCY = YES;
SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor;
SWIFT_VERSION = 5.0;
TARGETED_DEVICE_FAMILY = "1,2";
```

Copy the existing main target's generated Info.plist privacy strings and runpath settings. Do not add `CODE_SIGN_ENTITLEMENTS` or `PROVISIONING_PROFILE_SPECIFIER`.

- [ ] **Step 3: Add the shared Personal scheme**

Create `mylifeos Personal.xcscheme` using the existing shared scheme structure, replacing the buildable references with the new target's blueprint ID, `mylifeosPersonal.app`, and `mylifeosPersonal`. Use Debug for Run/Test/Analyze and Release for Profile/Archive.

- [ ] **Step 4: Run the structure regression and verify GREEN**

Run: `bash scripts/test-personal-team-xcode-configuration.sh`

Expected: `PASS Personal Team Xcode configuration`.

- [ ] **Step 5: Verify Xcode recognizes the scheme and isolated graph**

Run: `xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme 'mylifeos Personal' -showdestinations`

Expected: the connected iPhone and iOS simulators are listed, with no project parsing error.

- [ ] **Step 6: Commit only project configuration files**

```bash
git add mylifeos/mylifeos.xcodeproj/project.pbxproj \
  'mylifeos/mylifeos.xcodeproj/xcshareddata/xcschemes/mylifeos Personal.xcscheme'
git commit --only mylifeos/mylifeos.xcodeproj/project.pbxproj \
  'mylifeos/mylifeos.xcodeproj/xcshareddata/xcschemes/mylifeos Personal.xcscheme' \
  -m "feat: add Personal Team iOS target"
```

### Task 3: Build, inspect, install, and launch on the connected iPhone

**Files:**
- Verify only; no additional source files.

- [ ] **Step 1: Run an unsigned iOS Debug build**

Run:

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj \
  -scheme 'mylifeos Personal' \
  -configuration Debug \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO build
```

Expected: `** BUILD SUCCEEDED **`.

- [ ] **Step 2: Build for the connected Personal Team device**

Run:

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj \
  -scheme 'mylifeos Personal' \
  -configuration Debug \
  -destination 'id=00008110-001C54C41ED2401E' \
  -allowProvisioningUpdates build
```

Expected: `** BUILD SUCCEEDED **` without Family Controls or App Groups provisioning errors.

- [ ] **Step 3: Inspect the built app**

Resolve `TARGET_BUILD_DIR` and `WRAPPER_NAME` with `xcodebuild -showBuildSettings`. Verify that `PlugIns/DeepFocusMonitor.appex` is absent. Run `codesign -d --entitlements :- <app-path>` and verify the output omits `com.apple.developer.family-controls` and `com.apple.security.application-groups`.

- [ ] **Step 4: Install and launch**

Run:

```bash
xcrun devicectl device install app --device 00008110-001C54C41ED2401E <app-path>
xcrun devicectl device process launch --device 00008110-001C54C41ED2401E com.hl.mylifeos.personal
```

Expected: installation and launch both succeed on `黄琳的 iPhone`.

- [ ] **Step 5: Re-run final regressions**

Run:

```bash
bash scripts/test-personal-team-xcode-configuration.sh
git diff --check -- mylifeos/mylifeos.xcodeproj/project.pbxproj \
  'mylifeos/mylifeos.xcodeproj/xcshareddata/xcschemes/mylifeos Personal.xcscheme' \
  scripts/test-personal-team-xcode-configuration.sh
```

Expected: regression passes and `git diff --check` prints nothing.
