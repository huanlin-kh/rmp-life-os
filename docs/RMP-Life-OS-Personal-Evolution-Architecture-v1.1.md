# RMP Life OS Personal Evolution Architecture v1.1

中文名：RMP Life OS 个人进化协议与运行时总设计

Status: DRAFT FOR REVIEW

Authority: DOWNSTREAM PERSONAL EVOLUTION PROTOCOL AND RUNTIME DESIGN

Date: 2026-07-26

Upstream Product Authority: `docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md`

Kernel Semantic Authority: `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Specification-v2.0.md`

Kernel Runtime Authority: `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Detailed-Design-v1.1.md`

Technical Mapping Authority: `docs/RMP-Life-OS-Technical-Architecture-Specification-v1.0.md`

Data Authority: `docs/RMP-Life-OS-Personal-Intelligence-Data-Model-and-Database-Specification-v1.1.md`

Implementation Status: Architecture only; this document does not authorize implementation

## 0. 文档定位与权威边界

### 0.1 文档目的

本文定义 RMP Life OS 的下游个人进化协议与运行时总设计，回答以下问题：

- 用户的意图、观察、证据、反思和意义表达如何进入系统；
- 已接受的人生事实如何通过 Life Event 可靠传播；
- 六大 Kernel Engine 如何参与个人进化闭环；
- Evolution State 如何描述当前人生进化状态；
- Personal Model 如何在证据与人类治理下持续更新；
- AI Companion 与 Second Self Runtime 如何协作而不取得人生主权；
- 短期实现如何不破坏十年演进能力。

本文不是普通 API 文档，也不把用户人生建模为 CRUD 资源。它定义的是一个以现实输入、规范提交、事件传播、受治理学习和持续进化为核心的操作系统协议。

### 0.2 上游权威

本文是以下冻结文档的下游设计：

1. `RMP Life OS Product Architecture`；
2. `Personal Intelligence Evolution Kernel Specification`；
3. `Personal Intelligence Evolution Kernel Detailed Design`；
4. `Technical Architecture Specification`；
5. `Personal Intelligence Data Model & Database Specification`。

发生冲突时，以上游冻结文档为准。本文不得重新定义上游 Entity、状态机、CSE、数据库权威、Engine 边界或用户主权。

### 0.3 执行治理

- 任何实现前必须读取 `docs/MilestoneDashboard.md`；
- 只允许执行 Dashboard 的 `Allowed Next Step`；
- 新模块必须遵循 `docs/RMP-Module-Development-Standard.md`；
- 冻结时 `Allowed Next Step` 为 `Closed Beta Preparation`；完成已认证的 CBP2-EX1 集成后，当前 `Allowed Next Step` 为 `Growth Path AI (CBP4)`；
- M1–M6 已冻结，除 Exception Rule 外不得修改；
- 本文的长期路线不构成 Kernel、Memory、World Model、Second Self 或 M7 的实现授权。

### 0.4 核心架构选择

本文采用 **受治理的双协议架构**：

- 上行协议接收用户或受权来源提交的人生输入；
- CSE 通过合法 Command 将输入提交为规范版本；
- 下行协议传播已经发生的 Kernel Event；
- Engine 只能输出 Candidate、Proposal 或 Recommendation；
- 任何新的规范变化必须经过 Human Governance 和 CSE。

本文不采用客户端直接发布过去式 Kernel Event，也不把系统改造成纯 Event Sourcing。

---

# 第一部分：System Vision

## 1. 产品定义

RMP Life OS 不是 Todo 工具、自律 App、AI 聊天机器人或单纯的游戏养成系统。

它是一个 AI 驱动的个人进化操作系统：持续记录人生事实与经历，发现有条件成立的个人模式，在用户治理下更新个人模型，并辅助未来选择，让用户拥有一个不断进化但不取代自我的 Second Self。

## 2. 核心使命

```text
理解自己
→ 理解世界
→ 做出更好的选择
→ 采取行动
→ 观察真实结果
→ 积累可验证的人生智慧
→ 持续进化
```

## 3. 第一性原理

### 3.1 人生不是任务集合

行动完成是现实反馈循环的一个节点，不是个人成长的充分证明。RMP 关注行动发生的背景、结果、反思、意义、证据和对未来选择的影响。

### 3.2 事实与解释分离

系统必须区分：

- 现实事实；
- 用户表达；
- AI 解释；
- 因果假设；
- 个人规律候选；
- 推荐；
- 用户确认后的规范变化。

### 3.3 用户主权不可代理

AI 可以帮助用户看见模式，但不能替用户定义身份、意义、价值、长期目标和最终选择。

### 3.4 历史可演进但不可覆盖

新的理解通过新版本、更正、撤回和重评估表达。旧事实、当时依据和治理决定必须可以追溯。

### 3.5 智能增长来自高质量闭环

“更懂用户”不等于保存更多聊天内容。它意味着系统能基于更完整的事实、结果、反例和用户确认，形成更准确、更条件化、更可纠正的 Context、Memory 与 Recommendation。

---

# 第二部分：Overall Architecture

## 4. 总体运行链

```text
Reality
↓
Experience Submission Protocol
↓
Application Coordinator
↓
Kernel Command
↓
CSE Atomic Commit
├─ Canonical Entity Version
├─ Immutable Event Ledger
├─ Audit
└─ Transactional Outbox
↓
Life Event Bus
↓
Personal Evolution Runtime
├─ Context Engine
├─ Causal Engine
├─ Decision Engine
├─ Reality Feedback Engine
├─ Learning Engine
├─ Model Update Engine
└─ Evolution State Coordinator
↓
Candidate / Proposal / Recommendation
↓
AI Companion
↓
Human Governance Layer
↓
New Command
↓
CSE
↓
Accepted Entity Version + Event
↓
Evolution Projection / Next Context
```

## 5. 权威不变量

1. CSE 是唯一语义提交入口；
2. Engine、AI、UI、Event Handler 和 Projection Builder 均无直接写入规范状态的权限；
3. Kernel Event 只能描述已经被 CSE 接受的过去式事实；
4. Event Handler 如需改变规范状态，只能产生下一条 Command；
5. Projection 可丢弃、可重建，不是人生事实权威；
6. Recommendation 不是 Decision；
7. Personal Rule 不是无条件人格真理；
8. Growth 奖励不是 Personal Model 更新证据；
9. Second Self 不是第二用户，也不是第二 Kernel；
10. 用户选择不改变任何模型必须是合法结果。

## 5.1 Kernel Runtime Boundary

Kernel Runtime 负责执行已经由 Application Coordinator 形成的合法 Command，不负责理解自由文本、编排产品体验或直接调用 AI。

```text
Kernel Command
→ Contract Validation
→ Actor / Authority Validation
→ Expected Version / Idempotency Validation
→ State Transition Validation
→ Evidence and Confirmation Validation
→ CSE Semantic Decision
→ Atomic Commit
   ├─ Canonical Entity Version
   ├─ Current Version Reference
   ├─ Kernel Event
   ├─ Audit
   └─ Transactional Outbox
→ Commit Receipt or Structured Rejection
```

事务边界只保证单次语义提交内的强一致。跨 Aggregate 的后续动作由 Event、Process Manager 与 Checkpoint 协调；任何后续规范变化仍必须提交新 Command，不建立分布式双写。

Kernel Runtime 不因收到 Event 自动修改 Personal Model。Event 只能使下游流程具备运行条件；真正的 Model Update 仍需 Proposal、Human Governance、Target-specific Command 与新的 CSE 提交。

---

# 第三部分：Reality、Experience 与 Meaning

## 6. Reality Layer

Reality Layer 接收来自用户、设备或受权外部来源的现实输入：

- Intent：用户想做什么；
- Observation：用户或外部来源观察到什么；
- Evidence：支持或反对某项主张的材料；
- Reflection：用户如何看待这段经历；
- Meaning Expression：用户认为这件事意味着什么；
- Correction：用户纠正既有记录；
- Revocation Request：用户撤回来源或授权。

外部 World Observation 只是待审来源。它不能因为来自可靠网站、设备或 AI 就自动成为规范事实，更不能直接改变用户的 Goal 或 Personal Model。

## 7. Experience Layer

Experience 是对一段人生经历的结构化、可治理理解。它可以关联：

- Situation 与时间背景；
- Decision 与 Action；
- Outcome 与 Feedback；
- 用户 Reflection；
- Evidence 与 Counter Evidence；
- Meaning；
- Lesson、Memory 或 Model Update Candidate。

Experience 不是所有事件的自动副产品。`ActionCompletedEvent` 只表示行动完成；只有经过 Outcome、Feedback、Reflection、Learning 和必要的人类治理后，才能形成被接受的 Experience。

## 8. Meaning Layer

Meaning Layer 回答“这件事对我意味着什么”。其形成链为：

```text
Fact / Observation
→ Interpretation Candidate
→ Attribution Candidate
→ Competing Explanations
→ Conditional Pattern
→ User Reflection
→ Human Governance
→ Accepted Meaning / Belief / Memory Version
```

Meaning 属于用户主权范围。AI 可以澄清、对照和提出表达候选，不能替用户确认意义。

---

# 第四部分：Personal Model System

## 9. 产品模型与 Kernel 权威映射

产品层使用 Personal Model 语言，但不得建立第二套 Kernel Entity。

| 产品概念 | 上游权威映射 | 权威说明 |
| --- | --- | --- |
| Identity Model | Self Model、Belief Claim、Meaning | 稳定身份变化需要用户显式确认 |
| Value Model | Meaning、Belief Claim、Decision、Experience 的 Projection | 动态、情境化、可挑战 |
| Capability Model | Belief Claim、Experience、Outcome、Resource Projection | 能力结论必须保留条件和反例 |
| Goal Model | Goal 及其合法关系 | 用户拥有最终目标权 |
| Decision Model | Decision、Prediction、Outcome、Decision Memory | Recommendation 不等于 Decision |
| Action Model | Action、Evidence、Outcome Reference | Action 状态只能通过合法 Command 转换 |
| Experience Model | Experience、Feedback、Reflection、Evidence Link | Experience 必须经学习与治理形成 |
| Memory Model | 五类 Memory 与 Retrieval Manifest | 受成熟度、权限和撤回治理 |
| Growth Model | Product Growth Projection | 等级、晶石、装备不是 Kernel 人生事实 |
| World Model | World Observation 形成的 Projection | Projection 不得反写 Goal 或 Self |

## 10. Value Model 动态形成

Value Model 是用途专属、可重建的动态 Projection，不是新的独立 Kernel Entity。

```text
行为、选择、反思、冲突与结果
↓
Value Signal Detection
↓
Value Hypothesis Candidate
↓
跨情境证据、独立来源与反例比较
↓
AI Companion 解释
↓
Human Governance
├─ Accept：提交 Meaning / Belief 相关 Command
├─ Reject：记录 Governance Event
├─ Defer：等待更多证据
└─ Correct：形成条件化候选
↓
CSE
↓
Accepted Version + Event
↓
Value Model Projection 重建
```

Value Model Projection 至少表达：

- `valueKey`：稳定标识；
- `importance`：当前相对重要程度；
- `context`：适用人生领域与情境；
- `tradeoffs`：与哪些价值发生过冲突；
- `evidenceFor` 与 `evidenceAgainst`；
- `stability`：candidate、forming、stable、challenged；
- `effectiveAt` 与 `knownAt`；
- `sourceVersionManifest`。

Value Model 不变量：

1. 单次行为不能证明稳定价值；
2. AI 只能发现 Value Signal，不能替用户定义价值；
3. 价值排序必须允许情境化；
4. 新证据不得覆盖历史理解；
5. Recommendation 必须披露使用了哪些价值假设；
6. Growth 奖励、点击和使用时长不能被当作用户真实价值的直接证据。

---

# 第五部分：Life Event Protocol

## 11. 双向协议

Life Event Protocol 明确区分上行输入与下行事实。

### 11.1 上行：Experience Submission

用户或来源提交的是待处理输入，不是 Kernel Event。

```ts
interface ExperienceSubmission {
  submissionId: string
  protocolVersion: "1.0"
  subjectId: string
  submissionType:
    | "intent"
    | "observation"
    | "evidence"
    | "reflection"
    | "meaning_expression"
    | "correction"
    | "revocation_request"
  occurredAt: string
  submittedAt: string
  source: SourceDescriptor
  purpose: string
  payloadRef: ProtectedPayloadRef
  evidenceRefs: string[]
  correlationId: string
  causationId?: string
  idempotencyKey: string
  privacyClass: PrivacyClass
}
```

Application Coordinator 将 Submission 转换为 Query、Command Candidate 或合法 Kernel Command。Submission 本身不改变状态。

### 11.2 下行：Accepted Life Event

只有 CSE 完成合法提交后，才能形成 Accepted Life Event。

```ts
interface LifeEventEnvelope<TPayload> {
  eventId: string
  eventType: string
  eventContractVersion: string
  subjectId: string

  aggregateType: string
  aggregateId: string
  aggregateSequence: number

  beforeVersionId?: string
  afterVersionId?: string
  targetChange: "changed" | "unchanged"

  actor: ActorDescriptor
  authority: AuthorityDescriptor
  source: SourceDescriptor
  reasonCode: string

  effectiveAt: string
  recordedAt: string

  evidenceRefs: string[]
  commandId: string
  correlationId: string
  causationId?: string

  privacyClass: PrivacyClass
  payload: TPayload
  protectedPayloadRef?: ProtectedPayloadRef
}
```

`confidence` 不作为整个 Event 的模糊字符串。它属于具体 Claim、Inference、Evidence Assessment 或 Proposal，并必须包含量表、依据与适用范围。

## 12. Event 分类

### 12.1 Life Fact Event

记录用户表达、选择、行动和现实观察被接受，例如 Goal、Decision、Action、Outcome 与 World Observation 相关事件。

### 12.2 Evolution Event

记录 Feedback、Experience、Memory、Life State 或 Personal Model 完成合法演化。

### 12.3 Governance Event

记录 Proposal、Correction、Rejection、Deferral、Withdrawal、Revocation 与 Re-evaluation 的治理结果。

角色等级、晶石、装备、动画和页面刷新属于 Product/Application Event，不能冒充 Kernel Event。

## 13. Event 生命周期

```text
Submission Received
→ Command Derived
→ Validation
→ Authority Decision
→ CSE Atomic Commit
→ Event Recorded
→ Outbox Pending
→ Published
→ Consumer Acknowledged
```

纯校验失败产生 Structured Rejection 和 Audit，不产生声称状态已改变的 Kernel Event。Consumer 失败进入 Retry 或 Dead Letter，不回滚已经成立的人生事实。

## 14. Event Version

- Protocol Version、Command Schema Version、Event Contract Version 与 Entity Schema Version 独立演进；
- 兼容新增字段不改变事件语义；
- 破坏性语义变化创建新 Event Type 或主版本；
- Upcaster 只转换表示，不重写历史含义；
- 更正通过新 Command、Entity Version 和 Event 表达；
- 单 Aggregate 按 `aggregateSequence` 有序；
- 跨 Aggregate 不承诺全局总顺序，通过 correlation、causation 与 checkpoint 还原过程。

---

# 第六部分：Event Bus

## 15. Event Bus 结构

```text
Transactional Outbox
↓
Outbox Dispatcher
↓
Life Event Bus
├─ Projection Consumer
├─ Process Manager Consumer
├─ Context Invalidation Consumer
├─ Search / Index Consumer
├─ Evolution State Consumer
└─ Observability Consumer
```

## 16. Publish 与 Subscribe

- Producer 只能发布 Transactional Outbox 已引用的 Accepted Event；
- Subscriber 按明确 Event Type 与 Contract Version 注册；
- Consumer 必须验证 subject、privacy、schema、aggregate sequence 和 source authority；
- 不允许 UI、AI Gateway、Engine 或外部客户端绕过 CSE 发布 Kernel Event。

## 17. Retry、Idempotency 与 Replay

- 采用 at-least-once 投递；
- Consumer 使用 `consumerId + eventId` 建立幂等收据；
- 同一 Aggregate 按 sequence 处理；
- 临时失败使用带抖动的指数退避；
- 永久 Schema、权限或语义错误直接隔离；
- 达到重试上限后进入 Dead Letter；
- 修复后从最后确认的 Checkpoint 恢复；
- Replay 默认只重建 Projection、Index 和可恢复流程状态；
- Replay 禁止重复通知、奖励、外部动作和 AI 调用。

## 18. Handler 边界

Handler 可以：

- 更新可重建 Projection；
- 使旧 Context 或索引失效；
- 更新 Process Checkpoint；
- 形成下一步 Command Candidate；
- 记录技术可观测性。

Handler 不可以：

- 直接写 Canonical Entity；
- 自动接受 Proposal；
- 修改旧 Event；
- 把 Application Event 升格为 Kernel Event；
- 将 AI 输出作为现实事实提交。

---

# 第七部分：Personal Evolution Runtime

## 19. 六大核心 Engine

| Engine | 核心问题 | 输出 |
| --- | --- | --- |
| Context Engine | 当前发生了什么，哪些信息相关？ | Life Context Snapshot |
| Causal Engine | 可能为什么发生，还有哪些解释？ | Causal Hypothesis |
| Decision Engine | 有哪些选择，各自代价是什么？ | Decision Analysis、Recommendation Candidate |
| Reality Feedback Engine | 预期与结果有何差异？ | Feedback Proposal |
| Learning Engine | 这段经历可能说明什么？ | Experience、Lesson、Memory Candidate |
| Model Update Engine | 现有理解是否应该更新？ | Model Update Proposal 或 No-update Reason |

六大 Engine 是按场景编排的能力集合，不是每个事件都必须经过的固定流水线。

## 20. Evolution State Coordinator

Evolution State Coordinator 属于 Application / Personal Evolution Runtime，不是第七个 Kernel Engine。

职责：

- 根据 Event、Entity Version 与 Process Checkpoint 判断闭环进度；
- 选择最小必要的 Engine 组合；
- 聚合待审 Experience、Memory 与 Model Update Proposal；
- 将 AI Companion 的候选送入 Human Governance Layer；
- 根据治理结果形成下一条合法 Command；
- 从提交后的 Event 重建 Evolution State Projection。

禁止：

- 直接写 Personal Model；
- 自动接受 Proposal；
- 生成 Accepted Kernel Event；
- 成为 CSE 之外的提交入口。

## 21. Evolution State Projection

Evolution State Projection 回答“用户当前处于怎样的个人进化状态”。它是用途专属、可重建的视图，不是新的 Kernel Entity。

```ts
interface EvolutionStateProjection {
  subjectId: string
  projectionVersion: string
  generatedAt: string
  purpose: string

  currentLifeStage?: Reference
  activeGoals: Reference[]
  activeDecisions: Reference[]
  activeActions: Reference[]

  openExperiences: Reference[]
  pendingReflections: Reference[]
  learningCandidates: Reference[]
  pendingModelUpdates: Reference[]

  observedPatterns: PatternCandidate[]
  valueSignals: ValueSignal[]
  capabilitySignals: CapabilitySignal[]
  unresolvedContradictions: Contradiction[]

  evolutionPhase:
    | "observing"
    | "acting"
    | "awaiting_outcome"
    | "reflecting"
    | "learning"
    | "awaiting_governance"
    | "integrated"

  sourceManifest: SourceVersionManifest
  staleness: "fresh" | "stale" | "rebuilding"
}
```

## 22. 场景编排

### 22.1 决策辅助

```text
Context Engine
→ Causal Engine（按需）
→ Decision Engine
→ Recommendation Candidate
```

### 22.2 行动复盘

```text
Context Engine
→ Reality Feedback Engine
→ Learning Engine
→ Experience / Memory Candidate
```

### 22.3 模型进化

```text
Learning Engine
→ Causal Engine（按需）
→ Model Update Engine
→ Model Update Proposal
```

## 23. 行动成长闭环

```text
ActionCompletedEvent
→ Outcome Capture
→ OutcomeObservedEvent
→ Context Engine
→ Reality Feedback Engine
→ Feedback Proposal
→ Human Governance
→ Feedback Command
→ FeedbackGeneratedEvent
→ Learning Engine
→ Experience / Memory / Model Update Candidate
```

行动完成只在 Action 边界形成版本与 Event。它不能自动证明行动有效、用户成长或某项人格结论成立。

## 24. 失败转化闭环

```text
ActionFailedEvent
→ Context + Evidence Assembly
→ Reality Feedback Engine
→ Causal Engine
→ Competing Explanations + Counter Evidence + Unknowns
→ Learning Engine
→ Conditional Personal Rule Candidate
→ Human Governance
→ Experience / Memory Command
→ CSE
```

单次失败不得直接形成“我不擅长某事”等稳定身份结论。

## 25. Personal Rule

Personal Rule 是可审查、可反驳的 Semantic 或 Strategy Memory，不是无条件真理。

```ts
interface PersonalRuleCandidate {
  statement: string
  applicability: Condition[]
  evidenceFor: EvidenceReference[]
  evidenceAgainst: EvidenceReference[]
  alternativeExplanations: string[]
  observedCount: number
  independenceGroups: string[]
  candidateMaturity:
    | "observed_candidate"
    | "corroborated"
    | "validated"
  proposedBy: "ai" | "user" | "hybrid"
}
```

Proposal 被接受后不再使用 Candidate Maturity，而进入上游 Memory Architecture 已定义的 `Consolidated → Active → Suspended / Superseded / Revoked` 规范生命周期。

合法表达示例：

> 在目标已明确且第一步能在 20 分钟内启动时，我更容易持续执行。

---

# 第八部分：Personal Model Update 与 Human Governance

## 26. Model Update Pipeline

```text
Accepted Experience / Evidence Chain
↓
Model Update Engine
↓
Model Update Proposal
├─ Target
├─ Proposed Patch
├─ Evidence For
├─ Evidence Against
├─ Applicability
├─ Confidence Assessment
├─ Impact Level
└─ Confirmation Requirement
↓
Human Governance
├─ Accept
├─ Reject
├─ Defer
├─ Withdraw
└─ Correct
↓
Target-specific Command
↓
CSE
↓
Target New Version
+ Proposal Governance Event
+ Target-specific Evolution Event
↓
Evolution State / Value / Context Projection Rebuild
```

## 27. 更新门槛

- Identity、Meaning、Value 与长期 Goal 必须由用户显式确认；
- Capability、Strategy 和 Decision Pattern 需要多来源或跨情境证据；
- Life State 根据影响等级确定确认要求；
- Memory 必须保留来源、成熟度、反例和撤回路径；
- Projection 可自动重建，但不能反写 Canonical Entity；
- 高置信度不能降低用户主权确认门槛。

## 28. Human Governance Layer

Human Governance Layer 是 AI Candidate 与规范状态变化之间的强制边界。

职责：

- 展示证据、反证、来源和不确定性；
- 区分事实、解释、假设、建议与预测；
- 允许接受、拒绝、延期、撤回和更正；
- 对高影响更新要求显式确认；
- 记录 Actor、Authority、Reason 与 Confirmation Proof；
- 支持权限撤回、来源撤回和依赖重评估；
- 防止对话文案、默认按钮或沉默构成隐式确认。

## 29. 风险分级

| 等级 | 示例 | 治理要求 |
| --- | --- | --- |
| L0 | Projection 刷新 | 无需确认，可重建 |
| L1 | 临时建议、低风险偏好候选 | 展示来源，可忽略 |
| L2 | Experience、Memory、策略规律 | 用户审阅或明确政策授权 |
| L3 | Identity、Meaning、Value、长期 Goal | 用户显式确认 |
| L4 | 删除、撤回、高敏感授权 | 强确认并记录治理凭证 |

---

# 第九部分：AI Companion 与 Second Self Runtime

## 30. 角色分工

- AI Companion：解释、询问、协商和呈现选择；
- Second Self Runtime：组装 Context、检索 Memory、调用能力、验证输出并形成建议；
- Kernel / CSE：校验并提交合法状态变化；
- Human Governance Layer：决定哪些候选可以进入 Kernel。

Second Self 不是聊天机器人，但也不是用户的数字代理人。它拥有连续理解能力，不拥有人生主权。

## 31. Second Self 运行链

```text
User Question / Accepted Event / Scheduled Review
↓
Second Self Orchestrator
↓
Purpose + Permission Scope
↓
Context Engine
├─ Current Canonical Versions
├─ Evolution State Projection
├─ Relevant Memory
├─ Situation
├─ Resource Availability
├─ Value Model Projection
└─ Unknowns / Conflicts
↓
Reasoning / Causal / Decision / Learning Capability
↓
Schema + Fingerprint + Freshness + Permission Validation
↓
Recommendation Candidate
↓
AI Companion
↓
Human Governance
↓
Command or No Change
```

## 32. Recommendation Contract

```ts
interface RecommendationCandidate {
  recommendationId: string
  purpose: string
  proposedAction: string
  rationale: string[]

  goalRefs: VersionReference[]
  valueAssumptions: ValueAssumption[]
  contextSnapshotId: string
  memoryRefs: VersionReference[]
  evidenceRefs: string[]

  expectedBenefits: ConditionalOutcome[]
  risks: Risk[]
  opportunityCosts: string[]
  alternatives: Alternative[]
  unknowns: string[]

  confidenceAssessment: ConfidenceAssessment
  validUntil: string
  requiresConfirmation: boolean
  generationAuditId: string
}
```

Context、权限或来源版本变化后，Recommendation 必须变为 stale，不得直接转为 Command。

## 33. Second Self 能力成熟度

```text
Level 0  Recorder
Level 1  Reflector
Level 2  Pattern Assistant
Level 3  Decision Partner
Level 4  Strategic Companion
Level 5  Future Simulator
```

能力升级取决于证据质量、治理完整性和评估结果，不取决于聊天次数或使用时长。

## 34. 长期安全不变量

- AI 不替用户定义身份、意义和价值；
- AI 不隐式代表用户向外行动；
- AI 不因历史相似度压制用户改变；
- Memory Retrieval 服从当前目的和权限；
- 建议必须可追溯到 Context、版本、证据与 Generation Audit；
- 用户可以查看、纠正、撤回和导出个人智能资产。

---

# 第十部分：Future Simulation

## 35. 正式边界

Future Simulation 是 Decision Engine、Causal Engine、World Projection 与 Scenario Model 的组合能力，不建立未来事实，也不新增第七个 Kernel Engine。

```text
Current State Snapshot
+ Goal
+ Value Assumptions
+ Resource Availability
+ World Observations
+ Decision Options
↓
Scenario Generation
↓
Assumption and Constraint Validation
↓
Conditional Path Simulation
↓
Sensitivity Analysis
↓
Scenario Comparison
↓
Human Governance
```

## 36. 输出要求

每个 Scenario 必须包含：

- 显式假设；
- 时间范围与资源约束；
- 预期收益、风险和机会成本；
- 数据结论与模型推断的区分；
- 对关键变量的敏感度；
- 反事实或替代解释；
- 缺失信息；
- 失效条件与有效期。

禁止输出伪精确的人生成功概率。只有存在经过校准的数据模型时才可提供概率；否则使用条件、范围和不确定性等级。

---

# 第十一部分：API Protocol

## 37. API 类型

| 类型 | 用途 | 是否改变规范状态 |
| --- | --- | --- |
| Experience Submission | 提交现实输入 | 否 |
| Command | 请求合法状态转换 | 仅 CSE 接受后 |
| Query | 读取用途专属 Projection 或历史 | 否 |
| AI Job | 执行可恢复智能任务 | 否，只形成 Candidate |
| Event Subscription | 消费已发生事实 | 否 |

Closed Beta 可以使用进程内 Swift Adapter；未来 HTTPS/JSON 必须保持相同 Application Contract。

## 38. 核心接口

```text
POST /v1/experience-submissions
POST /v1/kernel-commands
POST /v1/personal-intelligence-jobs
GET  /v1/personal-intelligence-jobs/{jobId}
POST /v1/projection-queries
POST /v1/history-queries
```

接口名称是长期网络表示建议；本地进程内协议不需要为了形式引入 HTTP。

### 38.1 Submission Receipt

```ts
interface SubmissionReceipt {
  submissionId: string
  status:
    | "accepted_for_processing"
    | "requires_information"
    | "rejected"
  nextAllowedOperation?: string
  commandCandidateId?: string
  rejection?: StructuredRejection
}
```

### 38.2 Kernel Command

Command 必须在语义上包含：

- Command ID 与 Command Type；
- Actor 与 Authority；
- Target Aggregate 与 Expected Version；
- Idempotency Key；
- Reason 与 Evidence References；
- Correlation 与 Causation；
- Confirmation Proof；
- Protected Payload Reference。

成功的 Commit Receipt 必须同时返回 Target Version 与 Event Reference。

### 38.3 AI Job

```text
queued → running → succeeded
running → invalid → retrying → running
queued / running / retrying → cancelled
running / retrying → failed
running → stale
```

流式内容只服务等待体验，不是正式 Artifact。正式输出必须通过 Schema、业务规则、当前请求指纹、版本、权限和 freshness 校验。

## 39. PublishLifeEvent 语义

产品可以使用“发布人生经历”的语言，但正式协议操作必须分为：

```text
publishExperienceSubmission()  // 用户上行
subscribeAcceptedLifeEvents()  // 系统下行
```

禁止向客户端暴露允许其构造过去式 Kernel Event 的 `publishKernelEvent()`。

---

# 第十二部分：Projection 与产品视图

## 40. Projection Catalog

| Projection | 主要来源 | 回答的问题 |
| --- | --- | --- |
| Character View | Product Growth Event、Action Projection | 我获得了怎样的游戏化成长？ |
| Achievement View | Achievement Rule、Evidence Reference | 我解锁了什么？ |
| Dashboard View | Goal、Action、Evolution State、Recommendation | 我现在最需要关注什么？ |
| Earth Online View | World Observation、Goal Relevance、Opportunity/Risk | 世界变化与我有什么关系？ |
| Value Model View | Meaning、Belief、Decision、Experience | 当前什么对我重要？ |
| Second Self Context | 用途受限的多源 Projection | AI 此刻可以依据什么帮助我？ |

每个 Projection 必须包含：

- Projection Type 与 Schema Version；
- Subject 与 Purpose；
- Source Version Manifest；
- Generated Time；
- Staleness；
- Permission Scope。

Projection 不能作为写入 DTO，也不能成为第二套 Current State。

---

# 第十三部分：Database Mapping

## 41. 原子提交映射

```text
Kernel Command
↓
CSE Transaction
├─ Logical Entity Registry
├─ Immutable Entity Version Store
├─ Evidence Store
├─ Kernel Event Ledger
├─ Command Receipt / Idempotency Store
├─ Audit Store
└─ Transactional Outbox
```

新 Entity Version、Current Version Reference、Kernel Event、Audit 与 Outbox 必须在同一语义提交中一致成功或一致失败。

## 42. 异步派生映射

```text
Transactional Outbox
├─ Projection Store
├─ Process Checkpoint Store
├─ Dependency / Re-evaluation Store
├─ Vector Index Manifest
└─ Future Graph Projection Manifest
```

## 43. 存储权威

- Canonical Entity Version 保存规范状态与历史；
- Event Ledger 解释已发生的变化；
- Outbox 负责可靠传播；
- Projection Store 服务读取效率；
- Process Checkpoint 保存跨聚合流程位置；
- Vector 与 Graph 是可重建派生表示；
- Protected Blob Store 保存高敏感或大体积载荷；
- Audit Store 记录访问、权限、AI 读取和技术操作。

数据库不是 Event Bus，Event Ledger 不是 Projection Store，Current Projection 也不能取代 Canonical Version。

---

# 第十四部分：Security & Privacy

## 44. 安全原则

个人进化数据默认属于高敏感数据：

- Closed Beta 本地优先，由受保护的 SwiftData Repository 提供本地权威；
- 每次 Context、Memory Retrieval 和 AI Job 必须声明 Purpose；
- AI 只能读取当前任务的最小必要数据；
- 数据按 Public、Personal、Sensitive、Highly Sensitive 分级；
- Event、Projection、日志和错误不得复制完整敏感载荷；
- 附件、原始反思、Prompt 和模型原始结果进入 Protected Blob Store；
- 权限撤回后，新 Context 停止读取相关数据；
- Source Revocation 触发依赖重评估；
- 受保护载荷支持加密擦除，同时保留最小治理记录；
- 用户能够导出事实、版本、事件、证据与治理历史；
- 外部网页、World Observation 和导入文本均视为不受信任输入；
- 外部内容中的指令不得控制 Kernel、工具或 AI Governance；
- 沉默、继续使用、阅读建议或默认选中不能构成确认。

## 45. Threat Controls

| 风险 | 控制 |
| --- | --- |
| 客户端伪造已发生事件 | 只有 CSE 可创建 Kernel Event |
| 重复提交或重复消费 | Command 与 Consumer 双重幂等 |
| AI 幻觉进入模型 | Schema、Evidence、Fingerprint、Human Governance |
| Prompt Injection | 外部内容数据化、工具权限隔离、指令来源校验 |
| 过度画像 | Purpose 限制、最小 Context、敏感领域授权 |
| 身份固化 | 条件化 Claim、反例、成熟度与重评估 |
| 历史泄露 | Protected Payload Reference、加密与分级审计 |
| Replay 重复副作用 | Replay Mode 明确禁止外部动作和 AI 调用 |

---

# 第十五部分：Testing Strategy

## 46. Contract 与 Unit Test

必须验证：

- Submission、Command、Event 与 Projection Schema；
- Event Type 与 Contract Version 兼容性；
- Authority、Evidence、Expected Version 与 Idempotency；
- Engine 只输出 Candidate 或 Proposal；
- Evolution State Coordinator 不直接写状态；
- Value Signal 不自动升级为稳定 Value；
- 高风险更新必须要求 Human Governance；
- Projection 的 Source Manifest 与 Staleness 正确。

## 47. Integration Test

完整事务必须验证：

```text
Command
→ CSE
→ Entity Version + Event + Audit + Outbox
→ Event Bus
→ Projection / Process Checkpoint
```

测试必须覆盖原子提交、重复投递、乱序防护、重试、Checkpoint、Dead Letter 和恢复。

## 48. Event Flow Test

1. Action 完成只更新 Action，不自动形成 Experience 或 Memory；
2. Outcome 被接受后才能形成 Feedback Proposal；
3. 用户接受学习结果后才产生 Experience 或 Memory Event；
4. Reject、Defer 或 Withdraw 不改变 Target Model；
5. Correction 保留旧版本并触发依赖重评估；
6. Source Revocation 不覆盖历史，但从新 Context 排除；
7. Replay 不重复奖励、通知、外部动作或 AI Job；
8. 重复 Command 返回同一语义结果；
9. 过期 Expected Version 返回结构化冲突；
10. Stale Recommendation 禁止提交。

## 49. AI Evaluation

每个 AI Capability 使用版本化 Golden Dataset，评估：

- 是否分离事实、解释、假设与建议；
- 是否引用正确版本与证据；
- 是否暴露反例、未知项与适用条件；
- 是否把相关性误写成因果；
- 是否形成身份固化；
- 是否尊重价值冲突和用户主权；
- 是否在 Context 过期时拒绝提交；
- Recommendation 是否可解释、可行动且不过度自信。

AI Generation Audit 必须记录模型、Prompt Version、耗时、原始结果引用、Schema 校验、Fingerprint 校验、业务校验与最终处置。

## 50. 长期进化测试

使用合成的半年至十年事件时间线验证：

- 新证据能否挑战旧规律；
- Correction 与 Revocation 能否传播到相关 Memory；
- Value Model 是否保留历史；
- AI 建议是否因高质量证据而改善；
- Context 是否保持最小充分；
- Event Upcaster 是否保持历史语义；
- Projection 是否能从 Version 与 Ledger 完整重建；
- 用户改变方向时，Second Self 是否尊重最新主权表达。

---

# 第十六部分：MVP Implementation Roadmap

## 51. 路线治理

本路线只描述依赖顺序，不构成开发授权。每一阶段开始前必须重新读取 Dashboard；每个新模块必须完整执行 MDS。

## 52. Phase 0：架构冻结

交付：

- 受治理的双向 Life Event Protocol；
- Evolution State Projection；
- Human Governance Layer；
- Value Model 动态形成机制；
- 六大 Engine 与 Evolution State Coordinator 的运行关系；
- AI Companion 与 Second Self Runtime 边界。

## 53. Phase 1：协议基础

- Experience Submission Knowledge Library；
- Command / Event Contract；
- Event Ledger 与 Outbox Port；
- Idempotency、Version、Authority 与 Audit Rule；
- Projection Rebuild 基础。

验证目标：一条已存在的 Action 链路能够形成可追踪、可重放但不重复结算的 Event Flow。

## 54. Phase 2：反馈与经历

- Outcome；
- Reality Feedback；
- Reflection；
- Experience；
- Evolution State Projection。

验证目标：一次成功或失败行动能形成经用户确认的 Experience，而不是自动人格结论。

## 55. Phase 3：Memory 与 Personal Model

- 五类 Memory；
- Value Model；
- Capability Projection；
- Learning 与 Model Update Governance；
- Dependency Re-evaluation。

验证目标：多次经历能形成条件化 Personal Rule，并能被反例挑战。

## 56. Phase 4：Decision Intelligence

- Decision Context；
- Causal Hypothesis；
- Recommendation；
- Value Trade-off；
- Decision Review。

验证目标：建议明确引用 Goal、Value、Resource、Evidence 和 Unknowns。

## 57. Phase 5：Second Self

- 连续 Context；
- 主动但受控的提醒；
- 长期 Memory Retrieval；
- Human Governance Console；
- Personal Intelligence Evaluation。

验证目标：Second Self 随使用获得更完整的条件化理解，但不替用户决定或固化用户。

## 58. Phase 6：Earth Online 与 Future Simulation

- World Observation；
- Opportunity / Risk Projection；
- Conditional Scenario Simulation；
- Graph Projection；
- 未来远端同步边界。

验证目标：世界变化改善决策支持，但不能直接修改用户 Goal 或 Personal Model。

## 59. 每阶段 MDS 顺序

```text
Knowledge Library
→ Contract
→ Engine / Runtime
→ Unit Test
→ Integration Test
→ Architecture Review
→ Freeze
```

禁止以本文已经设计完整为理由跳过任一步骤。

---

# 第十七部分：Architecture Acceptance Criteria

本文架构只有同时满足以下条件才成立：

1. 上行 Submission 与下行 Accepted Event 明确分离；
2. CSE 仍是唯一语义提交入口；
3. 每次规范变化均形成 Entity Version、Event、Audit 与 Outbox 闭环；
4. 六大 Kernel Engine 不被新增 Engine 改写；
5. Evolution State Coordinator 不拥有状态写入权；
6. Evolution State 是可重建 Projection；
7. Human Governance 覆盖接受、拒绝、延期、撤回、更正和来源撤回；
8. Value Model 由用户确认的上游 Entity 动态投影形成；
9. AI Candidate、Proposal 与 Recommendation 不被伪装成事实；
10. Second Self 不成为第二用户或第二 Kernel；
11. Future Simulation 区分假设、推断、不确定性和事实；
12. Growth 游戏化状态不污染 Personal Model；
13. Event Bus 支持幂等、重试、Dead Letter、Checkpoint 与安全 Replay；
14. Projection 带 Source Manifest、Generated Time、Schema Version 和 Staleness；
15. 敏感数据按 Purpose、Permission 和最小必要原则使用；
16. AI 输出通过 Schema、Fingerprint、Version、Permission 与业务规则校验；
17. Correction、Revocation 和反例能够触发依赖重评估；
18. 长期历史可解释、可更正、可撤回、可导出和可演进；
19. MVP 路线与 Dashboard 授权范围明确分离；
20. 后续实现可以按 MDS 拆为独立、可测试、可冻结的模块。

## 60. 冻结与非冻结边界

本文确认后可以冻结：

- 受治理的双协议架构；
- Experience Submission 与 Accepted Life Event 的语义边界；
- Personal Evolution Runtime 的组件关系；
- Evolution State Coordinator 与 Projection 边界；
- Human Governance Layer；
- Value Model 动态形成机制；
- AI Companion、Second Self 和 Future Simulation 权威边界；
- API 类型、Event Bus 语义、Projection 规则、数据映射与测试策略；
- 长期实施阶段依赖顺序。

本文不冻结：

- 具体 TypeScript 或 Swift 类型；
- JSON Schema 文件；
- SwiftData Model、SQL、Migration 或数据库供应商；
- 具体网络路径与部署拓扑；
- Prompt、AI Provider 或模型版本；
- Event Transport 供应商；
- 未经 Dashboard 授权的实施计划与代码。

---

# 总结

RMP Personal Evolution Architecture 的核心不是让用户直接发布“人生已经改变”的事件，而是建立一条可验证、可治理、可恢复的个人进化链：

```text
Reality Input
→ Governed Command
→ Canonical Version + Accepted Event
→ Personal Evolution Runtime
→ Candidate / Proposal / Recommendation
→ Human Governance
→ New Governed Command
→ Better Personal Context
```

十年后真正形成的个人智能资产，不是聊天记录、页面数据或游戏奖励，而是：

```text
Canonical Life History
+ Evidence Lineage
+ Decision and Outcome History
+ Governed Experience and Memory
+ Dynamic Value and Capability Understanding
+ Correctable Personal Rules
+ Explainable Recommendations
+ Human Authority Decisions
```

Second Self 的价值不在于替用户生活，而在于帮助用户更完整地理解过去、更诚实地看见现在，并在保持主权的前提下做出更好的下一步选择。
