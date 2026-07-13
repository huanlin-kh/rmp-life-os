# RMP 结果澄清 · 状态机 V2 设计规格（P0）

> **前置**：宪法 `result-clarification-constitution.mdc`  
> **触发**：家庭和睦截图暴露的 5 个架构缺陷（2026-06-25）  
> **原则**：先定状态图，再写代码；禁止继续堆提示词补丁  
> **关联实现计划**：`2026-06-22-result-clarification-goal-session-state-machine.md`（Reducer 落地）

---

## 一、截图复盘：五个 Bug 与代码根因

| # | 用户判断 | 代码证据 | 根因 |
|---|---------|---------|------|
| **Bug 1** | 未完成澄清就弹 ABC 切换菜单 | `detectGoalSwitch` → `applyPendingSwitchPrompt` 不区分 `exploring` vs `confirming` 完成度 | 缺少 **ClarificationIncomplete** 门禁 |
| **Bug 2** | 切换检测过敏感 | `isExplicitNewGoalExpression` + `domainChanged` 二元判断，无相似度梯度 | 缺少 **GoalSimilarity** 三档 |
| **Bug 3** | 切换后仍卡在 pending | `executePendingSwitch` 清 `pendingSwitch`，但下一轮 `detectGoalSwitch` 再次触发 | 缺少 **goal_switched** 稳定态 + 切换后免疫窗口 |
| **Bug 4** | 自由输入未进主流程 | `processPreTurn` 在 `FiveLayerOrchestrator.turn` **先于** `LocalEngine`；自由输入态未短路 Goal Switch | 缺少 **AwaitingFreeInput** 全局门禁 |
| **Bug 5** | pending → pending 无限循环 | `GoalSession.pendingSwitch` 与 `State.pendingGoalSwitch` 双写；确认后未 **销毁旧 Session** | Session 生命周期不完整 |

**截图路径还原**：

```
教师资格证(clarify) →「我想家庭和睦」→ Switch Pending(confirming 文案)
→ B 切换 → executePendingSwitch → 首轮候选 → E 自由输入
→ freeInputPrompt →「想家庭合睦」
→ processPreTurn.detectGoalSwitch（pendingSwitch 已 nil）
→ isExplicitNewGoalExpression + 非 isSameGoalIdentity → 再次 Switch Pending
```

关键断裂点：`「想家庭合睦」` 与 `「家庭和睦」` 未过 `isSameGoalIdentity`（错字 + 「想」前缀），且 **自由输入态未屏蔽 detectGoalSwitch**。

---

## 二、主澄清状态机（Clarification Lifecycle）

单一 `GoalSession` 拥有澄清阶段；**禁止** `currentGoal` / `pendingGoal` 平行变量。

```mermaid
stateDiagram-v2
    direction TB

  [*] --> Idle

  Idle --> Intent: user_submits_goal
  Intent --> DomainLock: domain_resolved
  Intent --> DomainConfirm: domain_low_confidence

  DomainConfirm --> DomainLock: user_confirms_domain
  DomainConfirm --> Intent: user_rejects_domain

  DomainLock --> Candidate: domain_locked
  Candidate --> Candidate: user_selects_ABCD\n(synthesize currentNode)
  Candidate --> FreeInput: user_selects_E\nor free_input_menu
  Candidate --> ResultConfirm: strong_result_selected\nOR converger_pass

  FreeInput --> Intent: user_free_text\n(bypass goal_switch)
  FreeInput --> Candidate: free_text_weak\n→ regenerate candidates

  ResultConfirm --> Verification: user_confirms_result\n(result sentence gate pass)
  ResultConfirm --> Candidate: user_adjusts

  Verification --> Complete: validation_handoff
  Complete --> [*]

  note right of Candidate
    roundCount ≤ 3
    每轮 currentNode 必须更具体
  end note

  note right of ResultConfirm
    Goal Outcome 已清晰
    禁止再问时间/数量
  end note
```

### 阶段与 `GoalSessionStage` 映射

| 设计阶段 | Swift Stage（V2） | `currentStage`（迁移期） | 允许的用户动作 |
|---------|-------------------|-------------------------|---------------|
| Idle | `idle` | — | 输入首句目标 |
| Intent | `classifyingDomain` | `clarify` 初期 | 自由文本 |
| DomainLock / Confirm | `domainConfirmation` | `clarify` | A/B/C 选领域 |
| Candidate | `exploring` / `choosingResult` | `clarify` | A/B/C/D/E |
| FreeInput | `awaitingFreeInput` | `clarify` + `refinementStep:*自由输入*` | **仅**结果描述句 |
| ResultConfirm | `confirmingResult` | `confirm` | 确认 / 调整 |
| Verification | `handoffValidation` | `verify` | （下一模块） |
| Complete | `converged` | `done` | — |

### 全局门禁（每轮 `processPreTurn` 之前）

```text
IF stage == awaitingFreeInput → 禁止 detectGoalSwitch → 直达 Intent/Candidate
IF stage == goalSwitchPending → 仅处理 switchChoice，禁止 detectGoalSwitch
IF revision 刚完成 switch（switchImmunityUntilRevision）→ 禁止 detectGoalSwitch
```

---

## 三、Goal Switch 子状态机（独立生命周期）

Goal Switch **不是**主流程的一个 `stage` 字段补丁，而是可中断主流程的 **overlay**，有自己的入口/出口契约。

```mermaid
stateDiagram-v2
    direction TB

  state "Running Clarification" as Running

  [*] --> Running

  Running --> SimilarityCheck: new_input_detected

  SimilarityCheck --> Running: similarity ≥ 0.7\n(continue current)
  SimilarityCheck --> SoftConfirm: 0.3 < similarity < 0.7
  SimilarityCheck --> SwitchGate: similarity ≤ 0.3\nOR cross_domain

  SoftConfirm --> Running: user_says_same_goal
  SoftConfirm --> SwitchGate: user_confirms_different

  SwitchGate --> AbandonWarning: clarification_incomplete\n(roundCount>0 AND NOT converged)
  SwitchGate --> SwitchPending: clarification_complete\nOR idle_first_goal

  AbandonWarning --> Running: user_keeps_current
  AbandonWarning --> SwitchPending: user_confirms_abandon

  SwitchPending --> Running: choice_A_continue\n(restore snapshot)
  SwitchPending --> OldSessionClosed: choice_B_switch\nOR choice_C_new

  OldSessionClosed --> NewSessionCreated: resetSession\nnew goalId UUID

  NewSessionCreated --> Intent: enter Intent\n(clear pendingSwitch)
  Intent --> Running: back to main SM

  note right of OldSessionClosed
    必须：confirmedPath=[]
    currentResult=nil
    pendingSwitch=nil
    pendingGoalSwitch=false
  end note

  note right of NewSessionCreated
    switchImmunityRevision = revision+1
    防止同轮再触发 Switch
  end note
```

### Switch 菜单语义（按澄清完成度分支）

| 澄清状态 | 检测到新目标时 UI | A | B | C |
|---------|------------------|---|---|---|
| **未完成**（exploring, roundCount≥1, 未 converged） | 「你正在进行结果澄清，确定要放弃当前进度吗？」 | 继续当前澄清 | 放弃并切换 | 保存草稿并新建 |
| **已完成**（confirmingResult / converged） | 「你正在确认旧目标…检测到新目标…」 | 继续确认旧目标 | 切换到新目标 | 新建为另一目标 |
| **首句**（roundCount=0） | 不弹 Switch，直接 Intent | — | — | — |

当前代码 **只有** confirming 分支与 initial 分支，**缺少 AbandonWarning**（Bug 1）。

---

## 四、Goal Similarity 三档（Bug 2 规格）

替换 `domainChanged || explicitNewGoal` 二元逻辑。

```text
score = GoalSimilarity.compute(input, anchorSet)

anchorSet = [
  session.currentGoal,
  session.currentResult,
  state.currentNode,
  pendingSwitch?.newInput  // 仅 overlay 态
]

≥ 0.70  → CONTINUE（不进入 Switch）
≤ 0.30  → SWITCH（进入 SimilarityCheck 下游）
中间    → SOFT_CONFIRM（「你是想继续当前目标，还是表达一个新目标？」）
```

### 相似度信号（确定性，不依赖 LLM）

| 信号 | 权重 | 示例 |
|------|------|------|
| `normalizedGoal` 相等 | 1.0 | 赚钱 ↔ 赚大钱（归一后） |
| 编辑距离 / 错字容忍 | 0.85+ | 和睦 ↔ 合睦 |
| 去前缀后子串包含 | 0.80+ | 家庭和睦 ↔ 想家庭和睦 |
| 同 `goalIdentity.domain` + 主题词交集 | 0.75+ | 家庭和睦 ↔ 改善家庭关系 |
| 跨 `domain.id` | 强制 ≤ 0.30 | 教师资格证 ↔ 家庭和睦 |
| 数值细化 | 强制 ≥ 0.70 | 赚钱 ↔ 赚100万 |

**禁止**：`isSameGoalIdentity` 中用 `left.domain == right.domain` 单独判同（当前代码会把同领域不同目标误判为相同）。

---

## 五、Session 数据结构（取代双变量）

```swift
struct GoalSession: Codable, Equatable {
    let goalId: UUID              // 切换时必须换新
    var revision: Int             // 每轮 +1；switch 免疫窗口

    var originalInput: String
    var currentGoalText: String   // 唯一「当前目标」——无 pendingGoal
    var currentDomainId: String
    var currentResult: String?

    var stage: GoalSessionStage
    var overlay: SessionOverlay?  // nil = 无 overlay

    var confirmedPath: [String]
    var roundCount: Int

    var switchImmunityRevision: Int?  // Bug 3/5：切换完成后设置
}

enum SessionOverlay: Codable, Equatable {
    case goalSwitchPending(PendingGoalSwitch)
    case awaitingFreeInput(prompt: String)
    case abandonWarning(PendingGoalSwitch)  // Bug 1
}
```

**Invariant（每轮校验，失败则 recoverableError）**：

```text
overlay == .goalSwitchPending  ⇔  stage == goalSwitchPending
overlay == .awaitingFreeInput  ⇒  detectGoalSwitch 必须 no-op
overlay == nil                 ⇒  pendingSwitch 字段不得存在
stage == .converged            ⇒  currentResult != nil
goalId 变化                    ⇒  confirmedPath 必须为空
```

---

## 六、单轮处理顺序（编排契约）

```mermaid
flowchart TD
    A[用户输入] --> B{overlay?}
    B -->|goalSwitchPending| C[parseGoalSwitchChoice only]
    B -->|awaitingFreeInput| D[Intent → Domain → Candidate\n禁止 GoalSwitch]
    B -->|abandonWarning| E[abandon choice handler]
    B -->|nil| F{switchImmunity?}
    F -->|yes| D
    F -->|no| G[GoalSimilarity.compute]
    G -->|continue| D
    G -->|soft| H[SoftConfirm UI]
    G -->|switch| I{clarification complete?}
    I -->|no| J[AbandonWarning overlay]
    I -->|yes| K[SwitchPending overlay]
    C --> L{confirmed switch?}
    L -->|B/C| M[closeOldSession + freshSession]
    M --> D
    D --> N[Reducer / Core turn]
    N --> O[OutputGuard]
    O --> P[渲染]
```

当前 `FiveLayerOrchestrator` 问题：`processPreTurn` 在步骤 G 之前未检查 overlay / immunity / freeInput（Bug 4）。

---

## 七、截图用例：期望事件流

```text
Event 1: submit「我想考过教师资格证」
  → Intent → DomainLock(education) → Candidate

Event 2: submit「我想家庭和睦」
  → Similarity ≤ 0.3, cross_domain
  → AbandonWarning（非 Confirming 菜单）
  → overlay = abandonWarning

Event 3: choice「放弃并切换」
  → closeOldSession → freshSession(家庭和睦)
  → overlay = nil, stage = classifyingDomain
  → switchImmunityRevision = revision

Event 4: Candidate 轮 → E 自由输入
  → overlay = awaitingFreeInput

Event 5: submit「想家庭合睦」
  → similarity(合睦, 和睦) ≥ 0.7 OR freeInput path
  → Intent → Candidate（禁止 Switch overlay）
```

---

## 八、与现有代码的迁移映射

| 现有 | V2 目标 | 动作 |
|------|---------|------|
| `GoalSessionManager.processPreTurn` | `SessionReducer` + overlay 门禁 | 退役 |
| `pendingSwitch` 字段 | `SessionOverlay.goalSwitchPending` | 合并 |
| `state.pendingGoalSwitch` | 删除，只读 `overlay` | 去双写 |
| `detectGoalSwitch` | `GoalSimilarity` + overlay 路由 | 重写 |
| `executePendingSwitch` | `closeSession` + `freshSession` + immunity | 补强 |
| `FiveLayerOrchestrator.turn` | `SessionFacade.submit` | 见 06-22 计划 Task 8 |

---

## 九、P0 实施顺序（不写提示词）

1. **本文档评审定稿**（状态 + invariant + 截图用例）
2. **Reducer 骨架** + invariant 测试（06-22 Task 1）
3. **GoalSimilarity** + 截图回归（新增 `family-harmony-switch-loop` case）
4. **Overlay 门禁**（freeInput / immunity / abandonWarning）
5. **Facade 切换页面**（Task 9）
6. **退役 processPreTurn**

### 截图回归断言（必须先红后绿）

```swift
// 家庭和睦切换后自由输入不得再弹 Switch
let turn5 = facade.submit("想家庭合睦")
precondition(turn5.state.overlay == nil)
precondition(!turn5.reply.contains("切换目标"))
precondition(turn5.state.stage != .goalSwitchPending)
```

---

## 十、禁止事项（实现期）

- 禁止在 `detectGoalSwitch` 内加更多关键词表来「修」家庭和睦
- 禁止自由输入轮调用 `isExplicitNewGoalExpression` 触发 Switch
- 禁止 `pendingGoal` 与 `currentGoal` 双变量并存
- 禁止 Switch 确认后保留旧 `confirmedPath` / `currentNode`
- 禁止未过 OutputGuard 的 Switch 菜单渲染

---

*定稿后，所有 Codex / Agent 实现必须引用本文件状态名，不得自造 stage 字符串。*
