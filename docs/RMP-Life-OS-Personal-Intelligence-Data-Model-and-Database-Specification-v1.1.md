# RMP Life OS Personal Intelligence Data Model & Database Specification v1.1

中文名：RMP Life OS 个人智能数据模型与数据库规范 v1.1

Status: REVIEW DRAFT

Date: 2026-07-17

Phase: Phase 4 — Data Model + Database Design

Architecture Level: Personal Intelligence Data Infrastructure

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

### 0.6 v1.1 继任与升级范围

v1.1 完整继承 v1.0 已建立的 Kernel 驱动、Entity、Decision、Version、Event、Evidence、Authority、Repository 与十年演进设计，不推翻 v1.0 的领域模型。

本次把规范从 Personal Intelligence Data Model 升级为 Personal Intelligence Data Infrastructure，新增并冻结以下设计对象：

- Life Context Model：用途受限、版本锁定、可重建的动态 Projection；
- Situation Model：Decision 前的当前情境 Projection 与可审计 Situation Snapshot；
- Resource Model：跨 Life State、Self Model、Goal、Action 与 World Observation 的资源语义模型；
- Personal Intelligence Memory Architecture：五类 Memory、形成流水线、检索与权威分离；
- Data Lifecycle：按数据类别定义创建、验证、激活、更新、归档、撤回与删除语义；
- Hybrid Storage：Transaction、Event、Vector、Graph、Projection、Blob 与 Audit 的分工；
- AI Context Data Flow：Situation Detection、Context Assembly、Memory Retrieval 与 Decision Support 的完整读取链路。

本次升级不把 Life Context、Situation、Resource Availability、Vector Index 或 Graph Projection 提升为新的 Kernel 事实权威。任何与上游唯一权威矩阵冲突的物理优化均无效。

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

Derived Intelligence Models
├── World Model Projection
├── Situation Projection / Snapshot
├── Resource Availability Projection
├── Life Context Projection / Snapshot
└── Episodic / Decision / Identity Memory Views
```

Derived Intelligence Models 跨 Domain 读取规范版本，但不成为第五个 Kernel Domain 或第二权威。World Model 由 World Observation 与相关 World Belief 构建；Prediction 是 Decision 内的 Value Object，不是独立人生事实。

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

Memory 使用两个正交分类轴：

- **Memory Architecture Type：** Episodic、Semantic、Decision、Identity、Strategy；描述记忆在个人智能系统中的作用；
- **Canonical Memory Claim Type：** Pattern、Strategy、Preference、Lesson、Failure Condition、Repeated Constraint；描述 Kernel Memory Entity 中被治理的长期主张。

Episodic、Decision 与 Identity 首先是基于规范历史的 Memory View；需要长期泛化的结论必须另行形成 Memory Candidate。Semantic 与 Strategy 的已巩固长期结论保存为 Canonical Memory。完整设计见第六部分。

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

# 第三部分：Life Context Model

## 22. Life Context 的职责与权威等级

Life Context 回答：**“针对当前这个问题，在当前权限、时间与风险边界内，哪些人生信息是最小充分且相关的？”**

Life Context 是由 Kernel Query 与 Context Engine 基于明确目的动态生成的 Projection，不是 Kernel 一级 Entity、不是新的事实来源、不是长期 Memory，也不是 Prompt 文本。它只能引用规范 Entity Version、受治理 Projection 与明确 Unknown。

职责：

- 将全量人生历史收敛为一次任务的最小充分上下文；
- 区分当前事实、历史事实、用户主张、推断、冲突、未知和缺失；
- 锁定一次 Decision Support 或 AI Generation 实际读取的版本集合；
- 为 Recommendation、Prediction 与后续 Decision 提供可审计输入；
- 在源版本、权限、问题或时间窗口变化时判定 stale 并重建。

Life Context 不负责：

- 创建、修改或合并 Kernel Entity；
- 把 Recommendation、聊天摘要或模型推断变成事实；
- 保存全量用户数据库副本；
- 跨用途复用未重新授权的数据；
- 以“上下文方便”为理由隐藏冲突、反证或 Unknown。

## 23. Life Context 数据组成与来源

一个 Life Context Projection 至少包含以下语义组：

| 语义组 | 内容 | 规范来源 |
| --- | --- | --- |
| Request Scope | 用户问题、目的、时间边界、风险等级 | User Intent / Application Request |
| Subject Context | 与问题相关的 Identity 与 Self Claims | Self Model Version |
| Current State | 相关人生领域的当前状态 | Life State Current Versions |
| Situation | 当前需要处理的情境及触发条件 | Situation Projection / Snapshot |
| Direction | Meaning、相关 Goal 与优先级 | Meaning / Goal Versions |
| World Context | 相关外部观察、风险、机会与未知 | World Observation / World Model Projection |
| Resource Context | 可用量、已承诺量、限制与缺口 | Resource Availability Projection |
| Decision History | 过去类似问题、选项、选择与质量复盘 | Decision / Feedback / Experience Versions |
| Relevant Memory | 经治理的长期认识与适用条件 | Memory Versions + Retrieval Results |
| Active Commitments | 当前正在消耗资源的承诺 | Action Versions |
| Evidence State | 支持、反证、来源状态与 Confidence | Evidence Source / Evidence Link |
| Permission State | 允许读取、被省略和被遮蔽的数据 | Permission Snapshot |

Life Context 必须保留 Source Manifest，逐项记录 Logical ID、Version ID、引用语义、选入原因、数据域、敏感级别与有效性。

## 24. Life Context 生成规则

```text
User Question / Use-case Purpose
→ Permission and Risk Scope
→ Situation Detection
→ Required Data Domain Plan
→ Kernel Current / Historical Query
→ Resource Availability Assembly
→ Relevant Memory Retrieval
→ Conflict / Unknown / Staleness Check
→ Minimality and Sufficiency Validation
→ Life Context Projection + Context Manifest
```

强制规则：

1. **Purpose before data：** 未定义目的不得读取全量人生数据；
2. **Situation before retrieval：** 先判断问题处于什么情境，再决定需要哪些领域；
3. **Current + relevant history：** 当前版本优先，只按问题需要补充历史；
4. **Evidence-aware：** Claim 与 Memory 必须携带适用条件、Confidence 与关键 Evidence 状态；
5. **Unknown-preserving：** 缺失数据保留为 Unknown，不由 AI 猜测填充；
6. **Conflict-preserving：** 冲突来源并列呈现，不在 Context Builder 中裁决；
7. **Minimum sufficient：** 无关敏感数据不得因“以后可能有用”被加入；
8. **Version locked：** 生成完成后锁定 Source Manifest 与 Builder Version；
9. **Fingerprint protected：** Question、Purpose、Permission 与 Source Manifest 共同形成 Context Fingerprint；
10. **No write-back：** Context Assembly 不能产生规范数据变化。

## 25. Life Context 生命周期与持久化

Life Context 使用 Projection 生命周期：

```text
Requested
→ Assembling
→ Validated
→ Active
→ Stale / Expired
→ Archived or Rebuilt
```

| 状态 | 进入条件 | 允许行为 |
| --- | --- | --- |
| Requested | 目的、问题和主体明确 | 规划读取范围 |
| Assembling | 权限校验通过 | 读取规范版本与检索 Memory |
| Validated | 最小性、充分性、冲突与版本检查通过 | 形成 Context Fingerprint |
| Active | 被一次 Use Case、AI Job 或 Decision 使用 | 只读；可冻结 Snapshot |
| Stale | 关键源版本、权限或 Situation 已变化 | 禁止用于提交；允许重建 |
| Expired | 时间窗口或用途授权到期 | 禁止继续使用 |
| Archived | 审计/历史需要保留 | 只读，遵守 Retention |

持久化策略：

- 默认只持久化 Context Manifest、Fingerprint、Builder Version、Permission Snapshot 与生成/过期时间；
- 用于 Decision、Prediction、AI Generation 或高风险建议的 Context 必须保存不可变 Context Snapshot 或可确定性重建所需的完整 Source Manifest；
- 大段敏感内容不重复写入 Context Record，只保存受保护引用；
- 未被正式 Use Case 使用的临时 Working Context 可按短期策略删除；
- Context Archive 不得被查询为“当前人生事实”。

## 26. Life Context 示例：是否创业

用户问题：“我要不要创业？”

最小相关 Context 可以包括：

- Career Life State：当前职业、收入稳定性与转型阶段；
- Finance Life State：现金流、可承受亏损与家庭义务；
- Meaning / Goal：创业动机、目标与成功标准；
- Situation：是否处于离职、融资或机会窗口的具体决策情境；
- Resource Availability：未来 6–12 个月可投入时间、精力、资金、注意力、人脉与技能；
- Decision Memory：过去类似高不确定性选择的过程与结果；
- Strategy Memory：对该用户有效的低风险验证策略；
- World Observation：行业机会、约束、时效与信息缺口；
- Active Action：已经承诺且会竞争相同资源的行动。

不应默认读取与该问题无关的亲密关系原文、全部健康历史、所有聊天记录或完整人生档案。

## 27. AI Context 数据流

```mermaid
sequenceDiagram
    participant U as User
    participant A as Application
    participant S as Situation Detection
    participant C as Context Assembly
    participant M as Memory Retrieval
    participant K as Kernel Query
    participant AI as Decision Support AI
    participant V as Verification

    U->>A: User Question
    A->>S: Purpose + Permission + Time Boundary
    S->>K: Read relevant current versions and events
    K-->>S: Versioned facts + unknowns + conflicts
    S-->>C: Validated Situation Projection
    C->>K: Purpose-scoped current/history query
    C->>M: Situation + Goal + Resource + permission
    M->>K: Resolve canonical Memory / Experience versions
    K-->>M: Authorized sources
    M-->>C: Relevant Memory Set + Retrieval Manifest
    C-->>AI: Version-locked Life Context Snapshot
    AI-->>V: Options + assumptions + predictions + recommendation
    V-->>A: Verified Recommendation Candidate
    A-->>U: Recommendation; wait for user choice
```

正式流程：

```text
User Question
→ Situation Detection
→ Context Assembly
→ Relevant Memory Retrieval
→ Decision Support
→ Verification
→ Recommendation Candidate
→ User Choice
→ Legal Decision Command
```

权威边界：

- Situation Detection、Context Assembly 与 Memory Retrieval 只有读取权；
- AI 只读取 Life Context Projection，不直接查询或遍历全量数据库；
- Recommendation 是 Candidate，不是 Decision；
- AI 不得直接修改 Entity、Projection Source、Memory、Confidence 或 Resource；
- 用户选择后仍需合法 Decision Command 与 CSE 才形成 Decision Version / Event；
- Context 或 Memory Source 变为 stale 时，Recommendation 禁止提交，必须重新组装。

---

# 第四部分：Situation Model

## 28. Situation 的正式定义

Situation 回答：**“用户此刻正在面对什么需要理解、选择或行动的具体情境？”**

```text
Life State = 用户当前处于什么状态
Situation = 当前哪些状态、事件、目标、约束与时间窗口共同形成了一个待处理情境
Decision = 用户在该情境中最终选择什么
```

例如：

- Life State：处于创业探索期；
- Situation：正在决定是否接受一笔要求三个月内全职投入的融资；
- Decision：接受、拒绝、延后或采用其他融资方式。

Situation 属于 Deliberation Domain 的用途专属 Projection。它不是新的 Life Fact Entity，也不拥有 Goal、Decision、Constraint 或 Resource 事实。被 Decision 实际使用时，它冻结为不可变 Situation Snapshot，并作为 Decision Context 的组成部分保存。

## 29. Situation Model 组成与关系

| 组成 | 语义 | 来源 |
| --- | --- | --- |
| Situation Statement | 当前情境的中性描述 | User Intent + accepted sources |
| Trigger | 导致情境出现的事件、变化或问题 | Kernel Event / World Observation / User Question |
| Related Goal | 受到影响或希望推进的目标 | Goal Snapshot References |
| Related Decision | 已开放、相似或前置决策 | Decision References |
| Current State | 与情境直接相关的状态 | Life State Snapshot References |
| Constraints | 时间、规则、义务、风险与不可行条件 | Life State / World Observation / Action |
| Resource Availability | 可用、已占用、可调配与缺口 | Resource Availability Projection |
| Possible Actions | 尚未承诺的可选行动 | Action Candidates；非 Kernel Action |
| Time Window | 情境有效、必须响应或信息将过期的窗口 | Source effective time |
| Unknowns | 缺失、冲突或待验证信息 | Evidence / Context validation |
| Risk / Reversibility | 决策影响、可逆性与确认门槛 | Governance rules |

Situation 与 Decision 的关系：

- 一个 Situation 可以触发零到多个 Decision Process；
- 一个 Decision 必须引用一个明确 Situation Snapshot 或明确声明“无需独立 Situation”；
- 相同 Situation 下的多个 Decision 各自拥有最终 Choice；
- Situation 变化不会改写已作 Decision 的历史 Context；新判断使用新的 Situation Snapshot。

## 30. Situation Detection 与生成规则

Situation Detection 是识别候选情境的分析过程，不是事实提交入口：

```text
User Question / Kernel Event / State Change
→ Detect Trigger and Decision Need
→ Resolve Related Goal and State
→ Assemble Constraints and Resources
→ Identify Time Window and Unknowns
→ Produce Situation Candidate
→ Validate against Kernel Sources
→ Active Situation Projection
```

Situation 可由以下触发：

- 用户明确提出问题；
- Goal、Action、Outcome 或 World Observation 的重要 Event；
- 时间窗口即将开始或结束；
- Resource Availability 出现显著变化；
- 已有 Decision 的假设或关键来源失效；
- Application Use Case 请求决策支持。

检测器只能产生 Situation Candidate。未经来源校验的标签、AI 推测或页面导航状态不得成为 Active Situation。

## 31. Situation 生命周期、持久化与不变量

```text
Detected
→ Assembled
→ Validated
→ Active
→ Changed / Resolved / Expired
→ Archived
```

- Detected：存在触发，但范围可能不完整；
- Assembled：已关联 Goal、State、Constraint、Resource 与 Time Window；
- Validated：每项事实可回到规范源，Unknown 与冲突已保留；
- Active：当前可作为 Decision / Context 输入；
- Changed：关键源变化，原 Snapshot 保留，新建修订 Snapshot；
- Resolved：相关 Decision 或 Action 已使情境结束；
- Expired：响应窗口结束或信息失效；
- Archived：为 Decision、Experience 与审计保留。

持久化规则：

- 活跃工作情境可作为 Projection Revision 保存；
- 被 Decision、Prediction、Action Candidate 或 AI Recommendation 使用时必须冻结 Situation Snapshot；
- Snapshot 保存 Source Manifest、Detection Policy Version、有效窗口、风险与 Unknown，不复制源 Entity；
- Situation 的“修改”是生成新 Projection Revision / Snapshot，不是修改 Kernel Fact；
- 删除活跃缓存不影响源事实；历史 Decision 引用的 Snapshot 按审计策略保留。

禁止：

- 从页面名称反推 Situation；
- 把 AI 生成的 Possible Action 直接写成 Action；
- 把 Situation Resolution 自动写成 Goal Completed；
- 让 Situation 成为 Goal、Decision、Life State 或 World Observation 的第二权威。

---

# 第五部分：Resource Model

## 32. Resource Model 的职责与分层

Resource Model 回答：**“为了当前 Goal、Situation、Decision 或 Action，用户拥有什么资源、哪些已被承诺、实际还能投入多少？”**

它由两层组成：

1. **Resource Source Semantics：** 分布在既有 Kernel Entity 中的规范资源事实；
2. **Resource Availability Projection：** 按 Goal、Situation、时间和权限计算的可用资源视图。

Resource Model 是独立的数据语义模型，但不是新的一级 Kernel Entity。资源事实的唯一来源保持为：

- Time / Energy / Finance / Attention 的当前状态：Life State；
- Skill 的稳定能力主张：Self Model / Capability Claim；
- Skill 的当前表现：Life State；
- Social Resource 的现实关系与可调用约束：Life State、World Observation 与授权 Evidence；
- 资源占用与承诺：Action；
- 资源优先级与目标竞争：Goal；
- 外部限制与机会窗口：World Observation。

## 33. 六类 Resource

| Resource Type | 核心语义 | 规范来源 | 特殊风险 |
| --- | --- | --- | --- |
| Time Resource | 可支配时间、固定义务、时间窗口、恢复时间 | Life State + Action + Goal | 日历空闲不等于真正可投入 |
| Energy Resource | 体力、认知精力、情绪负荷、恢复能力 | Life State + Evidence | 高敏感；不能由单次表现固化 |
| Financial Resource | 现金流、储备、预算、负债、风险承受边界 | Life State + Evidence | 高敏感；金额与推断分离 |
| Attention Resource | 当前可聚焦程度、切换成本、并发承诺 | Life State + Action | 不等同于时间总量 |
| Social Resource | 可请求支持的关系、信任、网络与义务 | Life State + World Observation | 不把他人“资产化”；权限与关系边界优先 |
| Skill Resource | 稳定能力、当前熟练度、情境适配与可调用程度 | Self Model + Life State + Experience | Capability Claim 不等于通用分数 |

每类 Resource 都必须表达：

- total known / estimated capacity；
- committed amount or load；
- available amount or qualitative availability；
- hard constraint 与 soft constraint；
- time window；
- confidence / unknown；
- source versions；
- fungibility / non-fungibility；
- replenishment / depletion pattern；
- sensitivity and permission。

当无法可靠量化时必须使用受控定性等级与 Unknown，禁止伪造精确数字。

## 34. Resource 对 Decision、Action 与 Prediction 的影响

### 34.1 Decision

- 每个 Option 可以声明所需 Resource Bundle、最小阈值、机会成本与不可替代资源；
- Context 必须显示资源竞争、已承诺负荷和不可逆消耗；
- Recommendation 不得建议超出当前可用资源的 Option，除非明确把资源获取本身作为前置 Option；
- 用户仍可选择高负荷 Option，但系统必须显示风险与假设。

### 34.2 Action

- Action Commitment 固定引用承诺时的 Resource Availability Snapshot；
- Action 保存计划投入、实际投入 Evidence 与资源偏差；
- Action Started / Completed 不自动修改资源事实，真实消耗或恢复通过 Life State Transition / Evidence 进入新版本；
- 多个 Action 竞争同类资源时由 Resource Projection 显示冲突，不由数据库隐式扣减人生状态。

### 34.3 Prediction

- Prediction 必须声明资源假设、资源窗口与关键敏感变量；
- 预测结果需表达资源不足、超额消耗、恢复速度与替代方案对结果的影响；
- Resource Source Version 变化时，相关 Prediction、Situation 与 Context 进入 stale / re-evaluation；
- Prediction 仍是 Decision Value Object，不因引用 Resource 而成为事实。

## 35. Resource Availability 生成、生命周期与持久化

```text
Goal / Situation / Time Window
→ Resolve Resource Source Versions
→ Resolve Existing Commitments
→ Apply Constraints and Permission
→ Calculate or Classify Availability
→ Validate Unknowns and Conflicts
→ Resource Availability Projection
```

生命周期：

```text
Requested → Assembled → Validated → Active → Stale / Expired → Rebuilt / Archived
```

持久化：

- Current Resource Availability 可缓存为 Projection；
- 被 Decision、Action Commitment 或 Prediction 使用时冻结 Snapshot；
- Snapshot 保存源版本、算法/规则版本、时间窗口、已承诺资源与 Unknown；
- Projection 可删除重建，Resource Source 不受影响；
- 任何“资源变化”必须落回其权威源 Entity 的合法 Command，不直接更新 Projection。

## 36. Resource 不变量

1. Resource Model 不形成第二份 Life State；
2. 可用性不等于所有权，尤其是 Social Resource；
3. 资源关系不自动证明行动可行或结果成功；
4. 数值化必须有单位、时间窗口、来源与不确定性；
5. 不同资源不可无规则地折算为单一总分；
6. 当前可用资源与长期 Capability 分离；
7. 页面、AI、Prediction 与 Projection 均不能直接修改资源事实；
8. Resource Snapshot 必须能回到全部源版本和计算策略。

---

# 第六部分：Personal Intelligence Memory Architecture

## 37. Memory System 的三层结构

Personal Intelligence Memory System 必须分离：

```text
Canonical Memory Layer
→ Kernel 中已治理的长期 Memory Entity

Memory View / Retrieval Layer
→ 对 Experience、Decision、Identity History 与 Memory 的用途专属视图

Working Memory Layer
→ 一次 Situation / Life Context / AI Request 的临时上下文
```

- Canonical Memory 是唯一长期记忆权威；
- Memory View 可引用 Experience、Decision、Feedback、Self Model History 等规范源，不复制其权威；
- Vector、Keyword、Graph 与 Ranking 只属于 Retrieval Index；
- Working Memory 请求结束后不自动进入长期 Memory；
- 聊天、Recommendation 与 AI Summary 只有经过 Experience、Evidence、Validation 与 Consolidation 才可能成为 Memory Candidate。

## 38. 五类 Personal Intelligence Memory

### 38.1 Episodic Memory

记录“发生过什么”。Accepted Experience 是 Episodic Memory 的规范来源；Episodic Memory View 组织 Context、Decision、Action、Outcome、Feedback 与 Reflection 的版本锁定链路。

- 不复制 Experience 成第二套事件记录；
- 支持按时间、Situation、Goal、人物、领域与结果检索；
- 原 Experience 被更正或撤回时，View 重建并保留历史引用。

### 38.2 Semantic Memory

记录“从多次经历中形成了什么可复用知识”。它对应 Kernel Memory 中的 Pattern、Lesson、Preference、Repeated Constraint 等受治理主张。

- 必须有适用条件、反例、Evidence Set 与 Confidence；
- 不把一次 Experience 的 Lesson Candidate 直接固化；
- 新反证优先收窄条件或暂停，而不是静默覆盖。

### 38.3 Decision Memory

记录“过去在类似 Situation 中如何选择、当时依据什么、结果如何、学到了什么”。

Decision Memory View 来源于 Decision、Situation Snapshot、Prediction、Action、Outcome、Feedback 与 Experience；可进一步形成 Decision Pattern Memory Candidate。

- 相似结果不等于相似 Context；
- 好 Outcome 不自动证明过程质量高；
- 检索必须显示当时信息、资源条件与关键差异。

### 38.4 Identity Memory

记录“一个人如何变化”。Identity Memory View 来源于 Self Model、Identity Claim、Meaning、Belief 与关键 Life State 的版本历史及对应 Model Update Event。

- 身份历史不是当前 Identity 的副本；
- 变化叙事必须区分用户自我表达、现实证据与系统解释；
- “我如何变化”的稳定总结需要形成 Memory Candidate，并经 L3 用户确认后才能成为 Canonical Memory。

### 38.5 Strategy Memory

记录“什么方法在什么条件下对该用户有效或无效”。它对应 Kernel Memory 中的 Strategy 与 Failure Condition。

- 来源通常是多个可比较 Experience 与 Outcome；
- 必须记录适用 Situation、Resource 条件、执行忠实度、失败边界与反例；
- 不把通用建议、AI 技巧或一次成功直接标记为个人有效策略。

## 39. Memory Formation Pipeline

```text
Accepted Experience
→ Memory Candidate Detection
→ Evidence and Independence Assembly
→ Validation
→ User / Governance Review
→ Memory Consolidation
→ Canonical Long-term Memory Version
→ Retrieval Index Update
```

### 39.1 Candidate Detection

识别重复模式、策略、偏好、失败条件、Decision Pattern 或身份变化候选。Detection 只产生 Candidate 与 no-update reason，不写 Canonical Memory。

### 39.2 Validation

必须检查：

- Experience 是否 Accepted 且版本明确；
- Evidence 是否相互独立，而非同一来源的重复副本；
- 是否存在反例、幸存者偏差、近期偏差或过度泛化；
- Situation、Resource 与时间条件是否可比较；
- 结论是否收敛到最小可支持范围；
- 是否达到该 Memory Type 的成熟度门槛；
- 是否需要 L3 用户确认。

### 39.3 Consolidation

Consolidation 接受后必须原子形成：

- Canonical Memory 新版本；
- Evidence / Experience Links；
- `MemoryConsolidatedEvent` 或对应更新 Event；
- Authority Decision 与 Reason；
- Retrieval Index 更新请求。

Index 更新失败不回滚已接受 Memory，但必须重试并标记检索陈旧；Index 成功也不能反向证明 Memory 已接受。

## 40. Memory Maturity、生命周期与重评估

Memory Candidate 与 Canonical Memory 使用明确成熟度：

```text
Observed Candidate
→ Corroborated
→ Validated
→ Consolidated
→ Active Long-term Memory
→ Suspended / Superseded / Revoked
```

| 阶段 | 含义 | 权威状态 |
| --- | --- | --- |
| Observed Candidate | 单次或弱信号 | Candidate |
| Corroborated | 存在多项相关 Evidence | Candidate |
| Validated | 条件、反证、独立性审查通过 | Under Review |
| Consolidated | 用户/治理接受 | Canonical Memory Version |
| Active | 可用于当前 Context | Canonical Current |
| Suspended | 关键来源失效或重大反例出现 | 暂停用于建议 |
| Superseded | 新的条件化理解取代旧理解 | 历史保留 |
| Revoked | 用户撤回或全部关键依据失效 | 不再用于当前判断 |

来源撤回流程：

```text
Evidence / Experience Revoked
→ Dependency Lookup
→ Memory marked Re-evaluation Pending
→ Suspend when threshold no longer holds
→ Revalidate with remaining Evidence
→ Reactivate / Revise / Revoke
```

不得因一条来源失效自动接受相反 Memory。

## 41. Memory Retrieval Architecture

Relevant Memory Retrieval 采用混合检索：

```text
Situation + Purpose + Permission
→ Structured Filter
→ Keyword / Full-text Retrieval
→ Vector Similarity Retrieval
→ Optional Graph Expansion
→ Authority / Status / Evidence Filter
→ Contextual Re-ranking
→ Relevant Memory Set + Retrieval Manifest
```

排序至少考虑：

- Situation 与 Goal 相关性；
- Memory Type；
- 适用条件匹配度；
- Source / Evidence 有效性；
- Confidence 与成熟度；
- 时间新鲜度，但不以最近优先替代长期稳定性；
- Resource Context 相似度；
- 用户权限与敏感域；
- 多样性与反例覆盖。

Retrieval Manifest 必须记录候选来源版本、索引版本、检索策略版本、过滤原因、分数解释与最终选入结果。相似度分数不是 Memory Confidence。

## 42. Memory 存储与权威不变量

| 内容 | 权威存储 | 派生存储 |
| --- | --- | --- |
| Episodic source | Experience Version Store | Timeline / Vector / Search Index |
| Semantic long-term claim | Canonical Memory Version Store | Vector / Graph / Search Index |
| Decision history | Decision + Outcome + Feedback + Experience | Decision Memory View / Vector Index |
| Identity history | Self / Identity / Meaning / Model Update Versions | Identity Timeline / Graph Projection |
| Strategy | Canonical Memory Version Store | Strategy Retrieval Index |
| Working memory | Context Snapshot / short-lived cache | Prompt assembly cache |

不变量：

1. Embedding 不等于 Memory；
2. Vector Record 删除或重建不改变 Canonical Memory；
3. Graph Edge 不得创造新的因果事实；
4. Working Memory 不自动长期化；
5. 每次检索结果必须回到当前有效 Canonical Version 或明确历史 Snapshot；
6. Suspended、Revoked、无权限或 stale Memory 不得进入 Recommendation，除非作为反例/历史且明确标注；
7. AI Summary 不能替代用户 Reflection 或 Memory Consolidation；
8. Memory 更新仍遵守 Version、Event、Evidence、Authority 与 L3 规则。

---

# 第七部分：Entity Relationship Design

## 43. 总体关系图

```mermaid
flowchart TB
    H["Human Agent"]
    SM["Self Model"]
    B["Belief Claim"]
    LS["Life State by Domain"]
    WO["World Observation"]
    WM["World Model Projection"]
    M["Meaning"]
    G["Goal"]
    S["Situation Projection / Snapshot"]
    R["Resource Availability Projection"]
    C["Life Context Projection"]
    D["Decision"]
    A["Action"]
    O["Outcome"]
    F["Feedback"]
    X["Experience"]
    EM["Episodic Memory View"]
    DM["Decision Memory View"]
    IM["Identity Memory View"]
    MEM["Canonical Semantic / Strategy Memory"]
    P["Model Update Proposal"]
    NM["New Personal Model Version"]
    E["Evidence Source / Link"]

    H --> SM
    SM --> B
    H --> LS
    B --> WM
    WO --> WM
    WM -. "informs; Meaning remains user-owned" .-> M
    M --> G
    G --> S
    LS --> S
    WM --> S
    G --> R
    LS --> R
    SM --> R
    A --> R
    S --> C
    SM --> C
    LS --> C
    WM --> C
    R --> C
    MEM --> C
    C --> D
    S --> D
    R --> D
    D --> A
    A --> O
    D --> F
    O --> F
    F --> X
    X --> EM
    D --> DM
    X --> DM
    SM --> IM
    P --> IM
    EM --> MEM
    DM --> MEM
    IM --> MEM
    X --> P
    MEM --> P
    P -->|"Accepted through target Command"| NM
    NM --> SM
    NM --> B
    NM --> LS
    NM --> MEM
    E --> WO
    E --> B
    E --> O
    E --> F
    E --> X
    E --> P
```

该图表达完整 Personal Intelligence 学习链，不表示自动级联或所有对象形成线性所有权。World Model、Situation、Resource Availability、Life Context 与三类 Memory View 都是 Projection / View；它们的箭头表示读取或派生。只有 Canonical Entity 的变化通过独立 Command、CSE、Version 与 Event 成立。

规范主链可简化为：

```text
Human Agent
→ Self Model
→ Belief
→ Life State
→ World Observation / World Model Projection
→ Meaning
→ Goal
→ Situation Projection
→ Decision
→ Action
→ Outcome
→ Feedback
→ Experience
→ Memory Candidate / Consolidated Memory
→ Model Update Proposal
→ New Personal Model Version
```

## 44. 核心基数与所有权

| 关系 | 基数与约束 | 时间语义 |
| --- | --- | --- |
| Human Agent → Entity | 1:N；每个 Entity 只属于一个主体 | 归属稳定，不随账号变化 |
| Human Agent → Self Model | 一个可识别 Current；多个历史 Version | Live 读当前，历史读 Snapshot |
| Human Agent → Life State | 每个领域一个 Current；多个时间版本 | 当前组合为 Projection |
| Kernel Sources → Life Context | N:M；一次 Context 引用最小充分版本集合 | Snapshot Manifest |
| Goal / State / Event → Situation | N:M；一个 Situation 可触发多个 Decision | Projection Revision / Snapshot |
| Situation → Decision | 一个 Decision 引用一个 Situation Snapshot，或明确无需独立 Situation | Snapshot |
| Kernel Resource Sources → Availability | N:M；按 Goal、Situation 与时间重建 | Projection Snapshot |
| Meaning → Goal | Goal 必须引用一个确认的 Meaning Version 或最小表达 | Snapshot |
| Goal → Goal | 0..1 Parent，0..N Children；无循环 | Logical + 创建时 Version |
| Goal ↔ Decision | M:N；Decision 标明 Primary Goal 或非目标型 | Snapshot |
| Goal / Decision → Action | Action 至少关联一个 | Snapshot |
| Action ↔ Outcome | M:N；关系不等于因果 | Snapshot |
| Prediction → Outcome | 1:0..N observation windows | Snapshot |
| Decision / Action / Outcome → Feedback | 一个 Feedback 引用一个固定输入集合 | Snapshot |
| Feedback → Experience | M:N | Snapshot |
| Experience → Memory | M:N；受独立性门槛约束 | Snapshot evidence set |
| Experience → Episodic Memory View | 1:N views；不复制 Experience 权威 | Derived Snapshot |
| Decision / Experience → Decision Memory View | M:N | Derived Snapshot |
| Self / Meaning / Proposal History → Identity Memory View | M:N | Derived Timeline |
| Memory → Vector / Graph Index | 1:N 派生表示 | Rebuildable Index |
| Evidence → Target | M:N；Link 声明作用、范围与状态 | Snapshot |
| Proposal → Target | N:1；一个 Proposal 只指向一个最小目标 | Expected Version + Logical Target |
| Projection → Source Version | N:M；保存构建清单 | Snapshot lineage |

## 45. 聚合边界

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

Life Context、Situation、Resource Availability、Memory View、Vector Index 与 Graph Projection 都不是 Aggregate Root；它们通过 Projection Manifest 固定源版本，不拥有跨源事实。

## 46. 跨聚合提交规则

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

## 47. Planning Domain 兼容边界

现有 `Goal → Roadmap → Stage → Quest → Milestone → Step` 属于 Planning Service 的 Business Aggregate，不是 Kernel Personal Intelligence Entity 的子表。

- Kernel Goal 是目标意图的规范权威；
- Roadmap、Stage、Quest、Milestone、Step 是 PlanningCoordinator 管理的规划数据；
- Planning Aggregate 使用明确 Goal Logical ID 与 Goal Version Snapshot Reference；
- Step 与 Kernel Action 不默认等同；只有用户承诺或实际执行后，才通过合法 Action Command 建立关联；
- Planning 状态不得反向直接修改 Goal、Action、Outcome 或 Life State；
- `docs/data-schema.md` 继续拥有 Planning 内部数据细节，本规范拥有 Personal Intelligence Kernel 数据边界。

---

# 第八部分：Version System

## 48. 版本模型

每个 Normative Entity 使用两层身份：

```text
Logical Entity Identity
├── Version 1
├── Version 2
└── Version N ← Current Pointer
```

Logical Identity 表达“仍是同一个对象”；Version 表达“系统在某时接受的该对象状态”。Current Pointer 是可验证的读取优化，不允许脱离 Version Ledger 单独成为事实。

## 49. Version 关系类型

| 关系 | 语义 |
| --- | --- |
| successorOf | 合法生命周期或内容变化后的后继版本 |
| corrects | 证明过去记录错误后的更正版本 |
| supersedes | 新理解从某有效时间起取代旧理解，但不否认旧理解曾存在 |
| revokes | 来源或记录不再可作为当前有效依据 |
| reopens | 显式重开已终结的可重开对象 |
| derivedFromProposal | 该版本来自已接受的 Proposal |

一个版本可以引用多个因果前置，但只能有一个直接版本前驱。需要合并多个并发变化时，先由 Domain 权威解决冲突，再形成单一新版本；Database 不自行合并语义。

## 50. 双时间与历史查询

版本模型必须支持四类查询：

1. **Current View：** 现在系统接受的唯一当前版本；
2. **Valid-at View：** 人生时间 T 当时有效的版本；
3. **Known-at View：** 系统时间 T 当时已经记录的理解；
4. **Full History：** 版本链、Event、Evidence 与治理决定。

历史更正不会改写旧 Recorded Time。系统可以在今天记录“去年实际发生了 X”，并同时保留“系统直到今天才知道”。

## 51. 合法提交原子单元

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

## 52. 并发、幂等与冲突

- Command 指定 Logical Entity、Expected Version 与 Idempotency Key；
- Expected Version 不匹配时拒绝并返回当前版本及重新评估要求；
- 相同 Idempotency Key 最多产生一次领域变化；
- 单 Aggregate 保证版本严格递增，不要求跨 Aggregate 全局连续版本；
- 离线或未来多设备冲突只被 Sync 层携带，不由最后写入获胜；
- Domain 权威根据 Entity 类型、Authority、Effective Time 与 Evidence 决定冲突结果；
- 任何冲突处置本身可追溯并产生 Version / Governance Event。

## 53. Schema Version 与 Entity Version 分离

- Entity Version 表示人生语义变化；
- Schema Version 表示数据表示形式变化；
- 仅改变存储格式不得伪造一次人生变化或 Kernel Event；
- Schema Migrator / Event Upcaster 只改变表示，不改变历史含义；
- 破坏性语义变化必须产生新的 Domain Contract / Event Type，而不是静默迁移旧事实。

---

# 第九部分：Event Data Model

## 54. Kernel Event 定义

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

## 55. Event 分类

### 55.1 Life Fact Event

记录用户表达、选择、行动与现实观察，例如：

- GoalCreated / GoalActivated / GoalChanged / GoalCompleted；
- DecisionCreated / DecisionMade / DecisionReviewed；
- ActionCreated / ActionCommitted / ActionStarted / ActionCompleted / ActionFailed；
- OutcomeSubmitted / OutcomeObserved / OutcomeCorrected；
- WorldObservationAccepted / Expired。

### 55.2 Evolution Event

记录结构化学习与个人模型演化，例如：

- FeedbackGenerated；
- ExperienceAccepted；
- MemoryConsolidated / Suspended / Revised；
- LifeStateTransitioned；
- SelfModelUpdated；
- ModelUpdated。

### 55.3 Governance Event

记录提案、权限、拒绝、更正、撤回与重评估，例如：

- ProposalAccepted / Rejected / Deferred / Withdrawn；
- SourceRevoked；
- EntityCorrected / Superseded；
- CommandRejected；
- Re-evaluationRequested / Completed。

正式 Event 名称以 Kernel Detailed Design 与后续 Event Contract 为准；本节不新增与上游冲突的状态机。

## 56. Event Ledger 与传播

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

## 57. Event 与 Version 闭环不变量

1. 有 Target 新版本却没有对应 Kernel Event：提交无效；
2. 声称规范变化的 Kernel Event 没有对应新版本：提交无效；
3. Governance Event 可以保持 Target Version 不变，但必须指明 Proposal / Command 处置；
4. Event 的 After Version 必须等于提交后的 Current Version；
5. Event 不保存可与 Canonical Version 冲突的第二份完整状态；
6. 任一 Current Version 必须能找到使其成为 Current 的 Event；
7. 任一 Event 必须能验证其 Actor、Authority、Reason 与 Evidence lineage。

---

# 第十部分：Data Lifecycle

## 58. 跨数据类型治理生命周期

所有核心数据必须能映射到以下治理元生命周期：

```text
Created
→ Validated
→ Active
→ Updated
→ Archived
```

该元生命周期用于统一数据治理、Retention、导出与审计，不替代 Kernel Detailed Design 已冻结的领域状态机。映射规则：

| 元状态 | 统一语义 | 领域示例 |
| --- | --- | --- |
| Created | 已形成可追踪记录，但尚未成为当前可用规范数据 | Draft Goal、Submitted Outcome、Memory Candidate、Requested Context |
| Validated | Schema、来源、权限、关系与领域规则通过 | Validated Goal、Under Review 后通过校验、Validated Projection |
| Active | 当前可被授权 Query、Context 或流程使用 | Active Goal、Current Life State、Observed Outcome、Active Memory |
| Updated | 形成新 Version / Projection Revision，旧内容不被覆盖 | Revised Meaning、Corrected Outcome、Rebuilt Context |
| Archived | 不再作为 Current 使用，但为历史、解释或合规保留 | Superseded Version、Resolved Situation、Expired Context |

Rejected、Deferred、Withdrawn、Suspended、Revoked、Expired 与 Deleted 是正交的治理处置，不能被粗暴压缩成 Archived：

- Rejected：从未成为 Active 规范数据；
- Deferred：治理尚未结束；
- Withdrawn：提出者撤回未终结意图或 Proposal；
- Suspended：暂时禁止用于当前判断，等待重评估；
- Revoked：来源、授权或规范有效性被撤回；
- Expired：时间或用途窗口结束；
- Deleted / Erased：按数据治理规则移除载荷，不宣称历史从未发生。

## 59. Canonical Entity 生命周期规则

任何 Canonical Entity 的创建、验证、激活与更新必须满足：

1. 创建来源、Actor、Human Agent、语义类型与理由明确；
2. Schema、Authority、Evidence、Expected Version、关系与状态转换通过验证；
3. Active 只通过合法 Command 与 CSE 形成；
4. Updated 永远创建新 Entity Version 与 Kernel Event；
5. 旧 Version 进入历史或 Superseded，不被物理覆盖；
6. Archived Version 仍可被历史 Snapshot 引用；
7. 删除、撤回、更正和取代使用不同语义；
8. 敏感 Payload 的擦除不得破坏 Current Version 的最小可解释性。

## 60. 核心数据生命周期矩阵

| 数据对象 | 创建来源 | 验证与激活权威 | 更新 / 版本规则 | 归档、撤回与删除 |
| --- | --- | --- | --- | --- |
| Human Agent | 合法主体初始化 | Identity / data governance | 连续主体记录版本；不以账号替代 | 账号停用不删除主体历史；法定删除单独治理 |
| Self Model | 用户确认的最小稳定信息 | L3 用户确认 + CSE | 最小 Claim 新版本 | Claim 可 Revoked / Superseded；不覆盖历史 |
| Belief Claim | 用户声明或已接受 Proposal | 用户或 L2/L3 治理 | 条件、Evidence、Confidence 新版本 | Withdrawn / Suspended / Superseded / Revoked |
| Life State | 用户输入或合法 Observation | Life State Transition 权威 | 按领域最小范围新版本 | 旧 Current 归档；来源失效进入 Contested / Unknown |
| World Observation | 用户、授权来源或模块提交 | 来源、时效、权限审查 + CSE | 更正、过期、取代新版本 | Rejected / Expired / Source Revoked；载荷按权限删除 |
| Meaning | 仅用户表达 | 仅用户确认 | 用户主动修订新版本 | Withdrawn / Superseded；历史 Goal 引用保留 |
| Goal | 用户 Intent | 用户确认 + 状态机 | 修订、激活、完成、重开均新版本 | Cancelled / Archived；不删除 Decision / Action 历史 |
| Decision | 用户或合法决策入口创建问题 | 用户拥有 Final Choice | 分析、Choice、执行、复盘形成版本 | Withdrawn / Expired / Archived；旧 Choice 不覆盖 |
| Action | 用户或授权产品入口 | 用户承诺或可验证行动 Evidence | 承诺、开始、完成、失败、复盘新版本 | Cancelled / Archived；执行 Evidence 保留 |
| Outcome | 用户、授权来源或模块观察 | 用户或 L0 治理 | 补充、更正、撤回新版本 | Rejected / Superseded / Source Revoked |
| Feedback | User / Reality Feedback Engine Proposal | 用户或 L1 治理 | 固定输入变化需新 Feedback Version | Rejected / Superseded / Revoked；失效触发重评估 |
| Experience | Learning Candidate | 用户 / 治理接受 | Reflection 补充、修正与 Consolidation 新版本 | Rejected / Revoked；依赖 Memory 进入重评估 |
| Memory | Learning Engine、复盘或用户 Candidate | L3 用户确认 | 条件化修订、Confidence、Evidence 新版本 | Suspended / Superseded / Revoked；Index 可直接重建 |
| Model Update Proposal | 用户、Engine 或上层模块 | Target-specific Authority | 治理处置形成 Proposal Version | Rejected / Deferred / Withdrawn；Target 不变 |

## 61. Projection 与 Index 生命周期

Life Context、Situation、Resource Availability、World Model、Memory View、Vector Index 与 Graph Projection 使用派生生命周期：

```text
Requested / Triggered
→ Built
→ Validated
→ Active
→ Stale / Expired
→ Rebuilt / Archived / Deleted
```

- Projection Updated 表示新 Revision 或 Snapshot，不是 Kernel Entity Version；
- Source Version、Builder / Model Version、Permission 或 Purpose 变化都可使 Projection stale；
- stale Projection 不得进入新 Recommendation 或 Command；
- Projection / Index 可以物理删除并重建；
- 被历史 Decision 或 AI Audit 引用的 Snapshot 按 Retention 保留；
- Index 删除不产生 Kernel Event，也不改变 Canonical Memory。

## 62. Event、Evidence 与 Audit 生命周期

### 62.1 Kernel Event

Created 即代表 CSE 提交成功；校验在提交前完成。Event 进入 Active Ledger 后不可 Updated 或 Archived 为不可见状态，只能通过新 Event 表达 Correction / Revocation。Retention 到期后的载荷处理必须保留合法最小审计语义。

### 62.2 Evidence

Evidence Source 经 Submitted → Validated → Active，可进入 Expired / Corrected / Revoked。Evidence Link 的新增、撤回和适用范围变化保留历史；Evidence 删除或撤回必须触发依赖重评估。

### 62.3 Audit / Command / AI Generation

Command Receipt、Permission Audit、AI Generation Audit 与 Process Checkpoint 使用独立技术生命周期。它们不能伪装成 Kernel Event；Retention、归档和删除由未来 Data Governance Contract 决定。

## 63. 删除与撤销规则

| 操作 | 是否改变历史语义 | 是否形成新 Version / Event | 典型用途 |
| --- | --- | --- | --- |
| Correct | 说明旧记录错误 | 是 | Outcome / Observation 更正 |
| Supersede | 新理解从某时取代旧理解 | 是 | Self / Meaning / Memory 演化 |
| Withdraw | 撤回未完成意图或 Proposal | Governance Version / Event | Draft / Proposal |
| Revoke | 已接受来源或记录不再有效 | 是 | Source / Memory 撤回 |
| Archive | 不再作为 Current，但仍保留 | 通常由生命周期 Event 表达 | 历史版本 / 已解决 Situation |
| Delete Payload | 移除受保护内容 | Data Governance Audit；不伪造 Kernel Event | 法定删除 / Retention |
| Crypto Erase | 销毁密钥使敏感载荷不可恢复 | Data Governance Audit | 敏感 Blob |
| Rebuild Projection | 删除并重新生成派生数据 | 非 Kernel Event | Context / Vector / Graph |

禁止通过物理 `delete` 模拟 Cancel、Correct、Withdraw、Revoke 或 Supersede。

---

# 第十一部分：Hybrid Storage Strategy

## 64. Hybrid Storage 总体原则

不同数据承担不同责任，不能被迫进入同一种存储模型：

```mermaid
flowchart LR
    CSE["CSE Atomic Commit"]
    TX["Transaction Storage<br/>Canonical Entity Versions"]
    EV["Event Storage<br/>Immutable Kernel Events"]
    OB["Transactional Outbox"]
    PR["Projection / Cache Storage"]
    VS["Vector Memory Storage<br/>Rebuildable Retrieval Index"]
    GS["Graph Storage<br/>Future Relationship Projection"]
    BL["Protected Blob Storage"]
    AU["Audit / Job Storage"]

    CSE --> TX
    CSE --> EV
    CSE --> OB
    TX --> PR
    EV --> PR
    TX --> VS
    TX --> GS
    TX --> BL
    CSE --> AU
    OB --> PR
    OB --> VS
    OB --> GS
```

总原则：

- Transaction Storage 保存当前规范数据与不可变版本；
- Event Storage 保存已发生变化的不可变历史；
- Projection、Vector、Graph 与 Search 都是从规范源生成的派生存储；
- Blob Storage 隔离高敏感、大体积载荷；
- Audit / Job Storage 保存访问、生成与流程技术事实；
- 同一数据可在多个存储中有不同表示，但只有 Canonical Version 是领域内容权威；
- 任何索引或 Projection 命中都必须回源验证 Version、状态与权限。

## 65. Transaction Storage

**保存：**

- Human Agent；
- Logical Entity Registry；
- Self Model、Belief、Life State、World Observation、Meaning、Goal、Decision、Action、Outcome、Feedback、Experience、Memory、Model Update Proposal 的不可变版本；
- Current Version Reference；
- Evidence Source / Link；
- Relationship、Governance Decision、Command Receipt 与 Process Checkpoint；
- 被 Decision / AI Audit 使用的 Situation、Resource 与 Context Snapshot Manifest。

**要求：**

- Aggregate 内强一致；
- Expected Version 乐观并发；
- Idempotency；
- Version、Current、Event、Audit 与 Outbox 原子闭环；
- Typed Schema + Stable ID + 双时间；
- 不使用一张 Generic JSON 大表替代领域约束。

当前 Local-first Adapter 可由 SwiftData 实现；长期可以迁移到关系型、文档型或组合存储，但 Repository Contract 与 Canonical 语义不变。

## 66. Event Storage

**保存：** Kernel Event Ledger、Aggregate Sequence、Before / After Version、Actor、Authority、Evidence Reference、correlation、causation、时间与最小 Payload。

**要求：** Append-only、不可覆盖、单 Aggregate 有序、支持按 Version/Event 双向追踪、与 Outbox 分离、可用于 Projection Replay 但不重放外部副作用。

MVP 可以与 Transaction Storage 使用同一物理数据库和同一事务，只要逻辑集合、不可变约束与访问边界独立；不为展示“事件架构”而提前部署独立 Event Database。

若未来把 Event Query / Analytics 物理拆到独立存储，CSE 原子提交边界内仍必须先保存权威 Event Record 与 Outbox；外部 Event Store 是可重建的传输/查询副本，不能取代提交边界中的 Kernel Event Ledger，也不能形成分布式双写权威。

## 67. Vector Memory Storage

**职责：** 为大量 Experience、Decision Memory View、Semantic Memory 与 Strategy Memory 提供语义相似检索，不保存长期记忆真相。

一个 Vector Record 至少关联：

- Human Agent；
- Canonical Source Logical ID 与 Version ID；
- Memory / source type；
- 可检索文本的受保护引用或最小摘要；
- Embedding Model / Dimension / Index Version；
- Applicable Context、time、sensitivity 与 permission tags；
- Canonical status、Evidence maturity 与 staleness；
- created / refreshed time。

强制规则：

- 只为允许进入检索的 Accepted / Active 数据建立正式索引；Candidate 必须使用隔离命名空间并明确状态；
- Suspended、Revoked、Superseded、无权限或被加密擦除的来源必须从 Active Retrieval 中移除；
- Embedding 更新不形成 Kernel Event；
- 相似度不能替代 Evidence、Confidence、Authority 或适用条件；
- Vector 命中必须回 Transaction Storage 验证当前版本；
- Vector Store 全部丢失时可从 Canonical Sources 重建。

## 68. Graph Storage（未来）

**职责：** 支持跨时间、跨 Entity 的关系遍历与受治理假设网络，例如：

- Goal → Decision → Action → Outcome → Experience；
- Evidence → Claim / Memory / Proposal；
- Identity / Belief / Meaning 的版本演化；
- Situation、Resource 与 Strategy 的适用关系；
- Causal Hypothesis 与竞争解释网络。

Graph Edge 分类必须区分：

- canonical reference；
- derived relationship；
- correlation；
- causal hypothesis；
- confirmed governance relationship。

Graph Storage 不保存“因果事实”。Causal Hypothesis 必须携带竞争解释、Evidence、Confidence 与状态。图上的新增/删除 Edge 只更新 Projection；需要改变 Kernel Fact 时仍提交合法 Command。

Graph Database 在关系遍历复杂度、数据量与产品价值达到评审门槛后引入，不进入 Closed Beta 或 Learning MVP 的物理必需范围。

## 69. Projection、Search 与 Cache Storage

**保存：** Life Context、Situation、Resource Availability、World Model、Memory View、产品读模型、全文索引与短期 Working Context。

- 每个 Projection 保存 Purpose、Source Manifest、Builder Version、Permission Snapshot、生成时间与 stale 条件；
- Search Index 只保存可回源的索引表示；
- Cache Key 必须包含 Human Agent、Purpose、Permission / visibility scope 与 Source Fingerprint；
- 缓存失效不能改变 Canonical 数据；
- 历史 Decision 引用的 Snapshot 与可丢弃 Current Cache 使用不同 Retention。

## 70. Protected Blob Storage

**保存：** 长文本、附件、用户原始输入、导入文档、敏感 Evidence、Prompt、模型原始结果和其他大载荷。

- Canonical / Event / Context 只保存受保护引用、Integrity Hash、分类与必要摘要；
- 每个 Blob 绑定 Human Agent、Purpose、sensitivity、encryption key scope、Retention 与 source version；
- 支持 Crypto Erasure、访问审计与引用完整性检查；
- Blob 不可被全文或向量索引越权读取；
- Blob 被擦除后，相关 Entity 必须保留最小合法解释或进入重评估。

## 71. Audit、Generation 与 Process Storage

独立保存：

- Permission / Access Audit；
- AI Generation Audit；
- Context / Retrieval Manifest；
- Command Receipt 与 Idempotency Result；
- Outbox、retry、checkpoint、dead-letter；
- Projection / Index rebuild job。

这些记录拥有技术审计权威，但不拥有 Meaning、Goal、Decision 或 Memory 等人生事实。技术失败不得被写成 Kernel Outcome；领域 Outcome 也不能替代运维错误记录。

## 72. Storage Authority Routing Matrix

| 数据 | Primary Authority Store | Secondary / Derived Store | 可否从派生存储写回 |
| --- | --- | --- | --- |
| Goal / Decision / Action | Transaction | Search / Projection / Graph | 否；必须 Command |
| Kernel Event | Event Ledger | Outbox / Projection checkpoint | 否 |
| Experience | Transaction | Timeline / Vector / Search | 否 |
| Canonical Memory | Transaction | Vector / Graph / Search | 否 |
| Life Context | Projection Manifest / Snapshot Store | Working Cache | 否 |
| Situation | Projection Revision / Snapshot Store | Search / Graph | 否 |
| Resource Availability | Projection Snapshot Store | Cache / Analytics | 否 |
| Evidence Payload | Transaction metadata + Blob | Search / Vector when authorized | 否 |
| AI Raw Response | Blob + Generation Audit | Temporary parsing cache | 否 |
| Cause Graph | Canonical Hypothesis Sources | Graph Projection | 否 |

## 73. Storage 一致性与失败恢复

- Canonical Version + Kernel Event + Audit + Outbox 必须强一致原子提交；
- Projection、Vector、Graph、Search 更新采用 Event-driven 最终一致；
- 派生更新失败不回滚 Canonical Fact，必须记录 retry 与 stale 状态；
- Context Builder 不得使用已知 stale 的派生索引而不回源验证；
- Vector / Graph 重建使用 checkpoint 与 index generation，完成前保持上一可用版本或降级为 structured retrieval；
- Replay 默认不调用 AI、不发通知、不执行外部 Action；
- 备份与恢复必须覆盖 Canonical Version、Event、Evidence、Blob key metadata 与重建所需 Schema / Builder Version。

## 74. 设计方案与选择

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

## 75. Persistence 数据分层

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
├── Life Context / Situation / Resource Snapshots
├── Memory Views
├── Search / Vector Indexes
├── Future Graph Projections
├── AI Context Cache
└── Analytics Read Models

Protected Payload Layer
├── Attachments
├── Long Text
├── Raw AI Request / Response
└── Imported Source Payloads
```

## 76. 逻辑记录集合

以下是数据库无关的 Logical Record Set，不是 SQL 表定义。

### 76.1 Subject Registry

保存 Human Agent 稳定身份、主体状态、创建记录与数据治理引用。认证账号、设备绑定与个人 Profile 分属 Identity / Account Infrastructure，不与 Human Agent 合并。

### 76.2 Logical Entity Registry

为每个 Kernel Entity 保存稳定 Logical ID、Entity Type、Human Agent、聚合归属、创建来源、生命周期根状态与 Current Version Reference。

约束：

- Logical ID 全局稳定且不含数据库供应商语义；
- Current Version 必须属于同一 Logical Entity；
- 一个 Logical Entity 在同一分支只能有一个 Current Version；
- Human Agent 归属创建后不可被 Adapter 随意转移。

### 76.3 Entity Version Store

保存不可变 Version Envelope 与 Typed Payload。建议按 Entity Family 或访问模式物理拆分，但对 Domain 暴露统一版本语义。

必须支持：

- Self Model、Belief、Life State、World Observation、Meaning、Goal、Decision、Action、Outcome、Feedback、Experience、Memory、Model Update Proposal；
- predecessor、corrects、supersedes、revokes 等版本关系；
- Effective / Recorded Time；
- Lifecycle、Source、Authority、Confidence、Reason、Schema Version；
- Payload Hash / Integrity；
- 产生该版本的 Event Reference。

### 76.4 Relationship Store

保存跨聚合的 Snapshot / Live Reference、关系类型、方向、有效时间、关系状态与来源。关系两端使用 Logical ID 或明确 Version ID，不能使用标题或页面路径。

Decision 内 Option / Assumption / Prediction 等 Value Object 默认随 Decision Version 保存；只有存在独立生命周期、共享引用或高频独立查询的明确证据时，才允许在未来提升为独立 Persistence Record。Persistence 优化不得把 Value Object 升级为 Kernel 一级权威。

### 76.5 Evidence Store

分为 Evidence Source Version 与 Evidence Link：

- Source 保存来源与受保护 Payload Reference；
- Link 保存它对哪个 Target Version / Claim Scope 的作用；
- 来源撤回创建新来源状态与治理记录；
- Link 不因 Target 更新被覆盖，历史 Version 继续保留当时 Evidence Set；
- Independence Group 用于防止把同一原始来源的多个副本误算为多项独立证据。

### 76.6 Kernel Event Ledger

Append-only 保存 Event Envelope、最小 Payload 与受保护 Payload Reference。Event 不复制 Entity 完整 Typed Payload；通过 Before / After Version Reference 读取规范内容。

### 76.7 Command Receipt 与 Idempotency Store

保存 Command ID、Idempotency Key、Actor、Target、Expected Version、处理结果、产生的 Version/Event、结构化拒绝与过期时间策略。它是防重复提交与恢复依据，不是 Kernel Event 替代品。

### 76.8 Audit Store

记录访问、权限判定、AI 读取、治理决策和技术操作。Audit Event 与 Kernel Event 分命名空间；只有已接受领域变化属于 Kernel Event。

### 76.9 Transactional Outbox

保存待投递 Event Reference、投递状态、尝试次数、下一次重试时间与错误分类。Outbox 的清理不删除 Kernel Event Ledger。

### 76.10 Projection Store

按 Projection Type、Human Agent、Purpose、Projection Schema Version、Source Version Manifest、Generated Time 与 Staleness 保存可重建读模型。Projection 记录可以丢弃，规范源不受影响。

Projection Store 必须区分：

- Current Cache：可随源变化失效并删除；
- Projection Revision：用于追踪活跃 Situation / Resource 的修订；
- Audit Snapshot：被 Decision、Prediction、AI Generation 或高风险 Recommendation 使用的不可变快照；
- Source Manifest：可确定性回到或重建全部源版本。

#### 76.10.1 Life Context Manifest / Snapshot

保存 Purpose、Permission、Situation、Source Version Set、Memory Retrieval Manifest、Builder Version、Fingerprint、Unknown / Conflict Summary 与 stale / expiry 条件。

#### 76.10.2 Situation Revision / Snapshot

保存 Trigger、Related Goal / Decision、Constraint、Possible Action Candidate、Time Window、Resource Snapshot、Unknown、Detection Policy Version 与 Source Manifest。

#### 76.10.3 Resource Availability Snapshot

保存六类 Resource 的可用性、已承诺量/负荷、约束、时间窗口、定量单位或定性等级、Unknown、计算策略与 Source Manifest。

#### 76.10.4 Memory View / Retrieval Manifest

保存 Episodic、Decision、Identity 等 View 的源版本集合，以及结构化、全文、Vector、Graph 检索的候选、过滤、排序和最终选入结果。

### 76.11 AI Generation Audit Store

保存 Generation ID、Purpose、Permission Snapshot、Context Manifest、请求指纹、模型与 Prompt Version、耗时、原始结果引用、解析候选、Schema / Business / Version 校验结果和最终处置。

AI Generation 不属于 Kernel Event；只有候选经过合法 Command 被接受后，才会产生 Entity Version 与 Kernel Event。

### 76.12 Protected Blob Store

保存长文本、附件、导入原文、Prompt 与模型原始结果等高敏感或大体积内容。Canonical Record 只保存加密引用、Integrity Metadata、分类与最小可解释摘要。删除策略必须能单独加密擦除载荷。

### 76.13 Dependency / Re-evaluation Store

保存“哪个规范版本依赖哪些 Evidence / Source Version”以及来源变更后的重评估状态：pending、in_review、resolved、waived。它用于调度治理，不直接改变依赖对象。

### 76.14 Process Checkpoint Store

保存跨聚合流程的 correlation、当前步骤、已接受事实、下一允许 Command、retry 与 dead-letter 状态。Checkpoint 可恢复流程，但不能伪装成目标聚合状态。

### 76.15 Vector Index Manifest

保存 Index Generation、Embedding Model、Source Version、权限标签、Memory Type、构建状态、stale 状态与重建 checkpoint。Vector 数值属于派生表示，不进入 Canonical Export 的人生事实部分。

### 76.16 Graph Projection Manifest（未来）

保存 Graph Schema Version、Source Version / Event Range、Edge Semantics、构建状态与 checkpoint。Graph Edge 必须能回到 Canonical Reference 或明确 Hypothesis，不允许匿名推断边。

## 77. Current Read Model

为了高效读取当前状态，Persistence 可以维护 Current Version Reference 或受约束的 Current Index：

- 它只指向不可变 Version；
- 更新必须与新 Version 和 Event 原子提交；
- 不包含独立可变领域内容；
- 可由 Version Ledger 验证和修复；
- 多人生领域 Life State 各自维护 Current，再组合为用途专属 Projection。

禁止另存一份可独立更新的“current JSON”作为第二权威。

## 78. 数据完整性规则

### 78.1 必须强制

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

### 78.2 不由数据库决定

以下语义必须由 Domain / CSE 校验，Database 只保存结果：

- 用户是否真正确认 Meaning、Goal 或 Decision；
- Evidence 是否足以支持某个 Claim；
- 两个 Experience 是否独立；
- Confidence 应如何变化；
- Model Update 是否达到 L1–L3 门槛；
- 多设备冲突哪个版本应成为规范 Current；
- Outcome 与 Action 是否存在因果关系。

## 79. 访问模式与索引原则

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

# 第十二部分：Repository Boundary

## 80. 依赖方向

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

## 81. Repository 责任分组

逻辑上需要以下边界；API Design 可进一步确定 Contract，当前不冻结接口名：

| Repository Boundary | 责任 |
| --- | --- |
| Subject Repository | Human Agent 连续身份与归属 |
| Canonical Entity Repository | Logical Entity、Version、Current、历史与 Expected Version |
| Evidence Repository | Evidence Source、Link、来源状态与依赖查询 |
| Event Repository | Append Ledger、Aggregate Sequence 与历史读取 |
| Governance Repository | Proposal、Authority Decision、Re-evaluation |
| Projection Repository | 保存、读取、失效与重建读模型 |
| Context / Situation Repository | Projection Revision、Snapshot、Manifest 与 stale 查询 |
| Memory Retrieval Repository | Structured / Search / Vector / Future Graph 检索与回源验证 |
| Audit / Generation Repository | 访问审计与 AI Generation 审计 |
| Blob Repository | 加密载荷、Integrity、Retention 与 Crypto Erasure |
| Process Repository | Command Receipt、Outbox、Checkpoint、Retry |

这些是职责边界，不要求第一阶段每个边界对应一个代码类、数据库文件或远端服务。

## 82. CSE 与 Repository 原子提交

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

## 83. Local-first 边界

- Closed Beta 以受保护的 SwiftData Repository 为本地运行权威；
- 第一阶段不实现远端同步和云端双写；
- Local-first 不等于永久 Local-only；
- Stable ID、Version、Event、Schema Version 与 Repository Port 从第一天保持可迁移；
- 未来 Sync Adapter 只传输版本、事件、加密载荷与冲突，不决定语义胜负；
- 本地与未来远端必须通过相同 Contract fixtures 验证。

---

# 第十三部分：MVP Database Scope

## 84. 三层范围声明

必须区分：

1. **十年 Logical Model：** 本文所有 Entity 与治理结构；
2. **Learning MVP Database Target：** 验证最小 Personal Intelligence 学习闭环所需数据；
3. **当前 Authorized Subset：** Dashboard 目前只允许的 Closed Beta Preparation 数据。

设计存在不等于实现授权。

## 85. Learning MVP 必须保存

### 85.1 Canonical Domain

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
- Memory Candidate 与至少用户确认型 Canonical Memory；
- Model Update Proposal。

### 85.2 Context Infrastructure

- Life Context Manifest 与用于 Decision / AI Audit 的 Snapshot；
- Situation Detection Result、Active Revision 与 Decision Situation Snapshot；
- 六类 Resource Source 映射与 Resource Availability Snapshot；
- Structured Relevant Memory Retrieval 与 Retrieval Manifest；
- Episodic、Decision、Identity Memory View 的可重建定义；
- stale / expiry / re-evaluation 状态。

### 85.3 Governance 与 History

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
- Context / Situation / Resource Source Manifest；
- Memory Maturity 与 Consolidation Decision；
- Projection / Index Generation 与 stale 状态。

### 85.4 MVP 最小闭环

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

### 85.5 Learning MVP Hybrid Storage Baseline

| Storage | Learning MVP | 说明 |
| --- | --- | --- |
| Transaction Storage | 必须 | 本地 Canonical Entity Version、Evidence、Governance 与 Snapshot Manifest |
| Event Storage | 必须 | 与 Transaction 同物理库亦可，但逻辑 Append-only、原子闭环 |
| Projection / Cache | 必须 | Life Context、Situation、Resource、Memory View；可重建 |
| Protected Blob | 必须 | 敏感原文、附件与 AI Raw Result |
| Audit / Process | 必须 | Generation、Permission、Command、Outbox、Checkpoint |
| Full-text / Structured Retrieval | 必须 | Memory Retrieval 的确定性基线与降级路径 |
| Vector Memory Storage | 条件启用 | 当 Memory 规模与语义检索验收需要时使用本地可重建 Index；不成为权威 |
| Graph Storage | 不进入 MVP | 未来关系与 Hypothesis Projection |

Vector 条件启用的门槛必须由检索质量评审证明：结构化 + 全文无法在目标数据量下满足 Recall、可解释性或延迟要求。无论是否启用 Vector，Relevant Memory Retrieval Contract 与 Retrieval Manifest 从 MVP 起存在。

## 86. 当前 Closed Beta Authorized Subset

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

## 87. 延后范围

- 完整 World Model 自动摄取；
- 自动 Memory Consolidation 与自动长期 Memory 更新；
- 长周期 Causal Model；
- Digital Twin；
- Graph Database / Knowledge Graph 物理化；
- 大规模外部数据、跨用户关系与人群模型；
- 大规模远端 Vector Service；Learning MVP 仅允许按门槛条件启用本地可重建 Index；
- 多设备同步、远端合并与账号系统；
- Autonomous Agent 外部执行；
- 大规模分析仓库与训练数据管线。

Memory 属于十年模型；Learning MVP 可以保存用户确认型 Memory 或 Memory Candidate 的治理结果，但自动沉淀、跨情境长期验证和自动更新延后。

## 88. MVP 数据验收标准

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
12. AI Context 能读取用途受限、权限受限、版本锁定且带 Evidence lineage 的最小数据集；
13. Situation 与 Life State 可区分，Decision 固定引用当时 Situation Snapshot；
14. Resource Availability 可追溯到六类 Resource Source Version，不能直接写入；
15. Episodic、Semantic、Decision、Identity、Strategy Memory 权威边界明确；
16. Memory Retrieval 无 Vector 时可降级，有 Vector 时仍回源校验；
17. Transaction / Event / Projection / Blob / Audit 的失败与恢复边界可验证。

---

# 第十四部分：Future Evolution Strategy

## 89. 十年演进不变量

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

## 90. Schema 演进策略

### 90.1 兼容新增优先

- 新增可选语义优先；
- 破坏性变化创建新 Schema Version；
- 读取端在受控窗口内支持旧版本；
- Migration 必须可重复、可验证、可恢复；
- 原始不可变版本与 Event 在合法保留期内不被就地改写。

### 90.2 Canonical Migration 与 Read Migration 分离

- Representation-only Migration 可以生成新存储表示或读取时升级视图；
- Domain Meaning Change 必须通过新 Contract、Command、Entity Version 与 Event；
- 禁止用数据库迁移脚本替代用户确认或 Model Update 治理。

### 90.3 Event 演进

- Event Schema Version 与 Entity Schema Version 独立；
- Upcaster 只转换表示；
- 破坏性事件语义使用新 Event Type；
- 老 Consumer 通过兼容窗口、版本路由或 Projection 重建逐步退场。

## 91. 存储演进阶段

| 阶段 | Persistence 形态 | 关键约束 |
| --- | --- | --- |
| Closed Beta | iPhone 本地 SwiftData Adapter | 单设备、本地权威、无远端双写 |
| Learning MVP | 本地 Canonical + Event + Context / Situation / Resource Projection + Structured Memory Retrieval | 完整学习闭环、Context 审计与恢复 |
| Semantic Retrieval | 可重建 Local / Remote Vector Memory Index | 回源验证、权限过滤、结构化降级 |
| Multi-device | Local Store + Sync Port + Encrypted Remote Store | Sync 只携带冲突，Domain 决定胜负 |
| Earth Online | 增强 Projection 与历史查询 | Projection 仍非权威 |
| Digital Life Model | 时序、图与向量索引作为派生能力 | Canonical Source 不迁为索引 |
| AI Life Agent | 用途专属 Context、受控执行审计 | 最小权限、可撤销、外部副作用不随 Replay 重放 |

## 92. Graph、Vector 与 Search 的位置

- Graph Database 未来可作为关系遍历 Projection，不作为 Canonical 写入入口；
- Vector Store / Embedding 只用于检索，不保存 Memory 真相；
- Full-text Search Index 可从 Canonical Version 与受保护 Blob 重建；
- 模型或 Embedding 版本变化时重建 Index，不产生 Kernel Event；
- 搜索命中必须回到规范 Version 与权限检查后才能进入 AI Context。

## 93. 未来同步与冲突

- 每个设备携带 Stable ID、Aggregate Version、Event、Device / Actor 与 Idempotency 信息；
- Sync 保留因果关系和未解决冲突，不执行 last-write-wins；
- 不同 Entity 使用不同冲突治理：用户主权对象要求用户确认，事实来源记录可并存，Projection 直接重建；
- 冲突解决形成新的规范 Version 与 Governance Event；
- 远端 Store 是部署权威扩展，不形成另一套 Domain Model。

## 94. Retention、撤回与删除演进

- Canonical、Event、Audit、Blob 与 Projection 使用不同保留策略；
- Projection、Cache 与 Index 可按需删除重建；
- 敏感 Blob 可以加密擦除；
- 来源撤回不等于删除所有历史拓扑，必须在隐私、解释性和法定义务之间由未来 Data Governance Contract 决定；
- 删除请求、导出和恢复都必须以 Human Agent 为边界，并保留跨版本关系语义；
- 任何保留策略不得使 Current Version 无法解释其来源。

## 95. AI Context 长期读取策略

AI Context 不是全量用户 Dump，而是一次用途受限的 Version-locked Projection：

```text
Purpose + Permission + Time Boundary
→ Situation Detection
→ Resolve Current / Snapshot Sources
→ Resource Availability Assembly
→ Relevant Memory Retrieval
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
- Situation / Resource Snapshot IDs；
- Memory Retrieval Manifest 与 Index Generation；
- Redaction / omission 说明；
- 请求指纹。

若任一关键源版本变化、权限撤回或请求指纹不匹配，AI 结果进入 stale，不能提交。

---

# 第十五部分：下游交付与验收

## 96. 交付给 API Design 的稳定输入

API Design 必须基于本文明确：

- Logical Entity 与 Entity Version 两层身份；
- Command 的 actor、authority、expected version、idempotency、reason、evidence、correlation 与 causation；
- Query 的 purpose、permission、current / valid-at / known-at 时间语义；
- Kernel Event Envelope 与 Event Contract Version；
- Proposal Governance 与结构化 Rejection；
- Life Context、Situation、Resource Availability 的 Projection / Snapshot Contract；
- Memory Type、Maturity、Consolidation 与 Retrieval Manifest；
- Commit Receipt 同时返回 Target Version 与 Event；
- Projection 的 Source Manifest、generated time 与 staleness；
- AI Job / Generation Audit 与 Kernel Event 分离；
- 敏感 Payload 使用引用而非默认内联。
- Transaction、Event、Projection、Vector、Graph、Blob、Audit 的 Authority Routing。

API 不得暴露数据库行、让客户端直接写状态、把 AI Candidate 伪装成 Command，或让 Projection 成为写入 DTO。

## 97. 交付给 Backend Development 的稳定输入

Backend 后续必须实现而不得重定义：

- CSE 唯一语义提交；
- Aggregate 内强一致、Aggregate 间 Event + Process Manager；
- Version + Event + Audit + Outbox 原子闭环；
- Repository Port / Adapter；
- 乐观并发与幂等；
- Evidence 与 Authority 校验；
- Projection 可重建；
- Situation Detection、Context Assembly、Resource Projection 与 Memory Retrieval 只读边界；
- Transaction / Event 强一致提交与 Vector / Graph / Search 最终一致更新；
- 派生索引回源验证、stale 标记、降级与重建；
- AI / UI / Engine 无直接数据库写入权；
- Local-first 与未来 Sync 隔离；
- Schema Migration 不替代领域变化。

## 98. Phase 4 总体验收标准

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
15. 下游 API 与 Backend 可以据此定义 Contract，而无需从 UI 或数据库表反推领域模型；
16. Life Context 是最小充分、用途受限、权限受限、版本锁定的 Projection；
17. Situation 与 Life State、Decision 的语义和时间边界清楚；
18. Resource Model 覆盖 Time、Energy、Finance、Attention、Social、Skill，且不形成第二 Life State；
19. Episodic、Semantic、Decision、Identity、Strategy Memory 的来源、形成、成熟度、检索与撤回语义完整；
20. Created → Validated → Active → Updated → Archived 元生命周期能映射全部核心数据且不覆盖领域状态机；
21. Transaction、Event、Projection、Vector、Graph、Blob 与 Audit 有明确权威、同步和恢复边界；
22. AI Context 数据流从 User Question 到 Recommendation 全程只读 Projection，最终变化仍由用户选择与合法 Command 提交。

## 99. 冻结边界

本文评审通过后可冻结：

- Personal Intelligence Domain Data Model；
- Life Context、Situation 与 Resource Data Model；
- Personal Intelligence Memory Architecture；
- Data Lifecycle Governance；
- Hybrid Storage Authority Routing；
- AI Context Data Flow 与 Retrieval Manifest；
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

v1.1 进一步把该权威体系升级为 Personal Intelligence Data Infrastructure：

```text
Situation-aware Context
+ Resource-aware Decision Support
+ Governed Long-term Memory
+ Hybrid Transaction / Event / Retrieval Storage
+ Complete Data Lifecycle
```

数据库的任务不是替 Kernel 决定人生语义，而是忠实保存同一个人跨十年以上的事实、主张、选择、行动、结果、学习与治理历史；数据基础设施进一步负责在不制造第二权威的前提下，理解用户正处于什么 Situation、此刻拥有哪些 Resource、哪些 Memory 与当前问题相关，并让每一次当前理解都可解释、可更正、可撤回、可演进。
