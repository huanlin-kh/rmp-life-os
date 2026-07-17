# RMP Life OS Personal Intelligence Evolution Kernel Detailed Design v1.1

中文名：RMP Life OS 个人智能进化内核详细设计规范 v1.1

Status: FROZEN

Date: 2026-07-17

Review Decision: APPROVED BY USER

Freeze Date: 2026-07-17

Authority: CANONICAL KERNEL DETAILED DESIGN

Document Type: Domain Detailed Design

Upstream Product Authority: `docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md`

Upstream Kernel Authority: `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Specification-v2.0.md`

Supersedes: `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Detailed-Design-v1.0.md` — FROZEN HISTORICAL BASELINE

Downstream: Technical Architecture（本文已冻结；仍须由 Milestone Dashboard 明确授权后才可进入）

Implementation Status: Design only; this document does not authorize implementation

---

## 0. 文档目标与权威边界

### 0.1 文档目标

本文将冻结的 Kernel 产品语义转化为可实现、但不绑定技术方案的软件领域模型，具体回答：

- 核心 Entity 如何被识别、创建、变化、完成、撤销和保留历史；
- 合法状态转换如何发生；
- Command、Proposal、Query 与 Event 如何分工；
- Engine 如何产生候选，而不成为事实权威；
- Evidence 如何形成 Model Update Proposal；
- 谁能提出、确认、拒绝、更正或撤销哪类变化；
- MVP Kernel 如何完成一次薄而完整的个人智能学习闭环。

### 0.2 本文不定义

- 数据库表、字段、索引、事务和存储引擎；
- API、网络协议、端点和序列化格式；
- JSON Schema 或具体 Contract 文件；
- UI、页面、交互、导航和文案；
- 编程语言、框架、部署、消息队列和同步方案；
- AI Provider、模型、Prompt、Agent Router 和工具调用；
- Earth Online、路径主页或八岛的产品玩法；
- 实施计划或代码。

本文所列“语义要素”用于定义领域完整性，不等于数据库字段或 API 参数。

### 0.3 执行治理

- `docs/MilestoneDashboard.md` 仍是唯一执行入口；
- 当前 `Allowed Next Step` 仍为 Closed Beta Preparation；
- M1–M6 保持 Frozen；
- 本文只进行领域详细设计，不开放 M7，不授权实现 Kernel 或 Engine；
- 未来 Technical Architecture 与实现必须继承本文和 Kernel Specification v2.0，且由 Dashboard 明确开放；
- 未来任何模块实现仍须从 MDS 的 Knowledge Library 开始，禁止直接开发 Engine。

### 0.4 冲突优先级

```text
Milestone Dashboard / MDS
→ Frozen Product Architecture v2.0
→ Frozen Kernel Specification v2.0
→ 本 Kernel Detailed Design v1.1
→ 未来 Technical Architecture
→ 未来 Database / API / Code
```

若本文与上游冻结语义冲突，以上游为准，并修订本文，不得反向修改上游以适配详细设计。

### 0.5 v1.1 继任范围

v1.1 完整继承 v1.0 已成立的领域语义，并专门补齐六项进入 Technical Architecture 前必须关闭的详细设计缺口：

1. 所有核心 Entity 的完整生命周期状态与合法转换；
2. Command → Validation → Transition → Event 的全量追踪；
3. 每个核心 Query 的规范来源、权限、时间、Unknown 与 Conflict 语义；
4. 聚合边界、关系约束和撤回后的依赖重评估规则；
5. 不同 Model Update 目标的逐对象证据门槛；
6. MVP 接受、拒绝、延期、更正和来源撤回的完整分支闭环。

v1.1 已获得用户明确批准并正式冻结，成为新的 Kernel Detailed Design 唯一正式权威。v1.0 继续作为冻结历史基线保留，不被修改，也不再作为下游设计的当前权威。

### 0.6 v1.1 冻结决议

本版本的重新评审确认六项补齐链路全部闭合：完整 Entity 生命周期、Command 全量追踪、逐 Query 语义契约、聚合与依赖治理、逐目标 Model Update 门槛，以及 MVP 全分支闭环。

冻结表示任何下游设计不得改变本文领域语义；冻结不表示 Technical Architecture 或实现已获得执行授权。后续工作仍必须从 `docs/MilestoneDashboard.md` 的 `Allowed Next Step` 开始。

---

# 第一部分：总体运行模型

## 1. Kernel 核心循环

Kernel 不是人生数据仓库，而是持续保持现实对齐的个人智能循环：

```text
Reality
→ Observation / Evidence
→ Accepted Record
→ Life Context
→ Analysis / Prediction / Recommendation
→ User Decision
→ Action
→ Outcome
→ Feedback
→ Experience
→ Model Update Proposal
→ Governance Review
→ Accepted Model Version
→ Next Life Context
```

循环只有同时满足以下条件才算闭合：

1. 现实以带来源的 Observation、Outcome 或 Evidence 进入；
2. AI 分析、预测和建议与用户选择保持可区分；
3. Action 与 Outcome 回指原 Goal、Decision 和 Prediction；
4. Experience 只产生学习候选，不直接修改模型；
5. Model Update 经过权威和风险分级审查；
6. 接受的变化同时产生新 Entity 版本和 Kernel Event；
7. 下一轮 Life Context 实际读取新规范版本。

## 2. 四平面运行分工

| 平面 | 核心问题 | 规范对象 | 主要输入 | 主要输出 |
| --- | --- | --- | --- | --- |
| Reality Plane | 实际观察和发生了什么 | World Observation、Action、Outcome、Evidence | 用户输入、现实行为、授权来源 | 带来源的现实记录 |
| Personal Model Plane | 当前如何理解用户及相关世界 | Self Model、Belief Claim、Life State、Meaning、Goal、Memory | 已接受事实、主权表达、合法更新 | 当前规范个人模型 |
| Deliberation Plane | 当前如何形成选择 | Life Context、Decision 及其 Option、Assumption、Prediction、Trade-off | 当前模型、现实、目标、约束 | 分析候选与用户选择 |
| Evolution Plane | 如何从差异中学习 | Feedback、Experience、Model Update Proposal | Prediction、Action、Outcome、Reflection | 学习候选与更新提案 |

四平面是唯一正式组成架构。Life Model、Life Runtime、AI Intelligence、Infrastructure 只作为横向责任检查视图，不建立第二套 Entity 或权威。

## 3. 领域对象分类

### 3.1 Normative Entity

拥有唯一规范记录、生命周期、当前版本和历史版本的领域对象。本文的核心 Entity 属于此类。

### 3.2 Governed Claim

对自己或世界的可修正主张，例如 Belief Claim。它不是客观真相，必须保留支持证据、反证、条件和置信度。

### 3.3 Proposal / Candidate

Engine、AI、产品模块或用户可以提出的候选。候选在被合法接受前不属于当前规范事实。

### 3.4 Projection

由规范 Entity 按当前问题、时间和权限重建的只读视图，例如 Life Context、World Model Projection、Resource Availability Projection。Projection 不接受直接写入。

### 3.5 Value Concept

依附于 Entity、没有独立人生权威的语义组成，例如 Decision Option、Assumption、Prediction、Trade-off、Reflection、Lesson Candidate。它们可被版本化地保存在所属 Entity 中，但不因此升级为一级 Entity。

## 4. 所有规范对象的共同语义

每个规范 Entity 的任何当前版本，都必须能够回答：

- **Identity：** 这是哪一个连续存在的领域对象；
- **Subject：** 它属于哪一个 Human Agent；
- **Semantic Type：** 它是事实记录、主权表达、受治理主张、选择还是学习记录；
- **Source：** 谁或什么提供原始输入；
- **Authority：** 谁拥有最终确认权；
- **Evidence：** 哪些证据支持或反对当前内容；
- **Effective Time：** 它描述的人生时间；
- **Recorded Time：** 系统接受或记录它的时间；
- **Scope：** 它适用于哪个人生领域、情境和时间范围；
- **Confidence / Certainty：** 当前确定程度及其依据；
- **Version：** 当前理解相对于历史的版本关系；
- **Status：** 当前所处生命周期状态；
- **Reason：** 为什么创建、改变、完成、拒绝或撤销；
- **Related Objects：** 与哪些 Goal、Decision、Action、Outcome、Experience 或 Proposal 关联。

这些是领域审计问题，不预设任何物理字段结构。

## 5. Human Agent 与 Identity 边界

### 5.1 Human Agent

Human Agent 是 Kernel 的主体边界，代表拥有认知、选择、行动、反思和学习能力的人。它不是账号、Profile、设备用户或游戏角色。

Human Agent 负责把同一人的 Self、Meaning、State、Goal、Decision、Action、Experience 和 Memory 绑定在同一主体历史中，但不保存 UI 状态、游戏等级、页面数据或鉴权凭据。

### 5.2 Identity

Identity 不是与 Self Model 平级的第二个人模型，而是 Self Model 中由用户确认的稳定身份主张集合，包括人生阶段、职业角色、关系角色和当前自我认同。

Identity 变化必须区分：

- **身份事实更正：** 纠正错误记录；
- **角色状态变化：** 某个角色开始、结束或改变；
- **自我认同变化：** 用户对自身身份含义的主动修订。

单次 Outcome、玩法表现或 AI 推断不能直接改变 Identity。

---

# 第二部分：Entity Detailed Design

## 6. Entity 关系总图

```text
Human Agent
├── Self Model
│   ├── Identity
│   ├── Capability Claim
│   ├── Personality Pattern Claim
│   ├── Preference
│   └── Value Tendency
├── Belief Claim
├── Life State
├── Meaning
├── Goal
├── Decision
│   ├── Context Reference
│   ├── Option
│   ├── Assumption
│   ├── Prediction
│   └── Trade-off
├── Action
├── Outcome
├── Feedback
├── Experience
├── Memory
└── Model Update Proposal

World Observation
→ World Model Projection
→ Life Context

Life State + Goal + Action + Constraint
→ Resource Availability Projection
→ Life Context
```

## 7. Self Model

### 7.1 责任

回答“我是谁”，保存相对稳定、跨时间且具有解释力的当前最佳理解。

### 7.2 组成

- Identity；
- Capability Claim；
- Personality Pattern Claim；
- Preference；
- Value Tendency。

Meaning 中的愿景、原则和明确价值排序仍由 Meaning 独立拥有，不能因 Self Model 中存在 Value Tendency 而形成第二权威。

### 7.3 不变量

- 当前状态、单次表现和暂时情绪不进入稳定 Self；
- Capability 不是单一分数，而是“主张 + 证据 + 反证 + 条件 + 置信度 + 历史”；
- Personality Pattern 必须表达适用情境，禁止绝对标签；
- 稳定更新属于 L3，必须显式用户确认；
- 更正和撤销创建新版本，不覆盖历史。

## 8. Belief Claim

### 8.1 责任

回答“我或系统当前相信什么”，让影响选择的隐含前提可以被验证和修正。

### 8.2 类型

- Self Belief；
- Capability Belief；
- World Belief；
- Causal Belief。

### 8.3 不变量

- Belief 不得伪装成 Observation；
- 支持证据与反证允许同时存在；
- 不确定时可以保持冲突或未决；
- 相关性不能自动升级为 Causal Belief；
- 更新优先细化条件或调整置信度，而不是二元覆盖。

## 9. Life State

### 9.1 责任

回答“我现在在哪里”，描述特定时间下会变化的现实状态。

### 9.2 领域范围

- Career；
- Finance；
- Health；
- Relationship；
- Learning；
- Energy；
- Emotion；
- Resource；
- 当前 Capability Performance。

### 9.3 不变量

- State 不等于 Identity；
- 每次变化只触及证据能够支持的最小范围；
- 未变化的领域保持原版本语义；
- Outcome、Feedback、AI 建议和玩法评分只能提供证据或 Proposal，不能直接改 State；
- 接受的变化必须通过 Life State Transition，并进入下一轮 Context。

## 10. World Observation 与 World Model Projection

### 10.1 World Observation

World Observation 是与用户当前问题相关、带来源和时效的外部世界规范记录，覆盖 Environment、Industry、Opportunity、Risk 和 Constraint。

它必须区分：

- 外部来源陈述；
- 用户观察；
- 用户对世界的 Belief；
- AI 对信息的解释。

### 10.2 World Model Projection

World Model Projection 回答“在当前时间和问题下，与用户有关的世界呈现什么状态”。它由有效 World Observation、相关 World Belief、来源时效、置信度和当前 Context 重建。

### 10.3 不变量

- 外部系统和 Earth Online 只能成为 Observation 来源或消费者；
- World Model Projection 不是 Entity，不接受 Command 直接修改；
- 过期、冲突和未知信息必须显式保留；
- 来源变化后 Projection 必须可重建；
- AI 摘要不能成为外部世界事实来源。

## 11. Meaning

### 11.1 责任

回答“为什么做”，保存用户拥有的愿景、内在动机、人生原则和价值排序。

### 11.2 不变量

- Meaning 只由用户表达、确认、修订或撤回；
- AI 可以澄清、发现冲突或提出表达候选，不能接受候选；
- Outcome 不能自动改写 Meaning；
- Meaning 的任何改变属于 L3 用户主权变化；
- 被替代的 Meaning 版本保留其当时有效时间和原因。

## 12. Goal

### 12.1 责任

回答“我要创造什么未来”，把 Meaning 转化为具有成功判断和时间范围的用户意图。

### 12.2 语义组成

- Goal Statement；
- Meaning Reference；
- Success Criteria；
- Priority；
- Time Horizon；
- Known Constraints；
- Lifecycle Status。

Stage、Quest、Milestone、Step 属于受 PlanningCoordinator 管理的规划层级，不作为 Goal 内部的第二套生命周期。

### 12.3 不变量

- Goal 由用户拥有；
- AI 可提出 Goal Proposal，不能创建已确认 Goal；
- 成功标准必须在激活前可判断；
- Goal 变更不得无声改写相关 Decision 和 Action 的历史 Context；
- 完成代表成功标准已被用户确认或被合法证据支持，不等于已经完成复盘；
- 取消不删除 Goal，也不抹除其关联历史。

## 13. Decision

### 13.1 责任

回答“在当时情境下我选择了什么以及为什么”，是 Kernel 一级核心。

### 13.2 语义组成

- Context Reference；
- Problem；
- Options；
- Assumptions；
- Predictions；
- Benefits / Costs / Risks；
- Opportunity Cost；
- Value Conflict；
- Trade-off；
- Recommendation Candidate；
- User Choice；
- Outcome Reference；
- Learning Reference。

### 13.3 不变量

- Recommendation 不等于 Decision；
- 只有用户确认后才存在最终 Choice；
- Decision 必须保留当时可得信息，后续信息不得回写成“当时已知”；
- Process Quality、Outcome Quality、Learning Quality 分开评价；
- “暂不选择”可以是明确选项；
- 被撤回的选择保留历史，并通过新 Decision 或治理事件表达后续变化。

## 14. Action

### 14.1 责任

回答“用户如何把 Goal 或 Decision 作用于现实”。

### 14.2 语义组成

- Intent；
- Goal / Decision Reference；
- Commitment；
- Resource Requirement；
- Time Window；
- Execution Evidence；
- Result Status。

### 14.3 不变量

- Action 必须有用户意图或用户已确认的委托边界；
- 创建、承诺、开始、完成是不同语义；
- Completed 只表示承诺动作已完成，不表示 Outcome 有利或 Goal 已完成；
- Failed 表示承诺条件未满足，不等于用户能力差；
- 取消和失败不删除执行证据。

## 15. Outcome

### 15.1 责任

回答“行动之后现实中观察到了什么”，与 Action 完成状态分离。

### 15.2 语义组成

- Observed Result；
- Measurement or Description；
- Effective Time；
- Observation Window；
- Source；
- Evidence；
- Uncertainty；
- Missing Observation；
- Related Prediction / Action / Goal。

### 15.3 不变量

- Outcome 不自动包含原因判断；
- “未发生”“未观察”“尚未到期”“证据不足”必须区分；
- Outcome 可以被更正或来源撤回，但历史保留；
- 单一 Outcome 不直接修改 Self、Belief、Meaning 或 Goal。

## 16. Feedback

### 16.1 责任

回答“预期、行动和现实结果之间有什么差异”。

### 16.2 语义组成

- Prediction Comparison；
- Goal Progress；
- Difference Direction；
- Supported / Contradicted / Unknown Assumptions；
- Evidence Sufficiency；
- Context Influence；
- Information Gap；
- Follow-up Question。

### 16.3 不变量

- Feedback 必须引用已接受的输入版本；
- 不能只输出成功/失败标签；
- 不能输出稳定人格结论；
- Engine 生成的是 Feedback Proposal；被合法接受后才成为规范 Feedback。

## 17. Experience

### 17.1 责任

回答“这次经历中什么值得学习”，把 Context、Decision、Action、Outcome、Feedback、Reflection 和 Lesson Candidate 绑定为可追溯学习单元。

### 17.2 不变量

- Experience 必须能够回到原始链路版本；
- Reflection 属于用户表达，不被 AI 总结替代；
- Lesson 在被验证前是 Candidate；
- 单次 Experience 的结论必须限制泛化范围；
- Accepted Experience 可以支持 Memory Candidate 和 Model Update Proposal，但不自动成为 Memory。

## 18. Memory

### 18.1 责任

回答“哪些经验可在未来相似情境中复用”，保存经多次 Experience、重复证据或用户明确确认形成的长期智慧。

### 18.2 类型

- Pattern；
- Strategy；
- Preference；
- Lesson；
- Failure Condition；
- Repeated Constraint。

### 18.3 不变量

- Memory 不是聊天记录；
- 必须说明适用条件和证据范围；
- 未经验证的 AI 总结只能是 Memory Candidate；
- 长期 Memory 的接受或重大变化属于 L3；
- 来源被撤回时，Memory 必须进入重新评估，而不是静默保留。

## 19. Model Update Proposal

### 19.1 责任

把“发现了新证据”和“改变当前模型”分开，是所有模型进化的治理载体。

### 19.2 语义组成

- Target Entity and Claim；
- Current Version；
- Proposed Change；
- Supporting Evidence；
- Counter Evidence；
- Applicable Conditions；
- Confidence；
- Impact Level；
- Proposer；
- Required Authority；
- Governance Decision；
- Decision Reason。

### 19.3 不变量

- 一个 Proposal 只针对一个最小更新目标；
- Proposal 不等于更新；
- 接受前目标 Entity 保持不变；
- 接受时形成目标 Entity 新版本与 `ProposalAcceptedEvent`；稳定模型更新形成 `ModelUpdatedEvent`，动态 Life State 变化则必须转交 Life State Transition 并形成 `LifeStateTransitionedEvent`；
- 拒绝、延期或撤回时目标 Entity 不变，但形成 Governance Event；
- Proposal 不直接修改 World Model Projection 或 Resource Availability Projection。

## 19.4 聚合边界

聚合边界回答“哪些语义必须在同一次领域决定中保持一致”，不预设数据库事务或代码类结构。

| 聚合 | 聚合内语义 | 只允许版本引用的外部对象 | 一致性不变量 |
| --- | --- | --- | --- |
| Human Agent Subject | 主体连续性 | 所有 Kernel Entity | 只提供同一人的归属边界，不聚合整个人生状态，不成为超级聚合根 |
| Self Model | Identity、Capability Claim、Personality Pattern Claim、Preference、Value Tendency | Evidence、Experience、Memory、Proposal | 一次更新只改变一个最小稳定主张；其他主张保持原版本 |
| Belief Claim | 主张、条件、支持/反对证据关系、置信度、状态 | Observation、Outcome、Experience、Causal Hypothesis | 冲突证据可并存；不得因新证据静默删除反证 |
| Life State | 一个明确人生领域在某有效时间的当前状态版本 | Action、Outcome、Observation、Feedback、Experience | 跨领域变化拆为独立 Transition；一次提交不得顺带改变无关领域 |
| World Observation | 观察内容、来源、时效、适用范围、来源状态 | 外部来源描述、相关 Belief | 来源撤回只直接改变该 Observation；其他对象进入重评估 |
| Meaning | 愿景、原则、价值排序及其用户确认 | Self、Goal、Decision | 只有用户确认能改变当前版本 |
| Goal | 目标陈述、成功标准、优先级、时间窗口、生命周期 | Meaning、Decision、Action、Outcome | 目标修订不回写历史 Decision/Action；关联对象固定引用当时版本 |
| Decision | Problem、Option、Assumption、Prediction、Trade-off、Choice、质量复盘 | Context Snapshot、Meaning、Goal、Belief、World Observation、Action、Outcome | 最终 Choice 唯一且归用户；后续改选形成后继版本或后继 Decision |
| Action | Intent、Commitment、完成条件、执行状态、执行证据 | Goal、Decision、Outcome | Completed 只表达动作完成，不级联完成 Goal |
| Outcome | 观察结果、观察窗口、来源、证据、不确定性 | Action、Prediction、Goal | 不包含因果结论；更正保留原观察 |
| Feedback | 输入版本集合、差异、证据充分性、未知项 | Prediction、Action、Outcome、Goal | 输入版本必须固定；任一关键输入失效即进入重评估 |
| Experience | Context、Decision/Action/Outcome/Feedback 引用、用户 Reflection、Lesson Candidate | 原链路的明确版本 | Reflection 归属用户；接受 Experience 不接受其 Lesson 或 Memory |
| Memory | 可复用主张、适用条件、Experience 证据集合 | Accepted Experience、用户确认 | 长期主张必须满足逐对象证据门槛；来源失效时进入 Suspended/Re-evaluation |
| Model Update Proposal | 唯一目标、当前版本、候选变化、证据/反证、治理状态 | Target Entity、Evidence | 一个 Proposal 只改变一个最小目标；接受前目标不变 |

## 19.5 关系基数与所有权约束

| 关系 | 约束 | 删除、取消或撤回语义 |
| --- | --- | --- |
| Human Agent → Self Model | 同一主体只有一个可识别的当前 Self Model，历史版本可有多个 | Human Agent 生命周期不由产品账号删除动作决定；账号与数据治理属于未来技术设计 |
| Human Agent → Life State | 每个人生领域在同一有效时间只有一个当前规范状态；不同领域可并存 | 更正产生新时间版本，不物理删除旧状态 |
| Meaning → Goal | 一个 Goal 必须引用一个由用户确认、当时有效的 Meaning 版本；若用户尚未形成完整 Meaning，必须先确认与该 Goal 直接相关的最小 Meaning 表达 | Meaning 后续修订不自动取消 Goal；Goal 进入一致性复核候选 |
| Goal → Decision | 一个 Decision 可关联零或多个相关 Goal，但必须标明主要 Goal 或明确“非目标型决策” | Goal 取消不撤销已发生 Decision；未执行 Decision 进入重评估候选 |
| Decision → Choice | 一个 Decision 当前版本最多一个最终 Choice | 改选不得覆盖；形成后继版本并保留旧 Choice 的有效时间 |
| Goal / Decision → Action | Action 至少关联一个已确认 Goal 或 Decision；纯记录性行为需明确标为 Observation 而非 Goal Action | Goal/Decision 取消后，未完成 Action 必须由用户明确继续、取消或重新归属 |
| Action → Outcome | 一个 Action 可关联多个 Outcome；一个 Outcome 也可受多个 Action 影响，但必须分别说明关联而非宣称因果 | Action 取消不删除已经观察到的 Outcome |
| Prediction → Outcome | 一个 Prediction 可有零到多个观察窗口结果；没有 Outcome 必须区分未到期、未观察和未发生 | Prediction 被更正时旧 Feedback 保留当时引用，新评估使用新版本 |
| Feedback → Experience | 一个 Feedback 可支持多个 Experience；一个 Experience 可组合多个相关 Feedback | Feedback 撤回使依赖 Experience 进入重评估，不自动撤销 Experience |
| Experience → Memory | Memory 通常需要至少两个相互独立、情境可比较的 Accepted Experience；用户 L3 明确确认可作为例外，但必须记录“用户确认型 Memory” | 任一 Experience 撤回后重新计算门槛，不满足时 Memory 进入 Suspended |
| Evidence → Proposal | Evidence 可支持多个 Proposal；一个 Proposal 必须同时保存支持与已知反证 | Evidence 撤回不自动接受相反结论，只触发重评估 |
| Proposal → Target | 一个 Proposal 只指向一个 Entity 的一个最小 Claim 或状态范围 | Proposal 终结后不可改指其他目标；新目标必须新建 Proposal |

## 19.6 Snapshot Reference 与 Live Reference

Kernel 关系只允许两种时间语义：

- **Snapshot Reference：** 固定引用当时版本，用于 Decision Context、Action Commitment、Feedback 输入、Experience 链路和历史解释；来源后来变化也不改写当时记录。
- **Live Reference：** 读取当前规范版本，用于当前 Goal、当前 Life State、当前 Memory、Life Context 和 Projection；规范版本变化后重新读取。

同一关系必须明确属于其中一种，禁止以“关联最新数据”模糊处理。历史复盘使用 Snapshot Reference，下一轮判断使用 Live Reference。

## 19.7 聚合间提交规则

- 一个 Command 只能拥有一个主要目标聚合；
- 若一个业务意图需要改变多个聚合，必须拆成有顺序、可独立拒绝的多个 Command；
- 前一个聚合变化只为后一个变化创造前置条件，不自动提交后一个变化；
- 跨聚合链路使用已接受 Event 或明确版本引用衔接；
- Goal 完成、Action 完成、Outcome 观察、Feedback 接受、Experience 接受和 Model Update 接受必须分别提交；
- 任一步失败时，已经成立的历史事实不回滚为“从未发生”，后续步骤保持未发生或进入补偿性治理流程。

---

# 第三部分：Entity Lifecycle

## 20. 通用生命周期规则

### 20.1 创建

创建一个规范 Entity 必须具备合法主体、语义类型、来源、决定权、初始状态和创建理由。AI 或 Engine 产生的内容默认是 Proposal，不是规范 Entity。

### 20.2 更新

更新必须指向当前规范版本，限定最小变化范围，说明证据、理由和决定权。合法更新产生新版本，旧版本保持历史。

### 20.3 完成

只有具有终点语义的 Entity 才存在 Completed，例如 Goal 和 Action。Self、Meaning、Life State、Belief 和 Memory 不使用 Completed 表示生命周期结束。

### 20.4 取消、撤回与更正

- **Cancel：** 用户停止尚未完成的意图或承诺，例如 Goal、Decision Process、Action；
- **Withdraw：** 提案者撤回尚未处置的 Proposal；
- **Revoke：** 已接受来源或记录不再可被视为有效依据；
- **Correct：** 发现过去记录错误，创建更正版本；
- **Supersede：** 新理解在有效时间上取代旧理解，但不宣称旧记录从未存在。

所有操作都保留历史和原因。

### 20.5 历史版本

历史必须同时支持两种时间视角：

- 当时人生中什么有效；
- 系统在什么时间接受了什么理解。

任何读取“当前状态”的 Query 都只能返回唯一当前规范版本；任何历史 Query 都必须能够还原版本链及相关 Event。

### 20.6 冲突与过期请求

Command 必须基于调用者所见的当前版本。若提交时规范版本已经变化，系统不得静默覆盖，而应拒绝该变化或要求基于新版本重新评估。

## 21. 各 Entity 生命周期摘要

| Entity | 创建 | 主要更新 | 终点/稳定状态 | 取消/撤销 | 历史要求 |
| --- | --- | --- | --- | --- | --- |
| Self Model | 用户确认的最小稳定信息 | 用户更正或 L3 Model Update | 无 Completed；持续演化 | Claim 可撤销或被取代 | 保留每个稳定主张版本 |
| Belief Claim | 用户声明或已接受 Proposal | 细化条件、置信度、证据关系 | Supported / Contested / Suspended | 可撤回或废止 | 保留支持与反证变化 |
| Life State | 用户输入或合法初始观察 | Life State Transition | 当前版本持续替换 | 来源可撤回；状态可更正 | 保留有效时间序列 |
| World Observation | 来源审查后接受 | 更正、时效变化、来源状态 | Active / Expired | Source Revoked | 保留来源与时效历史 |
| Meaning | 用户表达并确认 | 用户主动修订 | Active | 用户撤回或取代 | 保留价值排序变化原因 |
| Goal | 用户创建 | 验证、激活、调整、完成、复盘 | Completed / Reviewed | Cancelled | 保留目标和标准版本 |
| Decision | 问题被创建 | 分析、选择、执行关联、复盘 | Reviewed | Withdrawn / Expired | 冻结当时 Context 和选择理由 |
| Action | 用户创建或承诺 | 开始、完成、失败、复盘 | Reviewed | Cancelled | 保留承诺、证据和结果 |
| Outcome | 现实观察被接受 | 补充、更正、撤回来源 | Observed / Corrected | Revoked | 保留原观察及更正链 |
| Feedback | Proposal 被接受 | 补充证据或更正 | Accepted | Revoked / Superseded | 绑定输入版本 |
| Experience | Candidate 创建 | 审核、接受、复盘补充 | Accepted / Consolidated | Rejected / Revoked | 绑定完整人生链路 |
| Memory | Candidate 被接受 | 条件细化、置信度变化 | Active / Suspended | Revoked / Superseded | 保留经验来源变化 |
| Model Update Proposal | 用户、Engine 或上层提出 | 审核、补证、处置 | Accepted / Rejected / Deferred | Withdrawn | 保留全部治理决定 |

## 21.1 Human Agent 主体生命周期边界

Human Agent 是人生主体，不是 Kernel 可“完成”或“删除”的业务 Entity，因此不定义业务状态机。Kernel 只管理主体与规范记录的连续归属。账号停用、设备解绑、数据导出或法定删除不改变“过去记录属于同一人生主体”的领域语义，其技术与合规实现留给 Technical Architecture。

## 21.2 Self Model State Machine

```text
Uninitialized → Active
Active → UnderReview → Active
Active / UnderReview → Superseded
Active Claim → Revoked（只撤销目标 Claim，Self Model 仍 Active）
```

| 当前状态 | Command | Validation | 下一状态 | Event | 权威 |
| --- | --- | --- | --- | --- | --- |
| Uninitialized | InitializeSelfModel | 仅含用户确认的最小稳定信息，来源和主体明确 | Active | SelfModelInitializedEvent | 用户确认 |
| Active | StartSelfModelReview | 有新 Evidence、用户更正或周期性复核理由 | UnderReview | SelfModelReviewStartedEvent | 用户或治理流程 |
| UnderReview | AcceptSelfModelUpdate | L3 门槛、反证检查和显式用户确认成立 | Active（新版本） | SelfModelUpdatedEvent | 用户 |
| UnderReview | RejectSelfModelUpdate | 用户拒绝或证据不足 | Active（原版本） | SelfModelUpdateRejectedEvent | 用户 |
| Active | CorrectIdentity | 明确过去记录错误而非新身份演化 | Active（更正版本） | IdentityCorrectedEvent | 用户 |
| Active | RevokeSelfClaim | 指向单一 Claim，说明撤销来源或理由 | Active（目标 Claim Revoked） | SelfClaimRevokedEvent | 用户 |
| Active / UnderReview | SupersedeSelfModel | 新的整体组织版本已被用户确认，且旧版本仍可追踪 | Superseded | SelfModelSupersededEvent | 用户 |

## 21.3 Belief Claim State Machine

```text
Declared → UnderReview → Active
Active → Supported | Contested | Suspended
Supported / Contested / Suspended → UnderReview
Declared / Active / Supported / Contested / Suspended → Withdrawn
Active / Supported / Contested / Suspended → Superseded
```

| 当前状态 | Command | Validation | 下一状态 | Event | 权威 |
| --- | --- | --- | --- | --- | --- |
| 无 | DeclareBelief | 主体、命题、适用条件和声明来源明确 | Declared | BeliefDeclaredEvent | 用户声明；系统只记录 |
| Declared | StartBeliefReview | 至少有一个支持证据、反证或用户复核请求 | UnderReview | BeliefReviewStartedEvent | 用户或治理流程 |
| UnderReview | AcceptBelief | 条件范围、证据和置信度明确 | Active | BeliefAcceptedEvent | 用户 |
| Active / Supported / Contested / Suspended | ReassessBelief | 新 Evidence 与该命题直接相关 | UnderReview | BeliefReassessmentStartedEvent | 用户或治理流程 |
| UnderReview | MarkBeliefSupported | 多项相关证据支持且反证已检查 | Supported | BeliefSupportedEvent | 用户确认 |
| UnderReview | MarkBeliefContested | 支持与反对证据均成立或无法消解 | Contested | BeliefContestedEvent | 用户确认或 L2 治理 |
| UnderReview | SuspendBelief | 当前证据不足以继续用于判断 | Suspended | BeliefSuspendedEvent | 用户确认或 L2 治理 |
| 任一非终结状态 | CorrectBelief | 纠正命题记录错误，不伪装为证据演化 | 原语义状态的新版本 | BeliefCorrectedEvent | 用户 |
| 任一非终结状态 | WithdrawBelief | 用户撤回自己的主张 | Withdrawn | BeliefWithdrawnEvent | 用户 |
| Active / Supported / Contested / Suspended | SupersedeBelief | 新 Claim 更准确表达且用户确认 | Superseded | BeliefSupersededEvent | 用户 |

## 21.4 Life State State Machine

```text
Proposed → UnderReview → Current
Current → UnderReview → Current（新版本）
旧 Current → Superseded
Proposed / UnderReview → Rejected
Current → Contested → UnderReview
```

| 当前状态 | Command | Validation | 下一状态 | Event | 权威 |
| --- | --- | --- | --- | --- | --- |
| 无 | RecordLifeState | 人生领域、有效时间、来源和最小状态范围明确 | Proposed | LifeStateProposedEvent | 用户或合法 Observation 入口 |
| Proposed / Current | RequestLifeStateTransition | 指向当前版本；Evidence 与目标领域直接相关 | UnderReview | LifeStateTransitionRequestedEvent | 用户、治理流程或 Engine Proposal |
| UnderReview | AcceptLifeStateTransition | L1–L3 对应门槛和确认成立 | Current（新版本） | LifeStateTransitionedEvent | CSE 按等级提交 |
| UnderReview | RejectLifeStateTransition | 证据、权限或确认不成立 | 原 Current；无初始 Current 时为 Rejected | LifeStateTransitionRejectedEvent | 用户或治理规则 |
| Current | ContestLifeState | 用户提出更正或关键来源被质疑 | Contested | LifeStateContestedEvent | 用户或来源治理 |
| Contested | RequestLifeStateTransition | 已提供更正证据或新的当前声明 | UnderReview | LifeStateTransitionRequestedEvent | 用户 |
| Current | CorrectLifeState | 能证明过去记录错误，且明确正确有效时间 | Current（更正版本）；旧版 Superseded | LifeStateCorrectedEvent | 用户；高影响按等级确认 |

Life State 不允许整体 Revoked 后出现“没有当前状态”。来源失效时，受影响范围进入 Contested 或 Unknown，再通过 Transition 形成新的 Current。

## 21.5 World Observation State Machine

```text
Submitted → UnderReview → Active → Expired
Submitted / UnderReview → Rejected
Active → Superseded
Active / Expired → Revoked
```

| 当前状态 | Command | Validation | 下一状态 | Event | 权威 |
| --- | --- | --- | --- | --- | --- |
| 无 | SubmitWorldObservation | 来源、采集时间、适用范围和用户相关性明确 | Submitted | WorldObservationSubmittedEvent | 用户、外部来源或产品模块 |
| Submitted | ReviewWorldObservation | 权限、来源信誉、时效和语义类型完成审查 | UnderReview | WorldObservationReviewStartedEvent | 治理流程 |
| UnderReview | AcceptWorldObservation | 来源与范围合法；推断已与原始观察分离 | Active | WorldObservationAcceptedEvent | CSE 治理 |
| Submitted / UnderReview | RejectWorldObservation | 来源不合法、无关或无法区分事实与推断 | Rejected | WorldObservationRejectedEvent | CSE 治理 |
| Active | ExpireWorldObservation | 已超过适用时间或来源声明的有效窗口 | Expired | WorldObservationExpiredEvent | 时间规则；用户可更正 |
| Active | CorrectWorldObservation | 证明原记录错误并提供正确版本 | Superseded；新版本 Active | WorldObservationCorrectedEvent | 来源治理 |
| Active / Expired | RevokeWorldObservationSource | 来源授权撤回或来源被证明无效 | Revoked | SourceRevokedEvent | 用户或来源治理 |

## 21.6 Meaning State Machine

```text
Draft → Active
Active → Superseded
Draft / Active → Withdrawn
```

| 当前状态 | Command | Validation | 下一状态 | Event | 权威 |
| --- | --- | --- | --- | --- | --- |
| 无 | ExpressMeaning | 内容明确来自用户；AI 表达候选未冒充确认 | Draft | MeaningExpressedEvent | 用户 |
| Draft | ConfirmMeaning | 用户明确确认愿景、原则或价值排序 | Active | MeaningConfirmedEvent | 仅用户 |
| Active | ReviseMeaning | 用户明确说明新的表达和有效时间 | Superseded；新版本 Active | MeaningRevisedEvent | 仅用户 |
| Draft / Active | WithdrawMeaning | 用户明确撤回且相关 Goal 进入一致性复核候选 | Withdrawn | MeaningWithdrawnEvent | 仅用户 |

Meaning 不允许由 Outcome、Feedback、Experience、Memory 或 AI 自动触发状态转换。

## 21.7 Outcome State Machine

```text
Submitted → UnderReview → Observed
Submitted / UnderReview → Rejected
Observed → Superseded（更正）
Observed / Superseded → Revoked
```

| 当前状态 | Command | Validation | 下一状态 | Event | 权威 |
| --- | --- | --- | --- | --- | --- |
| 无 | ObserveOutcome | 观察窗口、来源、Evidence、关联 Action/Prediction 明确 | Submitted | OutcomeSubmittedEvent | 用户、授权来源或产品模块 |
| Submitted | ReviewOutcome | 区分未发生、未观察、未到期和证据不足 | UnderReview | OutcomeReviewStartedEvent | 治理流程 |
| UnderReview | AcceptOutcome | 观察可以被接受，但未附加因果结论 | Observed | OutcomeObservedEvent | 用户或 L0 治理 |
| Submitted / UnderReview | RejectOutcome | 来源无效、重复或语义无法成立 | Rejected | OutcomeRejectedEvent | 用户或治理规则 |
| Observed | CorrectOutcome | 证明旧记录错误；正确观察和有效时间明确 | Superseded；新版本 Observed | OutcomeCorrectedEvent | 用户或来源治理 |
| Observed / Superseded | RevokeOutcomeSource | 关键来源授权撤回或被证明无效 | Revoked | OutcomeSourceRevokedEvent | 用户或来源治理 |

## 21.8 Feedback State Machine

```text
Proposed → UnderReview → Accepted
Proposed / UnderReview → Rejected
Accepted → Superseded
Accepted / Superseded → Revoked
```

| 当前状态 | Command | Validation | 下一状态 | Event | 权威 |
| --- | --- | --- | --- | --- | --- |
| 无 | CreateFeedbackProposal | 输入均为明确版本；差异与解释分离 | Proposed | FeedbackProposedEvent | Reality Feedback Engine 或用户 |
| Proposed | ReviewFeedback | Prediction、Action、Outcome、Goal 输入完整或 Unknown 明确 | UnderReview | FeedbackReviewStartedEvent | 用户或治理流程 |
| UnderReview | AcceptFeedback | 差异、证据充分性、反例和未知项可解释 | Accepted | FeedbackGeneratedEvent | 用户或 L1 治理 |
| Proposed / UnderReview | RejectFeedback | 输入错误、解释越界或证据不足 | Rejected | FeedbackRejectedEvent | 用户或治理规则 |
| Accepted | CorrectFeedback | 输入版本或差异记录被证明错误 | Superseded；新版本 Accepted | FeedbackCorrectedEvent | 用户或治理规则 |
| Accepted / Superseded | RevokeFeedback | 关键输入被撤回且无法维持该差异解释 | Revoked | FeedbackRevokedEvent | 来源治理 + 用户可见 |

## 21.9 Memory State Machine

```text
Candidate → UnderReview → Active
Candidate / UnderReview → Rejected
Active → Suspended → UnderReview
Active → Superseded
Active / Suspended / Superseded → Revoked
```

| 当前状态 | Command | Validation | 下一状态 | Event | 权威 |
| --- | --- | --- | --- | --- | --- |
| 无 | ProposeMemory | 至少满足逐目标门槛的 Experience/Evidence，或标记用户确认型例外 | Candidate | MemoryProposedEvent | Learning Engine、用户或复盘入口 |
| Candidate | ReviewMemory | 条件、反例、跨时间/跨情境程度和来源独立性已审查 | UnderReview | MemoryReviewStartedEvent | 用户或治理流程 |
| UnderReview | AcceptMemory | L3 显式用户确认成立 | Active | MemoryConsolidatedEvent | 用户 |
| Candidate / UnderReview | RejectMemory | 证据不足、过度泛化或用户拒绝 | Rejected | MemoryRejectedEvent | 用户 |
| Active | SuspendMemory | 关键证据撤回、出现重大反例或适用范围不明 | Suspended | MemorySuspendedEvent | 用户或来源治理 |
| Suspended | ReassessMemory | 补充证据与反证审查完成 | UnderReview | MemoryReassessmentStartedEvent | 用户或治理流程 |
| Active | ReviseMemory | 新表达更小、更条件化且重新通过 L3 确认 | Superseded；新版本 Active | MemoryRevisedEvent | 用户 |
| Active / Suspended / Superseded | RevokeMemory | 用户撤回或全部关键依据失效 | Revoked | MemoryRevokedEvent | 用户 |

---

# 第四部分：State Machine

## 22. 状态机通用规则

- 状态只能通过合法 Command 或治理决定转换；
- UI 不得直接赋值状态；
- Engine 可以建议下一状态，但不能提交转换；
- 每次已接受转换形成 Entity 新版本和对应 Event；
- 非法转换保持原状态，并返回可解释的拒绝原因；
- 终点状态可否重新打开必须由显式 Command 和领域规则决定，禁止隐式回退。

## 23. Goal State Machine

```text
Draft
→ Validated
→ Active
→ Completed
→ Reviewed

Draft / Validated / Active → Cancelled
Completed → Active（仅显式 Reopen，且说明原因）
```

| 当前状态 | Command | 前置条件 | 下一状态 | Event | 权威 |
| --- | --- | --- | --- | --- | --- |
| 无 | CreateGoal | 用户表达目标意图 | Draft | GoalCreatedEvent | 用户 |
| Draft | ValidateGoal | Meaning 关联、成功标准和范围可判断 | Validated | GoalValidatedEvent | 用户确认；系统校验 |
| Validated | ActivateGoal | 优先级、时间范围和当前承诺不冲突或冲突已确认 | Active | GoalActivatedEvent | 用户 |
| Active | ReviseGoal | 用户确认新版本；历史 Decision/Action 不回写 | Active | GoalChangedEvent | 用户 |
| Active | CompleteGoal | 成功标准证据充分或用户确认 | Completed | GoalCompletedEvent | 用户最终确认 |
| Completed | ReviewGoal | 复盘已形成并关联 Experience | Reviewed | GoalReviewedEvent | 用户 |
| Draft / Validated / Active | CancelGoal | 说明原因和相关 Action 处置 | Cancelled | GoalCancelledEvent | 用户 |
| Completed | ReopenGoal | 原完成判断需继续推进，且建立新版本 | Active | GoalReopenedEvent | 用户 |

禁止：AI 自动激活、完成、取消或重开 Goal；Outcome 自动把 Goal 标为 Completed。

## 24. Decision State Machine

```text
Created
→ Analyzed
→ PendingChoice
→ Chosen
→ Executed
→ Reviewed

Created / Analyzed / PendingChoice → Withdrawn
PendingChoice → Expired
```

| 当前状态 | Command | 前置条件 | 下一状态 | Event | 权威 |
| --- | --- | --- | --- | --- | --- |
| 无 | CreateDecision | 明确问题、主体和当时 Context | Created | DecisionCreatedEvent | 用户或合法产品入口 |
| Created | SubmitDecisionAnalysis | 选项、假设、风险和未知项结构化；仍为候选 | Analyzed | DecisionAnalyzedEvent | CSE 接受分析记录；非最终选择 |
| Analyzed | RequestChoice | 分析可供用户理解，信息缺口已显示 | PendingChoice | DecisionChoiceRequestedEvent | 系统流程 |
| PendingChoice | MakeDecision | 用户明确选择及理由；允许“暂不选择” | Chosen | DecisionMadeEvent | 仅用户 |
| Chosen | LinkExecutedAction | 至少一个承诺 Action 已实际开始或完成 | Executed | DecisionExecutedEvent | 行动证据 + 合法入口 |
| Executed | ReviewDecision | Outcome/Feedback 可用，或明确仍未知 | Reviewed | DecisionReviewedEvent | 用户确认复盘 |
| Created / Analyzed / PendingChoice | WithdrawDecision | 用户不再需要该决策过程 | Withdrawn | DecisionWithdrawnEvent | 用户 |
| PendingChoice | ExpireDecision | 选择窗口已过且事实可验证 | Expired | DecisionExpiredEvent | 治理规则；用户可更正 |

Chosen 后改变选择，不回退并覆盖原 Decision；应创建新 Decision 版本或后继 Decision，并保留原选择对既有 Action 的解释。

## 25. Action State Machine

```text
Created
→ Committed
→ Started
→ Completed
→ Reviewed

Started → Failed → Reviewed
Created / Committed / Started → Cancelled
```

| 当前状态 | Command | 前置条件 | 下一状态 | Event | 权威 |
| --- | --- | --- | --- | --- | --- |
| 无 | CreateAction | 有明确 Intent，关联 Goal 或 Decision | Created | ActionCreatedEvent | 用户或授权产品入口 |
| Created | CommitAction | 用户确认承诺、资源和时间窗口 | Committed | ActionCommittedEvent | 用户 |
| Committed | StartAction | 存在开始证据或用户确认 | Started | ActionStartedEvent | 用户或行动证据 |
| Started | CompleteAction | 完成条件及执行证据成立 | Completed | ActionCompletedEvent | 用户或可验证行动证据 |
| Started | FailAction | 承诺条件在窗口内未满足，原因保持中性 | Failed | ActionFailedEvent | 用户或可验证规则 |
| Created / Committed / Started | CancelAction | 用户撤销承诺并说明原因 | Cancelled | ActionCancelledEvent | 用户 |
| Completed / Failed / Cancelled | ReviewAction | Outcome 或缺失原因已记录 | Reviewed | ActionReviewedEvent | 用户 |

Completed、Failed、Cancelled 都不直接形成能力判断。

## 26. Experience State Machine

```text
Candidate
→ UnderReview
→ Accepted
→ Consolidated

Candidate / UnderReview → Rejected
Accepted / Consolidated → Revoked
Accepted → Superseded
```

| 当前状态 | Command | 前置条件 | 下一状态 | Event | 权威 |
| --- | --- | --- | --- | --- | --- |
| 无 | CreateExperienceCandidate | 可回指 Context、Decision、Action、Outcome、Feedback 中适用对象 | Candidate | ExperienceCandidateCreatedEvent | 用户、Learning Engine 或复盘入口 |
| Candidate | ReviewExperience | 来源、时间、反思归属、适用范围可审查 | UnderReview | ExperienceReviewStartedEvent | 用户或治理流程 |
| UnderReview | AcceptExperience | 用户反思未被替代，证据与未知项明确 | Accepted | ExperienceCreatedEvent | 用户；低风险事实链由治理规则接受 |
| Candidate / UnderReview | RejectExperience | 链路错误、无学习价值或用户拒绝 | Rejected | ExperienceRejectedEvent | 用户或合法治理规则 |
| Accepted | ConsolidateExperience | 已支持 Memory Candidate 或完成长期归档语义 | Consolidated | ExperienceConsolidatedEvent | 治理流程 |
| Accepted | SupersedeExperience | 新 Experience 更准确表达同一学习单元 | Superseded | ExperienceSupersededEvent | 用户确认 |
| Accepted / Consolidated | RevokeExperience | 关键来源撤回或链路被证明错误 | Revoked | ExperienceRevokedEvent | 来源治理 + 所需用户确认 |

Experience 被接受不代表 Lesson、Memory 或模型更新同时被接受。

## 27. Model Update Proposal State Machine

```text
Draft
→ EvidenceReady
→ UnderReview
→ Accepted

UnderReview → Rejected
UnderReview → Deferred → UnderReview
Draft / EvidenceReady / Deferred → Withdrawn
```

| 当前状态 | 关键条件 | 下一状态 | 目标 Entity 是否变化 | Event |
| --- | --- | --- | --- | --- |
| Draft | 明确唯一最小目标、旧理解和新理解 | EvidenceReady | 否 | ProposalEvidenceReadyEvent |
| EvidenceReady | 权威、证据、反证、影响等级完整 | UnderReview | 否 | ProposalReviewStartedEvent |
| UnderReview | 所需确认成立且变化合法 | Accepted | 是，新版本 | ProposalAcceptedEvent + ModelUpdatedEvent；若目标是 Life State，则改为 ProposalAcceptedEvent + LifeStateTransitionedEvent |
| UnderReview | 用户拒绝或证据不足以成立 | Rejected | 否 | ProposalRejectedEvent |
| UnderReview | 需要更多时间、证据或用户决定 | Deferred | 否 | ProposalDeferredEvent |
| Deferred | 新证据或用户恢复审查 | UnderReview | 否 | ProposalReviewResumedEvent |
| Draft / EvidenceReady / Deferred | 提案者撤回 | Withdrawn | 否 | ProposalWithdrawnEvent |

---

# 第五部分：Command Design

## 28. Command 定义

Command 表示“请求 Kernel 改变规范状态”。它使用祈使语义，并明确表达调用者意图。Query、Observation、Proposal 和 Engine Output 都不是 Command。

```text
Command
→ Identify Target and Current Version
→ Authority Validation
→ Source / Evidence Validation
→ Lifecycle Validation
→ Impact Classification
→ Required Confirmation
→ Optional Engine Evaluation
→ Transition Validation
→ CSE Commit or Reject
→ New Version + Event
```

## 29. Command 共同语义

每个 Command 必须表达：

- 谁请求；
- 为哪个 Human Agent 请求；
- 请求改变哪个 Entity；
- 调用者基于哪个当前版本；
- 请求什么变化；
- 为什么变化；
- 使用哪些来源和证据；
- 谁拥有最终决定权；
- 预期的影响等级与确认状态；
- 与哪个上游 Goal、Decision、Action、Outcome、Experience 或 Proposal 关联。

这不规定技术命令结构。

## 30. Command 处理结果

Command 只有以下领域结果：

- **Accepted：** 合法变化已提交，新版本和 Event 同时形成；
- **Rejected：** 变化不合法或权威拒绝，目标状态不变；
- **NeedsConfirmation：** 条件基本成立，但缺少规定的用户确认；
- **NeedsEvidence：** 证据、来源、时效或反证审查不足；
- **Conflict：** 当前规范版本已变化，必须重新评估；
- **Deferred：** 对 Proposal 的合法延期，目标状态不变。

任何失败都不得部分修改目标 Entity。

## 31. 核心 Command Catalog

### 31.1 Self / Belief / State / World

- `InitializeSelfModelCommand`；
- `StartSelfModelReviewCommand`；
- `AcceptSelfModelUpdateCommand`；
- `RejectSelfModelUpdateCommand`；
- `CorrectIdentityCommand`：用户更正 Identity；
- `RevokeSelfClaimCommand`；
- `SupersedeSelfModelCommand`；
- `ProposeSelfModelUpdateCommand`：提交稳定 Self 更新提案；
- `DeclareBeliefCommand`：记录用户明确表达的 Belief；
- `StartBeliefReviewCommand`；
- `AcceptBeliefCommand`；
- `ReassessBeliefCommand`；
- `MarkBeliefSupportedCommand`；
- `MarkBeliefContestedCommand`；
- `SuspendBeliefCommand`；
- `CorrectBeliefCommand`：用户更正 Belief；
- `WithdrawBeliefCommand`；
- `SupersedeBeliefCommand`；
- `RecordLifeStateCommand`；
- `RequestLifeStateTransitionCommand`：申请最小范围 State 变化；
- `AcceptLifeStateTransitionCommand`；
- `RejectLifeStateTransitionCommand`；
- `ContestLifeStateCommand`；
- `CorrectLifeStateCommand`；
- `SubmitWorldObservationCommand`；
- `ReviewWorldObservationCommand`；
- `AcceptWorldObservationCommand`：审查并接受外部世界观察；
- `RejectWorldObservationCommand`；
- `ExpireWorldObservationCommand`；
- `CorrectWorldObservationCommand`：更正已接受观察；
- `RevokeWorldObservationSourceCommand`：撤回来源有效性。

### 31.2 Meaning / Goal

- `ExpressMeaningCommand`；
- `ConfirmMeaningCommand`；
- `ReviseMeaningCommand`；
- `WithdrawMeaningCommand`；
- `CreateGoalCommand`；
- `ValidateGoalCommand`；
- `ActivateGoalCommand`；
- `ReviseGoalCommand`；
- `CompleteGoalCommand`；
- `ReviewGoalCommand`；
- `CancelGoalCommand`；
- `ReopenGoalCommand`。

Meaning 和 Goal Command 的最终权威始终是用户。

### 31.3 Decision

- `CreateDecisionCommand`；
- `SubmitDecisionAnalysisCommand`；
- `RequestDecisionChoiceCommand`；
- `MakeDecisionCommand`；
- `LinkDecisionActionCommand`；
- `ReviewDecisionCommand`；
- `WithdrawDecisionCommand`；
- `ExpireDecisionCommand`。

`SubmitDecisionAnalysisCommand` 只能提交结构化分析候选；`MakeDecisionCommand` 必须表达用户最终选择。

### 31.4 Action / Outcome

- `CreateActionCommand`；
- `CommitActionCommand`；
- `StartActionCommand`；
- `CompleteActionCommand`；
- `FailActionCommand`；
- `CancelActionCommand`；
- `ReviewActionCommand`；
- `ObserveOutcomeCommand`；
- `ReviewOutcomeCommand`；
- `AcceptOutcomeCommand`；
- `RejectOutcomeCommand`；
- `CorrectOutcomeCommand`；
- `RevokeOutcomeSourceCommand`。

### 31.5 Feedback / Experience / Memory

- `CreateFeedbackProposalCommand`；
- `ReviewFeedbackCommand`；
- `AcceptFeedbackCommand`：接受 Reality Feedback Engine 产生的 Feedback Proposal；
- `RejectFeedbackCommand`；
- `CorrectFeedbackCommand`；
- `RevokeFeedbackCommand`；
- `SubmitReflectionCommand`：记录用户原始反思；
- `CreateExperienceCandidateCommand`；
- `ReviewExperienceCommand`；
- `AcceptExperienceCommand`；
- `RejectExperienceCommand`；
- `ConsolidateExperienceCommand`；
- `SupersedeExperienceCommand`；
- `RevokeExperienceCommand`；
- `ProposeMemoryCommand`；
- `ReviewMemoryCommand`；
- `AcceptMemoryCommand`；
- `RejectMemoryCommand`；
- `SuspendMemoryCommand`；
- `ReassessMemoryCommand`；
- `ReviseMemoryCommand`；
- `RevokeMemoryCommand`。

### 31.6 Model Update Governance

- `CreateModelUpdateProposalCommand`；
- `AddProposalEvidenceCommand`；
- `MarkProposalEvidenceReadyCommand`；
- `StartProposalReviewCommand`；
- `AcceptModelUpdateCommand`；
- `RejectModelUpdateCommand`；
- `DeferModelUpdateCommand`；
- `ResumeModelUpdateReviewCommand`；
- `WithdrawModelUpdateCommand`；
- `CorrectAcceptedModelUpdateCommand`；
- `RequestDependencyReevaluationCommand`。

## 32. Command 拒绝规则

以下任一条件成立，Command 不得提交：

- 目标不是唯一规范 Entity；
- 调用者没有提出权限或最终决定权；
- 当前版本不匹配；
- 请求的状态转换不存在；
- Evidence 与目标变化无直接关系；
- 来源无法说明、已过期或已撤回；
- 需要用户确认但尚未取得；
- 试图用 AI 输出替代用户 Meaning、Goal 或 Decision；
- 试图从单次 Outcome 直接修改稳定 Self 或 Memory；
- 试图直接写入 Projection；
- 试图覆盖或删除历史；
- 变化范围大于证据能够支持的最小范围。

## 32.1 Validation 代码

为避免追踪矩阵重复长句，v1.1 使用以下领域校验代码。代码只用于本文交叉引用，不是程序错误码或 API 协议。

| 代码 | 领域校验 | 失败结果 |
| --- | --- | --- |
| V1 | Subject、Target 与 Expected Current Version 正确 | Conflict 或 Rejected；目标不变 |
| V2 | Proposer、Decider 与 Confirmer 权限成立 | Invalid Authority；目标不变 |
| V3 | 当前状态允许目标转换 | Invalid Transition；目标不变 |
| V4 | 来源、时间、Evidence、Counter Evidence 与目标直接相关 | NeedsEvidence 或 Rejected；目标不变 |
| V5 | L0–L3 所需用户确认成立 | NeedsConfirmation；目标不变 |
| V6 | 语义类型、最小范围和非 Projection 写入规则成立 | Scope Overreach / Semantic Type Confusion；目标不变 |
| V7 | 必需的 Snapshot Reference、关联对象和依赖状态成立 | NeedsEvidence / Invalid Transition；目标不变 |

## 32.2 Self、Belief、State、World Command Traceability

| Command | 主要目标 | 必须通过 | 接受后的转换 | Accepted Event | 治理拒绝 Event |
| --- | --- | --- | --- | --- | --- |
| InitializeSelfModelCommand | Self Model | V1,V2,V4,V5,V6 | Uninitialized → Active | SelfModelInitializedEvent | SelfModelInitializationRejectedEvent |
| StartSelfModelReviewCommand | Self Model | V1,V2,V3,V4 | Active → UnderReview | SelfModelReviewStartedEvent | 无；非法请求不形成规范变化 |
| AcceptSelfModelUpdateCommand | Self Model | V1–V7 | UnderReview → Active 新版本 | SelfModelUpdatedEvent + ModelUpdatedEvent | SelfModelUpdateRejectedEvent |
| RejectSelfModelUpdateCommand | Self Model Review | V1,V2,V3,V5 | UnderReview → Active 原版本 | SelfModelUpdateRejectedEvent | 无 |
| CorrectIdentityCommand | Identity Claim | V1–V6 | Active → Active 更正版本 | IdentityCorrectedEvent + CorrectionAcceptedEvent | CorrectionRejectedEvent |
| RevokeSelfClaimCommand | Self Claim | V1–V6 | Active Claim → Revoked | SelfClaimRevokedEvent | RecordRevocationRejectedEvent |
| SupersedeSelfModelCommand | Self Model | V1–V7 | Active / UnderReview → Superseded；新版本 Active | SelfModelSupersededEvent | SelfModelUpdateRejectedEvent |
| ProposeSelfModelUpdateCommand | Model Update Proposal | V1,V2,V4,V6,V7 | 无 Proposal → Draft | ProposalCreatedEvent | 无；无效请求不创建 Proposal |
| DeclareBeliefCommand | Belief Claim | V1,V2,V4,V6 | 无 → Declared | BeliefDeclaredEvent | 无 |
| StartBeliefReviewCommand | Belief Claim | V1–V4 | Declared → UnderReview | BeliefReviewStartedEvent | 无 |
| AcceptBeliefCommand | Belief Claim | V1–V6 | UnderReview → Active | BeliefAcceptedEvent | BeliefRejectedEvent |
| ReassessBeliefCommand | Belief Claim | V1–V4,V7 | Active / Supported / Contested / Suspended → UnderReview | BeliefReassessmentStartedEvent | 无 |
| MarkBeliefSupportedCommand | Belief Claim | V1–V7 | UnderReview → Supported | BeliefSupportedEvent | BeliefAssessmentRejectedEvent |
| MarkBeliefContestedCommand | Belief Claim | V1–V7 | UnderReview → Contested | BeliefContestedEvent | BeliefAssessmentRejectedEvent |
| SuspendBeliefCommand | Belief Claim | V1–V6 | UnderReview → Suspended | BeliefSuspendedEvent | BeliefAssessmentRejectedEvent |
| CorrectBeliefCommand | Belief Claim | V1–V6 | 原语义状态 → 同状态更正版本 | BeliefCorrectedEvent + CorrectionAcceptedEvent | CorrectionRejectedEvent |
| WithdrawBeliefCommand | Belief Claim | V1,V2,V3,V5 | 非终结状态 → Withdrawn | BeliefWithdrawnEvent | 无 |
| SupersedeBeliefCommand | Belief Claim | V1–V7 | 可用状态 → Superseded；新 Claim Active | BeliefSupersededEvent | BeliefAssessmentRejectedEvent |
| RecordLifeStateCommand | Life State | V1,V2,V4,V6 | 无 → Proposed | LifeStateProposedEvent | 无 |
| RequestLifeStateTransitionCommand | Life State | V1–V4,V6,V7 | Proposed / Current / Contested → UnderReview | LifeStateTransitionRequestedEvent | 无 |
| AcceptLifeStateTransitionCommand | Life State | V1–V7 | UnderReview → Current 新版本 | LifeStateTransitionedEvent | LifeStateTransitionRejectedEvent |
| RejectLifeStateTransitionCommand | Life State | V1,V2,V3,V5 | UnderReview → 原 Current 或 Rejected | LifeStateTransitionRejectedEvent | 无 |
| ContestLifeStateCommand | Life State | V1–V4,V6 | Current → Contested | LifeStateContestedEvent | 无 |
| CorrectLifeStateCommand | Life State | V1–V7 | Current → Current 更正版本 | LifeStateCorrectedEvent + CorrectionAcceptedEvent | CorrectionRejectedEvent |
| SubmitWorldObservationCommand | World Observation | V1,V2,V4,V6 | 无 → Submitted | WorldObservationSubmittedEvent | 无 |
| ReviewWorldObservationCommand | World Observation | V1–V4,V6 | Submitted → UnderReview | WorldObservationReviewStartedEvent | 无 |
| AcceptWorldObservationCommand | World Observation | V1–V7 | UnderReview → Active | WorldObservationAcceptedEvent | WorldObservationRejectedEvent |
| RejectWorldObservationCommand | World Observation | V1,V2,V3,V4 | Submitted / UnderReview → Rejected | WorldObservationRejectedEvent | 无 |
| ExpireWorldObservationCommand | World Observation | V1–V4 | Active → Expired | WorldObservationExpiredEvent | 无 |
| CorrectWorldObservationCommand | World Observation | V1–V7 | Active → Superseded；新版本 Active | WorldObservationCorrectedEvent + CorrectionAcceptedEvent | CorrectionRejectedEvent |
| RevokeWorldObservationSourceCommand | World Observation | V1–V6 | Active / Expired → Revoked | SourceRevokedEvent | SourceRevocationRejectedEvent |

## 32.3 Meaning、Goal、Decision Command Traceability

| Command | 主要目标 | 必须通过 | 接受后的转换 | Accepted Event | 治理拒绝 Event |
| --- | --- | --- | --- | --- | --- |
| ExpressMeaningCommand | Meaning | V1,V2,V4,V6 | 无 → Draft | MeaningExpressedEvent | 无 |
| ConfirmMeaningCommand | Meaning | V1–V6 | Draft → Active | MeaningConfirmedEvent | MeaningConfirmationRejectedEvent |
| ReviseMeaningCommand | Meaning | V1–V7 | Active → Superseded；新版本 Active | MeaningRevisedEvent | MeaningRevisionRejectedEvent |
| WithdrawMeaningCommand | Meaning | V1,V2,V3,V5,V7 | Draft / Active → Withdrawn | MeaningWithdrawnEvent | MeaningWithdrawalRejectedEvent |
| CreateGoalCommand | Goal | V1,V2,V4,V6,V7 | 无 → Draft | GoalCreatedEvent | 无 |
| ValidateGoalCommand | Goal | V1–V7 | Draft → Validated | GoalValidatedEvent | GoalValidationRejectedEvent |
| ActivateGoalCommand | Goal | V1–V7 | Validated → Active | GoalActivatedEvent | GoalActivationRejectedEvent |
| ReviseGoalCommand | Goal | V1–V7 | Active → Active 新版本 | GoalChangedEvent | GoalRevisionRejectedEvent |
| CompleteGoalCommand | Goal | V1–V7 | Active → Completed | GoalCompletedEvent | GoalCompletionRejectedEvent |
| ReviewGoalCommand | Goal | V1–V7 | Completed → Reviewed | GoalReviewedEvent | GoalReviewRejectedEvent |
| CancelGoalCommand | Goal | V1,V2,V3,V5,V7 | Draft / Validated / Active → Cancelled | GoalCancelledEvent | GoalCancellationRejectedEvent |
| ReopenGoalCommand | Goal | V1–V7 | Completed → Active 新版本 | GoalReopenedEvent | GoalReopenRejectedEvent |
| CreateDecisionCommand | Decision | V1,V2,V4,V6,V7 | 无 → Created | DecisionCreatedEvent | 无 |
| SubmitDecisionAnalysisCommand | Decision | V1–V4,V6,V7 | Created → Analyzed | DecisionAnalyzedEvent | DecisionAnalysisRejectedEvent |
| RequestDecisionChoiceCommand | Decision | V1–V4,V6 | Analyzed → PendingChoice | DecisionChoiceRequestedEvent | 无 |
| MakeDecisionCommand | Decision | V1–V7 | PendingChoice → Chosen | DecisionMadeEvent | DecisionChoiceRejectedEvent |
| LinkDecisionActionCommand | Decision | V1–V4,V7 | Chosen → Executed | DecisionExecutedEvent | DecisionActionLinkRejectedEvent |
| ReviewDecisionCommand | Decision | V1–V7 | Executed → Reviewed | DecisionReviewedEvent | DecisionReviewRejectedEvent |
| WithdrawDecisionCommand | Decision | V1,V2,V3,V5 | Created / Analyzed / PendingChoice → Withdrawn | DecisionWithdrawnEvent | DecisionWithdrawalRejectedEvent |
| ExpireDecisionCommand | Decision | V1–V4 | PendingChoice → Expired | DecisionExpiredEvent | 无 |

## 32.4 Action、Outcome、Feedback Command Traceability

| Command | 主要目标 | 必须通过 | 接受后的转换 | Accepted Event | 治理拒绝 Event |
| --- | --- | --- | --- | --- | --- |
| CreateActionCommand | Action | V1,V2,V4,V6,V7 | 无 → Created | ActionCreatedEvent | 无 |
| CommitActionCommand | Action | V1–V7 | Created → Committed | ActionCommittedEvent | ActionCommitmentRejectedEvent |
| StartActionCommand | Action | V1–V4,V7 | Committed → Started | ActionStartedEvent | ActionStartRejectedEvent |
| CompleteActionCommand | Action | V1–V7 | Started → Completed | ActionCompletedEvent | ActionCompletionRejectedEvent |
| FailActionCommand | Action | V1–V4,V6,V7 | Started → Failed | ActionFailedEvent | ActionFailureRecordRejectedEvent |
| CancelActionCommand | Action | V1,V2,V3,V5,V7 | Created / Committed / Started → Cancelled | ActionCancelledEvent | ActionCancellationRejectedEvent |
| ReviewActionCommand | Action | V1–V7 | Completed / Failed / Cancelled → Reviewed | ActionReviewedEvent | ActionReviewRejectedEvent |
| ObserveOutcomeCommand | Outcome | V1,V2,V4,V6,V7 | 无 → Submitted | OutcomeSubmittedEvent | 无 |
| ReviewOutcomeCommand | Outcome | V1–V4,V6,V7 | Submitted → UnderReview | OutcomeReviewStartedEvent | 无 |
| AcceptOutcomeCommand | Outcome | V1–V7 | UnderReview → Observed | OutcomeObservedEvent | OutcomeRejectedEvent |
| RejectOutcomeCommand | Outcome | V1,V2,V3,V4 | Submitted / UnderReview → Rejected | OutcomeRejectedEvent | 无 |
| CorrectOutcomeCommand | Outcome | V1–V7 | Observed → Superseded；新版本 Observed | OutcomeCorrectedEvent + CorrectionAcceptedEvent | CorrectionRejectedEvent |
| RevokeOutcomeSourceCommand | Outcome | V1–V6 | Observed / Superseded → Revoked | OutcomeSourceRevokedEvent | SourceRevocationRejectedEvent |
| CreateFeedbackProposalCommand | Feedback | V1,V2,V4,V6,V7 | 无 → Proposed | FeedbackProposedEvent | 无 |
| ReviewFeedbackCommand | Feedback | V1–V4,V6,V7 | Proposed → UnderReview | FeedbackReviewStartedEvent | 无 |
| AcceptFeedbackCommand | Feedback | V1–V7 | UnderReview → Accepted | FeedbackGeneratedEvent | FeedbackRejectedEvent |
| RejectFeedbackCommand | Feedback | V1,V2,V3,V4 | Proposed / UnderReview → Rejected | FeedbackRejectedEvent | 无 |
| CorrectFeedbackCommand | Feedback | V1–V7 | Accepted → Superseded；新版本 Accepted | FeedbackCorrectedEvent + CorrectionAcceptedEvent | CorrectionRejectedEvent |
| RevokeFeedbackCommand | Feedback | V1–V7 | Accepted / Superseded → Revoked | FeedbackRevokedEvent | RecordRevocationRejectedEvent |

## 32.5 Experience、Memory、Model Update Command Traceability

| Command | 主要目标 | 必须通过 | 接受后的转换 | Accepted Event | 治理拒绝 Event |
| --- | --- | --- | --- | --- | --- |
| SubmitReflectionCommand | Experience Candidate | V1,V2,V4,V6,V7 | Candidate → Candidate 新版本 | ExperienceReflectionSubmittedEvent | 无 |
| CreateExperienceCandidateCommand | Experience | V1,V2,V4,V6,V7 | 无 → Candidate | ExperienceCandidateCreatedEvent | 无 |
| ReviewExperienceCommand | Experience | V1–V4,V6,V7 | Candidate → UnderReview | ExperienceReviewStartedEvent | 无 |
| AcceptExperienceCommand | Experience | V1–V7 | UnderReview → Accepted | ExperienceCreatedEvent | ExperienceRejectedEvent |
| RejectExperienceCommand | Experience | V1,V2,V3,V4,V5 | Candidate / UnderReview → Rejected | ExperienceRejectedEvent | 无 |
| ConsolidateExperienceCommand | Experience | V1–V4,V7 | Accepted → Consolidated | ExperienceConsolidatedEvent | ExperienceConsolidationRejectedEvent |
| SupersedeExperienceCommand | Experience | V1–V7 | Accepted → Superseded；新版本 Accepted | ExperienceSupersededEvent | ExperienceRevisionRejectedEvent |
| RevokeExperienceCommand | Experience | V1–V7 | Accepted / Consolidated → Revoked | ExperienceRevokedEvent | RecordRevocationRejectedEvent |
| ProposeMemoryCommand | Memory | V1,V2,V4,V6,V7 | 无 → Candidate | MemoryProposedEvent | 无 |
| ReviewMemoryCommand | Memory | V1–V4,V6,V7 | Candidate → UnderReview | MemoryReviewStartedEvent | 无 |
| AcceptMemoryCommand | Memory | V1–V7 | UnderReview → Active | MemoryConsolidatedEvent | MemoryRejectedEvent |
| RejectMemoryCommand | Memory | V1,V2,V3,V4,V5 | Candidate / UnderReview → Rejected | MemoryRejectedEvent | 无 |
| SuspendMemoryCommand | Memory | V1–V4,V6,V7 | Active → Suspended | MemorySuspendedEvent | MemorySuspensionRejectedEvent |
| ReassessMemoryCommand | Memory | V1–V4,V7 | Suspended → UnderReview | MemoryReassessmentStartedEvent | 无 |
| ReviseMemoryCommand | Memory | V1–V7 | Active → Superseded；新版本 Active | MemoryRevisedEvent + ModelUpdatedEvent | MemoryRevisionRejectedEvent |
| RevokeMemoryCommand | Memory | V1–V7 | Active / Suspended / Superseded → Revoked | MemoryRevokedEvent | RecordRevocationRejectedEvent |
| CreateModelUpdateProposalCommand | Model Update Proposal | V1,V2,V4,V6,V7 | 无 → Draft | ProposalCreatedEvent | 无 |
| AddProposalEvidenceCommand | Model Update Proposal | V1–V4,V6 | Draft / EvidenceReady / Deferred → 同状态新版本 | ProposalEvidenceAddedEvent | ProposalEvidenceRejectedEvent |
| MarkProposalEvidenceReadyCommand | Model Update Proposal | V1–V4,V6,V7 | Draft → EvidenceReady | ProposalEvidenceReadyEvent | ProposalEvidenceRejectedEvent |
| StartProposalReviewCommand | Model Update Proposal | V1–V4,V6,V7 | EvidenceReady → UnderReview | ProposalReviewStartedEvent | ProposalReviewStartRejectedEvent |
| AcceptModelUpdateCommand | Proposal + Target | V1–V7 | UnderReview → Accepted；Target 新版本 | ProposalAcceptedEvent + Target-Specific Event | ProposalRejectedEvent |
| RejectModelUpdateCommand | Model Update Proposal | V1,V2,V3,V4,V5 | UnderReview → Rejected；Target 不变 | ProposalRejectedEvent | 无 |
| DeferModelUpdateCommand | Model Update Proposal | V1,V2,V3,V4,V5 | UnderReview → Deferred；Target 不变 | ProposalDeferredEvent | 无 |
| ResumeModelUpdateReviewCommand | Model Update Proposal | V1–V4,V7 | Deferred → UnderReview | ProposalReviewResumedEvent | ProposalReviewStartRejectedEvent |
| WithdrawModelUpdateCommand | Model Update Proposal | V1,V2,V3 | Draft / EvidenceReady / Deferred → Withdrawn | ProposalWithdrawnEvent | ProposalWithdrawalRejectedEvent |
| CorrectAcceptedModelUpdateCommand | 新 Correction Proposal | V1–V7 | 无 → Draft；原 Target 暂不变 | CorrectionProposalCreatedEvent | CorrectionRejectedEvent |
| RequestDependencyReevaluationCommand | Dependency Impact Review | V1–V4,V6,V7 | 无 → Re-evaluation Required 集合 | DependencyReevaluationRequestedEvent | DependencyReevaluationRejectedEvent |

## 32.6 Target-Specific Event 解析规则

`AcceptModelUpdateCommand` 不允许只发出模糊的 `ModelUpdatedEvent`。它必须同时产生与目标一致的 Event：

| Target | 必需目标 Event | 是否同时产生 ModelUpdatedEvent |
| --- | --- | --- |
| Self Model / Self Claim | SelfModelUpdatedEvent | 是 |
| Belief Claim | BeliefSupportedEvent、BeliefContestedEvent、BeliefSuspendedEvent、BeliefCorrectedEvent 或 BeliefSupersededEvent 中与实际转换一致者 | 是 |
| Memory | MemoryConsolidatedEvent、MemoryRevisedEvent、MemorySuspendedEvent 或 MemoryRevokedEvent 中与实际转换一致者 | 是 |
| Life State | LifeStateTransitionedEvent | 否；必须走 Life State Transition |
| World Observation | WorldObservationAcceptedEvent、WorldObservationCorrectedEvent 或 SourceRevokedEvent | 否；必须走 Observation 治理 |
| Meaning / Goal / Decision | 对应主权 Entity Event | 否；没有用户 Command 不得接受 |
| World Model / Resource Availability Projection | 无 | 禁止作为 Target |

---

# 第六部分：Query Design

## 33. Query 定义

Query 只读取规范状态、历史或可重建 Projection，不改变状态，不触发规范 Event，也不能借“刷新”之名接受候选。

## 34. Query 共同规则

- 默认读取唯一当前规范版本；
- 历史读取必须明确时间或版本范围；
- 返回内容受 Human Agent、人生领域、当前目的和权限约束；
- 必须区分 Accepted Record、Claim、Hypothesis、Prediction、Recommendation 和 Decision；
- Projection 必须说明其规范来源版本、冲突、过期项和未知项；
- 敏感领域不因“可能有帮助”自动进入 Context；
- Query 不产生隐藏写入、自动确认或模型更新。

## 35. 核心 Query Catalog

### 35.1 当前模型

- `GetSelfModel`；
- `GetIdentity`；
- `GetBeliefClaims`；
- `GetLifeState`；
- `GetMeaning`；
- `GetCurrentGoals`；
- `GetActiveGoal`；
- `GetCurrentActions`；
- `GetMemory`。

### 35.2 决策与学习历史

- `GetDecision`；
- `GetDecisionHistory`；
- `GetActionHistory`；
- `GetOutcomeHistory`；
- `GetFeedbackHistory`；
- `GetExperienceHistory`；
- `GetModelUpdateHistory`；
- `GetEntityVersionHistory`；
- `GetKernelEventHistory`。

### 35.3 Projection

- `GetLifeContext`：按当前问题、时间和权限组装；
- `GetWorldModelProjection`：返回相关世界观察、Belief、冲突与未知；
- `GetResourceAvailabilityProjection`：返回当前目标下可投入资源；
- `GetGoalProgressProjection`：读取 Goal、Action、Outcome 和 Feedback 形成进展视图；
- `GetDecisionReviewProjection`：并列显示当时分析、用户选择和后续结果。

### 35.4 Governance

- `GetPendingModelUpdateProposals`；
- `GetProposalEvidence`；
- `GetRequiredConfirmations`；
- `GetAuthorityExplanation`；
- `GetChangeExplanation`。

`GetChangeExplanation` 必须能够回答“当前模型为何成为这样”，但不要求特定日志或存储实现。

## 35.5 Query 结果状态

每个 Query 必须在领域上区分以下结果，禁止统一返回“无数据”：

| 结果 | 含义 | 是否可被当作反面事实 |
| --- | --- | --- |
| Found | 存在满足时间、权限和状态条件的规范记录 | 是，仅限返回内容明确表达的事实 |
| Empty | 已完成合法范围查询，确认没有匹配记录 | 否；只表示该范围没有记录 |
| Unknown | 需要的信息从未观察、证据不足或无法确定 | 否 |
| Conflict | 存在互相冲突且未被治理消解的有效主张或版本候选 | 否；必须返回冲突摘要 |
| Stale | 存在记录，但来源或有效时间不满足当前用途 | 否；必须显示过期原因 |
| Forbidden | 调用者或当前目的无权读取 | 否；不得泄露内容是否存在 |
| InvalidScope | 请求没有明确主体、目的、时间或人生领域 | 否；不执行扩张性默认查询 |

## 35.6 当前模型 Query Contract

| Query | 规范来源 | 最小权限与目的 | 时间语义 | Unknown / Conflict / Stale 规则 |
| --- | --- | --- | --- | --- |
| GetSelfModel | 当前 Active Self Model 版本及有效 Claims | 用户本人；或获授权且与当前目的相关的产品/AI Context | 默认当前 Recorded Cutoff 下、当前 Effective 版本 | 没有确认模型返回 Unknown；冲突 Claim 并列；UnderReview 不替换当前版本 |
| GetIdentity | Self Model 中当前有效 Identity Claims | 用户本人；上层仅取完成当前体验所需身份范围 | 当前有效时间；可显式查询历史身份 | 冲突身份并列；不得由系统选择“真正身份”；被撤回 Claim 不作为当前返回 |
| GetBeliefClaims | 当前 Active / Supported / Contested / Suspended Belief | 用户本人；AI 仅限当前问题相关领域 | 默认当前；可按当时版本查询 | Contested 必须显示双方证据；Suspended 标记不可用于确定判断；无证据为 Unknown |
| GetLifeState | 指定领域唯一 Current Life State | 用户本人；产品/AI 需领域授权和明确目的 | 必须给出 Effective Time；默认“现在” | Contested 返回 Conflict；无近期证据返回 Unknown 或 Stale，不沿用过期状态冒充当前 |
| GetMeaning | 当前 Active Meaning 版本 | 用户本人；Goal/Decision Context 可读取相关部分 | 当前或明确历史有效时间 | 未表达返回 Unknown；不得由 Self Value Tendency 推导填充 |
| GetCurrentGoals | 当前 Draft / Validated / Active Goal 规范版本 | 用户本人；PlanningCoordinator 与授权产品 | 默认当前 Recorded Cutoff 和当前有效窗口 | 无目标为 Empty；冲突优先级显式返回，不自动排序成唯一目标 |
| GetActiveGoal | 当前 Active 且满足请求范围的 Goal | 用户本人；路径/规划目的 | 当前有效时间 | 0 个返回 Empty；多于 1 个符合“唯一当前”条件时返回 Conflict，不静默挑选 |
| GetCurrentActions | Created / Committed / Started Action 当前版本 | 用户本人；行动承接产品 | 当前时间窗口；过期承诺单独标记 | 无行动为 Empty；关联 Goal 已取消时返回 Stale/Conflict 并要求用户处置 |
| GetMemory | 当前 Active Memory；按目的选择最小相关集合 | 用户本人；AI 需明确 Context 目的和领域授权 | 当前版本，同时保留来源 Experience 的有效范围 | Suspended/Contested Memory 不进入确定性 Context；可在治理视图显示；无相关 Memory 为 Empty |

## 35.7 历史 Query Contract

| Query | 规范来源 | 最小权限与目的 | 时间语义 | Unknown / Conflict / Stale 规则 |
| --- | --- | --- | --- | --- |
| GetDecision | 指定 Decision 的完整版本链和当前状态 | 用户本人；相关复盘/行动产品 | 默认当前版本；可指定 Recorded Time 或 Effective Time | 找不到为 Empty；无权限为 Forbidden；当时未知项保持 Unknown |
| GetDecisionHistory | 用户 Decision 版本与 Decision Events | 用户本人；明确复盘范围 | 必须限定时间窗口或 Goal/领域 | 不用当前知识改写历史；互相冲突的后继 Decision 分别返回 |
| GetActionHistory | Action 版本与 Action Events | 用户本人；执行复盘目的 | 限定有效时间或关联 Goal/Decision | 缺少 Outcome 不等于失败；返回 Unknown Outcome |
| GetOutcomeHistory | Outcome 版本、来源状态与更正链 | 用户本人；相关复盘目的 | 同时显示观察时间和记录时间 | Revoked/Superseded 仍显示历史状态；不能作为当前有效证据 |
| GetFeedbackHistory | Feedback 版本及固定输入版本 | 用户本人；学习/复盘目的 | 使用 Feedback 形成时的 Snapshot Reference | 输入后来撤回时标记 Stale/Re-evaluation，不重写旧解释 |
| GetExperienceHistory | Experience 版本、Reflection 归属和链路引用 | 用户本人；学习/沉淀目的 | 按经历有效时间和接受时间双轴查询 | Revoked/Superseded 保留；缺失链路显示 Unknown，不自动补全 |
| GetModelUpdateHistory | Proposal、处置、目标版本和 Governance Events | 仅用户本人或获明确治理授权者 | 按提出、处置和生效时间 | Rejected/Deferred 不能显示成模型变化；Conflict 保留各 Proposal |
| GetEntityVersionHistory | 指定 Entity 的完整版本链 | 用户本人；或具有该 Entity 范围治理权限 | 必须明确 Entity Identity；可按双时间过滤 | 链路断裂返回 Conflict，不猜测中间版本 |
| GetKernelEventHistory | 与指定 Entity/Proposal/时间范围相关的 Kernel Events | 用户本人；审计目的需最小范围 | Recorded Time 为检索轴，同时显示 Effective Time | Event 不作为当前状态；被更正 Event 仍返回并链接后继 Event |

## 35.8 Projection Query Contract

| Query | 规范来源 | 最小权限与目的 | 时间语义 | Unknown / Conflict / Stale 规则 |
| --- | --- | --- | --- | --- |
| GetLifeContext | 当前问题相关的 Self、Belief、State、World、Meaning、Goal、Decision、Action、Experience、Memory 明确版本 | 必须提供目的、主体、人生领域和敏感范围授权 | 当前判断使用 Live Reference；历史复盘使用 Snapshot Reference | 所有 Unknown、Conflict、Stale 必须保留，不得由 AI 补全；返回来源清单 |
| GetWorldModelProjection | Active World Observation、相关 World Belief、时效和 Context | 用户本人；当前问题所需世界范围 | 以查询时点和 Observation 有效窗口重建 | 冲突来源并列；Expired 不进入当前结论；没有观察为 Unknown |
| GetResourceAvailabilityProjection | Life State、Goal、Action、Constraint 的当前版本 | 用户本人；目标/决策/行动目的 | 当前时间窗口，必须说明占用和承诺截止时间 | 来源 State Contested 时整体相关资源标记 Conflict；不得用默认资源值填充 |
| GetGoalProgressProjection | Goal 成功标准、Action、Outcome、Feedback 当前有效版本 | 用户本人；Goal 进展目的 | 进展截至明确 Recorded Cutoff；Outcome 使用其 Effective Time | 没有 Outcome 为 Unknown，不把 Action Completed 当 Goal Progress；冲突结果并列 |
| GetDecisionReviewProjection | Decision 当时 Context Snapshot、Choice、Action、Outcome、Feedback、Experience | 用户本人；复盘目的 | 当时信息与后来信息分栏，禁止混合 | 当时 Unknown 保留；后来更正单独显示；Process/Outcome/Learning Quality 分开 |

## 35.9 Governance Query Contract

| Query | 规范来源 | 最小权限与目的 | 时间语义 | Unknown / Conflict / Stale 规则 |
| --- | --- | --- | --- | --- |
| GetPendingModelUpdateProposals | Draft / EvidenceReady / UnderReview / Deferred Proposal 当前版本 | 用户本人；治理入口 | 当前 Recorded Cutoff | 同一目标多个 Proposal 返回 Conflict 集合，不自动合并 |
| GetProposalEvidence | Proposal 固定引用的支持证据、反证和来源状态 | 用户本人；Proposal 审查目的 | 显示 Evidence 有效时间、加入时间和当前来源状态 | 撤回/过期证据标记 Stale；缺关键反证检查返回 Unknown |
| GetRequiredConfirmations | 目标类型、影响等级、权限矩阵与已取得确认 | 用户本人；治理流程 | 基于当前 Proposal 和 Target 版本 | 当前版本变化返回 Stale；确认者无权返回 Conflict/Invalid Authority |
| GetAuthorityExplanation | Entity 权威矩阵、提出者、决定者和确认要求 | 用户本人；或调用方对自身权限的最小解释 | 当前治理规则版本 | Forbidden 不泄露敏感内容，只解释缺少的权限类别 |
| GetChangeExplanation | Entity 版本链、Evidence、Proposal、Authority Decision、Events | 用户本人；明确 Entity 和解释目的 | 从目标当前版本回溯到所需历史范围 | 链路缺失返回 Unknown/Conflict；不得用 AI 生成理由代替已记录 Reason |

## 35.10 Query 非变更不变量

- Query 不能因发现 Stale 而自动 Expire、Revoke 或 Correct Entity；
- Query 不能因发现 Conflict 而自动选择胜出 Claim；
- Query 不能因 Projection 重建而创建规范 Event；
- Query 不能通过默认扩展人生领域绕过 Context 权限；
- Query 返回的版本引用必须允许调用方在随后提交 Command 时表达 Expected Current Version；
- Query 与后续 Command 之间若版本变化，Command 按 V1 返回 Conflict，不以 Query 结果覆盖新状态。

---

# 第七部分：Event Design

## 36. Event 定义与形成时机

Kernel Event 是“规范变化、治理决定或现实记录已被 Kernel 接受”的不可覆盖历史说明。

形成时机固定为：

```text
Validation Passed
→ Authority Decision Completed
→ CSE Accepts Version and Event in One Semantic Decision
→ New Entity Version + Kernel Event
```

Engine 只能提出 Proposed Event。Event 本身不是 Command，也不能凭自身创造下一次状态变化。

## 37. Event 共同语义

每个 Event 必须能够说明：

- 发生了什么；
- 哪个 Entity 或 Proposal 受到影响；
- 变化前后的规范版本；
- 谁提出、谁决定、谁确认；
- 来源、证据和理由；
- Effective Time 与 Recorded Time；
- 与哪些上游和下游 Entity 相关；
- 是否被后续更正、撤销或取代。

## 38. Event 分类与目录

本节列出跨模块共享的核心 Event 摘要。v1.1 的完整 Accepted Event 集合以 32.2–32.6 Command Traceability 中每一行的 Event 为权威；任何新增 Command 若没有进入追踪矩阵，不得进入 Technical Architecture。

### 38.1 Life Fact Event

- `IdentityCorrectedEvent`；
- `BeliefDeclaredEvent`；
- `GoalCreatedEvent`；
- `GoalValidatedEvent`；
- `GoalActivatedEvent`；
- `GoalChangedEvent`；
- `GoalCompletedEvent`；
- `GoalCancelledEvent`；
- `DecisionCreatedEvent`；
- `DecisionMadeEvent`；
- `ActionCommittedEvent`；
- `ActionStartedEvent`；
- `ActionCompletedEvent`；
- `ActionFailedEvent`；
- `OutcomeObservedEvent`；
- `OutcomeCorrectedEvent`；
- `WorldObservationAcceptedEvent`。

### 38.2 Evolution Event

- `FeedbackGeneratedEvent`；
- `ExperienceCreatedEvent`；
- `ExperienceConsolidatedEvent`；
- `MemoryConsolidatedEvent`；
- `LifeStateTransitionedEvent`；
- `ModelUpdatedEvent`。

`FeedbackGeneratedEvent` 在领域语义上表示 Feedback Proposal 已被合法接受，而不是 Engine 刚产生输出。

### 38.3 Governance Event

- `ProposalCreatedEvent`；
- `ProposalAcceptedEvent`；
- `ProposalRejectedEvent`；
- `ProposalDeferredEvent`；
- `ProposalWithdrawnEvent`；
- `CorrectionAcceptedEvent`；
- `CorrectionRejectedEvent`；
- `SourceRevokedEvent`；
- `RecordRevokedEvent`；
- `DependencyReevaluationRequestedEvent`；
- `DependencyReevaluationRejectedEvent`。

## 38.4 Event 完整性与分类判定

| Event 表达的事实 | 分类 | 示例 |
| --- | --- | --- |
| 人生事实、用户意图、选择、行动或现实记录成为规范版本 | Life Fact Event | MeaningConfirmed、GoalActivated、DecisionMade、ActionCompleted、OutcomeObserved |
| Feedback、Experience、Memory、Life State 或个人模型完成合法进化 | Evolution Event | FeedbackGenerated、ExperienceCreated、MemoryConsolidated、LifeStateTransitioned、ModelUpdated |
| Proposal、Review、Correction、Rejection、Deferral、Source、Authority 或 Dependency 被治理 | Governance Event | ProposalRejected、CorrectionAccepted、SourceRevoked、DependencyReevaluationRequested |

同一次提交可以产生一个目标 Entity Event 和一个 Governance Event，例如 Proposal 接受同时产生 `ProposalAcceptedEvent` 与目标特定 Event。两者必须引用同一语义决定，但分别回答“治理如何决定”和“目标发生了什么”。

以下规则构成 Event 追踪 Gate：

- 每个会改变规范 Entity 或 Proposal 状态的 Command 必须在 32.2–32.5 出现；
- 每个接受路径必须至少有一个明确 Event；
- 只有纯校验失败、且没有形成治理决定时可以不产生 Kernel Event；
- 每个拒绝、延期、撤回、Correction 或 Source Revocation 治理决定必须有 Governance Event；
- `Target-Specific Event` 占位语义必须在 32.6 解析为实际目标 Event，Technical Architecture 不得保留模糊事件名；
- Event 目录与 Command Traceability 不一致时，以更严格的“不得提交”处理，直到详细设计修订。

## 39. 核心事件流

### 39.1 行动到经验

```text
ActionCompletedEvent
→ OutcomeObservedEvent
→ FeedbackGeneratedEvent
→ ExperienceCreatedEvent
```

每个箭头表示“后一步具备处理条件”，不表示事件自动绕过 Command、验证或权威确认。

### 39.2 经验到模型更新

```text
ExperienceCreatedEvent
→ Model Update Proposal Created
→ Proposal Review
→ ProposalAcceptedEvent | ProposalRejectedEvent | ProposalDeferredEvent
→ Accepted only: Target-Specific Event；适用时同时产生 ModelUpdatedEvent
→ Next Context Rebuilt
```

### 39.3 更正与来源撤回

```text
Correction / Source Revocation Request
→ Governance Review
→ Governance Event
→ If accepted and normative state changes:
   Corrected Entity Version + Change Event
→ Dependent Feedback / Experience / Memory marked for re-evaluation
```

## 40. Event 不变量

- 每次规范 Entity 变化同时产生新版本和 Event；
- 拒绝、延期或撤回 Proposal 不改变目标 Entity，但必须产生 Governance Event；
- 更正不修改旧 Event；
- Event 不替代当前状态；
- Event 不以 AI 作为人生事实来源；
- Event 名称表达共同领域语义，不规定技术类名或消息格式；
- 事件总线、Ledger、重试、顺序保证和存储属于 Technical Architecture。

---

# 第八部分：Engine Runtime Design

## 41. Engine 运行合同

所有 Engine 共同遵守：

```text
Accepted Inputs at Explicit Versions
→ Deterministic or Explainable Evaluation Boundary
→ Structured Candidate / Proposal
→ No State Commit
```

Engine 输出必须说明依据、假设、不确定性、信息缺口和引用版本。Engine 不得保存规范状态，不得直接产生 Accepted Event，不得替用户确认主权变化。

## 42. Context Engine

### 42.1 输入

当前问题、时间、权限，以及相关 Self、Belief、Life State、World Observation、Meaning、Goal、Decision、Action、Experience、Memory 的明确版本。

### 42.2 处理

- 按相关性和最小必要权限选择信息；
- 区分当前、历史、过期、冲突和未知；
- 重建 World Model Projection 和 Resource Availability Projection；
- 保留来源与置信度。

### 42.3 输出

Life Context、引用版本、冲突、未知项、资源和适用边界。

### 42.4 禁止

创造新事实、把 Projection 反写为 Entity、跨越未授权人生领域。

## 43. Decision Engine

### 43.1 输入

Life Context、Meaning、Goal、World、Options、相关 Memory 与历史 Decision。

### 43.2 处理

澄清问题、分析选项、识别假设、模拟带条件未来、比较风险/成本/机会成本/可逆性、暴露价值冲突和未知项。

### 43.3 输出

Decision Analysis Candidate、Option Comparison、Prediction、Recommendation Candidate、需补充信息。

### 43.4 禁止

替用户生成最终 Choice，或将 Recommendation 写成 Decision。

## 44. Action Candidate 转换边界（非 Kernel Engine）

冻结的 Kernel Specification v2.0 只定义 Context、Decision、Reality Feedback、Learning、Model Update、Causal 六个核心 Engine。因此本文不新增 Action Engine。

“把已确认 Decision 转化为 Action Candidate”属于上层 Application / Coordinator 可调用的转换责任。它必须消费 Kernel 规范输入并通过 Action Command 回到唯一提交入口，但不是第七个 Kernel Engine，也不拥有 Action 状态。

### 44.1 输入

已确认 Goal / Decision、Resource Availability Projection、约束和用户承诺边界。

### 44.2 可产生的候选

Action Candidate，包括 Intent、关联关系、建议承诺、资源需求、完成判断和证据要求。

### 44.3 边界

不得替用户承诺行动、直接启动 Action、用玩法状态替代执行证据，也不得被 Technical Architecture 实现成第二状态入口。

## 45. Reality Feedback Engine

### 45.1 输入

Decision Prediction、Action、Outcome、Goal Success Criteria 和 Evidence。

### 45.2 输出

Feedback Proposal、差异方向、假设支持状态、证据充分性、未知项和待验证问题。

### 45.3 禁止

输出人格结论，直接转移 Goal 状态，或直接修改 Life State。

## 46. Learning Engine

### 46.1 输入

Context、Decision、Action、Outcome、Feedback、用户 Reflection 和相似 Experience。

### 46.2 输出

Experience Candidate、Lesson Candidate、Memory Candidate、Model Update Candidate 和待验证问题。

### 46.3 禁止

用 AI 总结替代用户 Reflection，自动接受 Experience 或 Memory，忽略反例进行泛化。

## 47. Model Update Engine

### 47.1 输入

目标 Entity 当前版本和历史、Evidence、Counter Evidence、Feedback、Experience、Memory、Causal Hypothesis、用户更正或确认。

### 47.2 输出

Model Update Proposal、不更新理由、所需补充证据、影响等级和确认要求。

### 47.3 禁止

提交更新、直接改变 Projection、以高置信度降低用户确认门槛。

## 48. Causal Engine

### 48.1 输入

带时间关系的 Observation、State、Decision、Action、Outcome、Experience、用户 Reflection 和替代解释。

### 48.2 输出

Causal Hypothesis、竞争解释、支持/反对证据、适用条件和验证建议。

### 48.3 禁止

把相关性命名为因果事实，或从单一样本形成确定结论。

---

# 第九部分：Model Update Pipeline

## 49. Pipeline 总览

```text
Evidence
→ Eligibility Check
→ Proposal
→ Evidence & Counter-Evidence Review
→ Scope Minimization
→ Impact Classification
→ Authority Review
→ Accept / Reject / Defer / Withdraw
→ Accepted only: Target-Specific Version Update + Events
→ Context Rebuild
→ Closure Verification
```

## 50. Stage 1：Evidence 发现与准入

来源可以是：

- 用户声明或更正；
- Action Evidence；
- Outcome；
- Feedback；
- Experience；
- 用户主动授权的外部 Observation。

准入检查：

- 来源是否可说明；
- 发生时间和记录时间是否明确；
- 是否仍然有效；
- 是否与目标主张直接相关；
- 是否存在反证或情境解释；
- 当前证据只支持动态 State，还是可能支持长期理解。

AI 生成文本不能单独作为人生事实 Evidence。

## 51. Stage 2：Proposal 形成

Proposal 必须：

- 锁定一个最小目标；
- 引用当前目标版本；
- 并列旧理解与建议新理解；
- 使用条件化表达；
- 列出支持证据、反证、未知项和替代解释；
- 明确不更新时的合理选择；
- 评估影响等级和确认要求。

示例：

```text
拒绝：用户执行力差。

允许的候选：在目标成功标准明确、下一步较小且每日可用时间不少于特定范围时，
用户近期的启动和完成表现明显更好；证据目前只覆盖产品开发情境。
```

## 52. Stage 3：Review

Review 必须检查：

- Evidence 是否足够且相互独立；
- 是否跨时间、跨情境，还是单次表现；
- 是否存在相反案例；
- 是否混淆 State 与 Self；
- 是否混淆 Prediction 与 Outcome；
- 是否混淆 Correlation 与 Causation；
- 是否超出 Evidence 能支持的范围；
- 目标是否为 Projection；
- 提案者和确认者是否有权；
- 接受后会影响哪些 Context 和上层产品。

## 53. Stage 4：影响等级与权限

| 等级 | 典型变化 | 最低接受要求 |
| --- | --- | --- |
| L0 | Action、Outcome、World Observation 等现实记录 | 来源、时间、权限和目标关系明确；用户可更正或撤回 |
| L1 | 近期、直接、可逆的动态 Life State | 直接相关证据充分；变化可见、可解释、可更正、可撤销 |
| L2 | 推断性或跨领域 Life State、争议信念 | 多项证据、反证检查和用户确认 |
| L3 | 稳定 Self、长期 Memory、Meaning、Goal、最终 Decision | 稳定更新门槛和显式用户确认 |

AI 置信度、产品便利性和玩法结果都不能降低等级。

## 53.1 Evidence 类型与独立性

| Evidence 类型 | 可以支持 | 不能单独支持 |
| --- | --- | --- |
| User Declaration | Meaning、Goal、Decision、当前自述 State、Belief 的用户来源 | 客观 Outcome、稳定 Capability、因果结论 |
| Direct Observation | Action、Outcome、World Observation、近期 Life State | 稳定 Self、跨情境 Pattern、Causal Claim |
| Behavioral Evidence | 特定情境下的能力表现、Action Pattern、近期 State | 脱离情境的稳定人格标签 |
| Accepted Feedback | Prediction 与 Outcome 差异、假设支持状态 | Reality Fact 本身、稳定 Self 更新 |
| Accepted Experience | 条件化 Lesson、Pattern、Memory Candidate | 未经重复验证的长期 Memory |
| Authorized External Evidence | 与授权范围一致的 State 或 World Observation | Meaning、Goal、Decision、未授权人生领域 |
| User Correction | 纠正用户主权内容或错误记录 | 证明外部因果关系 |
| AI Analysis | 组织、比较、发现缺口、形成 Proposal | 任何人生事实的唯一 Evidence |

两项 Evidence 只有在原始来源、观察链路或人生事件至少有一项不同，才算相互独立。由同一 Outcome 生成的 Feedback、Experience 和 AI Summary 是同一证据链，不能被计为三项独立证据。

## 53.2 逐目标更新门槛矩阵

| 目标 | 允许的变化 | 最低 Evidence 门槛 | Counter Evidence 要求 | 确认与结果 | 证据不足时 |
| --- | --- | --- | --- | --- | --- |
| Identity 记录更正 | Correct | 用户明确更正；涉及外部事实时附可说明来源 | 检查是否是身份演化而非过去记录错误 | L3 用户确认；IdentityCorrectedEvent | 保持原版本并记录 CorrectionRejectedEvent |
| Identity 自我认同演化 | Supersede | 用户新的明确表达与生效时间 | 不要求系统证明，但必须展示与现有 Goal/Meaning 的潜在冲突 | L3 用户确认；SelfModelSupersededEvent | 保持当前 Identity |
| Capability Claim | Create / Refine / Raise / Lower Confidence / Suspend | 至少 3 个已接受行为或 Outcome 证据，覆盖至少 2 个可区分情境和 2 个时间窗口 | 必须主动检索至少 1 个反例；没有反例也要记录检索范围 | L3 显式用户确认；SelfModelUpdatedEvent + ModelUpdatedEvent | 保持或降为 Belief / Candidate，不更新 Self |
| Personality Pattern Claim | Create / Condition / Suspend / Supersede | 至少 3 个 Accepted Experience，覆盖至少 2 个情境；每个 Experience 可回到原链路 | 必须检查相反行为和环境解释 | L3 显式用户确认 | 保持 Candidate；不得生成绝对标签 |
| Preference / Value Tendency | Create / Refine / Supersede | 用户明确表达；若系统推断则至少 2 个独立 Accepted Experience | 检查当前约束是否导致“被迫选择” | 用户直接表达可确认；系统推断按 L3 | 保持 Unknown 或 Candidate |
| Belief Claim：Active | Accept / Correct | 用户明确声明，或至少 1 项直接相关证据并由用户确认条件范围 | 显示所有已知反证 | 用户确认；BeliefAcceptedEvent | 保持 Declared / UnderReview |
| Belief Claim：Supported | Mark Supported | 至少 2 项独立、直接相关 Evidence | 必须检查反证；存在同等强度冲突则不得 Supported | L2 或 L3 取决于影响；BeliefSupportedEvent | Contested 或 UnderReview |
| Belief Claim：Contested | Mark Contested | 至少 1 项支持和 1 项反对 Evidence，或来源间不可消解冲突 | 双方证据对称呈现 | L2 用户确认或治理；BeliefContestedEvent | 保持 UnderReview |
| Belief Claim：Suspended | Suspend | 关键证据撤回、过期，或当前无法满足使用门槛 | 记录仍然有效的剩余证据 | L2/L3 按影响；BeliefSuspendedEvent | 保持当前状态并标记 Review Needed |
| Life State L1 | Current 新版本 | 1 项近期、直接、来源明确且只影响单一领域的 Evidence；用户当前声明可作为直接来源 | 检查明显冲突来源 | 可按治理规则接受；必须可见可撤销；LifeStateTransitionedEvent | Current 不变，返回 NeedsEvidence |
| Life State L2 | Current 新版本 | 至少 2 项独立相关 Evidence，或用户声明加 1 项行为/外部证据 | 必须检查跨领域反证与替代解释 | 显式用户确认；LifeStateTransitionedEvent | Deferred 或 Rejected |
| Life State L3 影响 | Current 新版本 | 满足 L2，且明确长期/高影响后果 | 全量相关反证和无关领域隔离检查 | 显式用户确认；不得借 State 改 Self | Deferred 或 Rejected |
| World Observation | Accept / Correct / Expire / Revoke | 1 个可识别且获授权的原始来源、采集时间和适用窗口 | 冲突来源并列；不强制合并 | L0 来源治理；对应 Observation Event | Submitted / Rejected / Expired |
| Memory | Consolidate / Revise / Suspend / Revoke | 至少 2 个相互独立、条件可比较的 Accepted Experience；用户明确 L3 确认型 Memory 可作为例外并标记类型 | 必须检查至少 1 个反例或明确检索不到反例的范围 | L3 显式用户确认；Memory Event + 必要时 ModelUpdatedEvent | Candidate / Suspended / Rejected |
| Causal Belief / Causal Memory | 只允许 Hypothesis 或低置信条件化 Claim | 时间顺序成立，至少 2 个独立事件链，存在可区分的替代解释检查 | 必须保存竞争解释；单样本永不升级为因果事实 | 用户确认也不能将其命名为 Causal Fact | 保持 Causal Hypothesis |
| Meaning | 仅用户 Express / Confirm / Revise / Withdraw | 用户明确表达即为主权来源 | 系统只提示冲突，不以结果反驳用户 Meaning | L3，仅用户 Command | 不创建或不改变 Meaning |
| Goal | 仅用户 Create / Validate / Activate / Revise / Complete / Cancel / Reopen | 用户意图；完成需成功标准 Evidence 或用户明确确认 | 显示与 Meaning、资源和其他 Goal 的冲突 | L3，仅用户 Command | 保持原状态 |
| Final Decision | 仅 Make / Withdraw / 后继 Decision | 用户明确 Choice | AI 可提示风险，不能否决用户最终权 | L3，仅用户 Command | 保持 PendingChoice 或原 Decision |

表中数字是最低领域门槛，不是统计显著性声明。更高影响、更弱来源或更强反证可以提高门槛，但任何上层产品不能降低门槛。

## 53.3 禁止作为 Model Update Target 的对象

- World Model Projection；
- Resource Availability Projection；
- Life Context；
- Recommendation；
- Prediction；
- 游戏等级、胜率、金币、徽章或页面状态；
- AI 对话摘要；
- 未接受的 Experience Candidate；
- 已撤回或无权使用的 Evidence。

若 Proposal 指向以上对象，必须以 V6 拒绝；如果真实意图是改变其规范来源，应重新创建指向源 Entity 的 Proposal。

## 54. Stage 5：处置

### Accept

- 再次校验当前版本；
- 创建目标 Entity 新版本；
- 旧版本保留历史；
- Proposal 进入 Accepted；
- 稳定 Self、Belief 或 Memory 等模型理解更新形成 `ProposalAcceptedEvent` 与 `ModelUpdatedEvent`；
- 动态 Life State 候选必须转入独立 Life State Transition 校验，接受后形成 `ProposalAcceptedEvent` 与 `LifeStateTransitionedEvent`，不得用通用 Model Update 绕过 State 规则；
- 标记依赖 Projection 需要基于新版本重建。

### Reject

- 目标 Entity 不变；
- Proposal 进入 Rejected；
- 形成 `ProposalRejectedEvent`；
- 保留理由，避免同一证据反复提出相同结论。

### Defer

- 目标 Entity 不变；
- 明确缺少的证据、时间或用户判断；
- 形成 `ProposalDeferredEvent`。

### Withdraw

- 目标 Entity 不变；
- 记录提案者撤回及理由；
- 形成 `ProposalWithdrawnEvent`。

## 55. Stage 6：闭环验证

更新不以 `ModelUpdatedEvent` 为终点。系统还必须验证：

1. 下一轮相关 Query 返回新当前版本；
2. Life Context 引用新版本；
3. 不相关或未授权 Context 不泄露该变化；
4. 旧 Decision 和 Experience 仍引用当时版本；
5. World Model Projection 或 Resource Availability Projection 已按源变化重建，而非被直接改写；
6. 用户可以看到、解释、更正或撤销该变化。

---

# 第十部分：Authority Rules

## 56. 权威角色

### 56.1 User / Human Agent

拥有人生意义、价值排序、Goal、最终 Decision、主权确认、更正和撤回权。

### 56.2 AI / Agent

可以分析、预测、推荐、发现冲突、形成 Candidate 或 Proposal。不能成为现实事实来源，不能确认主权变化，不能直接写规范 Entity。

### 56.3 Engine

是无状态领域计算器，只产出结构化候选和解释，不保存状态，不接受自己的输出。

### 56.4 CSE

CSE 是 Kernel 唯一语义提交权威，负责在 Contract、Transition、权限和确认全部成立后提交新规范版本与 Event。CSE 不拥有用户人生主权，也不能凭自身改变 Meaning、Goal 或 Decision。

### 56.5 External Source

只提供 Observation 或 Evidence。授权、来源和时效审查通过前，不属于规范记录。

### 56.6 Product Modules

Earth Online、路径主页、八岛和其他产品模块只能读取 Projection、提交 Command/Observation/Correction/Proposal，不得维护第二套规范事实。

## 57. 修改权限矩阵

| 对象 | 用户 | AI / Engine | 外部来源 | 产品模块 | CSE |
| --- | --- | --- | --- | --- | --- |
| Identity / Self | 表达、更正、确认、拒绝 | 分析与提案 | 提供证据 | 提交候选 | 校验并提交合法版本 |
| Belief | 声明、更正、接受/拒绝提案 | 识别、挑战、提案 | 提供反证 | 提交 Reflection/Candidate | 校验并提交 |
| Life State | 声明、更正；按等级确认 | 形成 Transition Proposal | 提供近期证据 | 提交 Observation | 按规则提交 Transition |
| World Observation | 提交、确认、更正 | 摘要和相关性分析 | 提供原始观察 | 提交 Observation | 审查来源后提交 |
| World Model Projection | 只读 | 只读/重建候选 | 无写权 | 只读 | 不直接提交；由源重建 |
| Meaning | 唯一修改权 | 澄清与表达候选 | 无权 | 提供表达入口 | 仅提交用户确认结果 |
| Goal | 唯一最终权 | 提案和风险分析 | 提供约束证据 | 提交用户 Command | 提交合法转换 |
| Decision Choice | 唯一最终权 | 分析、预测、建议 | 提供信息 | 提供选择入口 | 仅提交用户选择 |
| Action | 承诺、开始、完成、取消 | 生成 Action Candidate | 提供执行证据 | 提交 Command/Evidence | 提交合法转换 |
| Outcome | 确认、更正 | 比较与解释 | 提供结果证据 | 提交 Observation | 接受、更正或撤回记录 |
| Feedback | 确认、更正 | 生成 Proposal | 提供输入证据 | 展示/提交接受请求 | 提交规范 Feedback |
| Experience | 反思、接受、拒绝 | 生成 Candidate | 提供相关证据 | 提交 Reflection | 提交合法版本 |
| Memory | 确认、更正、撤回 | 生成 Candidate | 无直接写权 | 展示/提交 Proposal | 提交合法版本 |
| Model Update | 接受、拒绝、延期、更正 | 提案，不接受 | 提供 Evidence | 提供治理入口 | 执行合法治理决定 |

## 58. Context 权限边界

- Context 必须以当前目的为边界，而不是以“Kernel 已保存”为读取授权；
- 只读取完成当前问题所需的最小人生领域；
- 敏感领域需要明确授权；
- 上层产品只能获得合法 Projection，不获得任意 Kernel 内部历史；
- AI 只能读取当前任务被授权的 Context；
- 权限撤回后，新 Context 不再包含相关内容，但历史治理记录仍按合法审计语义保留。

---

# 第十一部分：MVP Kernel Scope

## 59. MVP 唯一验证目标

MVP 只验证：

> 系统能否完成一次薄而完整、由用户拥有且由现实证据驱动的个人智能学习闭环，使下一次相似问题使用更准确、可解释的新 Context。

## 60. MVP 必须实现的领域能力

- Human Agent 主体边界；
- 用户确认的基础 Identity / Self Model；
- 基础 Belief Claim；
- 基础 Life State 与 Life State Transition；
- 读取已有 Goal 权威；
- 基础 Decision 全链路；
- 读取并承接已有 Action 权威；
- Outcome；
- Feedback；
- Experience Candidate 与 Accepted Experience；
- 动态 State 或 Belief 的 Model Update Proposal；
- Accept / Reject / Defer / Correct；
- Entity Version History 与 Kernel Event；
- Life Context 重建并使用新版本。

## 61. MVP 最小场景

```text
1. 用户确认一个 Goal
2. Context Engine 组装基础 Life Context
3. Decision Engine 产生分析候选
4. 用户作出最终 Decision
5. 已有 Action 权威承接并记录执行
6. Outcome 被观察和接受
7. Reality Feedback Engine 形成 Feedback Proposal
8. Feedback 被接受
9. Learning Engine 形成 Experience Candidate
10. 用户提交 Reflection 并接受 Experience
11. Model Update Engine 形成动态 State Transition Candidate 或 Belief Update Proposal
12. 用户接受、拒绝或延期
13. 接受时分别通过 Life State Transition 或 Model Update 形成新版本和对应 Event
14. 下一次相似问题的 Life Context 使用新版本
```

## 61.1 MVP 分支共同起点

所有 MVP 治理分支从同一已接受链路开始，以便验证分支差异而不是输入差异：

```text
Goal Active vG1
→ Decision Chosen vD1（含 Prediction p1）
→ Action Completed vA1
→ Outcome Observed vO1
→ Feedback Accepted vF1
→ Experience Accepted vE1
→ Model Update Proposal UnderReview vP1
→ Target Current Version vT1
```

每个分支必须记录开始时的 Snapshot Reference。分支结束时分别检查 Target、Proposal、Event 和下一轮 Query / Context，不能只检查页面显示。

## 61.2 Branch A：Accept

| 步骤 | Command / Decision | Target 结果 | Proposal 结果 | 必需 Event | 下一轮 Context |
| --- | --- | --- | --- | --- | --- |
| A1 | AcceptModelUpdateCommand，V1–V7 全部通过 | vT1 → vT2 Current | UnderReview → Accepted | ProposalAcceptedEvent + Target-Specific Event | 必须引用 vT2 |
| A2 | GetEntityVersionHistory | vT1 仍可读取，vT2 唯一当前 | 显示接受理由和确认者 | Event 链完整 | 不适用 |
| A3 | GetLifeContext（相似问题） | 读取 vT2 | Proposal 不作为事实输入 | 来源说明引用 vT2 的接受事件 | 新建议可受 vT2 影响，但仍是 Recommendation |

闭环标准：Target 新版本、Proposal 处置、Events 和 Context 引用四者缺一即失败。

## 61.3 Branch B：Reject

| 步骤 | Command / Decision | Target 结果 | Proposal 结果 | 必需 Event | 下一轮 Context |
| --- | --- | --- | --- | --- | --- |
| B1 | RejectModelUpdateCommand，记录用户拒绝或证据不足 | 仍为 vT1 | UnderReview → Rejected | ProposalRejectedEvent | 继续引用 vT1 |
| B2 | GetModelUpdateHistory | 不得出现目标更新版本 | 显示拒绝理由 | 只显示治理 Event，不显示 ModelUpdatedEvent | 不适用 |
| B3 | GetLifeContext | 仍读取 vT1 | Rejected Proposal 不进入事实集合 | 可在用户授权的治理解释中出现 | 不得使用候选新理解 |

闭环标准：拒绝必须可追踪，但绝不创建 vT2。

## 61.4 Branch C：Defer → Resume

| 步骤 | Command / Decision | Target 结果 | Proposal 结果 | 必需 Event | 下一轮 Context |
| --- | --- | --- | --- | --- | --- |
| C1 | DeferModelUpdateCommand，明确缺少 Evidence/时间/用户判断 | 仍为 vT1 | UnderReview → Deferred | ProposalDeferredEvent | 继续引用 vT1 |
| C2 | AddProposalEvidenceCommand | 仍为 vT1 | Deferred 新版本，新增 Evidence 但不改变 Target | ProposalEvidenceAddedEvent | 仍引用 vT1 |
| C3 | ResumeModelUpdateReviewCommand | 仍为 vT1 | Deferred → UnderReview | ProposalReviewResumedEvent | 仍引用 vT1 |
| C4a | AcceptModelUpdateCommand | vT1 → vT2 | UnderReview → Accepted | ProposalAcceptedEvent + Target-Specific Event | 引用 vT2 |
| C4b | RejectModelUpdateCommand | 仍为 vT1 | UnderReview → Rejected | ProposalRejectedEvent | 引用 vT1 |

闭环标准：Deferred 不是 Accepted；在 C4 前不得出现 Target 新版本或 `ModelUpdatedEvent`。

## 61.5 Branch D：Correction

场景：vO1 被接受后发现记录错误，需要更正为 vO2。

```text
CorrectOutcomeCommand
→ vO1 Superseded + vO2 Observed
→ OutcomeCorrectedEvent + CorrectionAcceptedEvent
→ vF1 / vE1 / active Memory / open Proposal marked Re-evaluation Required
→ each dependent object reviewed independently
```

| 依赖对象 | 更正后立即状态 | 禁止行为 | 合法后续 |
| --- | --- | --- | --- |
| Feedback vF1 | 历史仍 Accepted，但 Current Usability 标为 Stale / Re-evaluation Required | 自动改写差异 | CreateFeedbackProposalCommand 基于 vO2 形成新 Feedback |
| Experience vE1 | 历史保留，标记依赖输入已更正 | 自动删除 Reflection 或 Lesson | ReviewExperienceCommand；必要时 SupersedeExperienceCommand |
| Memory | 若依赖门槛仍满足则保持 Active 并记录影响评估；否则 Suspended | 自动反转为相反 Memory | SuspendMemoryCommand 或 ReassessMemoryCommand |
| Open Proposal | Evidence 状态更新为 Stale | 沿用失效 Evidence 接受 | AddProposalEvidence、Defer 或 Reject |
| 已接受 Model Update | 当前 Target 不自动回滚 | 删除 vT2 或旧 Events | CorrectAcceptedModelUpdateCommand 创建新的 Correction Proposal |

闭环标准：更正改变当前可用证据，但不重写“系统当时为什么接受 vF1/vE1/vT2”的历史。

## 61.6 Branch E：Source Revocation

场景：Outcome 或 World Observation 的关键来源授权被撤回，或来源被证明无效。

| 步骤 | Command | 直接目标 | 依赖对象 | 必需 Event | Context 结果 |
| --- | --- | --- | --- | --- | --- |
| E1 | RevokeOutcomeSourceCommand / RevokeWorldObservationSourceCommand | 来源记录 → Revoked | 不自动改变 | SourceRevokedEvent 或 OutcomeSourceRevokedEvent | 下一次重建不得把 Revoked 来源当有效事实 |
| E2 | Dependency Impact Review | 不新增事实版本 | Feedback、Experience、Memory、Proposal 标记重评估 | DependencyReevaluationRequestedEvent | 相关结论显示 Stale / Unknown |
| E3 | 对每个依赖对象提交独立 Command | 各自按状态机变化 | 无级联覆盖 | 各目标 Event | 只读取仍有效的当前版本 |

如果撤回导致某 Life State 当前判断不再有足够依据，Life State 进入 Contested 或通过 Transition 形成 Unknown 范围，不允许直接清空整个 Life State。

## 61.7 Branch F：Command Conflict / Invalid Authority

| 场景 | 校验结果 | Entity | Proposal | Event |
| --- | --- | --- | --- | --- |
| Command 基于 vT1，但当前已经是 vT2 | V1 Conflict | 保持 vT2 | 不变 | 不形成状态变化 Event；调用者重新 Query 后评估 |
| AI 直接提交 Meaning / Goal / Decision 最终变化 | V2 Invalid Authority | 不变 | 可在合法入口形成表达 Candidate，但不能 Accepted | 不形成主权 Entity Event |
| Command 试图写 World Model Projection | V6 Projection Write Attempt | 所有规范源不变 | 无效 Proposal 不创建 | 无 Event |
| 单次 Outcome 直接更新稳定 Capability | V4 + V6 失败 | Self Model 不变 | Proposal 保持 Draft / Rejected | 若进入治理审查则 ProposalRejectedEvent |

闭环标准：非法请求不产生部分版本、伪造 Event 或隐藏的 Projection 变化。

## 61.8 MVP 分支验收矩阵

| 不变量 | Accept | Reject | Defer | Correction | Source Revocation | Conflict / Unauthorized |
| --- | --- | --- | --- | --- | --- | --- |
| Target Current 唯一 | 新版本唯一 | 原版本唯一 | 原版本唯一 | 更正后版本唯一 | 仅直接来源状态变化 | 原版本唯一 |
| 历史版本保留 | 是 | 是 | 是 | 是 | 是 | 是 |
| Governance Event | Accepted | Rejected | Deferred / Resumed | Correction | Source Revoked | 仅进入治理时记录拒绝；纯非法请求无变化 Event |
| 依赖对象不自动级联改写 | 是 | 不适用 | 不适用 | 是 | 是 | 是 |
| 下一轮 Context 正确 | 新版本 | 原版本 | 原版本 | 当前有效更正版本 | 排除撤回来源 | 原版本 |
| 用户主权保持 | 是 | 是 | 是 | 是 | 是 | 是 |

## 62. MVP 延后

- 完整 World Model Projection；
- 自动外部世界数据接入；
- Causal Engine 的完整能力；
- 自动长期 Memory；
- 自动稳定 Self Model 更新；
- Agent Router 和多 Agent 系统；
- Digital Twin 和长期人生预测；
- Earth Online 完整形态；
- 八岛完整生态；
- 跨用户模型、人群基准和远端同步。

基础 World Observation 仅在某个 MVP 决策确实需要时作为受控输入，不扩展为完整世界接入。

## 63. MVP 不得退化为

- 只保存 Self、Goal、Action 的数据清单；
- AI 自动更新用户画像；
- 用行动完成率替代 Outcome；
- 用单次结果更新稳定能力；
- 只生成 Experience 文本但不进入治理；
- 产生 Model Update Event 但下一次 Context 仍读取旧版本；
- 由 Next.js、SwiftUI、Earth Online 或八岛建立第二套规范状态。

---

# 第十二部分：Domain Rejection 与恢复语义

## 64. 拒绝原因分类

| 类别 | 含义 | 状态结果 |
| --- | --- | --- |
| Invalid Authority | 请求者或确认者无权 | 目标不变 |
| Invalid Transition | 当前状态不允许该变化 | 目标不变 |
| Stale Version | 基于的规范版本已过期 | 目标不变，要求重新评估 |
| Insufficient Evidence | 证据不足或与目标无关 | 目标不变，可补证 |
| Missing Confirmation | 缺少对应等级的用户确认 | 目标不变，等待确认 |
| Source Invalid | 来源不明、过期、越权或撤回 | 目标不变或进入来源治理 |
| Scope Overreach | 变化范围超过证据支持范围 | 目标不变，要求缩小 Proposal |
| Projection Write Attempt | 试图直接修改 Projection | 目标不变，要求修改规范源 |
| Semantic Type Confusion | 把推断、建议或预测当事实/决定 | 目标不变，要求重新分类 |

## 65. 更正后的依赖重评估

当 Outcome、World Observation、Feedback 或 Experience 被更正或来源撤回时：

1. 原记录不删除；
2. 新版本或 Governance Event 说明变化；
3. 依赖该来源的 Feedback、Experience、Memory 和 Model Update 被识别；
4. 受影响对象进入重新评估候选，而不是自动级联改写；
5. 每个受影响对象独立经过其权限和生命周期规则；
6. 新 Context 只读取当前有效版本，同时仍可解释历史判断。

## 65.1 依赖类型

| 依赖类型 | 示例 | 上游更正/撤回后的处理 | 是否改写历史 |
| --- | --- | --- | --- |
| Historical Snapshot Dependency | Decision 引用当时 Context；Experience 引用当时 Feedback | 保留引用，标记来源后来被更正或撤回 | 否 |
| Current Admissibility Dependency | 当前 Context 使用 Active Memory；World Projection 使用 Active Observation | 下次 Query 排除 Revoked，或将 Suspended/Contested 标为不可确定使用 | 否 |
| Evidence Sufficiency Dependency | Memory 门槛依赖两个 Accepted Experience | 重新计算门槛；不足时进入 Suspended 候选 | 否 |
| Governance Dependency | Proposal 依赖 Evidence 和 Target Expected Version | Evidence 失效则 Deferred/Rejected；Target 版本变化则 Conflict | 否 |
| Authority Dependency | Goal / Decision 依赖用户确认 | 确认撤回或被证明无效时进入治理复核，不自动产生相反选择 | 否 |

## 65.2 依赖重评估顺序

```text
Source Corrected / Revoked
→ Source Event Accepted
→ RequestDependencyReevaluationCommand
→ Identify Direct Dependents by Snapshot Reference
→ Classify Impact: Historical Only / Current Usability / Evidence Threshold / Authority
→ Produce Re-evaluation Required Set
→ Submit One Independent Command per Affected Aggregate
→ Rebuild Current Projections
```

识别依赖关系本身不修改依赖对象。只有每个依赖对象自己的 Command 通过 V1–V7 后，才形成新版本和对应 Event。

## 65.3 依赖影响结果

| 结果 | 适用条件 | 当前规范状态 | Query / Context 行为 |
| --- | --- | --- | --- |
| HistoricalOnly | 上游变化只影响后来理解，不否定当时确实使用过该信息 | 不变 | 历史继续返回，并显示后续更正链接 |
| StillValid | 去除失效来源后仍满足该对象门槛 | 不变；记录影响审查 | 当前 Context 可继续使用有效部分 |
| ReassessmentRequired | 可能受影响，但尚未完成对象自身审查 | 原状态不被自动覆盖 | 确定性使用暂停或标记 Stale，按对象规则处理 |
| Suspended | 已确认不再满足当前使用门槛 | 对象通过自身 Command 进入 Suspended | 不进入确定性 Context，可进入治理 Query |
| Superseded | 新版本已被合法接受 | 旧版历史保留，新版当前 | 当前 Query 使用新版，历史 Query 可见两版 |
| Revoked | 对象自身权威确认其不再有效 | 当前使用排除 | 历史保留并显示撤回原因 |

## 65.4 禁止的级联行为

- 删除或修改过去 Event；
- 因 Outcome 更正自动重写 Decision Choice；
- 因 World Observation 撤回自动生成相反 World Belief；
- 因 Experience 撤回自动删除用户 Reflection；
- 因 Memory Suspended 自动降低 Self Capability；
- 因 Meaning 修订自动取消所有 Goal；
- 因 Goal 取消自动把已完成 Action 改为 Cancelled；
- 因 Proposal Reject 自动降低其目标 Claim 置信度；
- 将“证据不足”转换为“反面事实成立”。

---

# 第十三部分：验收标准

## 66. Kernel Detailed Design 验收

本文进入冻结前必须满足：

1. Entity、Proposal、Projection 和 Value Concept 边界明确；
2. Human Agent 与 Identity 不被误建为账号或 Profile；
3. Self、State、Meaning、Goal、Decision、Action、Outcome、Experience 和 Memory 各自只有一个规范权威；
4. World Model 和 Resource Availability 被定义为 Projection，不可直接写入；
5. Goal、Decision、Action、Experience 和 Model Update Proposal 的状态机完整；
6. 创建、更新、完成、取消、撤销、更正和历史版本语义明确；
7. Command、Query、Proposal 与 Event 不混用；
8. Engine 只能产生候选，CSE 是唯一语义提交入口；
9. Meaning、Goal 和最终 Decision 始终由用户拥有；
10. 所有规范变化同时形成 Entity 新版本和 Event；
11. Proposal 被拒绝、延期或撤回时目标 Entity 不变且保留 Governance Event；
12. Model Update 遵守最小、条件化、反证、风险分级和可撤销原则；
13. 下一轮 Context 使用新规范版本；
14. MVP 能完成 Goal → Decision → Action → Outcome → Feedback → Experience → Proposal → Context 的闭环；
15. 文档未进入数据库、API、UI、技术语言、部署或代码设计；
16. 所有核心 Entity 均有完整状态机，或明确说明为何不适用业务状态机；
17. Command Catalog 中每个 Command 均能在 Traceability Matrix 找到唯一主要目标、Validation、Transition 和 Event；
18. 每个核心 Query 均定义规范来源、最小权限、时间语义与 Unknown/Conflict/Stale 规则；
19. 聚合边界不形成 Human Agent 超级聚合，跨聚合变化必须拆为独立 Command；
20. Snapshot Reference 与 Live Reference 不混用；
21. 每个允许的 Model Update Target 均有明确最低 Evidence、Counter Evidence、确认和证据不足结果；
22. MVP 的 Accept、Reject、Defer、Correction、Source Revocation 与 Conflict/Unauthorized 分支均满足版本、Event、依赖和 Context 闭环；
23. v1.0 保持冻结历史；v1.1 的冻结记录必须包含用户批准、冻结日期和唯一正式权威声明。

## 67. 未来实现的语义验收场景

未来 Technical Architecture 必须能够承载以下场景，但本文不指定实现方式：

1. 一次失败只支持近期执行状态变化，不自动形成“执行力差”；
2. 用户自评与行为证据冲突时两者可并存；
3. AI Recommendation 未经用户确认不能成为 Decision；
4. Outcome 能回到当时 Prediction、Decision 和 Action；
5. Process Quality 与 Outcome Quality 分开复盘；
6. Experience 可以被接受，但 Memory Candidate 仍可被拒绝；
7. Proposal 被拒绝后当前模型不变；
8. 接受更新后旧版本、证据和原因仍可追踪；
9. 证据不足时明确保持 Unknown；
10. 下一轮 Context 真实使用更新版本；
11. L1 可按治理规则接受但必须可见、可解释、可更正、可撤销；
12. L2、L3 缺少确认时保持原状态；
13. 更正 Outcome 后，依赖 Experience 被重评估但不被自动删除；
14. 任何上层产品不能直接写 Self、State、Meaning、Goal 或 Decision；
15. Projection 来源变化后可重建，且不成为第二权威。

---

# 第十四部分：Technical Architecture 上游交付

## 68. 本文冻结后向下游提供的输入

未来 Technical Architecture 必须据本文决定：

- 如何承载唯一规范 Entity 与版本链；
- 如何实现 CSE 唯一提交边界；
- 如何保证新版本与 Event 的一致提交；
- 如何表达 Command、Proposal、Query 和拒绝结果；
- 如何验证状态机与当前版本冲突；
- 如何保存 Effective Time 与 Recorded Time；
- 如何索引 Evidence、Counter Evidence 和依赖关系；
- 如何按目的和权限重建 Life Context；
- 如何实现 Projection 重建而不产生第二权威；
- 如何支持来源撤回后的依赖重评估；
- 如何让 Engine 保持无状态并只返回 Contract 允许的候选；
- 如何在 SwiftUI 产品端、TypeScript RMP Core 权威层和 Next.js 测试/Mock 层之间保持单一状态权威；
- 如何从本文 Traceability Matrix 生成或验证未来 Contract，而不让 Contract 反向发明领域规则；
- 如何表达 Snapshot Reference、Live Reference 和 Dependency Re-evaluation，而不实施自动级联改写；
- 如何让 Query 明确返回 Found、Empty、Unknown、Conflict、Stale、Forbidden 或 InvalidScope。

## 69. 留给 Technical Architecture 的问题

以下问题由下游决定，不能反向改变本文领域语义：

- 规范状态、版本和 Event 的物理存储方式；
- 同步、并发、事务和恢复的技术机制；
- Command / Query 的进程内或网络边界；
- Projection 的即时计算、缓存或物化策略；
- Evidence 内容与附件的技术表示；
- AI 调用的 Provider、Prompt、模型、超时和结构化输出机制；
- 本地优先与未来远端同步的实现；
- 审计、可观测性和隐私的技术控制。

## 70. 进入 Technical Architecture 的 Gate

只有在以下条件全部成立后，才能开始 Technical Architecture：

1. 本文通过用户评审并明确冻结；
2. 与 Product Architecture v2.0 和 Kernel Specification v2.0 无冲突；
3. Entity、Lifecycle、State Machine、Command、Query、Event、Model Update 和 Authority Rules 均无未决语义；
4. MVP 范围得到确认；
5. Dashboard 的 `Allowed Next Step` 明确允许对应架构工作；
6. 下游工作继续遵守 MDS，且不触碰 M1–M6 Frozen 模块。

---

# 总结

Kernel Detailed Design v1.1 将个人智能进化规则收敛为一套可运行、可追踪且能够无歧义进入下游评审的领域模型：

```text
规范 Entity 保存当前被接受的理解
Command 请求合法变化
Engine 只生成候选
用户保留人生主权
CSE 负责唯一语义提交
Event 与版本保存完整历史
Reality Feedback 形成 Experience
Experience 形成 Model Update Proposal
治理决定候选是否成为新版本
新版本进入下一轮 Life Context
```

Kernel 的目的不是“存储人生”，而是在不篡改用户事实、不替用户选择的前提下，让系统通过现实证据越来越理解用户。

v1.1 相对 v1.0 的完成标志不是篇幅增加，而是六条链路全部闭合：Entity 有完整生命周期，Command 有完整追踪，Query 有完整读取语义，聚合与依赖不发生隐式级联，Model Update 有逐目标门槛，MVP 的所有治理分支都能回到正确的当前版本与下一轮 Context。
