# Starter Guide Goal Decomposer Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Automatically run a strict Goal Decomposer on the starter-guide generation page, persist its complete output, and unlock route generation only after success.

**Architecture:** Add a focused Codable contract/validator and a dedicated AI service rather than changing the legacy expedition extractor. Drive the page with one state machine, persist the structured result together with legacy milestone strings, and pass validated milestone titles to the existing route generator only after the user taps the enabled button.

**Tech Stack:** Swift 6, SwiftUI, Foundation URLSession, Codable, UserDefaults, Swift executable tests, Vitest source-contract tests, Xcode build verification.

---

## File map

- Create mylifeos/mylifeos/Models/GoalDecompositionModels.swift for the contract, parser, and dependency validation.
- Create mylifeos/mylifeos/Models/GoalDecomposerAIService.swift for the prompt and OpenAI-compatible request with no fallback.
- Modify mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift for optional structured persistence and one atomic update.
- Modify mylifeos/mylifeos/Views/StarterGuidePage.swift for automatic generation, retry, stale-request protection, and the route gate.
- Create scripts/test-goal-decomposition-contract.swift and scripts/run-goal-decomposition-contract-test.sh.
- Create app/starter-guide-goal-decomposer-flow.test.ts.

### Task 1: Strict Goal Decomposition contract

**Files:**
- Create: mylifeos/mylifeos/Models/GoalDecompositionModels.swift
- Create: scripts/test-goal-decomposition-contract.swift
- Create: scripts/run-goal-decomposition-contract-test.sh

- [ ] **Step 1: Write the failing parser test**

Use valid, too-few-milestones, empty-evidence, dangling-dependency, and cyclic-dependency JSON fixtures. Add these assertions:

    let valid = try GoalDecompositionParser.parse(validJSON)
    expect(valid.milestones.count == 5, "must preserve five milestones")
    expect(valid.milestones[0].evidence == ["已有完整原型图"], "must preserve evidence")
    expect(valid.capabilityTree[1].dependsOn == "direction", "must preserve dependencies")
    expectThrows("reject fewer than five milestones") {
        try GoalDecompositionParser.parse(tooFewMilestonesJSON)
    }
    expectThrows("reject empty evidence") {
        try GoalDecompositionParser.parse(emptyEvidenceJSON)
    }
    expectThrows("reject dangling dependency") {
        try GoalDecompositionParser.parse(danglingDependencyJSON)
    }
    expectThrows("reject dependency cycle") {
        try GoalDecompositionParser.parse(cyclicDependencyJSON)
    }

- [ ] **Step 2: Run the test and confirm red**

Run:

    ./scripts/run-goal-decomposition-contract-test.sh

Expected: compile failure because the contract/parser does not exist.

- [ ] **Step 3: Implement the minimal contract**

Define GoalDecomposition, GoalCapabilityNode, and GoalMilestone as Codable, Equatable value types; nodes and milestones are Identifiable. GoalMilestone contains id, title, completionCriteria, and evidence.

Define errors for invalid JSON, empty field, milestone count, duplicate ID, empty Evidence, dangling dependency, dependency cycle, and empty Position Seeds.

GoalDecompositionParser.parse strips one optional Markdown fence, decodes and trims values, converts an empty dependsOn to nil, enforces 5...10 milestones, unique IDs, non-empty Evidence/Seeds, valid dependency IDs, and an acyclic Capability Tree. It never fills missing data.

- [ ] **Step 4: Run the test and confirm green**

Run the same script. Expected output:

    goal decomposition contract assertions passed

### Task 2: Dedicated Goal Decomposer service

**Files:**
- Create: mylifeos/mylifeos/Models/GoalDecomposerAIService.swift
- Modify: scripts/test-goal-decomposition-contract.swift
- Modify: scripts/run-goal-decomposition-contract-test.sh

- [ ] **Step 1: Add failing prompt-boundary assertions**

    let prompt = GoalDecomposerPrompt.makeUserPrompt(
        goal: "上架一个 App",
        completionTime: "180 天"
    )
    expect(prompt.contains("目标：上架一个 App"), "must include goal")
    expect(prompt.contains("完成时间：180 天"), "must include completion time")
    expect(!prompt.contains("当前进度"), "must not inject unsupported context")
    expect(GoalDecomposerPrompt.system.contains("不是生成 ToDo"), "must prohibit tasks")
    expect(GoalDecomposerPrompt.system.contains("evidence"), "must require Evidence")

- [ ] **Step 2: Run the focused test and confirm red**

Expected: GoalDecomposerPrompt is missing.

- [ ] **Step 3: Implement prompt and service**

Define GoalDecomposerServiceError with missingAPIKey, invalidEndpoint, transport, badStatus, emptyResponse, and invalidDecomposition cases.

Define:

    struct GoalDecomposerAIService {
        func decompose(
            goal: String,
            completionTime: String
        ) async throws -> GoalDecomposition
    }

Use APIConfig blueprint key, URL, model, and URLSession. Send temperature 0.2, the confirmed system prompt, and only goal plus completion time. Decode choices.first.message.content and pass it to GoalDecompositionParser. Every failure throws; there is no local template or synthesized response.

- [ ] **Step 4: Compile the prompt seam and confirm green**

Update the focused runner to compile the service source required by the assertions. Run the script and expect all prompt and parser assertions to pass.

### Task 3: Backward-compatible structured persistence

**Files:**
- Modify: mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift
- Extend: scripts/test-goal-decomposition-contract.swift

- [ ] **Step 1: Add failing persistence assertions**

Decode legacy ExpeditionTerritorySnapshot JSON without goalDecomposition and assert nil. Encode/decode a snapshot containing a valid decomposition and assert Evidence and Position Seeds survive unchanged.

- [ ] **Step 2: Run the focused test and confirm red**

Expected: the snapshot has no goalDecomposition member.

- [ ] **Step 3: Add the field and atomic store update**

Add an optional goalDecomposition field, nil in empty(), and missing-key-compatible decoding.

Add:

    func updateGoalDecomposition(
        _ decomposition: GoalDecomposition,
        ultimateGoal: String,
        for source: TaskItemSource
    ) {
        var snapshot = snapshot(for: source)
        snapshot.goalDecomposition = decomposition
        snapshot.ultimateGoal = ultimateGoal
        snapshot.pathMilestones = decomposition.milestones.map(\.title)
        root.territories[source.rawValue] = snapshot
        persist()
    }

This is the unique starter-guide write entry so the structured data and legacy strings cannot diverge.

- [ ] **Step 4: Run the focused test and confirm green**

Expected: legacy decode and structured round-trip assertions pass.

### Task 4: Starter-guide state machine and unique entry

**Files:**
- Modify: mylifeos/mylifeos/Views/StarterGuidePage.swift
- Create: app/starter-guide-goal-decomposer-flow.test.ts

- [ ] **Step 1: Write the failing flow-contract test**

Assert the page contains GoalDecompositionViewState, generateGoalDecomposition, GoalDecomposerAIService().decompose, updateGoalDecomposition, decomposition.milestones.map(\.title), 重新生成, and 正在生成里程碑证据.

Assert it does not contain starterGuidePathMilestones(goal: or 找出今天能启动的第一步. Slice generatePathPlanningMapWithAI and assert a successful decomposition is required before expeditionGenerateLevels.

- [ ] **Step 2: Run Vitest and confirm red**

Run:

    npx vitest run app/starter-guide-goal-decomposer-flow.test.ts

Expected: failures against the existing fake-progress and fixed-template implementation.

- [ ] **Step 3: Implement one state machine**

Use these cases: idle, loading, succeeded(GoalDecomposition), failed(message), generatingRoute(GoalDecomposition), and routeFailed(decomposition,message).

Use one request Task and UUID. goToGeneratingStep switches to step 3 and starts Goal Decomposer. Success atomically persists before succeeded; failure becomes failed. Back/disappearance cancels the task. Completion compares request IDs to block stale results.

- [ ] **Step 4: Gate route generation**

Extract decomposition only from succeeded or routeFailed, then pass decomposition.milestones.map(\.title) to expeditionGenerateLevels. Delete starterGuidePathMilestones(goal:). Empty route output becomes routeFailed and preserves decomposition.

- [ ] **Step 5: Bind UI to real state**

Loading can animate staged progress, but 100 percent and the enabled main button require succeeded. Replace 即将生成今日第一步 with 正在生成里程碑证据. Decomposition failure offers 重新生成; route failure offers 重新生成路径. Active states reject duplicate taps.

- [ ] **Step 6: Run focused tests**

    ./scripts/run-goal-decomposition-contract-test.sh
    npx vitest run app/starter-guide-goal-decomposer-flow.test.ts app/starter-guide-goal-ui-contract.test.ts

Expected: all pass.

- [ ] **Step 7: Build the app**

    xcodebuild -project mylifeos/mylifeos.xcodeproj \
      -scheme mylifeos -sdk iphonesimulator -configuration Debug \
      CODE_SIGNING_ALLOWED=NO build

Expected: BUILD SUCCEEDED.

### Task 5: Regression and acceptance audit

- [ ] **Step 1: Scan for whitespace and the removed bypass**

    git diff --check
    rg -n "starterGuidePathMilestones|找出今天能启动的第一步" mylifeos/mylifeos/Views/StarterGuidePage.swift

Expected: no relevant whitespace errors and no fixed-template matches.

- [ ] **Step 2: Run all starter-guide contracts**

Run:

    npx vitest run app/starter-guide-*.test.ts

Expected: all starter-guide tests pass.

- [ ] **Step 3: Re-run the iOS build**

Use the Task 4 build command and expect BUILD SUCCEEDED.

- [ ] **Step 4: Audit the design acceptance list**

Confirm automatic call, complete persistence, 5–10 milestone validation, Evidence, Position Seeds, no fallback, retry states, route gate, route-only retry, stale-request protection, and legacy decoding.

