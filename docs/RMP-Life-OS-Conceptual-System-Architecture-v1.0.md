# RMP Life OS Conceptual System Architecture v1.0

中文名：RMP Life OS 概念系统架构 v1.0

Status: FROZEN

Authority: CANONICAL CONCEPTUAL SYSTEM ARCHITECTURE

Date: 2026-07-29

Freeze Date: 2026-07-29

User Confirmation: CONFIRMED

Architecture Review: docs/ConceptualSystemArchitectureV1Review.md

Freeze Record: docs/ConceptualSystemArchitectureV1FreezeRecord.md

Approved Candidate Baseline: f347f070cdf0acccd67ec9565fc1fd35675a51d1

Implementation Status: Architecture only; this document does not authorize implementation

Target Stage: Frozen Canonical Architecture

Architecture Exception: `docs/Exceptions/CSA-V1-EX1-CBP4-Progression.md`

Upstream Product Authority: `docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md`

Upstream Theory Authority: `docs/superpowers/specs/2026-07-27-personal-evolution-theory-design.md`

Upstream Theory Freeze Record: `docs/PersonalEvolutionTheoryFreezeRecord.md`

Frozen Runtime Constraint: `docs/RMP-Life-OS-Personal-Evolution-Runtime-Architecture-v2.0.md`

Frozen Kernel Constraints: `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Specification-v2.0.md` and `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Detailed-Design-v1.1.md`

Frozen Technical Constraint: `docs/RMP-Life-OS-Technical-Architecture-Specification-v1.1.md`

---

## 0. 定位与权威

### 0.1 文档目的

本文档定义 RMP Life OS 作为 Personal Evolution OS 的最高层系统概念：哪些能力系统共同存在，它们如何把用户的现实接触组织为理解、选择、行动、反馈、学习和下一轮互动，以及每个系统在事实、提案、流程、读模型和基础设施之间的责任边界。

它建立 Product Architecture、Personal Evolution Theory 与已冻结 Runtime、Kernel 和 Technical Architecture 之间的系统概念桥梁，但不重新定义任何已冻结的领域或工程规则。

### 0.2 概念层的权威范围

Conceptual System Architecture 的“最高层”只表示最高层系统概念解释，不表示它能覆盖下游更具体的冻结规则。它拥有以下概念解释责任：

- Personal Evolution OS 的总体系统模型；
- 从 User Reality 到持续现实闭环的最高层叙事；
- Experience、Runtime、Kernel、AI、Action、Memory、Evolution Environment、Data 和 Projection 的能力地图；
- 未来专项架构需要保持的概念边界。

它不拥有 Kernel Entity、Command、Query、Event、Engine、CSE、Runtime 运行规则、技术分层、物理部署、数据库、API、UI、Prompt、Provider 或代码实现的定义权。

### 0.3 冲突与执行优先级

```text
Dashboard > MDS > Conceptual System Architecture
```

具体冲突按以下权威处理：

| 冲突类型 | 优先权威 |
| --- | --- |
| 实际开发顺序 | Milestone Dashboard 与 MDS |
| 产品目的与用户价值 | Frozen Product Architecture |
| 个人进化理论命题 | Personal Evolution Theory |
| 运行循环和 Runtime 责任 | Frozen Runtime v2.0 |
| 事实、状态、命令、事件与 CSE | Frozen Kernel v2.0 / v1.1 |
| 技术分层、端侧、存储、AI 和部署 | Frozen Technical Architecture v1.1 |

## 1. 第一性系统定义

RMP Life OS 的核心问题不是“如何做一个更复杂的 App”，而是：

> 如何构建一个能够持续接触用户现实、在权限范围内形成可质疑的理解、协助用户选择可验证的下一步、记录真实反馈，并通过用户主权与 Kernel 治理持续校正个人模型的系统。

系统采用“一个事实核心、多个受治理能力系统、一个持续现实闭环”，不以页面、数据库、AI Agent 或物理微服务作为系统核心。

该系统不承诺自动使用户成长，也不把人生变化压缩成单一进化分数。它提供的是一个可解释、可拒绝、可延期、可验证、可更正、可撤回、保留合法历史关系并支持删除与抹除的个人进化运行环境。

## 2. 总体概念架构

```mermaid
flowchart TB
    REALITY["User Reality<br/>现实行动、结果、环境与接触点"]
    OBS_CANDIDATE["Observation / Evidence Candidate"]
    OBS_APPLICATION["Application Validation / Observation Command"]
    CSE["Personal Intelligence Kernel / CSE<br/>唯一语义提交权威"]
    ACCEPTED_REALITY["Accepted Reality Record"]
    RUNTIME["Personal Evolution Runtime<br/>组织持续进化循环"]
    AI["AI Intelligence<br/>受权限分析、预测与提案"]
    PREDICTION["Prediction / Assumption"]
    EXPERIMENT["Reality Experiment Candidate"]
    USER["User Choice / Commitment"]
    ACTION_COMMAND["Application Validation / Action Command"]
    ACCEPTED_ACTION["Accepted Action"]
    ACTION["Reality Execution"]
    OUTCOME_CANDIDATE["Outcome / Observation Candidate"]
    OUTCOME_APPLICATION["Application Validation / Outcome Command"]
    ACCEPTED_OUTCOME["Accepted Outcome / Observation"]
    FEEDBACK_PROPOSAL["Reality Feedback Proposal"]
    FEEDBACK_COMMAND["target-specific Feedback Disposition Command"]
    ACCEPTED_FEEDBACK["Accepted Feedback"]
    LEARNING["Learning / Memory Candidate"]
    GOVERNANCE["Human Governance<br/>Disposition Process"]
    ADMISSION["Admitted to Kernel Governance?"]
    PROCESS_AUDIT["Pre-admission / Validation<br/>Process Audit / Receipt"]
    GOVERNANCE_RESULT["Proposal Governance State<br/>Frozen Governance Event / Receipt"]
    MEMORY["Memory Capability<br/>候选、保留、检索与重评估"]
    ENV["Evolution Environment<br/>游戏化反馈与成长表现"]
    DATA["Data Infrastructure<br/>Repository、Event、Audit 与存储设施"]
    PROJECTION["Evolution Model Projections<br/>用途专属、可失效、可重建"]
    EXPERIENCE["RMP Experience System<br/>Intent、呈现、确认与反馈"]
    NEXT["Next Reality Interaction<br/>下一轮 Context 与选择"]

    REALITY --> OBS_CANDIDATE --> OBS_APPLICATION --> CSE --> ACCEPTED_REALITY --> RUNTIME
    RUNTIME --> AI
    AI -. "Candidate / Proposal" .-> RUNTIME
    RUNTIME --> PREDICTION --> EXPERIMENT --> USER --> ACTION_COMMAND --> CSE
    CSE --> ACCEPTED_ACTION --> ACTION --> REALITY
    REALITY --> OUTCOME_CANDIDATE --> OUTCOME_APPLICATION --> CSE --> ACCEPTED_OUTCOME
    ACCEPTED_OUTCOME --> FEEDBACK_PROPOSAL --> FEEDBACK_COMMAND --> CSE --> ACCEPTED_FEEDBACK
    ACCEPTED_FEEDBACK --> PROJECTION
    ACCEPTED_FEEDBACK --> LEARNING
    LEARNING --> GOVERNANCE --> ADMISSION
    ADMISSION -- "yes: Frozen target-specific Command" --> CSE
    ADMISSION -- "no: pre-admission / validation" --> PROCESS_AUDIT
    CSE --> GOVERNANCE_RESULT
    GOVERNANCE_RESULT --> PROJECTION
    PROCESS_AUDIT --> EXPERIENCE
    CSE --> DATA
    CSE --> MEMORY
    CSE --> ENV
    DATA --> PROJECTION
    MEMORY --> PROJECTION
    ENV --> PROJECTION
    PROJECTION --> EXPERIENCE
    EXPERIENCE --> NEXT --> REALITY
```

图中的线表达概念信息流与治理关系，不表示调用者可以越过 Application Contract、Human Governance 或 CSE，也不预设它们是否被部署为独立进程。Reality Contact 只能先形成 Candidate，再由 Application 验证为目标专属 Command 并经 CSE 接受；Projection 与 Learning 只消费已经接受的版本，不能消费未接受的现实观察或反馈提案。

## 3. 十大概念能力系统

| # | 概念能力系统 | 核心责任 | 权威边界 |
| ---: | --- | --- | --- |
| 1 | User Reality | 用户行动、结果、环境和现实接触点 | 系统外现实来源；数据库记录不等于现实本身 |
| 2 | RMP Experience System | 呈现受治理状态，接收 Intent、用户确认和现实反馈 | 不是事实写入入口，不拥有领域状态机 |
| 3 | Personal Evolution Runtime | 组织 Prediction、Experiment、Feedback、Learning 与 Next Context | 不是新 Kernel；Runtime 不保存或直接修改规范事实 |
| 4 | Kernel Governance | 管理规范 Entity、合法变化、Version、Evidence、Permission、Event 和 Audit | 唯一事实核心，但不拥有用户的人生主权 |
| 5 | AI Intelligence | 用途限定的 Context、分析、预测、候选和验证 | 非事实权威，不是决策者、Evidence 或 CSE |
| 6 | Action Execution | 将用户承诺的现实实验转为执行并收集结果证据 | 不是独立状态权威；执行完成不等于 Outcome 有利 |
| 7 | Memory Capability | Memory Candidate、分类、保留、检索、撤回与重评估 | 非事实权威；不自动修改用户模型 |
| 8 | Evolution Environment | XP、Level、Achievement、Character 与反馈表现 | 非事实权威；不判定用户真实成长 |
| 9 | Data Infrastructure | Repository、Event Ledger、Outbox、Store、Sync Adapter 和外部连接 | 非事实权威；数据库不拥有业务语义 |
| 10 | Evolution Model Projections | Evolution State、Model Alignment、Attention、Capability 和 Personal Model 等读模型 | 非事实权威；可失效、可删除、可重建 |

这十大系统是概念能力地图，不等于十个技术 Layer、十个微服务、十个独立数据库或十个 Kernel。

## 4. 系统权威模型

### 4.1 事实、候选与读模型

所有规范变化必须遵循：

```text
UI / Runtime / AI / Memory / Game / Connector
→ Intent / Observation / Candidate / Proposal
→ Application
→ Validated Command
→ CSE
→ Entity Version + Kernel Event + Audit
```

AI、Memory、Game、Data 与 Projection 均不是事实权威。物理存储、缓存、Embedding、索引、投影或游戏显示不会因为“持久化了”而获得 Kernel 语义权威。

### 4.2 用户主权

高影响 Meaning、Goal、Decision 和 Identity 变化保留用户确认主权。AI 置信度、游戏结果、单次 Outcome、系统便利性或部署位置均不能降低该确认等级。

### 4.3 Authority Invariant Registry

本 Registry 是本文 authority 的规范摘要；任何 prose 与其冲突都必须在 Architecture Review 中判定失败。

| ID | Subject | Normative authority invariant |
| --- | --- | --- |
| AUTH-CSE | CSE | 唯一语义提交权威 |
| AUTH-EVENT | Event | 记录 CSE 已接受的 canonical 变化或 Kernel governance decision；Reject / Defer / Withdraw 不改模型 Target/version，但必须产生 Frozen Governance Event |
| AUTH-RUNTIME | Runtime | 不保存或直接修改规范事实 |
| AUTH-ENGINE | Engine | 无状态；只输出 Candidate / Proposal / Patch / Explanation |
| AUTH-AI | AI | 非事实权威；不得直接调用 CSE |
| AUTH-MEMORY | Memory | 非事实权威；不自动修改用户模型 |
| AUTH-GAME | Game | 非事实权威；游戏状态不证明现实成长 |
| AUTH-DATA | Data | 非事实权威；物理持久化不产生 Kernel 语义 |
| AUTH-PROJECTION | Projection | 非事实读模型；可失效、删除、重建 |
| AUTH-PLANNING | Planning | PlanningCoordinator 是规划链路唯一编排入口 |
| AUTH-UI | UI | 不直接写入规范事实；写 Intent 必须进入 Application |

## 5. Personal Evolution 主循环

```text
1. Reality Contact
↓
2. Observation / Evidence Candidate
↓
3. Application Validation / Observation Command
↓
4. CSE Commit
↓
5. Accepted Reality Record
↓
6. Current Self / World Understanding
↓
7. Prediction / Assumption
↓
8. Reality Experiment Candidate
↓
9. User Choice / Commitment
↓
10. Action Command
↓
11. CSE Commit
↓
12. Accepted Action
↓
13. Reality Execution
↓
14. Outcome / Observation Candidate
↓
15. Application Validation / Outcome Command
↓
16. CSE Commit
↓
17. Accepted Outcome / Observation
↓
18. Reality Feedback Proposal
↓
19. Feedback Disposition Command
↓
20. CSE Commit
↓
21. Accepted Feedback
↓
22. Model Alignment Projection
↓
23. Learning / Memory Candidate
↓
24. Model Update Proposal or No-update
↓
25. Human Governance
↓
26. Governance Admission / Validation
↓
27. Kernel-governed Proposal: Frozen target-specific Command + CSE / Pre-admission: Process Audit
↓
28. Target Version when changed / Proposal Governance State + Frozen Event / Receipt
↓
29. Projection and Context Rebuild
↓
30. Next Reality Interaction
```

主链中每一步都必须保留 `Unknown`、`No Change`、`Conflict`、`Reject`、`Defer`、`Withdraw`、`Inconclusive` 和 `Needs More Evidence`。循环不以“一定产生模型更新”为成功条件；能够诚实返回 No-update 或需要更多证据同样是正确闭环。

每次现实接触、行动、Outcome / Observation 与会改变 canonical Kernel fact 的 Feedback 必须保持 `Candidate / Intent → Application Validation → 已存在或未来另行授权的 target-specific Kernel Command → CSE → Accepted Version / Event / Receipt` 的边界。Human Governance 先判定是否已经形成 Kernel governance decision：pre-admission、纯校验失败和 No-update 只形成可恢复的 Application process audit / receipt；Model Update Proposal 一旦进入 Kernel governance，Accept、Reject、Defer 或 Withdraw 都必须通过 Frozen Kernel 已定义的 target-specific Command 与 CSE。后面三类不改变模型 Target/version，但会改变 Proposal governance state 并产生 Frozen Governance Event。Projection 与 Learning 只能消费已接受的事实、Entity Version 与 Kernel Event；未接受 Candidate、Proposal、AI 输出或 Event consumer 的推断不能进入下一轮理解。

## 6. Personal Intelligence Kernel 与 CSE

### 6.1 单一核心

1. 系统只有一个 Personal Intelligence Kernel。
2. CSE 是唯一语义提交权威。
3. Kernel 是事实、合法变化、证据、版本、权限和历史的规范核心，但不代替用户的人生主权。
4. 每次被接受的非删除规范变化同时形成新 Entity Version、Kernel Event 和 Audit；任一项缺失都不构成完整变化。删除与抹除按 18.1 的不可恢复传播、最小审计拓扑和完成回执规则处理。

### 6.2 Engine 与 Projection

Engine 无状态。Engine 只消费明确版本的合法输入，输出 Contract 允许的 Candidate、Proposal、Patch 或 Explanation；不保存结果，不修改规范状态，不产生已提交 Event，不把自己的输出当作新输入权威。

Projection 只是根据规范来源、用途、时间、权限、策略和 source-version set 重建的读模型，不接受直接领域写入，不是 Model Update Target。

## 7. Experience System 与 Personal Evolution Runtime

Experience System 只负责把当前用户需要回答的一个核心问题表达成 ViewState，接收 Intent、展示候选，并承载确认、拒绝、延期、更正和撤回。它不直接依赖 AI 自由文本、Repository 或持久化结构。

Personal Evolution Runtime 是跨 Use Case 的运行协议，不是第二 Kernel、第六技术层或拥有人生事实的超级服务。Runtime 不保存事实，只可保存可恢复的 Application Process State，例如 checkpoint、correlation、causation、retry、candidate disposition 和等待的 Observation Window。

Evolution Orchestrator 是 Personal Evolution Loop 唯一 Application 编排入口。PlanningCoordinator 唯一规划入口；当进化流程需要 `Goal → Stage → Quest → Milestone → Step` 或 Action Candidate 时，Evolution Orchestrator 只能调用 PlanningCoordinator 的稳定 Contract，不复制规划状态机。

## 8. AI Intelligence

```text
AI Gateway
→ Purpose-scoped Context Builder
→ Agent Router / Reasoning / Prediction Capability
→ Response Verification
→ Generation Audit
→ Candidate / Recommendation / Proposal
```

AI Intelligence 可以识别信息缺口、暴露 Assumption、构建条件化 Prediction、提出 Reality Experiment、比较 Prediction 与 Outcome、识别 Pattern 和反例，以及形成最小 Model Update Proposal。

AI Intelligence 不是事实权威，不是 Evidence，不定义用户是谁，不替用户确认 Meaning、Goal、Decision 或 Identity，不直接调用 CSE，不读写 Repository，不在旧 Context 上静默提交。所有输出必须通过 Schema、业务规则、权限、当前请求指纹、Context 指纹和 Entity Version Freshness 校验。

## 9. Action Execution

```text
Reality Experiment Candidate
→ User Choice
→ User Commitment
→ Action Command
→ CSE
→ Action Runtime / Adapter
→ Reality Execution
→ Outcome Candidate
→ Validation
→ CSE
```

Timer、Deep Focus、防干扰、设备能力和外部操作是执行 Adapter。它们可以产生执行证据，但不能自行判断 Capability 提升、Belief 更新、Memory 形成或 Identity 变化。Action Completed 与 Outcome 有利、Goal Completed 和“用户已成长”必须保持分离。

## 10. Memory Capability

```text
Accepted Event / Experience
→ Memory Extraction Candidate
→ Classification
→ Permission / Retention Check
→ Human Confirmation when required
→ Structured Memory Commit
→ Optional Retrieval Index
→ Purpose-scoped Retrieval
```

Canonical Memory、Retrieval Index 和 Working Context 必须分离。未经验证的聊天总结、AI Summary 或单次 Experience 只能形成 Candidate。Memory 的来源撤回、证据过期或出现重要反例时，必须进入独立重评估，不自动级联改写个人模型。

向量索引是可删除、可重建的检索派生物。它不拥有原始 Memory，不参与事实冲突裁决，不得作为 Model Update 的唯一证据；Embedding 或索引故障不得破坏规范 Memory。

## 11. Evolution Environment / Game

Evolution Environment 包括 XP、Level、Achievement、Character、Equipment、反馈动画和成长叙事。

```text
Kernel Accepted Fact / Event
→ Versioned Game Projection Rule
→ XP / Level / Achievement ViewState
→ Product Experience
```

游戏状态不得反向证明用户已经成长，也不得通过奖励、胜率、连续天数或虚拟角色绕过 Kernel 的 Capability、Memory、Meaning 或 Identity 治理。删除全部游戏化体验后，事实、Runtime 与现实学习闭环仍必须成立。

## 12. Data Infrastructure

Data Infrastructure 的逻辑责任包括：

- Canonical Repository；
- 顺序与因果拓扑 immutable、payload 受 18.1 删除规则约束的 Event Ledger 与 Transactional Outbox；
- Projection Store；
- AI Generation Audit Store；
- Job / Process Checkpoint Store；
- Blob / Media Store；
- Optional Retrieval / Vector Index；
- Future Sync Adapter 与外部 Connector。

数据基础设施负责安全、持久、检索、传输、恢复和可观测性，但不决定业务语义、状态转换、权威或冲突胜者。Repository 是 Port / Adapter 边界，不是 UI、AI、Engine 或 Event Consumer 的越权写入通道。

## 13. Evolution Model Projections

Evolution Model Projections 包括用途专属的 Evolution State、Model Alignment、Attention / Energy Resource、Capability、Goal Progress 与 Personal Evolution Model 等读模型。

Personal Evolution Model 是 versioned projection，不是 Digital Twin Entity。它必须锁定 purpose、source-version set、policy version、permission snapshot、freshness、expiry、Unknown、Conflict 和失效条件。它可以组织一次产品理解，但不是 Entity、不接受 Command 直接修改，不作为 Model Update Target，也不与 Kernel 并列成为用户事实系统。

当来源版本、权限、时间、策略或用途改变时，Projection 必须失效并从规范来源重建，不反向修改源 Entity。

## 14. 九类跨系统 Contract

| Contract | 系统用途 | 最小语义边界 |
| --- | --- | --- |
| Command Contract | 请求改变规范事实 | actor、target、expected version、authority、evidence、intent、idempotency |
| Query Contract | 读取规范事实或用途专属 Projection | purpose、permission、time、scope、Found / Empty / Unknown / Conflict / Stale / Forbidden |
| Proposal Contract | AI、Runtime 或 Engine 提出候选变化 | proposer、target、current version、evidence、counter evidence、expiry、disposition |
| Event Contract | 描述 CSE 已接受的 canonical 变化或 Kernel governance decision | aggregate version、actor、authority、effective / recorded time、reason、evidence、correlation / causation |
| Projection Contract | 定义非事实读模型及失效规则 | purpose、source versions、policy version、freshness、Unknown / Conflict、rebuild rule |
| Context Contract | 固定一次读取的用途、权限、来源和版本 | purpose、permission snapshot、included / omitted sources、fingerprint、expiry |
| Experiment Contract | 绑定假设、预测、行动和成功信号 | hypothesis、competing explanation、resource、observation window、risk、reversibility、commitment boundary |
| Feedback Contract | 回指 Prediction、Action、Outcome 和 Environment | input versions、difference、evidence sufficiency、unknowns、alternative explanation |
| Memory Contract | 区分事实、Reflection、Pattern、Strategy 和 Inference | source experiences、conditions、counter examples、retention、confirmation、revocation / reassessment |

这些是架构级语义 Contract，不是 API 参数、JSON Schema 或数据库字段定义。

## 15. Human Governance 与 Event Consumer 边界

Human Governance 对 Proposal 可以产生 `Accept`、`Reject`、`Defer`、`Withdraw`、`Needs More Evidence`、`No Change` 或 `Conflict` 处置意图。Application / Human Governance process 先校验 actor、权限、当前 Proposal / Target version、Evidence、Counter Evidence、幂等键和确认等级，再判定该意图是否已经进入 Frozen Kernel 的 Proposal governance state machine；UI、AI、Runtime 或 consumer 都不能直接写入 Proposal 或 Target 状态。

pre-admission、纯校验失败与 No-update 没有形成 Kernel governance decision，只保留可恢复的 Application process audit / receipt，不伪造 Kernel Event。Model Update Proposal 一旦进入 Kernel governance，Accept、Reject、Defer 与 Withdraw 都必须使用 Frozen Kernel 已定义的 target-specific Command 并经过 CSE。

| Governance disposition | Pre-admission / validation | Admitted Kernel governance |
| --- | --- | --- |
| Accept | 在 admission 前不能声称已接受；只记录校验结果 | `AcceptModelUpdateCommand → CSE`；Proposal → Accepted；模型 Target 形成新版本；`ProposalAcceptedEvent` + Frozen target-specific Event |
| Reject | 尚未形成 Kernel decision 时只记录 process audit / receipt | `RejectModelUpdateCommand → CSE`；Proposal → Rejected；模型 Target/version 不变；`ProposalRejectedEvent` |
| Defer | 尚未形成 Kernel decision 时只记录等待条件与 process audit / receipt | `DeferModelUpdateCommand → CSE`；Proposal → Deferred；模型 Target/version 不变；`ProposalDeferredEvent` |
| Withdraw | admission 前可终止 Application candidate 并记录 process audit / receipt | Frozen 允许的 Proposal state 使用 `WithdrawModelUpdateCommand → CSE`；Proposal → Withdrawn；模型 Target/version 不变；`ProposalWithdrawnEvent` |
| Needs More Evidence | admission 前记录证据缺口；不产生 Kernel Event | UnderReview 后按 Frozen Defer 路径处理，不自造新 disposition |
| No Change | 作为 No-update 结论时只记录 Application process audit / receipt | 已 admission 的 Proposal 不能静默 No Change，必须选择 Frozen Accept / Reject / Defer / Withdraw 路径 |
| Conflict | 纯版本或权限校验失败只返回可见 process receipt 并要求重新读取 | 未形成已接受 governance decision 时不产生 Kernel Event；后续必须重新提交合法 Frozen Command |

Reject / Defer / Withdraw 不改变模型 Target/version，却会改变 Proposal governance state，并分别产生 Frozen Kernel 已定义的 `ProposalRejectedEvent`、`ProposalDeferredEvent`、`ProposalWithdrawnEvent`；Accept 同时改变 Proposal 与模型 Target，并产生 `ProposalAcceptedEvent` 及目标专属 Event。它们都必须保留理由、证据、决定权、当前版本、Audit 与 Receipt。

表中的“保留”表示在当前治理处置中不静默丢失因果关系，不构成永久保存个人 payload 的授权；后续合法 Deletion / Erasure 仍按 18.1 传播。

以上 Command 与 Event 名称只是对 Frozen Kernel 既有类型的引用。具体新 Contract / Event 类型留给未来 Dashboard-authorized 专项设计；本文不创建下游类型。Kernel Event 描述 CSE 已接受的 canonical 变化或 governance decision，不是未入 Kernel 的流程日志。Event consumer 如需改变事实只能生成新的合法 Command；如需改变 Proposal governance state，也只能生成 Frozen Kernel 允许的合法 Command，不得在 handler、projection rebuild、replay、retry 或 sync 流程中直接修改规范状态。

## 16. Closed Beta Local-first 部署

### 16.1 Phase 1 — Closed Beta Local-first

```text
iPhone
├─ SwiftUI Product Experience
├─ Application / Coordinator
├─ TypeScript RMP Core Contract Authority + Swift Adapter
├─ Local Kernel Runtime
├─ Repository
├─ SwiftData / Protected Local Store
├─ Local Projection / Memory Retrieval Index
└─ AI Gateway Adapter → Replaceable External AI Provider
```

SwiftUI 唯一正式产品交付端。Next.js 仅测试/预览/Mock，不建立第二用户生命周期、产品入口、规划状态机或生产数据权威。TypeScript RMP Core 继续是协议、JSON Schema 和状态机权威层；SwiftUI 通过适配器消费同一语义。

Local-first 表示在网络不可用时仍能读取已确认事实、行动与历史，不表示记录、备份、安全或未来同步治理可以被忽略。

## 17. Phase 2–4 部署演进

### 17.1 Phase 2 — 受控云同步

```text
iPhone Local Runtime
→ Sync Outbox
→ Authenticated Sync Service
→ Encrypted Canonical Replica / Backup
→ Conflict Resolution Contract
```

实现前必须先冻结 Identity、Version / Event 顺序、冲突语义、删除传播、加密、离线恢复和失败可见性。Sync Service 只传输和携带冲突，不以 last-write-wins 决定人生语义。

### 17.2 Phase 3 — Personal Intelligence Platform

只有当独立扩缩容、故障隔离、安全/合规边界、技术运行时或团队自治的收益高于分布式成本，且数据所有权与一致性模型已冻结时，逻辑能力才可拆分部署。拆分不能产生第二 CSE，也不得改变 Product → Application → Kernel 的依赖方向。

### 17.3 Phase 4 — Agent Ecosystem

每个 Agent 必须有 Agent Manifest、Purpose Permission、Input Contract、Output Contract、Budget、Timeout、Audit 和 Revocation。Agent 只能返回 Candidate、Recommendation、Proposal 或 External Action Request，不拥有长期用户真相、最终选择或规范提交权。

### 17.4 产品中立性

React Native、Node / Node.js、Nest / NestJS、Python、Postgres / PostgreSQL、Redis 与 VectorDB / Vector DB 均不被本文锁定。本概念架构不锁定产品选型；任何下游选型必须以当时 Dashboard 授权、冻结 Contract、隐私边界、替换性与实证结果为依据。

## 18. Security、Permission 与 Privacy

1. 人生数据和长期个人智能资产归用户；系统的规范记录权不等于拥有用户人生。
2. 读取权限不等于写入、长期保存、模型训练或跨用途复用权限。
3. Context 按 purpose、subject、domain、operation、time range 和 sensitivity 最小化组装。
4. Health、Finance 和 Intimate Relationship 默认是敏感域，不因“可能有帮助”而自动进入 AI Context。
5. 用户可导出、删除、更正、撤回授权与来源；Projection、Embedding、缓存和 AI 派生结果必须响应传播。
6. 高影响建议必须展示来源、版本、理由、证据、反证、不确定性与撤回路径。
7. AI、Agent 和 Connector 的访问可单独撤销；凭据不向 UI、Kernel 或业务模块暴露。
8. Audit 只用于解释与恢复，不转化为新的用户画像、处罚或操纵机制。

### 18.1 删除、抹除与不可变历史

Correction、Withdraw 和 Supersede 保留历史：它们以新版本、关系与治理事件解释旧版本发生了什么，不静默覆盖既有记录。Deletion / Erasure 删除 payload 或执行 cryptographic erasure，是与语义更正正交的隐私操作，不能用 correction、tombstone 展示隐藏或“保留但不读取”冒充删除完成。

Event Ledger 的顺序与因果拓扑不可变，不等于个人 payload 永久保留。合法删除后，系统只可保留依法允许的最小非敏感审计拓扑 / 删除证明，例如不可逆标识、事件类型、因果边和完成时间；这些记录不得包含、链接或重建可恢复的个人内容。Event、Audit、Outbox 或备份中的个人 payload 同样受删除边界约束。

删除必须遵循以下受治理流程：

```text
User Deletion Intent
→ Application / Data Governance process
→ Permission / Scope / Retention Validation
→ Infrastructure Propagation
→ Deletion Pending → Retry / Partial Failure → Deletion Completed
→ Deletion Completion Receipt + Data Governance Audit
```

物理 payload erase 属于 Application / Data Governance process 与 Infrastructure 的传播责任，不因清除存储内容而创建 Kernel 语义。已验证的删除意图必须传播到 canonical payload、AI raw / output、Memory、Projection、Vector index、cache、sync replica 与 backup retention；任何依赖被删来源的派生物必须失效，并在仍有合法规范来源时重建。传播是可观测、幂等且可重试的：每个目标记录 Pending、attempt、Partial Failure、next retry、完成时间与删除证明；只有所有必需目标完成，或明确进入可见的法律保留例外后，才能签发 Deletion Completion Receipt。部分失败不能被报告为已删除。

Pending、Retry、Partial Failure 与 Completed 是 Data Governance process 的概念状态；每次变化必须具有 process audit、可恢复 checkpoint 和用户可见 receipt，但不得新造 Kernel Event。若删除意图同时要求改变某个现有 canonical fact，只能使用 Frozen Kernel 已定义的既有合法 domain Command + CSE；物理抹除本身仍由 Data Governance 与 Infrastructure 完成，不能借 CSE 绕过传播义务。Deletion Completion Receipt 只证明已声明 scope 的传播结果，不恢复或复制已删除内容。

具体数据治理 schema、状态名、Command、Event 和 receipt 类型留给 future Dashboard-authorized Data Governance Contract；本文不定义它们，也不授权实现、数据库或同步设计。

法律保留例外必须逐项记录 `purpose`、`scope`、`legal basis`、`deadline` 和 `user visibility`，限制访问与二次用途，到期继续删除传播，并向用户明确显示尚未完成的范围。不得以永久 Audit、长期分析、模型训练或产品便利性作为泛化保留理由，也不得在最小删除证明中保留可恢复内容。

## 19. 故障、降级与恢复

| 故障或中断 | 合法系统行为 | 禁止 |
| --- | --- | --- |
| AI Provider 不可用 | 保留本地事实、行动和历史，提供无 AI 的受限流程 | 因 Provider 不可用改变事实语义 |
| AI 输出无效或过期 | 拒绝并记录 Generation Audit，重建 Context | 进入 Command 或静默重放 |
| Context 版本漂移 | 标记 Stale，重新锁定版本与指纹 | 使用旧候选提交 |
| Memory Extraction 失败 | 在没有合法删除请求且保留策略允许时保留原 Event / Experience，允许后续重试 | 伪造 Memory，或在删除义务成立时继续保留来源 payload |
| Embedding / Vector Index 失败 | 降级为结构化或全文检索 | 损坏规范 Memory |
| Action 执行中断 | 保留 checkpoint 和中性证据，幂等恢复 | 伪造 Completed 或 Outcome |
| Event Consumer 失败 | 在 18.1 删除边界内保留 retry、checkpoint、dead-letter，从最后确认位置恢复 | 回滚已提交人生事实，或重放已删除 payload |
| Projection 损坏 | 从规范 Version / Event 重建 | 用 Projection 反向修复 Entity |
| Sync 冲突 | 保留 Conflict 和所有候选来源 | 在 Conflict Contract 冻结前自动选胜者 |
| 来源撤回 | 标记依赖重评估，各 Aggregate 独立命令处理 | 自动接受相反结论或级联改写 |
| 用户拒绝或撤回 | Pre-admission 保留 process audit / receipt；已进入 Kernel governance 则经 Frozen Command / CSE 改变 Proposal state、保留 Governance Event，模型 Target/version 不变 | 惩罚、暗中重提、跳过 Proposal governance 或产生负面 Self Evidence |

恢复从最近合法 checkpoint、当前规范 Version、有效权限和未过期 Candidate 继续。重试不得重复创建 Action、Feedback、Experience、Proposal、Entity Version 或 Event。

## 20. 与已有权威的精确映射

| 权威文档 | 本文的概念映射 | 不可覆盖的下游边界 |
| --- | --- | --- |
| Personal Intelligence OS Product Architecture v2.0 | 提供系统为何存在、用户获得什么价值，以及 Earth Online、路径主页、八岛和 AI Experience 为上层消费者的定位 | 产品价值、用户主权、一页一问和产品命名体系 |
| Personal Evolution Theory v1.0 | 提供 Reality、Prediction Error、Growth Gap、Experiment、Learning、Capability / Identity Transition 为何可能产生变化的理论命题 | 理论是可检验的产品假说，不自动升级为用户事实 |
| Personal Evolution Runtime Architecture v2.0 | 映射为 Reality Contact → Prediction → Experiment → Feedback → Learning → Governed Model Correction → Next Context 的跨系统主循环 | Runtime 不保存事实；Projection 不是 Entity；Evolution Orchestrator 只拥有 Process State |
| Kernel Specification v2.0 | 概念系统中的唯一事实核心，负责 Reality、Personal Model、Deliberation、Evolution 四平面和唯一权威矩阵 | 四平面、核心 Entity、六个无状态 Engine、用户主权和唯一事实类型归属 |
| Kernel Detailed Design v1.1 | 把 Candidate / Intent 转为 Command、Validation、Transition、CSE、Version、Event 和 Next Context 的治理语法 | Command / Query / Proposal / Event 分工、Entity Lifecycle、V1–V7、Evidence 门槛、Aggregate 与依赖重评估 |
| Technical Architecture v1.1 | 把十大概念能力映射到 Product、Application、Kernel、AI、Infrastructure 五层和 Local-first 到 Cloud / Agent 演进 | 五层依赖方向、SwiftUI 正式端、TypeScript Core 权威、Repository / Port / Adapter、AI Gateway、Event Governance 与部署规则 |

映射关系是单向的：本文可以用统一系统叙事解释下游权威，但不能借“系统一致性”更改下游的冻结 Entity、Engine、Contract、状态机或部署边界。

## 21. Architecture Decision Records

### ADR-001：Conceptual System Architecture 独立成文

- **Status:** Accepted and frozen.
- **Context:** Product、Theory 与已冻结 Runtime、Kernel、Technical Architecture 分别定义目的、理论和下游约束，但缺少不扩张实现权威的统一系统概念桥梁。
- **Decision:** 以独立概念系统架构承载 Personal Evolution OS 的统一系统解释，不修改 Technical Architecture v1.1。
- **Why:** 概念解释权与工程实现权回答不同问题，混合会静默扩张冻结技术权威。
- **Rejected Alternative:** 仅用非权威说明文档拼接既有架构，或直接修改 Technical Architecture v1.1 承载系统概念；前者无法形成稳定边界，后者会越过冻结规则。
- **Consequence:** 未来专项架构显式映射本文，但仍受其自身上游和冻结治理约束。

### ADR-002：一个 Kernel，而不是多个 Kernel

- **Status:** Accepted and frozen.
- **Context:** Self、Future Self、Gap、Path、Action 与 Feedback 可以按能力拆分，但若各自成为事实核心，会同时拥有状态与提交权。
- **Decision:** Self、Future Self、Gap、Path、Action 与 Feedback 被归属为 Kernel Domain、Application Service、Projection 或 Stateless Engine，不创建平行 Kernel。
- **Why:** 多核心会引入多个事实权威、提交入口与跨核心状态冲突。
- **Rejected Alternative:** 为规划、行动、记忆或反馈建立独立 Kernel 与直接写入口；这会破坏 CSE 的唯一语义提交权威。
- **Consequence:** 规范提交继续统一经过 CSE，任何系统多核心提案都必须被拒绝。

### ADR-003：Personal Evolution Model 是 Projection

- **Status:** Accepted and frozen.
- **Context:** 个人模型需要按 purpose、时间、权限和来源版本组织不同理解，同时必须能够在来源变化后失效和重建。
- **Decision:** Personal Evolution Model 是用途专属、版本锁定、可失效和可重建的 Projection。
- **Why:** 个人模型的组织方式会随目的、时间、证据和策略变化，不应成为 Digital Twin 第二事实源。
- **Rejected Alternative:** 建立可直接写入的 Digital Twin Entity 或全局个人模型；它会把用途专属推断升级为永久事实并与 Kernel 竞争权威。
- **Consequence:** Projection 不可直接更新，不得作为 Model Update Target；改变必须指向其合法规范来源。

### ADR-004：Game 是 Evolution Environment

- **Status:** Accepted and frozen.
- **Context:** XP、Level 与 Achievement 能提供清晰反馈和继续行动的动机，但它们是基于规则的产品表现，不是现实成长证据。
- **Decision:** XP、Level、Achievement、Character 与 Equipment 是反馈和体验 Projection。
- **Why:** 游戏化可以增强反馈、仪式感与自愿继续，但不能判定真实成长。
- **Rejected Alternative:** 将游戏状态作为 Kernel 成长事实或高影响变化的确认替代；奖励规则会因此反向污染个人模型。
- **Consequence:** 游戏状态不反向修改 Kernel 事实，也不成为 Capability、Meaning 或 Identity 的证据捷径。

### ADR-005：Memory 是受治理能力

- **Status:** Accepted and frozen.
- **Context:** 长期记忆需要可追溯来源、保留期限、撤回与重评估，而聊天总结、Embedding 和检索命中只提供候选信息。
- **Decision:** Memory Extraction 先形成 Candidate，Embedding 只是检索派生物，长期 Memory 按证据、条件、保留和确认规则治理。
- **Why:** 未经用户治理的自动记忆会形成不可见的长期画像和自动模型更新。
- **Rejected Alternative:** 让 AI 总结、自动抽取或 Vector index 直接成为规范 Memory；这会绕过证据、用户确认和删除传播。
- **Consequence:** Memory、AI Insight、Retrieval Index 和 Model Update Proposal 始终保持类型分离。

### ADR-006：逻辑边界稳定，物理部署延后

- **Status:** Accepted and frozen.
- **Context:** Closed Beta 需要离线可靠性和低运维成本，而未来同步、扩缩容与 Agent 能力又要求 Contract 和 Port 可演进。
- **Decision:** Closed Beta 从 Local-first Modular Monolith 起步，只在可审查触发条件成立时演进云服务、拆分部署和 Agent 生态。
- **Why:** 稳定 Contract 与 Port 能保留十年演进空间，过早分布式化会放大一致性、运维和多权威风险。
- **Rejected Alternative:** 从第一阶段采用微服务优先，或永久锁定纯本地单体；前者过早引入分布式风险，后者封死受控同步和替换空间。
- **Consequence:** 本文不锁定运行时、数据库、消息系统、Vector Store、AI Provider 或物理服务数量。

## 22. 十年不变量

1. 系统始终只有一个 Personal Intelligence Kernel，CSE 始终是唯一语义提交权威。
2. Kernel 规范事实与 Projection 永远分离，Projection 可以被删除和重建。
3. Runtime 永远不保存或直接修改规范人生事实。
4. Engine 永远无状态；AI、Agent、Memory、Game、Data 和 Projection 永远不是事实权威。
5. Meaning、Goal、Decision 和 Identity 等高影响变化始终保留用户确认权。
6. 每次规范变化始终保留可解释的 Version / Event 因果关系；Deletion / Erasure 后只保留依法允许、不可恢复个人内容的最小非敏感审计拓扑 / 删除证明，不以不可变历史为由永久保留 payload。
7. Local-first 可演进为 Cloud-assisted，但不损害用户数据主权、离线可用性和撤回传播。
8. AI Provider、数据库、消息系统、检索索引和物理服务始终可替换，物理服务数量不决定 Domain 边界。
9. 删除、导出、更正、撤回和权限变化始终贯穿规范记录、AI raw / output、Memory、Projection、检索索引、缓存、同步副本、备份保留、Context 和其他派生数据。
10. Dashboard 始终决定允许的下一步，MDS 始终决定如何开发，概念架构不自动创建里程碑或实现权限。

## 23. 架构验收标准

冻结的规范概念系统架构必须持续同时满足以下 20 项：

1. 只有一个 Personal Intelligence Kernel。
2. CSE 是唯一语义提交权威。
3. Runtime 不保存或直接修改规范事实。
4. Engine 无状态，不保存结果或产生已提交 Event。
5. AI 只形成受权限、验证和审计的 Candidate / Proposal。
6. Projection 不成为 Entity、事实权威或 Model Update Target。
7. Personal Evolution Model 保持 versioned projection，不成为 Digital Twin 事实源。
8. Memory 与向量索引不直接更新用户模型，检索索引可删除重建。
9. Game 不成为成长事实，奖励不降低高影响确认门槛。
10. Database 不拥有业务规则、状态转换或冲突裁决权。
11. Event Consumer 不直接提交新事实，变化只能经过新的合法 Command。
12. PlanningCoordinator 继续是规划链路唯一编排入口。
13. SwiftUI 继续是唯一正式产品交付端。
14. Next.js 只用于测试、预览和 Mock，不成为第二产品入口或状态权威。
15. 不锁定数据库、AI Provider、运行时、微服务、消息系统或 Vector Store 产品。
16. 不修改 M1–M6 Frozen 模块。
17. 不开放 M7，不改变 Dashboard 的 Allowed Next Step。
18. 不授权 CBP4、Database、API、Runtime、Engine、AI、UI、Sync 或 Agent 实现。
19. Dashboard 与 MDS 的执行权威不变。
20. 与 Product Architecture、Personal Evolution Theory、Runtime v2.0、Kernel v2.0 / v1.1 和 Technical Architecture v1.1 无冲突，且不静默覆盖下游规则。

## 24. 非目标

本冻结规范文档不包含：

- 任何产品或架构实现；
- Knowledge Library、Contract、Engine、Coordinator、Repository、Projection 或 Adapter 代码；
- 数据库实体、表、字段、索引、事务或物理产品设计；
- API 端点、参数、协议或 JSON Schema 细节；
- UI 页面、交互、视觉、文案或导航；
- Prompt、模型、Provider、Agent 或工具选择；
- 医疗、心理诊断、人格评分或自动人生决策；
- Earth Online、八岛、游戏经济、社交或 PK 产品实现；
- M1–M6 修改、M7 开放、远端同步或微服务拆分。

## 25. Downstream Gate

原始候选架构已经按以下顺序完成并冻结：

```text
Candidate Architecture
→ Independent Architecture Review
→ User Final Confirmation
→ Atomic Freeze Registration
→ FROZEN / CANONICAL
```

上述原始冻结序列已经完成。此后对冻结规范架构的任何修改必须按以下顺序进行：

```text
Dashboard-authorized Exception Rule
→ Independent Architecture Review
→ Explicit User Confirmation
→ Atomic Freeze Registration
```

提案、Review 或未来 Freeze Record 都不会自动开放产品实现。任何下游专项架构或实现仍必须：

1. 得到当时 Dashboard `Allowed Next Step` 明确授权；
2. 完整执行 MDS：Knowledge Library → Contract → Engine / Runtime → Unit Test → Integration Test → Architecture Review → Freeze；
3. 通过适用的类型检查、测试、iOS Debug Build 和架构验收；
4. 不触碰 M1–M6 Frozen 模块，除非获得独立 Exception Rule 授权。

## 26. 当前交付门禁

Dashboard 仍只开放 CBP4，其精确 Allowed Next Step 是 `Growth Path AI (CBP4)`。本文不授权 CBP4 实现，也不授权 Database Design、API Design、M7、Runtime、Kernel、Engine、AI、UI、Prompt、Provider、Persistence、Deployment 或任何产品开发。

`CSA-V1-EX1` 与 `CSA-V1-EX2` 均已 `APPROVED AND CLOSED`，`CSA-V1-EX2` 的 Frozen Lifecycle Consistency Correction 已在同一原子提交中完成注册。`CSA-V1-EX2` 只纠正生命周期措辞与测试保护；Implementation Authority 仍为 `NONE`。Dashboard 的唯一 Allowed Next Step 仍是 `Growth Path AI (CBP4)`。

## 27. Change Rule

本冻结规范架构的任何未来修改必须：

1. 说明变更正在影响哪个概念能力系统、主循环阶段、Contract、Projection 或不变量；
2. 以 Product Architecture、Theory、Runtime v2.0、Kernel v2.0 / v1.1 和 Technical Architecture v1.1 重新建立兼容矩阵；
3. 重新审查用户主权、事实污染、身份锁定、指标异化、健康敏感性、强化操纵和隐私风险；
4. 保持一个 Kernel、一个 CSE、Runtime 非事实、Engine 无状态、Projection 非事实和高影响用户确认；
5. 形成新的 Candidate、Architecture Review、用户明确确认和 Freeze Record，不静默覆盖已冻结文档；
6. 不得借概念架构修改隐式开放里程碑、数据库、API 或实现范围。

## 28. 冻结结论

RMP Life OS 不是一组由 AI、游戏、数据库和页面各自推断用户的功能集合。它是一套由唯一 Kernel 保持事实与变化诚信，由多个受治理能力系统提供理解、建议、执行、记忆、反馈和读模型，并通过持续现实闭环使新证据能够被用户看见、质疑、接受或拒绝的 Personal Evolution OS。

本文是 Frozen Canonical Authority。它只冻结概念系统模型，不产生任何实现授权；任何实现仍须由 Dashboard 的 Allowed Next Step 与 MDS 独立授权。
