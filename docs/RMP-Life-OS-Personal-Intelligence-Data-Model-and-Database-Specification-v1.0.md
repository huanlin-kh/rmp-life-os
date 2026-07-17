# RMP Life OS Personal Intelligence Data Model & Database Specification v1.0

中文名：RMP Life OS 个人智能数据模型与数据库规范 v1.0

Status: REVIEW DRAFT

Date: 2026-07-17

Phase: Phase 4 — Data Model + Database Design

Implementation Status: Design only; this document does not authorize implementation

Upstream:

1. `RMP Life OS Personal Intelligence OS Product Architecture v2.0`
2. `RMP Life OS Personal Intelligence Evolution Kernel Specification v2.0`
3. `RMP Life OS Personal Intelligence Evolution Kernel Detailed Design v1.1`
4. `RMP Life OS Technical Architecture Specification v1.0`

Downstream: API Design → Backend Development；任何下游阶段必须由用户另行明确启动。

---

## 0. 文档定位与边界

### 0.1 文档目的

本文把已冻结 Kernel 语义逐层映射为可长期保存的数据架构：

```text
Kernel Entity
→ Domain Data Model
→ Persistence Model
→ Logical Database Schema
```

本文回答：

- 哪些数据是 Personal Intelligence 的规范事实，谁拥有它们；
- 同一人生对象如何在十年以上持续演化而不覆盖历史；
- Entity Version、Kernel Event、Evidence 与 Authority 如何闭环；
- Domain 与 Persistence 如何隔离；
- MVP 需要保存什么，哪些数据明确延后；
- API 与 Backend 下一阶段必须遵守哪些数据 Contract 边界。

### 0.2 权威优先级

发生冲突时按以下顺序处理：

```text
Milestone Dashboard（是否允许执行）
→ MDS（开发顺序）
→ Product Architecture（产品目的与用户主权）
→ Kernel Specification v2.0（实体与不变量）
→ Kernel Detailed Design v1.1（生命周期、Command、Event、Authority）
→ Technical Architecture v1.0（技术边界与 ADR）
→ 本数据规范
→ API / Backend / Persistence 实现
```

本文不得改变上游 Entity 定义、状态机、Authority、CSE 唯一提交权或四平面边界。

### 0.3 当前治理边界

截至 2026-07-17，`MilestoneDashboard` 的 `Allowed Next Step` 仍是 `Closed Beta Preparation`，M1–M6 已冻结，M7 未开放。因此：

- 本文完成 Phase 4 设计，不构成任何新 Kernel 模块的实现授权；
- 本文不得被用于绕过 Dashboard、MDS、Knowledge Library、Contract 或测试门禁；
- 当前仓库只可实现 Dashboard 已允许的 Closed Beta 子集；
- 本文定义的 Learning MVP 数据范围必须等未来 Dashboard 明确开放后再实施。

### 0.4 非目标

本文不包含：

- 代码、SQL、数据库迁移或 ORM Model；
- API 路径、请求参数或 OpenAPI；
- UI、页面 ViewState 或交互设计；
- Prompt、模型选择或 AI Agent 实现；
- 数据库供应商、云厂商或同步协议选型；
- Graph Database、Digital Twin 或大规模外部数据接入实现；
- 对 M1–M6 Frozen 模块的修改。

### 0.5 核心术语

| 术语 | 定义 |
| --- | --- |
| Logical Entity | 跨时间连续存在的领域对象，例如某一个 Goal |
| Entity Version | 该 Logical Entity 在特定有效时间与记录时间下的一次不可变规范表达 |
| Canonical / Normative | Kernel 接受的系统内唯一规范记录；不等于系统拥有用户人生 |
| Value Object | 随所属 Entity Version 保存、没有独立人生权威的语义组成 |
| Evidence | 支持、反对或限定某个主张/变化的可追溯依据 |
| Kernel Event | CSE 在规范变化或治理处置成功后形成的不可变过去式事实 |
| Projection | 从规范源重建的用途专属只读模型，不接受反向写入 |
| Persistence Model | 将领域语义映射为可保存、可查询、可迁移结构的中间层 |
| Logical Database Schema | 与具体数据库产品无关的记录集合、约束、关系和访问模式 |

---

# 第一部分：数据架构原则

## 1. 数据模型目标

RMP 数据系统保存的不是普通任务流水，而是一个 Human Agent 长期形成、变化和进化的 Personal Intelligence Model：

```text
过去经历
→ 当前理解
→ 未来选择
→ 现实行动与结果
→ 反馈与学习
→ 受治理的模型更新
→ 下一轮当前理解
```

成功标准不是“所有数据都能落库”，而是十年以后仍能回答：

1. 当时发生了什么；
2. 系统当时依据什么形成理解；
3. 哪些内容来自用户、现实、外部来源、AI 或 Engine；
4. 谁有权接受该变化；
5. 当前为什么采用这个版本；
6. 证据撤回或理解改变后，哪些结论需要重新评估；
7. 下一次 AI Context 精确读取了哪些版本。

## 2. 四项基础原则

### 2.1 Version First

- 所有 Normative Entity 都由稳定 Logical Identity 与不可变 Entity Version 组成；
- 更新、更正、撤回、取代和状态转换都创建新版本，不原地覆盖旧版本；
- 当前版本是高效读取入口，不是唯一历史；
- 历史必须同时表达 Effective Time 与 Recorded Time；
- Command 必须携带调用方所见版本，过期写入不得静默覆盖；
- 一个已接受版本必须能追溯到产生它的 Command、Event、Authority 与 Evidence。

### 2.2 Event First

- 每次已接受的规范变化都产生对应 Kernel Event；
- 拒绝、延期、撤回等没有改变目标 Entity 的治理决定也产生 Governance Event；
- 只有 CSE 有权形成 Kernel Event；
- Event Append-only，不更新、不删除；纠正历史使用新 Event 表达；
- Event 用于解释、传播和重建 Projection，不是第二规范状态权威；
- 本规范采用 Versioned State + Immutable Event Ledger，不采用纯 Event Sourcing。

### 2.3 Evidence First

- 所有事实记录、受治理主张、置信判断与模型更新必须能指向来源；
- 支持证据、反证、未知项和证据不足可以并存；
- Evidence 只证明其可支持的最小范围，不自动证明因果或稳定人格；
- Evidence 被撤回、纠正、过期或权限失效时，依赖对象进入重新评估，而非静默删除或自动接受相反结论；
- AI 解释不是现实 Evidence；原始用户输入、行为记录、Outcome、授权外部来源才可能成为 Evidence Source；
- Event 只携带最小 Evidence Reference，不复制完整敏感载荷。

### 2.4 Authority First

Authority 必须分成三种不同概念：

| Authority | 回答的问题 | 示例 |
| --- | --- | --- |
| Life Sovereignty | 谁拥有人生意义、目标和最终选择 | Meaning、Goal、Decision 最终由用户拥有 |
| Evidence Source Authority | 谁或什么提供现实依据 | 用户陈述、行为记录、授权外部来源 |
| Canonical Record Authority | 系统内谁能接受并提交规范变化 | Kernel CSE 按 Command、权限和确认规则提交 |

AI、Engine、Product Module、Projection、Repository 与 Database 都不能成为第四种隐形权威。

## 3. 补充不变量

### 3.1 Fact、Claim、Proposal、Projection 分离

| 类型 | 可否成为当前规范记录 | 可否直接改变其他 Entity | 保存要求 |
| --- | --- | --- | --- |
| Normative Fact / Expression | 合法接受后可以 | 不能；必须经新 Command | 版本 + Event + Evidence/Authority |
| Governed Claim | 可以，但必须保留条件与不确定性 | 不能 | 支持/反证 + Confidence + History |
| Candidate / Proposal | 接受前不可以 | 不可以 | 生成来源 + 校验 + Governance Status |
| Projection | 不可以 | 不可以 | 来源版本清单 + 生成时间；可删除重建 |

### 3.2 双时间语义

每个规范版本必须区分：

- **Effective Time：** 该内容描述人生中的哪个时间或时间范围；
- **Recorded Time：** 系统何时接收、确认或记录该理解。

迟到证据、历史补录与历史更正必须保留这两个时间维度。`createdAt / updatedAt` 不能替代双时间语义。

### 3.3 Snapshot Reference 与 Live Reference

- Snapshot Reference 固定引用明确版本，用于 Decision Context、Action Commitment、Feedback 输入、Experience 链路、审计与历史解释；
- Live Reference 解析当前规范版本，用于当前 Life State、Goal、Memory、Life Context 与 Projection；
- 任何关系必须声明是哪一种，禁止使用含糊的“关联最新数据”；
- Snapshot 来源后来变化时不改写历史，但可标记其当前有效性与触发依赖重评估。

### 3.4 Projection 非权威

Earth Online、路径主页、八岛、搜索索引、AI Context Cache 和统计报表都属于 Projection 或业务读模型：

- 不接受直接修改；
- 不保存无法回到规范源的新事实；
- 必须记录构建时使用的源版本与生成时间；
- 可以被删除、重建或升级；
- 需要改变事实时只能提交新的 Intent / Command。

### 3.5 数据最小化与隐私

- 健康、财富、亲密关系默认属于敏感域；
- 数据读取按 Human Agent、用途、域、操作、时间范围和敏感度授权；
- 长文本、附件、Prompt、模型原始结果与其他敏感载荷使用受保护的独立 Blob Reference；
- 规范记录和 Event 不复制非必要敏感内容；
- 法定删除或来源撤回可通过加密擦除移除载荷，同时在合法范围内保留不含敏感内容的审计拓扑；
- 数据导出必须保留版本、时间、来源和关系语义，不能只导出当前页面文本。

---

# 第二部分：Domain Data Model

## 4. Domain 分层

```text
Identity Boundary
└── Human Agent

Reality Domain
├── World Observation
├── Action
├── Outcome
└── Evidence

Personal Model Domain
├── Self Model
├── Belief Claim
├── Life State
├── Meaning
├── Goal
└── Memory

Deliberation Domain
└── Decision
    ├── Context Reference
    ├── Option
    ├── Assumption
    ├── Prediction
    └── Trade-off

Evolution Domain
├── Feedback
├── Experience
└── Model Update Proposal

Shared Governance
├── Entity Version
├── Evidence Link
├── Kernel Event
├── Authority Decision
└── Dependency / Re-evaluation
```

World Model 是由 World Observation 与相关 World Belief 构建的 Projection，不是可直接写入的一级 Entity。Prediction 是 Decision 内的 Value Object，不是独立人生事实。

## 5. 所有规范 Entity Version 的共同语义

每个版本必须能够回答以下领域问题。这里定义语义，不冻结具体字段名或数据库类型。

| 语义组 | 必须回答 |
| --- | --- |
| Identity | Logical Entity 是谁；该 Version 是谁 |
| Subject | 属于哪个 Human Agent |
| Type | Entity 类型与 Schema 版本是什么 |
| Version | 当前序号、前驱、取代/更正关系是什么 |
| Lifecycle | 当前状态及状态原因是什么 |
| Effective Time | 描述人生中的哪个时间/区间 |
| Recorded Time | 何时被系统记录和接受 |
| Source | 谁提供原始内容，来源状态如何 |
| Authority | 谁提出、谁确认、CSE 依据何种权限提交 |
| Evidence | 有哪些支持、反对、限定或撤回依据 |
| Confidence | 确定程度、计算/确认方式和适用条件是什么 |
| Scope | 适用的人生领域、情境、对象和时间边界 |
| Reason | 为什么创建、变化、更正、拒绝或撤回 |
| Trace | Command、Event、correlation、causation 如何关联 |
| Relations | 关联哪些明确 Entity Version 或当前 Logical Entity |

并非每个 Entity 都需要数值 Confidence。用户主权表达可使用 `user_confirmed` 等确定性语义；不得把用户价值与选择伪装成概率评分。

## 6. Human Agent

**职责：** 表示跨账号、设备和产品体验连续存在的人生主体。

**核心语义：**

- 稳定主体身份；
- 创建时间与主体连续性状态；
- 当前主体记录版本；
- 数据归属和授权边界引用。

**不包含：** 登录凭据、Profile 展示信息、设备用户、游戏角色、等级或 UI 偏好。

**关系：** 一个 Human Agent 拥有多个 Kernel Logical Entity；任一 Entity Version 只属于一个 Human Agent。账号停用不改变历史主体归属。

## 7. Self Model

**职责：** 保存“我是谁”的当前最佳、相对稳定且跨时间的受治理理解。

**组成：**

- Identity Claim：人生阶段、职业角色、关系角色、自我认同；
- Capability Claim：能力主张、证据、反证、条件与置信度，不使用单一分数替代；
- Personality Pattern Claim：触发情境、行为模式、例外与置信度；
- Preference；
- Value Tendency。

**不变量：**

- 当前情绪、短期精力和单次表现属于 Life State 或 Evidence，不进入稳定 Self；
- Meaning 的愿景、原则和明确价值排序仍由 Meaning 独立拥有；
- 一次更新只改变一个最小稳定 Claim；
- 稳定更新属于 L3，必须显式用户确认；
- 更正、撤销与取代创建新版本。

## 8. Belief Claim

**职责：** 保存用户或系统当前持有、可被检验和修正的主张。

**类型：** Self Belief、Capability Belief、World Belief、Causal Belief。

**语义组成：** 内容、主体、适用条件、支持证据、反证、未知项、置信度、声明来源与状态。

**不变量：**

- Belief 不得伪装为 Observation；
- 支持与反对证据可同时存在；
- 相关性不自动升级为因果；
- 更新优先细化条件或调整置信度，不做二元覆盖；
- 状态至少能表达 Declared、Under Review、Active、Supported、Contested、Suspended、Withdrawn、Superseded。

## 9. World Observation 与 World Model

### 9.1 World Observation

**职责：** 保存与用户问题相关、带来源、时效与范围的外部世界规范观察。

**分类：** Environment、Industry、Opportunity、Risk、Constraint。

**语义组成：** 原始观察、来源、采集时间、有效窗口、用户相关性、适用范围、来源状态、不确定性与 Evidence Reference。

**不变量：** 外部陈述、用户观察、World Belief 与 AI 解释必须分开；来源过期或撤回不删除历史。

### 9.2 World Model Projection

World Model Projection 由以下数据按当前问题和权限重建：

- 当前有效 World Observation；
- 相关 World Belief Claim；
- 来源时效、范围与 Confidence；
- 当前 Life Context。

它必须显示冲突、过期和未知项，不接受直接 Command，不成为 World Observation 或 Belief 的第二权威。

## 10. Life State

**职责：** 保存“我现在在哪里”的动态现实状态。

**领域：** Career、Finance、Health、Relationship、Learning、Energy、Emotion、Resource、Current Capability Performance。

**建模决定：** Life State 按人生领域形成独立可版本化状态流，而不是把整个人生所有领域塞进一个巨大 Snapshot。用途专属“当前人生状态”由各领域当前版本组合成 Projection。

**不变量：**

- 每次 Transition 只改变证据支持的最小领域范围；
- 每个领域在同一有效时间只能有一个可识别的当前规范状态；
- Outcome、Feedback、AI 建议和玩法评分只提供 Evidence 或 Proposal；
- 来源失效时受影响范围进入 Contested / Unknown，再通过 Transition 形成新 Current；
- 接受变化形成新 Life State Version 与 `LifeStateTransitionedEvent`。

## 11. Meaning

**职责：** 保存用户认为什么值得创造、为什么行动，以及价值冲突时如何排序。

**语义组成：** Vision、Intrinsic Motivation、Principle、Value Priority、Applicable Horizon、用户确认。

**不变量：**

- Meaning 只由用户表达、确认、修订或撤回；
- AI 只能提出表达 Candidate；
- Outcome、Feedback、Experience 或 Memory 不能自动改写 Meaning；
- 变更属于 L3；
- 一个 Goal 必须引用当时有效、由用户确认的 Meaning Version，或与该 Goal 相关的最小 Meaning 表达。

## 12. Goal

**职责：** 保存用户确认的、面向未来、具有成功判断和时间范围的意图。

**语义组成：** Goal Statement、Meaning Snapshot Reference、Success Criteria、Priority、Time Horizon、Known Constraints、Parent Goal Reference、Lifecycle Status。

**关系与边界：**

- 一个 Goal 可有零或一个 Parent Goal；禁止循环；
- 一个 Decision 可关联零到多个 Goal，但必须标明 Primary Goal 或“非目标型决策”；
- Goal 是 Kernel 意图，不拥有 Roadmap、Stage、Quest、Milestone、Step 的产品编排生命周期；
- Planning 数据通过稳定版本引用关联 Goal，不复制或覆盖 Goal 的 Kernel 权威内容。

**状态：** Draft → Validated → Active → Completed → Reviewed；允许受规则约束的 Cancelled 与 Reopen。

**不变量：** AI 不得自动激活、完成、取消或重开 Goal；Outcome 不自动完成 Goal；修订不回写历史 Decision 与 Action Context。

## 13. Decision

**职责：** 保存用户在当时 Context 下选择了什么以及为什么。

**聚合内 Value Object：**

- Context Snapshot Reference；
- Problem；
- Option；
- Assumption；
- Prediction；
- Benefit / Cost / Risk；
- Opportunity Cost；
- Value Conflict；
- Trade-off；
- Recommendation Candidate；
- User Choice；
- Quality Review。

**Prediction 语义：** 必须绑定 Option、Assumption、预期结果、观察窗口、Confidence 与 Context；它不是独立人生事实。

**不变量：**

- Recommendation 不等于 Decision；
- 一个当前 Decision Version 最多一个最终 Choice，只有用户能确认；
- 当时信息使用 Snapshot Reference，后续信息不回写为“当时已知”；
- Process Quality、Outcome Quality、Learning Quality 分开；
- 改选创建后继版本或后继 Decision，不覆盖旧 Choice。

## 14. Action

**职责：** 保存用户为 Goal 或 Decision 对现实作出的承诺与实际行为。

**语义组成：** Intent、Goal / Decision Snapshot Reference、Commitment、Resource Requirement、Time Window、Completion Condition、Execution Evidence、Status。

**关系：** Action 至少关联一个已确认 Goal 或 Decision；一个 Action 可有多个 Outcome；多因一果或一因多果只能表达关联与贡献假设，不自动表达因果。

**状态：** Created → Committed → Started → Completed → Reviewed；Started 可进入 Failed；未终结状态可 Cancelled。

**不变量：** Completed 只表示承诺动作完成，不代表 Outcome 有利、Goal 完成或能力提升；Failed 与 Cancelled 不删除执行证据。

## 15. Outcome

**职责：** 保存 Action 之后现实中观察到了什么，而不是对结果作评价。

**语义组成：** Observed Result、Measurement / Description、Effective Time、Observation Window、Source、Evidence、Uncertainty、Missing Observation Reason、Action / Prediction / Goal Reference。

**明确区分：** 未发生、未观察、尚未到期、证据不足。

**不变量：**

- Outcome 不包含自动因果结论；
- 一个 Outcome 可关联多个 Action，但每条关系必须说明性质与不确定性；
- 更正与来源撤回保留原观察和版本链；
- 单一 Outcome 不直接更新 Self、Belief、Meaning、Goal 或 Life State。

## 16. Feedback

**职责：** 保存 Prediction、Action 与 Outcome 之间差异的结构化解释。

**语义组成：** Input Version Set、Prediction Comparison、Goal Progress、Difference Direction、Supported / Contradicted / Unknown Assumptions、Evidence Sufficiency、Context Influence、Information Gap、Follow-up Question。

**不变量：**

- 必须固定引用被接受的输入版本；
- 不能退化为成功/失败标签；
- Engine 只产生 Feedback Proposal；
- 关键输入失效时进入重新评估；
- Accepted Feedback 可支持 Experience，但不自动产生稳定结论。

## 17. Experience

**职责：** 把一次有学习价值的 Context、Decision、Action、Outcome、Feedback、Reflection 与 Lesson Candidate 绑定为可追溯单元。

**语义组成：** 版本锁定的链路引用、用户 Reflection、支持与反对证据、Lesson Candidate、适用边界、接受状态。

**不变量：**

- 必须可回到原始链路的明确版本；
- Reflection 是用户表达，不能被 AI 摘要替代；
- Lesson 在接受前只是 Candidate；
- 单次 Experience 限制泛化范围；
- Accepted Experience 只可支持 Memory Candidate 或 Model Update Proposal，不自动成为 Memory。

## 18. Memory

**职责：** 保存从多次 Experience、重复证据或用户明确确认中形成的长期可复用智慧。

**类型：** Pattern、Strategy、Preference、Lesson、Failure Condition、Repeated Constraint。

**语义组成：** 可复用主张、适用条件、反例、Experience Evidence Set、Confidence、成熟度与状态。

**不变量：**

- Memory 不是聊天记录、Embedding 或检索摘要；
- 通常至少需要两个相互独立且情境可比较的 Accepted Experience；
- 用户 L3 明确确认可作为例外，必须标记为用户确认型 Memory；
- 长期 Memory 的接受或重大变化属于 L3；
- 关键来源失效时进入 Suspended / Re-evaluation，不静默保留。

## 19. Model Update Proposal

**职责：** 把“发现新 Evidence”与“改变当前个人模型”分开。

**语义组成：** Target Logical Entity、Target Claim / Scope、Expected Current Version、Old Understanding、Proposed Change、Supporting Evidence、Counter Evidence、Applicable Conditions、Confidence、Impact Level、Proposer、Required Authority、Governance Decision、Decision Reason。

**状态：** Proposed → Under Review → Accepted / Rejected / Deferred；未处置前可 Withdrawn；Deferred 可恢复审查。

**不变量：**

- 一个 Proposal 只针对一个最小目标；
- 接受前 Target 不变；
- Accept 必须形成 Target 新版本、Proposal 新版本、对应 Kernel Event 与下一轮 Context 引用闭环；
- Life State 的动态变化必须转交 Life State Transition；
- Reject、Defer、Withdraw 只改变 Proposal 治理状态；
- Projection 不可成为更新 Target。

## 20. Evidence Model

Evidence 采用“来源记录 + 关系记录”模型，避免把证据重复嵌入多个 Entity Version。

### 20.1 Evidence Source

Evidence Source 描述依据从哪里来：

- User Statement；
- Behavior / Execution Record；
- Outcome Observation；
- Accepted Experience；
- Authorized External Observation；
- Document / Attachment；
- System Measurement。

它必须说明来源主体、采集方式、有效时间、记录时间、权限、完整性、敏感度和当前来源状态。AI Generated Interpretation 只能作为分析产物，不得冒充上述来源。

### 20.2 Evidence Link

Evidence Link 把一个明确 Evidence Source Version 连接到一个明确 Target Version、Proposal 或 Claim Scope，并声明：

- role：support / counter / context / constraint / provenance；
- relevance scope；
- strength / sufficiency semantics；
- independence group；
- added by 与 accepted by；
- valid from / valid to；
- revocation / correction status。

Evidence Link 自身需要历史和治理，但它不自动改变 Target Confidence。Confidence 的变化仍需合法目标 Command。

## 21. Confidence 与 Certainty

- Confidence 表达在已知 Evidence、条件与范围下的认识确定程度，不等于真理概率；
- 不同 Entity 可使用不同的受控语义尺度，API Design 不得强制所有对象共用一个数值分数；
- Confidence 必须说明依据版本、评估方式与适用范围；
- 用户主权确认、可验证事实、推断主张与未知状态必须可区分；
- 新 Evidence 不允许在 Persistence Adapter 内自动重算并写回 Confidence。

---

# 第三部分：Entity Relationship Design

## 22. 总体关系图

```mermaid
flowchart TB
    H["Human Agent"]
    SM["Self Model"]
    B["Belief Claim"]
    LS["Life State by Domain"]
    WO["World Observation"]
    M["Meaning"]
    G["Goal"]
    D["Decision"]
    A["Action"]
    O["Outcome"]
    F["Feedback"]
    X["Experience"]
    MEM["Memory"]
    P["Model Update Proposal"]
    E["Evidence Source / Link"]
    WM["World Model Projection"]
    C["Life Context Projection"]

    H --> SM
    H --> B
    H --> LS
    H --> M
    H --> G
    H --> D
    H --> A
    H --> O
    H --> F
    H --> X
    H --> MEM
    H --> P
    WO --> WM
    B --> WM
    SM --> C
    LS --> C
    WM --> C
    M --> G
    G --> D
    D --> A
    A --> O
    D --> F
    O --> F
    F --> X
    X --> MEM
    X --> P
    MEM --> P
    P -. "Accept through target Command" .-> SM
    P -. "Accept through target Command" .-> B
    P -. "Dynamic state via Transition" .-> LS
    E --> WO
    E --> B
    E --> O
    E --> F
    E --> X
    E --> P
```

该图表达学习主链，不表示自动级联。每条实线关系仍必须说明 Snapshot 或 Live 语义；每次跨聚合写入仍需独立 Command。

## 23. 核心基数与所有权

| 关系 | 基数与约束 | 时间语义 |
| --- | --- | --- |
| Human Agent → Entity | 1:N；每个 Entity 只属于一个主体 | 归属稳定，不随账号变化 |
| Human Agent → Self Model | 一个可识别 Current；多个历史 Version | Live 读当前，历史读 Snapshot |
| Human Agent → Life State | 每个领域一个 Current；多个时间版本 | 当前组合为 Projection |
| Meaning → Goal | Goal 必须引用一个确认的 Meaning Version 或最小表达 | Snapshot |
| Goal → Goal | 0..1 Parent，0..N Children；无循环 | Logical + 创建时 Version |
| Goal ↔ Decision | M:N；Decision 标明 Primary Goal 或非目标型 | Snapshot |
| Goal / Decision → Action | Action 至少关联一个 | Snapshot |
| Action ↔ Outcome | M:N；关系不等于因果 | Snapshot |
| Prediction → Outcome | 1:0..N observation windows | Snapshot |
| Decision / Action / Outcome → Feedback | 一个 Feedback 引用一个固定输入集合 | Snapshot |
| Feedback → Experience | M:N | Snapshot |
| Experience → Memory | M:N；受独立性门槛约束 | Snapshot evidence set |
| Evidence → Target | M:N；Link 声明作用、范围与状态 | Snapshot |
| Proposal → Target | N:1；一个 Proposal 只指向一个最小目标 | Expected Version + Logical Target |
| Projection → Source Version | N:M；保存构建清单 | Snapshot lineage |

## 24. 聚合边界

每个聚合只保护一次领域决定中必须一致的内容：

- Self Model：稳定 Claims 与其版本内组织；
- Belief Claim：命题、条件、Evidence Links、Confidence 与状态；
- Life State：单一人生领域、有效时间与最小状态范围；
- World Observation：观察、来源、时效与范围；
- Meaning：用户确认的愿景、原则与价值排序；
- Goal：目标内容、成功标准、优先级、时间与状态；
- Decision：问题、Option、Assumption、Prediction、Trade-off、Choice 与复盘；
- Action：Intent、Commitment、完成条件、执行状态与证据；
- Outcome：观察、窗口、来源、不确定性与关联；
- Feedback：固定输入集合、差异、未知项与证据充分性；
- Experience：固定学习链、Reflection 与 Lesson Candidate；
- Memory：可复用主张、条件与 Experience Evidence Set；
- Model Update Proposal：单一目标、候选变化、Evidence、影响等级与治理状态。

Human Agent 只提供主体边界，不是把整个人生锁在一次事务中的超级聚合根。

## 25. 跨聚合提交规则

```text
Command A
→ Aggregate A Version + Event
→ Process Manager / Coordinator
→ Command B
→ Aggregate B Version + Event
```

- 一个 Command 只有一个主要目标聚合；
- 跨聚合流程拆为有序、可独立拒绝的 Command；
- 前一步完成只建立后一步前置条件，不自动提交后一步；
- 下游失败不回滚已经发生的人生事实；
- Goal 完成、Action 完成、Outcome 接受、Feedback 接受、Experience 接受、Proposal 接受必须分别提交；
- Event Consumer 如需改变规范事实，只能产生 Next Command，不能直接写数据库。

## 26. Planning Domain 兼容边界

现有 `Goal → Roadmap → Stage → Quest → Milestone → Step` 属于 Planning Service 的 Business Aggregate，不是 Kernel Personal Intelligence Entity 的子表。

- Kernel Goal 是目标意图的规范权威；
- Roadmap、Stage、Quest、Milestone、Step 是 PlanningCoordinator 管理的规划数据；
- Planning Aggregate 使用明确 Goal Logical ID 与 Goal Version Snapshot Reference；
- Step 与 Kernel Action 不默认等同；只有用户承诺或实际执行后，才通过合法 Action Command 建立关联；
- Planning 状态不得反向直接修改 Goal、Action、Outcome 或 Life State；
- `docs/data-schema.md` 继续拥有 Planning 内部数据细节，本规范拥有 Personal Intelligence Kernel 数据边界。

---

# 第四部分：Version System

## 27. 版本模型

每个 Normative Entity 使用两层身份：

```text
Logical Entity Identity
├── Version 1
├── Version 2
└── Version N ← Current Pointer
```

Logical Identity 表达“仍是同一个对象”；Version 表达“系统在某时接受的该对象状态”。Current Pointer 是可验证的读取优化，不允许脱离 Version Ledger 单独成为事实。

## 28. Version 关系类型

| 关系 | 语义 |
| --- | --- |
| successorOf | 合法生命周期或内容变化后的后继版本 |
| corrects | 证明过去记录错误后的更正版本 |
| supersedes | 新理解从某有效时间起取代旧理解，但不否认旧理解曾存在 |
| revokes | 来源或记录不再可作为当前有效依据 |
| reopens | 显式重开已终结的可重开对象 |
| derivedFromProposal | 该版本来自已接受的 Proposal |

一个版本可以引用多个因果前置，但只能有一个直接版本前驱。需要合并多个并发变化时，先由 Domain 权威解决冲突，再形成单一新版本；Database 不自行合并语义。

## 29. 双时间与历史查询

版本模型必须支持四类查询：

1. **Current View：** 现在系统接受的唯一当前版本；
2. **Valid-at View：** 人生时间 T 当时有效的版本；
3. **Known-at View：** 系统时间 T 当时已经记录的理解；
4. **Full History：** 版本链、Event、Evidence 与治理决定。

历史更正不会改写旧 Recorded Time。系统可以在今天记录“去年实际发生了 X”，并同时保留“系统直到今天才知道”。

## 30. 合法提交原子单元

已接受的规范变化必须在同一语义提交中一致完成：

```text
Command Receipt / Idempotency Result
+ New Entity Version
+ Current Pointer Advance
+ Kernel Event
+ Audit Record
+ Transactional Outbox Record
+ Required Evidence / Authority Links
+ Process Checkpoint（若属于流程）
```

任一组成失败则规范变化不成立。拒绝的 Command 不产生 Target 新版本，但可产生必要的 Governance Event、结构化 Rejection 与 Audit。

## 31. 并发、幂等与冲突

- Command 指定 Logical Entity、Expected Version 与 Idempotency Key；
- Expected Version 不匹配时拒绝并返回当前版本及重新评估要求；
- 相同 Idempotency Key 最多产生一次领域变化；
- 单 Aggregate 保证版本严格递增，不要求跨 Aggregate 全局连续版本；
- 离线或未来多设备冲突只被 Sync 层携带，不由最后写入获胜；
- Domain 权威根据 Entity 类型、Authority、Effective Time 与 Evidence 决定冲突结果；
- 任何冲突处置本身可追溯并产生 Version / Governance Event。

## 32. Schema Version 与 Entity Version 分离

- Entity Version 表示人生语义变化；
- Schema Version 表示数据表示形式变化；
- 仅改变存储格式不得伪造一次人生变化或 Kernel Event；
- Schema Migrator / Event Upcaster 只改变表示，不改变历史含义；
- 破坏性语义变化必须产生新的 Domain Contract / Event Type，而不是静默迁移旧事实。

---

# 第五部分：Event Model

## 33. Kernel Event 定义

Kernel Event 是 CSE 在一次规范变化或治理处置被接受后形成的不可变过去式事实。它不是 Command、日志、Telemetry、AI Generation Event 或数据库变更通知。

一个 Event 必须能够表达：

- Event Identity、Event Type 与 Event Schema Version；
- Human Agent 与 Target Aggregate；
- Before Version 与 After Version；无 Target 变化时必须明确表示 unchanged；
- Actor、Source、Authority 与确认方式；
- Effective Time 与 Recorded Time；
- Reason；
- Evidence References；
- Command Reference；
- Correlation 与 Causation；
- Privacy Classification 与 Payload Reference；
- Aggregate Sequence。

## 34. Event 分类

### 34.1 Life Fact Event

记录用户表达、选择、行动与现实观察，例如：

- GoalCreated / GoalActivated / GoalChanged / GoalCompleted；
- DecisionCreated / DecisionMade / DecisionReviewed；
- ActionCreated / ActionCommitted / ActionStarted / ActionCompleted / ActionFailed；
- OutcomeSubmitted / OutcomeObserved / OutcomeCorrected；
- WorldObservationAccepted / Expired。

### 34.2 Evolution Event

记录结构化学习与个人模型演化，例如：

- FeedbackGenerated；
- ExperienceAccepted；
- MemoryConsolidated / Suspended / Revised；
- LifeStateTransitioned；
- SelfModelUpdated；
- ModelUpdated。

### 34.3 Governance Event

记录提案、权限、拒绝、更正、撤回与重评估，例如：

- ProposalAccepted / Rejected / Deferred / Withdrawn；
- SourceRevoked；
- EntityCorrected / Superseded；
- CommandRejected；
- Re-evaluationRequested / Completed。

正式 Event 名称以 Kernel Detailed Design 与后续 Event Contract 为准；本节不新增与上游冲突的状态机。

## 35. Event Ledger 与传播

```text
CSE Atomic Commit
├── Canonical Entity Version Store
├── Immutable Kernel Event Ledger
├── Audit Store
└── Transactional Outbox
    → Local / Future Event Transport
       ├── Projection Builder
       ├── Process Manager
       └── Index Builder
```

- Ledger 是历史解释源，Outbox 是可靠投递机制，两者职责不同；
- 只保证单 Aggregate 内按 Aggregate Sequence 有序；
- 跨 Aggregate 使用 correlation、causation 与 checkpoint 还原流程；
- 投递采用 at-least-once，Consumer 必须幂等；
- Consumer 失败保留 retry、checkpoint 与 dead-letter 状态；
- Replay 默认只重建 Projection、索引和可恢复流程状态；
- Replay 不重新发送通知、不执行外部动作、不重新调用 AI；
- Event Contract 独立版本化，Upcaster 不改写历史语义。

## 36. Event 与 Version 闭环不变量

1. 有 Target 新版本却没有对应 Kernel Event：提交无效；
2. 声称规范变化的 Kernel Event 没有对应新版本：提交无效；
3. Governance Event 可以保持 Target Version 不变，但必须指明 Proposal / Command 处置；
4. Event 的 After Version 必须等于提交后的 Current Version；
5. Event 不保存可与 Canonical Version 冲突的第二份完整状态；
6. 任一 Current Version 必须能找到使其成为 Current 的 Event；
7. 任一 Event 必须能验证其 Actor、Authority、Reason 与 Evidence lineage。

---

# 第六部分：Persistence Model 与 Logical Database Schema

## 37. 设计方案与选择

比较三种方案：

| 方案 | 优点 | 风险 | 结论 |
| --- | --- | --- | --- |
| 单一 Generic JSON Entity Store | 初期灵活、类型少 | 约束弱、关系难验证、十年后迁移与查询失控 | 不采用为规范主模型 |
| 每个字段完全关系化 | 约束和查询明确 | 对长尾 Claims、条件与演进过于僵硬，迁移频繁 | 不单独采用 |
| Shared Envelope + Typed Payload + Normalized Links | 兼顾稳定治理、类型约束与长期扩展 | Repository 与迁移设计要求更高 | 采用 |

采用的逻辑结构：

- 共享不可变 Version Envelope 保存身份、时间、版本、状态、来源、Authority 与 Trace；
- 每种 Entity 使用受 Schema 约束的 Typed Payload 保存领域内容；
- 关系、Evidence、Event、Audit 与 Outbox 使用独立规范记录集合；
- 敏感大载荷、附件、AI 原始结果与检索索引与规范记录分离；
- 当前 SwiftData 与未来远端存储都只实现同一 Repository Contract。

Typed Payload 不等于无约束 JSON。每个 Entity Type 必须有独立 Schema Version、校验规则与迁移路径。

## 38. Persistence 数据分层

```text
Canonical Layer
├── Subject Registry
├── Logical Entity Registry
├── Immutable Entity Versions
└── Current Version References

Relationship & Intelligence Layer
├── Entity Version References
├── Evidence Sources
├── Evidence Links
├── Dependency / Re-evaluation Records
└── Context Lineage Manifests

Event & History Layer
├── Kernel Event Ledger
├── Command Receipts
├── Governance Decisions
├── Audit Records
├── Transactional Outbox
└── Process Checkpoints

Derived Layer
├── Product Projections
├── Search / Embedding Indexes
├── AI Context Cache
└── Analytics Read Models

Protected Payload Layer
├── Attachments
├── Long Text
├── Raw AI Request / Response
└── Imported Source Payloads
```

## 39. 逻辑记录集合

以下是数据库无关的 Logical Record Set，不是 SQL 表定义。

### 39.1 Subject Registry

保存 Human Agent 稳定身份、主体状态、创建记录与数据治理引用。认证账号、设备绑定与个人 Profile 分属 Identity / Account Infrastructure，不与 Human Agent 合并。

### 39.2 Logical Entity Registry

为每个 Kernel Entity 保存稳定 Logical ID、Entity Type、Human Agent、聚合归属、创建来源、生命周期根状态与 Current Version Reference。

约束：

- Logical ID 全局稳定且不含数据库供应商语义；
- Current Version 必须属于同一 Logical Entity；
- 一个 Logical Entity 在同一分支只能有一个 Current Version；
- Human Agent 归属创建后不可被 Adapter 随意转移。

### 39.3 Entity Version Store

保存不可变 Version Envelope 与 Typed Payload。建议按 Entity Family 或访问模式物理拆分，但对 Domain 暴露统一版本语义。

必须支持：

- Self Model、Belief、Life State、World Observation、Meaning、Goal、Decision、Action、Outcome、Feedback、Experience、Memory、Model Update Proposal；
- predecessor、corrects、supersedes、revokes 等版本关系；
- Effective / Recorded Time；
- Lifecycle、Source、Authority、Confidence、Reason、Schema Version；
- Payload Hash / Integrity；
- 产生该版本的 Event Reference。

### 39.4 Relationship Store

保存跨聚合的 Snapshot / Live Reference、关系类型、方向、有效时间、关系状态与来源。关系两端使用 Logical ID 或明确 Version ID，不能使用标题或页面路径。

Decision 内 Option / Assumption / Prediction 等 Value Object 默认随 Decision Version 保存；只有存在独立生命周期、共享引用或高频独立查询的明确证据时，才允许在未来提升为独立 Persistence Record。Persistence 优化不得把 Value Object 升级为 Kernel 一级权威。

### 39.5 Evidence Store

分为 Evidence Source Version 与 Evidence Link：

- Source 保存来源与受保护 Payload Reference；
- Link 保存它对哪个 Target Version / Claim Scope 的作用；
- 来源撤回创建新来源状态与治理记录；
- Link 不因 Target 更新被覆盖，历史 Version 继续保留当时 Evidence Set；
- Independence Group 用于防止把同一原始来源的多个副本误算为多项独立证据。

### 39.6 Kernel Event Ledger

Append-only 保存 Event Envelope、最小 Payload 与受保护 Payload Reference。Event 不复制 Entity 完整 Typed Payload；通过 Before / After Version Reference 读取规范内容。

### 39.7 Command Receipt 与 Idempotency Store

保存 Command ID、Idempotency Key、Actor、Target、Expected Version、处理结果、产生的 Version/Event、结构化拒绝与过期时间策略。它是防重复提交与恢复依据，不是 Kernel Event 替代品。

### 39.8 Audit Store

记录访问、权限判定、AI 读取、治理决策和技术操作。Audit Event 与 Kernel Event 分命名空间；只有已接受领域变化属于 Kernel Event。

### 39.9 Transactional Outbox

保存待投递 Event Reference、投递状态、尝试次数、下一次重试时间与错误分类。Outbox 的清理不删除 Kernel Event Ledger。

### 39.10 Projection Store

按 Projection Type、Human Agent、Purpose、Projection Schema Version、Source Version Manifest、Generated Time 与 Staleness 保存可重建读模型。Projection 记录可以丢弃，规范源不受影响。

### 39.11 AI Generation Audit Store

保存 Generation ID、Purpose、Permission Snapshot、Context Manifest、请求指纹、模型与 Prompt Version、耗时、原始结果引用、解析候选、Schema / Business / Version 校验结果和最终处置。

AI Generation 不属于 Kernel Event；只有候选经过合法 Command 被接受后，才会产生 Entity Version 与 Kernel Event。

### 39.12 Protected Blob Store

保存长文本、附件、导入原文、Prompt 与模型原始结果等高敏感或大体积内容。Canonical Record 只保存加密引用、Integrity Metadata、分类与最小可解释摘要。删除策略必须能单独加密擦除载荷。

### 39.13 Dependency / Re-evaluation Store

保存“哪个规范版本依赖哪些 Evidence / Source Version”以及来源变更后的重评估状态：pending、in_review、resolved、waived。它用于调度治理，不直接改变依赖对象。

### 39.14 Process Checkpoint Store

保存跨聚合流程的 correlation、当前步骤、已接受事实、下一允许 Command、retry 与 dead-letter 状态。Checkpoint 可恢复流程，但不能伪装成目标聚合状态。

## 40. Current Read Model

为了高效读取当前状态，Persistence 可以维护 Current Version Reference 或受约束的 Current Index：

- 它只指向不可变 Version；
- 更新必须与新 Version 和 Event 原子提交；
- 不包含独立可变领域内容；
- 可由 Version Ledger 验证和修复；
- 多人生领域 Life State 各自维护 Current，再组合为用途专属 Projection。

禁止另存一份可独立更新的“current JSON”作为第二权威。

## 41. 数据完整性规则

### 41.1 必须强制

- 所有 Kernel Entity 有 Human Agent 归属；
- Version 只属于一个 Logical Entity；
- 版本序号在 Aggregate 内唯一且单调；
- Current Reference 只能指向同一 Entity 的有效 Version；
- Snapshot Reference 必须指向存在的明确 Version；
- Accepted 变化的 Event 与 After Version 一一闭环；
- Evidence Link 两端存在且 Human Agent / 共享来源权限合法；
- Proposal Target 与 Expected Version 明确；
- Goal Parent 无循环；
- Decision 当前 Version 最多一个 Final Choice；
- Action 至少关联已确认 Goal 或 Decision；
- Projection Source Manifest 不为空且可追溯；
- 幂等键在规定作用域内唯一。

### 41.2 不由数据库决定

以下语义必须由 Domain / CSE 校验，Database 只保存结果：

- 用户是否真正确认 Meaning、Goal 或 Decision；
- Evidence 是否足以支持某个 Claim；
- 两个 Experience 是否独立；
- Confidence 应如何变化；
- Model Update 是否达到 L1–L3 门槛；
- 多设备冲突哪个版本应成为规范 Current；
- Outcome 与 Action 是否存在因果关系。

## 42. 访问模式与索引原则

Physical Design 后续必须优先支持这些访问模式，但本文不冻结索引实现：

1. 按 Human Agent + Entity Type 读取唯一 Current；
2. 按 Logical Entity 顺序读取完整版本链；
3. 按 Effective Time / Recorded Time 查询历史；
4. 按 Aggregate Sequence 读取 Event；
5. 按 correlation / causation 还原跨聚合流程；
6. 按 Target Version 查询支持、反对和撤回 Evidence；
7. 按 Evidence Source 查询所有依赖对象；
8. 按状态查询待审 Proposal、Deferred、Re-evaluation 与 Outbox；
9. 按 Purpose + Source Manifest 读取或判定 Projection 是否 stale；
10. 为 AI Context 读取最小用途范围内的当前版本、相关历史与 Evidence lineage。

高频查询需求可以增加 Projection 或 Index，不得反向扭曲 Domain Aggregate。

---

# 第七部分：Repository Boundary

## 43. 依赖方向

```text
Domain / Application
→ Repository Port
← Persistence Adapter
→ SwiftData / Future Remote Store / Test Store
```

- Repository Port 由 Domain 或 Application 定义；
- Adapter 实现 Port，但不拥有领域规则；
- Domain Entity、Command、Event 与 Repository Contract 不依赖 SwiftData、SQL、Cloud SDK 或 HTTP；
- Repository 返回领域对象、明确 Version 或 Contract Result，不返回数据库行；
- UI、AI、Engine、Connector 与 Projection Consumer 不直接访问 Canonical Database。

## 44. Repository 责任分组

逻辑上需要以下边界；API Design 可进一步确定 Contract，当前不冻结接口名：

| Repository Boundary | 责任 |
| --- | --- |
| Subject Repository | Human Agent 连续身份与归属 |
| Canonical Entity Repository | Logical Entity、Version、Current、历史与 Expected Version |
| Evidence Repository | Evidence Source、Link、来源状态与依赖查询 |
| Event Repository | Append Ledger、Aggregate Sequence 与历史读取 |
| Governance Repository | Proposal、Authority Decision、Re-evaluation |
| Projection Repository | 保存、读取、失效与重建读模型 |
| Audit / Generation Repository | 访问审计与 AI Generation 审计 |
| Blob Repository | 加密载荷、Integrity、Retention 与 Crypto Erasure |
| Process Repository | Command Receipt、Outbox、Checkpoint、Retry |

这些是职责边界，不要求第一阶段每个边界对应一个代码类、数据库文件或远端服务。

## 45. CSE 与 Repository 原子提交

CSE 是规范变化唯一语义提交权威；Repository 提供原子持久化能力但不自行做领域决定。

```text
CSE validates Command
→ Repository Transaction Port
→ append Version
→ advance Current
→ append Event / Audit / Outbox
→ commit
→ Commit Receipt
```

Persistence 异常必须返回失败，不能出现只保存 Version、只写 Event 或只推进 Current 的部分成功。

## 46. Local-first 边界

- Closed Beta 以受保护的 SwiftData Repository 为本地运行权威；
- 第一阶段不实现远端同步和云端双写；
- Local-first 不等于永久 Local-only；
- Stable ID、Version、Event、Schema Version 与 Repository Port 从第一天保持可迁移；
- 未来 Sync Adapter 只传输版本、事件、加密载荷与冲突，不决定语义胜负；
- 本地与未来远端必须通过相同 Contract fixtures 验证。

---

# 第八部分：MVP Database Scope

## 47. 三层范围声明

必须区分：

1. **十年 Logical Model：** 本文所有 Entity 与治理结构；
2. **Learning MVP Database Target：** 验证最小 Personal Intelligence 学习闭环所需数据；
3. **当前 Authorized Subset：** Dashboard 目前只允许的 Closed Beta Preparation 数据。

设计存在不等于实现授权。

## 48. Learning MVP 必须保存

### 48.1 Canonical Domain

- Human Agent；
- Self Model 基础 Claims；
- Life State（至少支持最小人生领域版本流）；
- Meaning 的目标相关最小表达；
- Goal；
- Decision，包括 Option、Assumption、Prediction、Trade-off 与 Choice；
- Action；
- Outcome；
- Feedback；
- Experience；
- Model Update Proposal。

### 48.2 Governance 与 History

- Logical Entity + Entity Version + Current Reference；
- Effective / Recorded Time；
- Evidence Source + Evidence Link；
- Kernel Event Ledger；
- Command Receipt / Idempotency；
- Authority / Governance Decision；
- Audit；
- Transactional Outbox；
- Process Checkpoint；
- Projection Source Manifest；
- AI Generation Audit；
- Dependency / Re-evaluation。

### 48.3 MVP 最小闭环

```text
Goal
→ Decision
→ Action
→ Outcome
→ Feedback
→ Experience
→ Model Update Proposal
→ Accept / Reject / Defer / Withdraw
→ Target New Version or No Change
→ Next Life Context
```

MVP 必须保存 Accept、Reject、Defer → Resume、Correction、Source Revocation 与 Command Conflict 六类分支，而不只保存成功主路径。

## 49. 当前 Closed Beta Authorized Subset

在 Dashboard 未开放 Learning MVP 前，当前允许的 Persistence 仍限于：

- 已冻结 M1–M6 规划链路的现有数据与历史；
- Goal → Roadmap → Stage → Quest → Milestone → Step 渐进规划数据；
- PlanningCoordinator 所需恢复状态；
- AI Schema、请求指纹、Generation Audit 与 stale 校验；
- 本地 Repository、错误恢复、隐私、导出与 Closed Beta 可观测性；
- 已有 Goal / Action Link 的兼容记录。

当前禁止因本文而：

- 实现新的 Learning Kernel Entity；
- 修改 M1–M6 Frozen 模块；
- 开放 M7；
- 新增远端同步或云端双写；
- 把现有 Planning 表直接重命名为 Kernel Entity 并宣称完成迁移。

## 50. 延后范围

- 完整 World Model 自动摄取；
- 自动 Memory Consolidation 与自动长期 Memory 更新；
- 长周期 Causal Model；
- Digital Twin；
- Graph Database / Knowledge Graph 物理化；
- 大规模外部数据、跨用户关系与人群模型；
- Embedding / Vector Index 作为正式检索设施；
- 多设备同步、远端合并与账号系统；
- Autonomous Agent 外部执行；
- 大规模分析仓库与训练数据管线。

Memory 属于十年模型；Learning MVP 可以保存用户确认型 Memory 或 Memory Candidate 的治理结果，但自动沉淀、跨情境长期验证和自动更新延后。

## 51. MVP 数据验收标准

1. Goal → Decision → Action → Outcome → Feedback → Experience 可按 Version 与 Event 完整追踪；
2. 每个 Current 版本都能回到前驱、Command、Authority、Evidence 与 Event；
3. 单次失败不会直接改变稳定 Self；
4. Self-report 与 Behavior Evidence 可并存并保持不同来源语义；
5. Life State 缺少 Evidence 或 Transition 时不能改变；
6. AI Candidate、stale 结果和未授权 Context 不能形成规范 Version；
7. Reject、Defer、Withdraw 不改变 Proposal Target；
8. Correction 与 Source Revocation 保留历史并触发依赖重评估；
9. 重复 Command 不产生重复人生变化；
10. Projection 删除后可从规范源和 Source Manifest 重建；
11. UI、AI、Engine 与 Connector 都不能绕过 Repository / CSE 直接写规范数据；
12. AI Context 能读取用途受限、权限受限、版本锁定且带 Evidence lineage 的最小数据集。

---

# 第九部分：Database Evolution Strategy

## 52. 十年演进不变量

未来存储产品、部署边界和数据规模可以变化，但以下不变量不得变化：

- Human Agent 与 Logical Entity 使用稳定、可迁移 ID；
- Canonical Entity Version 不可变；
- Event Append-only 且与 Version 闭环；
- Effective Time 与 Recorded Time 分离；
- Evidence、Authority、Confidence 与 Scope 可追溯；
- Projection、Index、Embedding、Cache 均非权威；
- AI 只产生 Candidate / Proposal；
- CSE 是唯一语义提交权威；
- 用户主权内容不能被自动改写；
- Repository Port 隔离物理数据库；
- Schema 演进不伪造人生语义变化。

## 53. Schema 演进策略

### 53.1 兼容新增优先

- 新增可选语义优先；
- 破坏性变化创建新 Schema Version；
- 读取端在受控窗口内支持旧版本；
- Migration 必须可重复、可验证、可恢复；
- 原始不可变版本与 Event 在合法保留期内不被就地改写。

### 53.2 Canonical Migration 与 Read Migration 分离

- Representation-only Migration 可以生成新存储表示或读取时升级视图；
- Domain Meaning Change 必须通过新 Contract、Command、Entity Version 与 Event；
- 禁止用数据库迁移脚本替代用户确认或 Model Update 治理。

### 53.3 Event 演进

- Event Schema Version 与 Entity Schema Version 独立；
- Upcaster 只转换表示；
- 破坏性事件语义使用新 Event Type；
- 老 Consumer 通过兼容窗口、版本路由或 Projection 重建逐步退场。

## 54. 存储演进阶段

| 阶段 | Persistence 形态 | 关键约束 |
| --- | --- | --- |
| Closed Beta | iPhone 本地 SwiftData Adapter | 单设备、本地权威、无远端双写 |
| Learning MVP | 本地 Canonical Version + Event + Evidence + Projection | 完整学习闭环与恢复 |
| Multi-device | Local Store + Sync Port + Encrypted Remote Store | Sync 只携带冲突，Domain 决定胜负 |
| Earth Online | 增强 Projection 与历史查询 | Projection 仍非权威 |
| Digital Life Model | 时序、图与向量索引作为派生能力 | Canonical Source 不迁为索引 |
| AI Life Agent | 用途专属 Context、受控执行审计 | 最小权限、可撤销、外部副作用不随 Replay 重放 |

## 55. Graph、Vector 与 Search 的位置

- Graph Database 未来可作为关系遍历 Projection，不作为 Canonical 写入入口；
- Vector Store / Embedding 只用于检索，不保存 Memory 真相；
- Full-text Search Index 可从 Canonical Version 与受保护 Blob 重建；
- 模型或 Embedding 版本变化时重建 Index，不产生 Kernel Event；
- 搜索命中必须回到规范 Version 与权限检查后才能进入 AI Context。

## 56. 未来同步与冲突

- 每个设备携带 Stable ID、Aggregate Version、Event、Device / Actor 与 Idempotency 信息；
- Sync 保留因果关系和未解决冲突，不执行 last-write-wins；
- 不同 Entity 使用不同冲突治理：用户主权对象要求用户确认，事实来源记录可并存，Projection 直接重建；
- 冲突解决形成新的规范 Version 与 Governance Event；
- 远端 Store 是部署权威扩展，不形成另一套 Domain Model。

## 57. Retention、撤回与删除演进

- Canonical、Event、Audit、Blob 与 Projection 使用不同保留策略；
- Projection、Cache 与 Index 可按需删除重建；
- 敏感 Blob 可以加密擦除；
- 来源撤回不等于删除所有历史拓扑，必须在隐私、解释性和法定义务之间由未来 Data Governance Contract 决定；
- 删除请求、导出和恢复都必须以 Human Agent 为边界，并保留跨版本关系语义；
- 任何保留策略不得使 Current Version 无法解释其来源。

## 58. AI Context 长期读取策略

AI Context 不是全量用户 Dump，而是一次用途受限的 Version-locked Projection：

```text
Purpose + Permission + Time Boundary
→ Resolve Current / Snapshot Sources
→ Filter Sensitive Domains
→ Attach Evidence / Confidence / Unknowns
→ Build Context Manifest
→ AI Generation Audit
```

Context Manifest 必须保存：

- Purpose 与请求主体；
- Permission Snapshot；
- Source Logical IDs 与 Version IDs；
- Projection Schema / Builder Version；
- Generated Time 与过期条件；
- Evidence lineage；
- Redaction / omission 说明；
- 请求指纹。

若任一关键源版本变化、权限撤回或请求指纹不匹配，AI 结果进入 stale，不能提交。

---

# 第十部分：下游交付与验收

## 59. 交付给 API Design 的稳定输入

API Design 必须基于本文明确：

- Logical Entity 与 Entity Version 两层身份；
- Command 的 actor、authority、expected version、idempotency、reason、evidence、correlation 与 causation；
- Query 的 purpose、permission、current / valid-at / known-at 时间语义；
- Kernel Event Envelope 与 Event Contract Version；
- Proposal Governance 与结构化 Rejection；
- Commit Receipt 同时返回 Target Version 与 Event；
- Projection 的 Source Manifest、generated time 与 staleness；
- AI Job / Generation Audit 与 Kernel Event 分离；
- 敏感 Payload 使用引用而非默认内联。

API 不得暴露数据库行、让客户端直接写状态、把 AI Candidate 伪装成 Command，或让 Projection 成为写入 DTO。

## 60. 交付给 Backend Development 的稳定输入

Backend 后续必须实现而不得重定义：

- CSE 唯一语义提交；
- Aggregate 内强一致、Aggregate 间 Event + Process Manager；
- Version + Event + Audit + Outbox 原子闭环；
- Repository Port / Adapter；
- 乐观并发与幂等；
- Evidence 与 Authority 校验；
- Projection 可重建；
- AI / UI / Engine 无直接数据库写入权；
- Local-first 与未来 Sync 隔离；
- Schema Migration 不替代领域变化。

## 61. Phase 4 总体验收标准

本规范只有同时满足以下条件才可进入评审通过：

1. 所有 Kernel Entity 均有明确 Domain 与 Persistence 映射；
2. Human Agent 与账号、Profile、设备身份边界清楚；
3. Normative Entity、Governed Claim、Value Object、Proposal 与 Projection 没有混为一体；
4. 所有核心对象支持不可变历史版本与双时间查询；
5. 每次规范变化由 Version 与 Kernel Event 双向闭环；
6. Evidence Source、Evidence Link、反证、来源撤回与依赖重评估完整；
7. Meaning、Goal、Decision 等用户主权 Entity 不可被 AI 或系统自动修改；
8. CSE、Repository、Database、Projection 与 AI 的 Authority 边界明确；
9. Entity Relationship、聚合、基数、Snapshot / Live Reference 与跨聚合规则明确；
10. MVP 范围与未来范围分离，且当前 Dashboard 授权子集单独声明；
11. Planning Domain 与 Kernel Goal / Action 没有形成双权威；
12. 数据可支持用途受限、权限受限、版本锁定的 AI Context；
13. 十年 Schema、Event、Sync、Graph、Vector、Retention 演进不破坏 Canonical History；
14. 文档不包含代码、SQL、Migration、API 或数据库供应商选型；
15. 下游 API 与 Backend 可以据此定义 Contract，而无需从 UI 或数据库表反推领域模型。

## 62. 冻结边界

本文评审通过后可冻结：

- Personal Intelligence Domain Data Model；
- Logical Entity / Entity Version / Evidence / Event / Projection 关系；
- Persistence Model 与 Logical Record Sets；
- Repository Boundary；
- Learning MVP Database Scope；
- Database Evolution 不变量。

本文仍不冻结：

- 物理表名、列名、数据库类型与索引；
- SwiftData Model、SQL DDL 与 Migration；
- API 路径和 DTO 编码；
- 具体 Repository 接口；
- 同步协议、云部署与数据库供应商；
- Prompt、模型或 AI Agent；
- 未经 Dashboard 授权的实现计划。

正式进入 API Design 前，必须由用户书面确认本规范；进入 Backend Development 前仍必须重新核对 Dashboard 与 MDS。

---

# 总结

RMP 的长期数据权威不是某张表、某个页面、某次 AI 对话或某个 Projection，而是：

```text
Human Agent
+ Canonical Entity Versions
+ Evidence Lineage
+ Immutable Kernel Events
+ Authority Decisions
+ Rebuildable Projections
```

数据库的任务不是替 Kernel 决定人生语义，而是忠实保存同一个人跨十年以上的事实、主张、选择、行动、结果、学习与治理历史，并让每一次当前理解都可解释、可更正、可撤回、可演进。
