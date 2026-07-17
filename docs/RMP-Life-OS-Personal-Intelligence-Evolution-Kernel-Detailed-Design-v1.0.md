# RMP Life OS Personal Intelligence Evolution Kernel Detailed Design v1.0

中文名：RMP Life OS 个人智能进化内核详细设计规范 v1.0

Status: FROZEN

Date: 2026-07-17

Review Decision: APPROVED BY USER

Freeze Date: 2026-07-17

Document Type: Domain Detailed Design

Upstream Product Authority: `docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md`

Upstream Kernel Authority: `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Specification-v2.0.md`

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
→ 本 Kernel Detailed Design v1.0
→ 未来 Technical Architecture
→ 未来 Database / API / Code
```

若本文与上游冻结语义冲突，以上游为准，并修订本文，不得反向修改上游以适配详细设计。

### 0.5 冻结决议

本文已完成用户评审并正式冻结。冻结范围包括 Entity、Entity Lifecycle、State Machine、Command、Query、Event、六个核心 Engine 的运行边界、Model Update Pipeline、Authority Rules、MVP Kernel Scope，以及向 Technical Architecture 提供的领域输入。

冻结表示下游设计不得改变本文领域语义，不表示 Technical Architecture 或实现已获得执行授权。后续工作仍必须从 `docs/MilestoneDashboard.md` 的 `Allowed Next Step` 开始。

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

- `CorrectIdentityCommand`：用户更正 Identity；
- `ProposeSelfModelUpdateCommand`：提交稳定 Self 更新提案；
- `DeclareBeliefCommand`：记录用户明确表达的 Belief；
- `CorrectBeliefCommand`：用户更正 Belief；
- `RequestLifeStateTransitionCommand`：申请最小范围 State 变化；
- `AcceptWorldObservationCommand`：审查并接受外部世界观察；
- `CorrectWorldObservationCommand`：更正已接受观察；
- `RevokeWorldObservationSourceCommand`：撤回来源有效性。

### 31.2 Meaning / Goal

- `ExpressMeaningCommand`；
- `ReviseMeaningCommand`；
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
- `WithdrawDecisionCommand`。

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
- `CorrectOutcomeCommand`；
- `RevokeOutcomeSourceCommand`。

### 31.5 Feedback / Experience / Memory

- `AcceptFeedbackCommand`：接受 Reality Feedback Engine 产生的 Feedback Proposal；
- `CorrectFeedbackCommand`；
- `SubmitReflectionCommand`：记录用户原始反思；
- `CreateExperienceCandidateCommand`；
- `AcceptExperienceCommand`；
- `RejectExperienceCommand`；
- `ConsolidateExperienceCommand`；
- `ProposeMemoryCommand`；
- `AcceptMemoryCommand`；
- `ReviseMemoryCommand`；
- `RevokeMemoryCommand`。

### 31.6 Model Update Governance

- `CreateModelUpdateProposalCommand`；
- `AddProposalEvidenceCommand`；
- `StartProposalReviewCommand`；
- `AcceptModelUpdateCommand`；
- `RejectModelUpdateCommand`；
- `DeferModelUpdateCommand`；
- `ResumeModelUpdateReviewCommand`；
- `WithdrawModelUpdateCommand`；
- `CorrectAcceptedModelUpdateCommand`。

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
- `RecordRevokedEvent`。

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
→ Accepted only: ModelUpdatedEvent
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

### 输入

当前问题、时间、权限，以及相关 Self、Belief、Life State、World Observation、Meaning、Goal、Decision、Action、Experience、Memory 的明确版本。

### 处理

- 按相关性和最小必要权限选择信息；
- 区分当前、历史、过期、冲突和未知；
- 重建 World Model Projection 和 Resource Availability Projection；
- 保留来源与置信度。

### 输出

Life Context、引用版本、冲突、未知项、资源和适用边界。

### 禁止

创造新事实、把 Projection 反写为 Entity、跨越未授权人生领域。

## 43. Decision Engine

### 输入

Life Context、Meaning、Goal、World、Options、相关 Memory 与历史 Decision。

### 处理

澄清问题、分析选项、识别假设、模拟带条件未来、比较风险/成本/机会成本/可逆性、暴露价值冲突和未知项。

### 输出

Decision Analysis Candidate、Option Comparison、Prediction、Recommendation Candidate、需补充信息。

### 禁止

替用户生成最终 Choice，或将 Recommendation 写成 Decision。

## 44. Action Candidate 转换边界（非 Kernel Engine）

冻结的 Kernel Specification v2.0 只定义 Context、Decision、Reality Feedback、Learning、Model Update、Causal 六个核心 Engine。因此本文不新增 Action Engine。

“把已确认 Decision 转化为 Action Candidate”属于上层 Application / Coordinator 可调用的转换责任。它必须消费 Kernel 规范输入并通过 Action Command 回到唯一提交入口，但不是第七个 Kernel Engine，也不拥有 Action 状态。

### 输入

已确认 Goal / Decision、Resource Availability Projection、约束和用户承诺边界。

### 可产生的候选

Action Candidate，包括 Intent、关联关系、建议承诺、资源需求、完成判断和证据要求。

### 边界

不得替用户承诺行动、直接启动 Action、用玩法状态替代执行证据，也不得被 Technical Architecture 实现成第二状态入口。

## 45. Reality Feedback Engine

### 输入

Decision Prediction、Action、Outcome、Goal Success Criteria 和 Evidence。

### 输出

Feedback Proposal、差异方向、假设支持状态、证据充分性、未知项和待验证问题。

### 禁止

输出人格结论，直接转移 Goal 状态，或直接修改 Life State。

## 46. Learning Engine

### 输入

Context、Decision、Action、Outcome、Feedback、用户 Reflection 和相似 Experience。

### 输出

Experience Candidate、Lesson Candidate、Memory Candidate、Model Update Candidate 和待验证问题。

### 禁止

用 AI 总结替代用户 Reflection，自动接受 Experience 或 Memory，忽略反例进行泛化。

## 47. Model Update Engine

### 输入

目标 Entity 当前版本和历史、Evidence、Counter Evidence、Feedback、Experience、Memory、Causal Hypothesis、用户更正或确认。

### 输出

Model Update Proposal、不更新理由、所需补充证据、影响等级和确认要求。

### 禁止

提交更新、直接改变 Projection、以高置信度降低用户确认门槛。

## 48. Causal Engine

### 输入

带时间关系的 Observation、State、Decision、Action、Outcome、Experience、用户 Reflection 和替代解释。

### 输出

Causal Hypothesis、竞争解释、支持/反对证据、适用条件和验证建议。

### 禁止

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

是 Kernel 唯一语义提交权威，负责在 Contract、Transition、权限和确认全部成立后提交新规范版本与 Event。CSE 不拥有用户人生主权，也不能凭自身改变 Meaning、Goal 或 Decision。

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
15. 文档未进入数据库、API、UI、技术语言、部署或代码设计。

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
- 如何在 SwiftUI 产品端、TypeScript RMP Core 权威层和 Next.js 测试/Mock 层之间保持单一状态权威。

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

Kernel Detailed Design v1.0 将个人智能进化规则收敛为一套可运行的领域模型：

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
