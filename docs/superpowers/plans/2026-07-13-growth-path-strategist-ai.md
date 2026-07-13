# Growth Path Strategist AI Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace generic growth-path compression with a premium, goal-specific strategic-path generator while preserving the current one-screen UI and persistence flow.

**Architecture:** Extend the existing Growth Path module in MDS order: revise its knowledge library and contract, add a dedicated premium AI route, strengthen the parser's information-quality gate, then update the single-call Strategist prompt. The existing `StarterGuidePage` prefetch and `ExpeditionBlueprintStore` remain the only integration path.

**Tech Stack:** Swift 5, SwiftUI, Foundation networking, Codable JSON, shell-compiled Swift contract tests, Vitest integration tests, Xcode iOS Debug build.

---

### Task 1: Update Growth Path Knowledge and Contract

**Files:**
- Modify: `docs/GrowthPathCompressorKnowledgeLibrary.md`
- Modify: `docs/GrowthPathCompressorContract.md`

- [ ] **Step 1: Replace abstract-only guidance**

Document that each node is a goal-specific state transition with an observable result, while still forbidding task lists and invented metrics.

- [ ] **Step 2: Update contract limits**

Set title length to 4–8 Han characters, description length to 8–24 characters, node count to 3–5, and list the rejected generic phrases.

- [ ] **Step 3: Verify documentation consistency**

Run:

```bash
rg -n "4.*8|8.*24|明确边界|可观察" docs/GrowthPathCompressorKnowledgeLibrary.md docs/GrowthPathCompressorContract.md
```

Expected: both documents describe the new limits and information-quality rule.

### Task 2: Write Failing Strategist Contract Tests

**Files:**
- Modify: `scripts/test-growth-path-compressor.swift`
- Modify: `app/starter-guide-growth-path-compressor.test.ts`

- [ ] **Step 1: Add parser RED cases**

Add a valid side-income path with four specific nodes. Add invalid cases for the screenshot phrases `明确边界`, `产出成果`, and `验收稳定`, plus title and description boundary cases.

- [ ] **Step 2: Add model-routing and Prompt RED assertions**

Require `AIUseCase.growthPath`, default model `claude-opus-4-8`, environment override `OPENAI_GROWTH_PATH_MODEL`, private causal planning, and the unrelated-goal replaceability check.

- [ ] **Step 3: Run tests and verify RED**

Run:

```bash
./scripts/run-growth-path-compressor-tests.sh
npx vitest run app/starter-guide-growth-path-compressor.test.ts --reporter=dot
```

Expected: failures caused by the old limits, generic output acceptance, and missing dedicated model route.

### Task 3: Implement Dedicated Premium Model Routing

**Files:**
- Modify: `mylifeos/mylifeos/Models/APIConfig.swift`
- Modify: `mylifeos/mylifeos/Models/GrowthPathCompressorAIService.swift`

- [ ] **Step 1: Add the growthPath use case**

Add `.growthPath` to `AIUseCase`. Route it only to `.openAI`, resolve `OPENAI_GROWTH_PATH_MODEL`, and default to `claude-opus-4-8`.

- [ ] **Step 2: Switch the service to the dedicated route**

Use `resolvedAPIKey(for: .growthPath)`, `chatCompletionsURL(for: .growthPath)`, and `chatModel(for: .growthPath)`.

- [ ] **Step 3: Compile the focused Swift test target**

Run `./scripts/run-growth-path-compressor-tests.sh`.

Expected: model-routing assertions pass; Prompt and validation assertions may remain red until Task 4.

### Task 4: Implement the Strategic Information Gate and Prompt

**Files:**
- Modify: `mylifeos/mylifeos/Models/SummaryGrowthPathModels.swift`
- Modify: `mylifeos/mylifeos/Models/GrowthPathCompressorAIService.swift`

- [ ] **Step 1: Update parser boundaries**

Validate 4–8 Han-character titles and 8–24-character descriptions while retaining 3–5 unique nodes and existing metric/reward/dependency guards.

- [ ] **Step 2: Reject empty phrases**

Reject the exact generic titles and generic descriptions documented in the contract.

- [ ] **Step 3: Replace the Compressor Prompt**

Rename the role in Prompt text to Growth Path Strategist AI. Require internal end-state analysis, causal state transitions, domain nouns, observable results, non-overlap, final-goal closure, and the unrelated-goal replaceability test.

- [ ] **Step 4: Give retries corrective context**

On the second request, add a correction message telling the model that the prior response failed the information-quality contract and must be rewritten with goal-specific observable outcomes.

- [ ] **Step 5: Run focused tests and verify GREEN**

Run:

```bash
./scripts/run-growth-path-compressor-tests.sh
npx vitest run app/starter-guide-growth-path-compressor.test.ts --reporter=dot
```

Expected: all focused tests pass.

### Task 5: Integration Regression and Build

**Files:**
- Verify: `mylifeos/mylifeos/Views/StarterGuidePage.swift`
- Verify: `mylifeos/mylifeos/Views/StarterGuideGrowthPathConfirmationView.swift`
- Verify: `mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift`

- [ ] **Step 1: Run targeted starter-guide integration tests**

Run:

```bash
npx vitest run app/starter-guide-growth-path-compressor.test.ts app/starter-guide-growth-path-confirmation.test.ts app/starter-guide-route-generation-latency.test.ts app/starter-guide-goal-decomposer-flow.test.ts app/starter-guide-goal-decomposition-persistence.test.ts --reporter=dot
```

Expected: all tests pass.

- [ ] **Step 2: Run contract regression**

Run:

```bash
./scripts/run-growth-path-compressor-tests.sh
./scripts/run-goal-decomposition-contract-test.sh
```

Expected: both scripts pass.

- [ ] **Step 3: Build the real iOS target**

Run:

```bash
xcodebuild -quiet -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath /Volumes/SSD/Xcode_Build-growth-path-strategist CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=YES build
```

Expected: exit code 0; pre-existing warnings are allowed, no new Growth Path errors.

- [ ] **Step 4: Review architecture boundaries**

Confirm the service does not mutate state, `StarterGuidePage` remains the single persistence entry, no Position files changed, and the view renders only validated persisted `SummaryGrowthPath` data.
