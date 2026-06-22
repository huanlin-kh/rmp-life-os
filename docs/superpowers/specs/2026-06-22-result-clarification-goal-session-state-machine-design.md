# RMP 结果澄清目标会话状态机重构设计

**日期：** 2026-06-22
**状态：** 已确认
**范围：** iOS/Swift RMP「结果澄清」模块

## 1. 背景与目标

当前问题不是单个分类或文案 Bug，而是多个模块同时维护领域、路径、候选、阶段和收敛状态，导致：

- 目标切换后上下文污染；
- 用户新输入被旧目标覆盖；
- 同领域不同目标被误判为原目标补充；
- 候选跨领域；
- 手段、愿景和弱结果被当作最终结果；
- 收敛器因轮次等旁路条件过早收敛；
- `goal_switch_pending` 无法稳定退出；
- `currentNode` 拼接错误或形成病句；
- 审查失败的内容仍可能展示；
- 合格结果无法稳定进入验证目标。

本次重构建立一个纯 reducer 驱动的目标会话状态机。系统在每一轮都必须明确：

1. 当前处理哪个目标；
2. 当前锁定哪个领域；
3. 当前处于哪个阶段；
4. 当前是否正在切换目标；
5. 当前候选来自哪里；
6. 当前结果能否收敛；
7. 是否允许进入验证目标。

## 2. 已确认的产品决策

- 重写候选库，彻底移除手段、愿景和弱结果，只保留强结果白名单。
- 语义识别采用“本地确定性规则优先，AI 仅在低置信度时提供结构化分类建议”。
- 用户选择 C“创建新目标”时，旧目标保存为可恢复的“待澄清目标草稿”，不提前创建蓝图或远征目标。
- 本地和 AI 都不能可靠判断领域时，进入 `domainConfirmation`，由用户确认后再锁定。
- 新状态机是唯一业务状态真源；旧引擎只保留临时适配层。
- 同领域但目标身份变化也触发目标切换。例如“获得副业收入”切换为“摆脱负债”。
- 采用纯 reducer 状态机与模块化决策管线，不采用长期双轨或在旧 `LocalEngine` 上继续收口。

## 3. 架构原则

完整处理链固定为：

```text
用户输入
→ Goal Session Reducer
→ Goal Switch Detector
→ Domain Classifier
→ Strong Result Candidate Library
→ Result Convergence Engine
→ Convergence Auditor
→ Output Guard
→ 验证目标
```

约束：

- reducer 是唯一状态写入口。
- 分类器、候选库、收敛器和审查器均为无状态模块。
- AI 不能直接生成会话状态、决定收敛或向界面输出文案。
- 所有异步操作由 reducer 产生 `Effect`，完成后再以事件回到 reducer。
- 所有用户可见内容都来自通过 `OutputGuard` 的 `OutputIntent`。
- 旧状态对象不得反向覆盖新状态机。

## 4. 唯一状态模型

```swift
struct GoalSessionState: Equatable, Codable {
    let goalId: UUID
    var originalInput: String
    var currentGoalText: String
    var currentDomain: ResultDomain?
    var currentResult: String?
    var confirmedPath: [ResultChoice]
    var stage: Stage
    var pendingSwitch: PendingGoalSwitch?
    var candidates: [ResultCandidate]
    var roundCount: Int
    var revision: Int
}
```

### 4.1 阶段

```swift
enum Stage: String, Codable {
    case idle
    case classifyingDomain
    case domainConfirmation
    case exploring
    case choosingResult
    case confirmingResult
    case goalSwitchPending
    case converged
}
```

主路径：

```text
idle
→ classifyingDomain
→ domainConfirmation（仅低置信度）
→ exploring
→ choosingResult
→ confirmingResult
→ converged
```

任意活动阶段均可进入 `goalSwitchPending`。退出时只能：

- 恢复进入切换前的阶段；
- 丢弃旧会话并创建全新会话；
- 保存旧会话草稿后创建全新会话。

### 4.2 状态不变量

- 同一时刻只有一个 `activeGoalSession`。
- `currentDomain` 锁定后，本会话内不能修改；改变领域必须创建新会话。
- `currentResult` 只能在强结果审查通过后写入。
- `stage == .converged` 时，`currentResult` 必须非空且通过领域、类型、完成判断和输出审查。
- `stage == .goalSwitchPending` 时，`pendingSwitch` 必须非空。
- 非 `goalSwitchPending` 阶段，`pendingSwitch` 必须为空。
- `candidates` 必须全部属于 `currentDomain`，且全部为强结果。
- 每次状态转换增加 `revision`。
- 带旧 `revision` 返回的 AI 结果一律丢弃，防止旧请求覆盖新目标。

### 4.3 切换快照

`PendingGoalSwitch` 保存：

- 最新待切换目标文本；
- 推测领域及置信度；
- 进入切换前的完整可恢复阶段；
- 原候选和已确认路径；
- 首次检测时间与更新次数。

因此 A“继续当前目标”能够精确恢复，而不是重新分类或回到根节点。

## 5. 事件、Reducer 与 Effect

```swift
enum GoalSessionEvent {
    case userSubmitted(String)
    case domainClassified(DomainClassification, revision: Int)
    case domainSelected(ResultDomain)
    case candidateSelected(ResultCandidate.ID)
    case convergenceApproved(String)
    case convergenceRejected(ClarificationGap)
    case switchChoice(SwitchChoice)
    case draftSaved(PendingGoalDraft.ID)
    case sideEffectFailed(EffectKind, message: String)
}
```

Reducer 返回：

```swift
struct GoalSessionTransition {
    let state: GoalSessionState
    let effects: [GoalSessionEffect]
    let output: OutputIntent?
}
```

Effect 仅包含：

- 请求低置信度 AI 领域分类；
- 保存待澄清目标草稿；
- 记录诊断遥测；
- 请求进入验证目标。

Effect 不得自行修改状态。成功或失败都必须转成事件重新进入 reducer。

## 6. 每轮处理优先级

### 6.1 `goalSwitchPending` 最高优先级

当处于该阶段时：

- A：继续当前目标，清空 pending，恢复原阶段、候选和路径。
- B：放弃旧目标，以最新 `pendingNewGoal` 创建全新会话。
- C：保存旧会话为待澄清草稿；保存成功后创建全新会话。
- 输入新的目标句：仅更新 `pendingNewGoal`，不叠加旧弹窗。
- “换成这个、改成这个、就这个、不要原来的、直接切换”：等同 B。
- 保存失败：保留旧会话与 pending 状态，输出可重试错误，不得切换。

### 6.2 普通输入

- A/B/C/D/E 只解释为当前候选选择，不重新分类。
- 自然语言依次判断：
  1. 当前候选的补充；
  2. 当前结果的调整；
  3. 新目标。
- 新目标判断基于“目标身份变化”，而非仅领域变化。
- 跨领域新目标必定触发切换。
- 同领域但结果意图不同也触发切换。
- 只有明确延续当前目标的限定、数量或表达调整才保留当前会话。

## 7. 领域分类与锁定

一级领域固定为 20 个：

1. 财富收入
2. 创业事业
3. 学习成长
4. 求职就业
5. 健康管理
6. 形象提升
7. 恋爱脱单
8. 婚姻家庭
9. 社交人际
10. 情绪心理
11. 自律执行
12. 时间管理
13. 内容创作
14. 自媒体
15. 兴趣爱好
16. 人生方向
17. 财富自由
18. 灵性信仰
19. 环境生活
20. 梦想成就

分类策略：

1. 本地规则输出领域、置信度和匹配依据。
2. 高置信度时直接锁定。
3. 低置信度时产生 AI 分类 Effect。
4. AI 只能返回结构化领域建议、置信度和简短依据。
5. AI 响应必须匹配当前 `revision`。
6. AI 不可用、过期或仍低置信度时进入 `domainConfirmation`。
7. `domainConfirmation` 展示最多四个候选领域，用户选择后才锁定。

领域锁定后，候选库、收敛器和 Output Guard 均使用领域 ID，不依赖展示文案猜测领域。

## 8. 强结果候选库

```swift
struct ResultCandidate: Equatable, Codable, Identifiable {
    let id: ID
    let domain: ResultDomain
    let text: String
    let completionKind: CompletionKind
    let source: CandidateSource
}
```

每个候选必须在构建期满足：

- 类型为 `RESULT`；
- 用户可明确判断完成与否；
- 只属于一个一级领域；
- 不是愿景、手段、情绪、困境或执行动作；
- 不是弱结果；
- 文本完整，无占位符和病句；
- 可直接交给验证目标继续量化。

以下类型不得进入候选白名单：

- 手段：创业、考研、写作、做自媒体、学习编程、健身、建立习惯、稳定更新；
- 愿景：成功、改变命运、自由、优秀、幸福、证明自己；
- 弱结果：获得收入、获得认可、获得机会、提升能力、改善状态、达到目标体重；
- 情绪或困境描述：焦虑、迷茫、失业、欠债、坚持不下来。

弱结果映射到 `ClarificationGap`。例如：

```text
获得收入
→ 获得第一笔副业收入 / 月收入增加到明确数值 / 获得连续稳定现金流

达到目标体重
→ 减重明确斤数 / 达到明确体重 / 体脂降至明确比例 / 腰围减少明确数值
```

候选库重写时，不以附件中的原始 200 项为不可修改数据；它们只作为领域意图参考。每一项必须重新通过强结果契约。

## 9. 收敛规则

允许收敛必须同时满足：

1. 当前文本属于 `RESULT`；
2. 属于锁定领域；
3. 普通用户可以判断是否完成；
4. 不是手段；
5. 不是愿景；
6. 不是情绪；
7. 不是困境；
8. 不是弱结果；
9. `ConvergenceAuditor` 全部通过；
10. `OutputGuard` 允许输出。

`roundCount` 只用于诊断和产品体验，不得作为强制收敛条件。达到轮次上限仍不清楚时，进入安全澄清或领域/结果确认，不生成“差不多”的结果。

收敛成功后：

- 写入 `currentResult`；
- 阶段变为 `converged`；
- 产生进入验证目标的 Effect；
- 后续验证目标输入只读取已审查的 `currentResult`。

## 10. 输出模型与 Output Guard

业务模块不得直接拼接用户可见字符串。先构造：

```swift
enum OutputIntent {
    case askDomainConfirmation
    case offerResultCandidates
    case askForSpecificResult
    case confirmGoalSwitch
    case confirmResult
    case proceedToValidation
    case recoverableError
}
```

`OutputGuard` 审查“当前状态 + 输出意图 + 结构化负载”，至少验证：

- 候选全部属于锁定领域；
- 问题围绕当前目标；
- 未混入旧目标；
- 未出现跨领域候选；
- 未把手段、愿景或弱结果当成结果；
- `goalSwitchPending` 的输出与 pending 状态一致；
- `currentResult` 非空、非病句；
- `proceedToValidation` 仅在 `converged` 时出现；
- 旧 `revision` 的结果未进入输出；
- 输出意图与当前阶段匹配。

Guard 失败时：

1. 禁止展示原输出；
2. 返回结构化重建原因；
3. 最多执行一次确定性重建；
4. 重建仍失败时输出安全恢复问题；
5. 记录内部诊断，不向用户展示红字、审查报告或错误候选。

## 11. 待澄清目标草稿

定义：

```swift
struct PendingGoalDraft: Equatable, Codable, Identifiable {
    let id: UUID
    let sourceGoalId: UUID
    let originalInput: String
    let currentGoalText: String
    let currentDomain: ResultDomain?
    let confirmedPath: [ResultChoice]
    let stage: Stage
    let savedAt: Date
}

protocol PendingGoalDraftRepository {
    func save(_ draft: PendingGoalDraft) throws
    func load(id: PendingGoalDraft.ID) throws -> PendingGoalDraft?
    func list() throws -> [PendingGoalDraft]
}
```

V1 提供：

- 可注入 `UserDefaults` 的生产实现；
- 内存测试实现；
- 编码失败、写入失败和恢复测试。

草稿不包含验证目标或蓝图数据，因为保存时结果尚未收敛。

## 12. 旧架构迁移

现有仓库同时存在 `ResultClarificationLocalEngine.State`、`ResultClarificationStateMachine.SessionState`、`GoalSessionManager.GoalSession` 及多套编排器。迁移后：

- `GoalSessionState` 是唯一业务真源。
- 页面先改为调用新 facade/适配器。
- 旧接口适配器只负责参数和输出 DTO 映射。
- 旧状态对象不得执行分类、切换、候选、收敛或审查逻辑。
- 旧 AI 服务只能作为低置信度结构化分类提供者。
- 旧测试语料迁移为 reducer 事件序列，不保留与新契约冲突的旧预期。
- 在新契约覆盖稳定前保留旧文件，之后分批删除失去调用者的决策分支。
- 不触碰与 RMP 无关的工作区改动。

## 13. 错误处理

- AI 分类失败：进入 `domainConfirmation`，不猜测领域。
- AI 响应过期：静默丢弃并记录诊断。
- 候选库无合格结果：输出 `askForSpecificResult`，不展示空候选。
- 草稿保存失败：保持 `goalSwitchPending`，允许重试或选择 A/B。
- Guard 第一次失败：确定性重建。
- Guard 再次失败：安全恢复问题，不输出内部错误详情。
- 验证目标跳转失败：保持 `converged` 和结果，允许重试跳转，不回退为未收敛。

## 14. 测试策略

### 14.1 Reducer 状态转换

- 首次输入到领域锁定；
- 低置信度进入 `domainConfirmation`；
- 用户选择领域后锁定；
- A–E 只消费当前候选；
- 自然语言补充保持目标；
- 同领域不同目标触发切换；
- 跨领域目标触发切换；
- 每次转换递增 `revision`；
- 旧 AI 响应被丢弃。

### 14.2 目标切换

- A 精确恢复原阶段、候选和路径；
- B 清空旧会话并创建新会话；
- C 保存草稿后创建新会话；
- C 保存失败时不切换；
- pending 期间新目标覆盖旧 `pendingNewGoal`；
- 直接切换表达等同 B；
- 不出现 `goalSwitchPending` 死循环。

### 14.3 强结果候选库

- 20 个领域均有合格强结果；
- 每个候选只属于一个领域；
- 手段、愿景、弱结果、情绪和困境均无法进入库；
- 变美不会出现财富候选；
- 赚钱不会出现“找到赚钱方向”；
- 减肥不会出现“达到目标体重”。

### 14.4 收敛与 Guard

- 只有强结果可以收敛；
- 轮次上限不会强制收敛；
- 跨领域候选被拦截；
- 空结果、病句和占位符被拦截；
- Guard 失败内容不展示；
- 只有 `converged` 能产生验证目标 Effect。

### 14.5 持久化与集成

- 草稿保存、读取、列表和失败恢复；
- 页面适配器只读取新状态机输出；
- 旧 DTO 无法反向覆盖新状态；
- 附件中的四个示例全部通过；
- 现有 1000 案例、红队案例和关键流程语料按新契约迁移。

## 15. 验收标准

必须全部满足：

- 变美不再输出财富候选；
- 赚钱不再收敛到赚钱方向；
- 减肥不再收敛到达到目标体重；
- 切换目标不再死循环；
- 新目标不会污染旧目标；
- `goalSwitchPending` 能通过 A/B/C、直接切换和更新新目标正确退出；
- 同领域不同目标也不会互相覆盖；
- 领域不确定时不会错误锁定；
- 输出审查失败不会展示给用户；
- 只有强 `RESULT` 能进入验证目标；
- 只有 reducer 能决定领域、候选、阶段和收敛；
- 所有异步旧响应都不能覆盖较新会话状态。

## 16. 非目标

- 本次不重构验证目标、蓝图或远征模块的内部逻辑。
- 本次不建设云端目标同步。
- 本次不让 AI 生成自由形式候选库。
- 本次不维持新旧两套长期并行状态机。
- 本次不为兼容旧测试而保留已确认的错误行为。
