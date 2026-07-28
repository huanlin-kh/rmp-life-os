# RMP Life OS Personal Evolution Runtime Architecture v2.0

中文名：RMP Life OS 个人进化运行时架构 v2.0

Status: FROZEN

Authority: CANONICAL PRODUCT RUNTIME ARCHITECTURE

Type: Product Runtime Architecture

Date: 2026-07-28

Freeze Date: 2026-07-28

Approved Candidate Baseline: commit `f5c469829`

Architecture Review: `docs/PersonalEvolutionRuntimeArchitectureV2Review.md`

Freeze Record: `docs/PersonalEvolutionRuntimeArchitectureV2FreezeRecord.md`

User Confirmation: CONFIRMED

Purpose: 定义 RMP Life OS 如何将 Human Evolution Algorithm 转化为持续、可信、受用户主权约束的个人进化循环。

Upstream Product Authority: `docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md`

Upstream Theory Authority: `docs/superpowers/specs/2026-07-27-personal-evolution-theory-design.md`；本文件只承载其运行时映射，不将理论假说自动升级为人生事实。

Predecessor Product Runtime: `docs/RMP-Life-OS-Personal-Evolution-Architecture-v1.0.md`

Kernel Semantic Constraint: `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Specification-v2.0.md`

Kernel Runtime Constraint: `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Detailed-Design-v1.1.md`

Related Frozen Downstream Design: `docs/RMP-Life-OS-Personal-Evolution-Architecture-v1.1.md`

Current Technical Mapping: `docs/RMP-Life-OS-Technical-Architecture-Specification-v1.0.md`

Implementation Status: Architecture only; this document does not authorize implementation

---

# 0. 文档定位与治理边界

## 0.1 文档目标

不同架构回答不同问题：

| 架构 | 回答的问题 |
| --- | --- |
| Personal Intelligence OS Product Architecture | 产品为什么存在、用户最终获得什么价值 |
| Personal Evolution Theory | 人为什么可能发生改变 |
| Personal Evolution Runtime Architecture | 系统如何持续推动可验证的改变发生 |
| Kernel Specification / Detailed Design | 哪些事实成立、哪些变化合法、如何保持可信 |
| Technical Architecture | 软件系统如何承载上述运行规则 |
| Implementation | 如何在获准范围内形成代码、数据和产品交付 |

本文的唯一目标是把 Personal Evolution Theory 转化为产品运行逻辑。它定义运行顺序、能力边界、候选与 Projection、用户治理点以及向 Kernel 和 Technical Architecture 提供的输入。

本文不重新定义 Kernel Entity、Kernel Engine、CSE、数据库、API、UI、Prompt 或 AI 模型。

## 0.2 正式关系

```mermaid
flowchart TB
    PIOS["Personal Intelligence OS<br/>为什么存在"]
    THEORY["Personal Evolution Theory<br/>人为什么可能改变"]
    RUNTIME["Personal Evolution Runtime Architecture<br/>系统如何推动改变发生"]
    KERNEL["Kernel Specification / Detailed Design<br/>变化如何被可信治理"]
    TECH["Technical Architecture<br/>软件如何承载"]
    IMPLEMENTATION["Implementation<br/>获准后的工程实现"]

    PIOS --> THEORY --> RUNTIME --> KERNEL --> TECH --> IMPLEMENTATION
```

上图表示规范推导顺序，不表示运行时组件可以绕过 Application 直接调用 Kernel 内部实现。实际软件依赖仍由 Technical Architecture 约束。

## 0.3 版本继任与兼容关系

本文件经用户确认、Architecture Review 与 Freeze Record 正式冻结后：

- v2.0 正式继任 `Personal Evolution Architecture v1.0` 的 Product Runtime Authority；v1.0 保留为可追溯的历史基线；
- 已冻结的 `Personal Evolution Architecture v1.1` 继续作为下游协议与运行时详细设计保留，不被本文件覆盖或静默修改；
- v1.1 中与 v2.0 不冲突的 Experience Submission、Life Event、Event Bus、Human Governance、AI Companion、Projection、Security、Testing 与恢复语义继续有效；
- v1.1 中“v1.0 remains the canonical product operating architecture”的旧版本关系，由本次更新的冻结决议正式取代；
- v1.1 的 Evolution State Coordinator 映射为 v2.0 Evolution Orchestrator 的受限子职责，不构成第二编排入口；
- v2.0 已完成与 v1.0、冻结 v1.1、Kernel v2.0 / v1.1 及当前 Technical Architecture v1.0 的兼容审查；详细结论见 Architecture Review；
- 任何未来修改仍须通过新的 Review、用户确认与 Freeze Record，不得因版本号自动覆盖冻结边界。

## 0.4 当前执行治理

- `docs/MilestoneDashboard.md` 是唯一项目执行入口；
- 当前 `Allowed Next Step` 是 `Closed Beta Preparation`；
- M1–M6 保持 Frozen，除 Exception Rule 外不得修改；
- 任何未来模块必须完整遵循 MDS：Knowledge Library → Contract → Engine → Unit Test → Integration Test → Architecture Review → Freeze；
- 本文不开放 M7，不授权 Runtime、Engine、AI、Database、API 或 UI 开发；
- 本文冻结也不自动启动 Technical Architecture v1.1。

## 0.5 非目标

本文不定义：

- 数据库字段、表、索引或物理存储；
- API 端点、参数或传输协议；
- JSON Schema 细节；
- UI 页面、交互、文案或视觉设计；
- Prompt、模型或 Provider；
- 医疗、心理诊断或人格评估；
- 自动化人生决策；
- 游戏奖励与商业规则；
- 任何具体代码结构。

## 0.6 架构不变量

1. CSE 是唯一语义提交权威。
2. Runtime 不保存或直接修改 Kernel 规范事实。
3. Runtime、AI 和 Engine 只能形成 Projection、Candidate、Recommendation 或 Proposal。
4. Projection 不成为 Entity，也不能成为 Model Update Target。
5. Engine 必须无状态，不能接受自己的输出或产生已提交 Event。
6. AI 不能定义用户、替用户确认 Meaning / Goal / Decision / Identity，或直接修改用户模型。
7. Prediction、Observation、Outcome、Interpretation、Feedback 与 Model Update 必须保持类型分离。
8. 单次结果不能自动产生稳定 Capability、Belief、Memory 或 Identity 结论。
9. 所有高影响变化必须可解释、可拒绝、可延期、可更正、可撤销并保留历史。
10. Dashboard 和 MDS 始终高于本文的路线描述。

---

# 第一部分：Personal Evolution Runtime 定义

## 1. 核心定义

Personal Evolution Runtime 是 RMP Life OS 中负责组织个人进化循环的产品运行机制。

它将现实接触点、当前个人模型、预测、行动实验、结果、反馈和学习组织成可持续闭环，并把可能的模型变化交给 Kernel 治理。

它不是：

- AI 助手；
- 任务管理器；
- 游戏系统；
- 数据分析系统；
- 新的 Kernel；
- 一个拥有全部人生状态的超级服务；
- 一个可自行运行和提交变化的 Autonomous Agent。

## 2. Runtime 解决的问题

传统行为管理系统通常停留在：

```text
Goal
→ Task
→ Completion
```

Personal Evolution Runtime 关注：

```text
Reality Contact
→ Current Understanding
→ Prediction
→ Reality Experiment
→ Outcome / Feedback
→ Learning
→ Governed Model Correction
→ Next Context and Choice
```

它管理的不是“用户完成了多少事情”，而是“一次现实经历是否产生了更准确、更条件化、可在未来复用的理解”。

## 3. Runtime 的产品成功标准

Runtime 成功至少表现为：

- 用户知道系统基于什么形成当前判断；
- 隐含假设和预测在行动前能够被看见；
- 现实结果能够回到原 Prediction、Decision 和 Action；
- 系统区分模型误差、执行偏差、观察缺失、环境变化与随机性；
- 学习结论保留条件、反例、证据和未知项；
- Self 与 World 的修正目标保持分离；
- 用户可以拒绝系统对自己的解释；
- 接受的新模型版本实际进入下一轮 Context；
- 用户获得更清晰、可验证的现实下一步，而不是更多抽象标签。

---

# 第二部分：Human Evolution Algorithm

## 4. 第一性运行假说

RMP 将以下命题作为产品运行假说，而不是对所有人的确定性科学定律：

> 个体可能通过现实反馈识别当前模型的适用边界，形成更准确、更条件化的理解，并据此改变未来选择、能力表现和自我认同。

个人进化不是由行动次数、信息数量或经历数量自动产生。一次经历只有在被观察、比较、理解、压缩并经过合法模型治理后，才可能影响下一轮选择。

## 5. Model Alignment Correction

Personal Evolution 的最小技术操作单位不是 Action，也不是 Challenge，而是一次受治理的 Model Alignment Correction Cycle：

```text
Current Self / World Understanding
→ Versioned Prediction
→ Reality Interaction
→ Accepted Outcome / Observation
→ Model Alignment Assessment
→ Learning Candidate
→ Target-specific Model Update Proposal or No-update
→ Governance / CSE
→ New Context
```

“Alignment”不表示系统拥有客观完整现实。进入系统的始终只是带来源、时间、权限、范围和不确定性的 Observation、Outcome 与 Evidence。

## 6. Prediction Error 不等于 Model Error

当 Prediction 与 Outcome 不一致时，Runtime 必须并列检查：

| 可能来源 | 含义 | 允许结果 |
| --- | --- | --- |
| Observation Gap | 结果未观察、观察窗口未到或来源不足 | Unknown / Pending / Needs Evidence |
| Prediction Error | 假设、范围、概率或条件设置不准确 | Prediction / Belief Review Candidate |
| Strategy Mismatch | 方法与目标或环境不匹配 | Strategy Candidate / New Experiment |
| Execution Variance | 实际执行与原实验设计不同 | Action / Process Feedback，不推断人格 |
| Environment Change | 外部条件发生变化 | World Observation / World Belief Review |
| Randomness | 结果受偶然性影响 | 保留不确定性，不强行更新模型 |
| Self Model Misalignment | Self / Capability / Preference Claim 可能过宽或过时 | Model Update Proposal Candidate |
| World Model Misalignment | World Belief 或外部观察可能过时、不完整 | Source Correction / Belief Proposal |
| Causal Misattribution | 原因解释不充分或存在竞争解释 | Causal Hypothesis / Further Experiment |

Runtime 不能因为一次 Prediction Failure 就得出“用户模型错误”，更不能直接提交 Self 或 Identity 变化。

## 7. Human Evolution Algorithm 主链

```mermaid
flowchart TB
    REALITY["Reality Contact"]
    OBS["Observation / Evidence Candidate"]
    ACCEPT["Accepted Reality Record"]
    MODEL["Current Self / World Understanding"]
    CONTEXT["Version-locked Context"]
    PREDICT["Prediction + Assumption"]
    EXP["Reality Experiment Candidate"]
    USER["User Choice / Commitment"]
    ACTION["Action → CSE"]
    OUTCOME["Outcome / World Observation"]
    FEEDBACK["Feedback Proposal"]
    ALIGN["Model Alignment Projection"]
    LEARN["Experience / Learning Compression"]
    UPDATE["Target-specific Model Update Proposal"]
    GOVERN["Human Governance"]
    CSE["CSE"]
    NEXT["New Version → Next Context"]

    REALITY --> OBS --> ACCEPT
    ACCEPT --> CONTEXT
    MODEL --> CONTEXT --> PREDICT --> EXP --> USER --> ACTION --> OUTCOME
    PREDICT --> FEEDBACK
    OUTCOME --> FEEDBACK --> ALIGN --> LEARN --> UPDATE --> GOVERN --> CSE --> NEXT
    NEXT --> MODEL
```

每一步都允许：No Change、Unknown、Conflict、Reject、Defer、Withdraw 和用户退出。

---

# 第三部分：Personal Evolution Loop

## 8. 九阶段运行循环

| 阶段 | 核心问题 | Runtime 产物 | 规范事实来源 |
| --- | --- | --- | --- |
| 1. Reality Input | 现实中接触到了什么 | Observation / Evidence Candidate | 接受后进入 Reality Plane |
| 2. Self / World Understanding | 当前如何理解自己与相关世界 | Life Context、Self / World Projection | 由 Kernel 规范源重建 |
| 3. Prediction | 当前理解预计会产生什么结果 | Prediction Candidate / Decision 组成 | 用户 Decision 接受后保留 Snapshot |
| 4. Reality Experiment | 如何用有限行动区分假设 | Experiment / Challenge Candidate | 用户承诺后转为 Action Command |
| 5. Feedback | 预期、执行与结果有何差异 | Feedback Proposal | 合法接受后成为 Feedback |
| 6. Learning Compression | 这次经历可复用什么 | Experience / Lesson / Memory Candidate | 分别经过合法准入 |
| 7. Model Update | 哪个最小主张需要调整 | Model Update Proposal / No-update | 只由目标专属 Command 提交 |
| 8. Identity Evolution | 用户是否重新理解“我是谁” | Identity Expression / Update Proposal | L3 用户显式确认 |
| 9. New Reality Interaction | 新理解如何影响下一次选择 | Rebuilt Context / Candidate | 不自动创建新事实 |

## 9. 闭环完成条件

一次 Personal Evolution Loop 只有同时满足以下条件才算闭合：

1. Reality Input 的来源、权限、时间与适用范围明确；
2. Prediction 绑定当时 Context、Assumption、模型版本和观察窗口；
3. Experiment 在用户承诺前保持 Candidate；
4. Action 完成与 Outcome 有利保持分离；
5. Feedback 回指 Prediction、Action、Outcome 和环境变化；
6. Learning 区分事实、用户 Reflection、Pattern、Strategy 和 Causal Hypothesis；
7. Model Update 只指向一个最小规范目标；
8. Projection 不是更新目标；
9. 需要确认的变化获得正确权威确认；
10. 接受的变化由 CSE 形成新版本、Event 和 Audit；
11. 下一轮 Context 实际读取新版本；
12. Reject、Defer、Withdraw 和 No-update 同样有完整闭环。

---

# 第四部分：六大 Runtime 能力

## 10. 能力总览

六项能力是产品运行责任，不是六个新增微服务或 Kernel Engine。

| Runtime 能力 | 回答的问题 | 技术性质 |
| --- | --- | --- |
| Evolution State Runtime | 用户当前呈现怎样的进化状态 | Projection 生成与失效规则 |
| Evolution Gap Analysis Capability | 下一次最值得验证的差距是什么 | Application Analysis / Candidate |
| Growth Challenge Runtime | 下一次现实实验是什么 | Application Recommendation Process |
| Attention Capital Runtime | 当前可投入什么资源 | Resource Projection / Scheduling Constraint |
| Feedback Learning Runtime | 现实反馈说明了什么 | Application Orchestration + Kernel Engine 使用 |
| Identity Evolution Runtime | 学习是否应影响用户自我认同 | Application Governance Use Case + Kernel Proposal Pipeline |

### 10.1 与 v1.0 六大产品能力的关系

本节六项 Runtime 能力不替换 v1.0 已定义的 Self、World、Decision、Action、Feedback Learning 与 Model Evolution 六大产品能力系统。两组能力处于不同视角：

| v1.0 产品能力 | v2.0 Runtime 如何使用 |
| --- | --- |
| Self Intelligence | 提供当前 Self Understanding、冲突、未知项和澄清候选 |
| World Intelligence | 提供相关 World Observation、World Belief 与 World Model Projection |
| Decision Intelligence | 暴露 Option、Assumption、Prediction、Trade-off 与 Recommendation |
| Action Execution | 将用户确认的 Reality Experiment Candidate 转为 Action Candidate / Command |
| Feedback Learning | 比较 Prediction、Action、Outcome 和环境变化，形成 Feedback / Experience Candidate |
| Model Evolution | 形成最小、条件化、可治理的 Model Update Proposal 或 No-update |

v1.0 定义“产品需要哪些个人智能能力”，v2.0 定义“这些能力如何在一次 Model Alignment Correction Cycle 中被调度”。它们不是十二个 Engine，也不产生两套运行权威。

### 10.2 冻结 Personal Evolution Theory 的完整映射

| Theory 概念 | Runtime 归属 | 权威边界 |
| --- | --- | --- |
| Evolution Direction | Evolution State / Gap 的方向输入 | 来源于用户确认的 Meaning、Value、Goal 或 Future Identity Expression |
| Evolution Gap | Evolution Gap Analysis | Derived Candidate，不是事实差值 |
| Growth Bottleneck | Gap Analysis 中的 Bottleneck / Causal Hypothesis Candidate | 必须保留竞争解释 |
| Growth Challenge | Growth Challenge Runtime | Recommendation；用户可以拒绝或调整 |
| Prediction Error | Feedback Learning Runtime | 接受前是 Feedback Proposal，不自动等于模型错误 |
| Learning Extraction | Learning Compression | Experience / Lesson / Strategy / Memory Candidate |
| Capability Transition | Model Correction / Identity Runtime 的证据输入 | 只能形成 Capability Update Proposal |
| Identity Transition | Identity Evolution Runtime | L3 用户显式确认 |
| Evolution Regression | Evolution State 中的 Risk / Hypothesis / Projection | 休息、恢复和改变方向不自动算退化 |
| Evolution Reinforcement | Evolution Environment / Product Projection | 优化 Agency 与自愿继续，不优化依赖 |
| Evolution Velocity | 多维 Evaluation Projection | 不压缩为人的单一分数或跨用户排名 |

## 11. Capability 1：Evolution State Runtime

Evolution State Runtime 回答：“在当前目标和证据范围内，用户呈现怎样的变化状态？”

它输出 Evolution State Projection，不创建状态数据库或用户标签。

### 11.1 输入

- Self Model 与相关 Claim 的明确版本；
- Meaning、Goal 与 Decision History；
- Action、Outcome、Feedback 与 Experience；
- Capability Evidence 与 Counter Evidence；
- World Model Projection 与 Resource Availability Projection；
- 当前目的、权限、时间窗口和生成策略版本。

### 11.2 输出维度

| 维度 | 含义 | 边界 |
| --- | --- | --- |
| Direction State | 用户是否拥有当前明确、可行动且由自己确认的方向 | 不替用户创建 Meaning 或 Goal |
| Reality Alignment State | 当前理解与近期现实反馈的对齐程度 | 不是客观真理评分 |
| Action Momentum State | 当前是否持续把承诺转化为行动与结果 | 不等于意志力或人格 |
| Capability Growth State | 是否出现可迁移能力证据 | 单次表现不能升级为稳定能力 |
| Identity Transition State | 是否存在用户表达或长期证据支持的身份变化候选 | 不是 Identity 事实 |
| Evolution Phase | 当前更接近探索、验证、建立、扩张、转型或重构 | 用途专属、可争议、可过期 |

Projection 必须表达 source-version set、支持与反对证据、Unknown、Conflict、Stale、置信度和失效条件。

## 12. Capability 2：Evolution Gap Analysis Capability

Evolution Gap Analysis 回答：“在用户确认的方向下，下一次最值得验证或训练的差距是什么？”

这里不使用 `Evolution Gap Engine` 作为技术名称，避免与冻结的六个 Kernel Engine 混淆。

### 12.1 合法公式

```text
User-confirmed Goal / Target Condition
− Current Governed Understanding
→ Candidate Evolution Gaps
```

`Future Self` 可以作为产品叙事或用户表达，但不能成为系统自动生成的规范模型。

### 12.2 差距分类

| Gap | 含义 | 典型处理 |
| --- | --- | --- |
| Knowledge Gap | 缺少必要信息 | Observation / Research Experiment |
| Skill Gap | 缺少特定情境下的能力证据 | Training Experiment |
| Strategy Gap | 当前路径或方法可能无效 | Alternative Strategy Experiment |
| Belief Gap | 某个 Self / World / Causal Belief 尚未验证或可能过宽 | Belief Test / Reflection |
| Identity Tension | 当前自我认同与用户确认方向存在张力 | Clarification / Identity Proposal；不称作身份缺陷 |
| Environment Gap | 外部资源、结构或条件阻碍行动 | Environment Change Experiment |
| Resource Gap | 当前时间、注意力、能量或其他资源不足 | Rescope / Recovery / Defer |
| Evidence Gap | 暂时无法判断是否真的存在差距 | Observation / Unknown，不生成负面结论 |

### 12.3 输出

输出是 Growth Gap Candidate，必须包含：来源版本、目标关系、证据与反证、替代解释、可干预性、风险、信息增益和过期条件。

Gap Candidate 不是 Capability Fact、Identity Fact 或系统对用户的定罪。

## 13. Capability 3：Growth Challenge Runtime

Growth Challenge Runtime 把一个值得验证的 Gap 转化为有限、可逆、有反馈信号的 Reality Experiment Candidate。

```text
Growth Gap Candidate
→ Challenge Hypothesis
→ Experiment Design
→ Resource Fit
→ User Choice
→ Action Candidate
```

### 13.1 Challenge 最小语义

1. Growth Objective：希望改善、训练或验证什么；
2. Current Limitation：当前证据支持的限制或 Unknown；
3. Challenge Hypothesis：这次实验试图验证什么；
4. Competing Explanation：还可能由什么原因导致；
5. Experiment Design：如何在现实中获得新 Evidence；
6. Success Signal：怎样判断实验被完成或产生信息；
7. Observation Window：何时才有资格评价 Outcome；
8. Learning Goal：希望获得什么条件化理解；
9. Resource Fit：时间、注意力、能量、风险与可逆性；
10. Identity / Meaning Relevance：只引用用户拥有的意义和身份表达。

### 13.2 生命周期

```text
Generated
→ Validated
→ Presented
→ Accepted / Rejected / Adjusted / Expired
→ Accepted: Action Candidate
→ User Commitment
→ Action Command
→ Experimenting
→ Feedback Pending
→ Completed / Abandoned / Inconclusive
```

Challenge 完成不等于能力提升、模型更新或身份演化。Abandoned 和 Inconclusive 也不能自动成为负面 Self Evidence。

## 14. Capability 4：Attention Capital Runtime

Attention Capital Runtime 回答：“在当前时间窗口，用户可以现实、安全地投入什么认知和行动资源？”

“注意力资本”是产品哲学：注意力是稀缺、时变、值得保护和配置的生命资源。它不是货币、金币、账户余额或可跨用户比较的资本分数。

### 14.1 允许输入

- 用户授权的当前 Life State；
- 用户当前自述；
- 已承诺 Action 与 Calendar Constraint；
- 历史 Focus / Recovery 行为；
- 经明确授权的 Sleep / Health / Environment Signal；
- 来源、时效、冲突和 Unknown。

### 14.2 输出

- Attention Availability；
- Energy Availability；
- Cognitive Load；
- Recovery State；
- Available Time Window；
- Recommended Work Mode；
- Uncertainty、Conflict、Expiry 与 source-version set。

这些输出构成 Resource Projection，不形成 `Attention Budget Entity`。

### 14.3 调度影响

Resource Projection 可以调整：

- Challenge 的难度、粒度和可逆性；
- Action Candidate 的工作模式和时间窗口；
- AI 建议的长度、认知负荷和是否先请求澄清；
- 是否建议恢复、延期或低阻力实验。

它不能自动修改 Goal、取消承诺、降低 Capability、评价意志力或形成医疗判断。

## 15. Capability 5：Feedback Learning Runtime

Feedback Learning Runtime 回答：“现实反馈对原预测和模型意味着什么？”

Feedback 是信息，不是对用户的评价。

### 15.1 运行链

```text
Prediction Snapshot
+ Action Execution Record
+ Accepted Outcome / Observation
+ Environment Change
→ Reality Feedback Engine
→ Feedback Proposal
→ Review / Correction / Acceptance
→ Experience Candidate
→ Learning Compression
```

### 15.2 Feedback 分类边界

Runtime 可以提出以下解释候选：

- Prediction Mismatch；
- Strategy Mismatch；
- Execution Variance；
- Environment Change；
- Observation Gap；
- Randomness / Unexplained Variance；
- Model Misalignment Candidate。

它们是候选分类，不是事实判决。尤其禁止把 Execution Variance 自动翻译为“用户不自律”，或把 Environment Change 命名为用户失败。

### 15.3 Learning Compression

```text
Experience Set
→ Pattern Candidate
→ Lesson Candidate
→ Strategy Candidate
→ Memory Candidate / Causal Hypothesis
→ Model Update Candidate or No-update
```

如果“Principle”表示人生价值原则，它属于用户 Meaning；如果表示经验性启发，应表达为带条件的 Lesson、Strategy 或 Memory Candidate，而不是新增 Principle Entity。

## 16. Capability 6：Identity Evolution Runtime

Identity Evolution Runtime 回答：“长期学习是否支持用户重新表达或修订自己的身份？”

它不是自动身份升级系统。

### 16.1 合法链路

```text
Repeated Accepted Experience
→ Cross-context Capability Evidence
→ Belief Review / Update Candidate
→ Identity Expression or Update Proposal
→ Evidence + Counter Evidence + Impact Review
→ Explicit User Confirmation
→ Target-specific Command
→ CSE
→ New Self Model Version or No Change
```

### 16.2 三类 Identity 变化

- Identity Record Correction：纠正错误记录；
- Role State Change：角色开始、结束或变化；
- Self-identification Evolution：用户对“我是谁”的主动修订。

三者必须使用不同理由和治理语义。重复行为和 Capability Evidence 可以支持澄清，但不能替用户宣布“你已经成为谁”。

### 16.3 输出边界

Runtime 只能输出：

- Identity Reflection Candidate；
- Identity Tension；
- Identity Expression Candidate；
- Identity Update Proposal；
- No-update Reason；
- 需要的补充证据或用户判断。

只有 Kernel 中合法的 Model Update Pipeline 与 CSE 可以提交 Self Model 新版本。

---

# 第五部分：Evolution Orchestrator

## 17. 定义

Evolution Orchestrator 是 Application Runtime 中负责推动 Personal Evolution Loop 的唯一流程编排角色。

它不是 Kernel、Entity、Engine、AI Agent 或事实权威。

## 18. 核心流程

```text
User Intent / Reality Input
→ Evolution Orchestrator
→ Purpose-scoped Context
→ Evolution State + Model Alignment Projection
→ Gap Candidate
→ Reality Experiment Candidate
→ Resource Fit
→ User Choice
→ Action Command
→ Outcome / Feedback
→ Learning Candidate
→ Model Update Proposal
→ Human Governance
→ Kernel / CSE
→ Projection and Context Rebuild
```

## 19. Orchestrator 职责

负责：

- 选择当前 Use Case 所需步骤；
- 锁定 Context 与 source-version set；
- 调用现有 Kernel Engine、Application Service、Projection 和 AI Capability；
- 保存可恢复的流程 checkpoint、correlation 与 causation；
- 把 Candidate 呈现给用户；
- 把用户确认转换为合法 Command；
- 在异步失败后幂等恢复；
- 验证新版本进入下一轮 Context。

禁止：

- 保存 Self、World、Identity、Meaning 或 Goal 权威状态；
- 把 Projection 写回 Kernel；
- 调用多个 Engine 后自行合并为事实；
- 自动接受 Challenge、Feedback、Memory 或 Model Update；
- 绕过用户主权和 CSE；
- 因流程完成而发布虚假的“用户已进化”事件。

---

# 第六部分：Runtime 与 Kernel 边界

## 20. 权威分工

| Runtime | Kernel |
| --- | --- |
| 发现当前值得处理的变化机会 | 定义哪些对象是规范事实或受治理主张 |
| 构建用途专属 Projection | 保存规范 Entity 当前版本与历史 |
| 生成 Gap、Challenge、Experiment Candidate | 验证 Command、Authority、Version 与 Transition |
| 编排 Prediction → Feedback → Learning | 提供无状态 Engine 的领域计算边界 |
| 组织用户确认和治理入口 | CSE 提交合法新版本、Event 与 Audit |
| 生成 Model Update Proposal | 接受、拒绝、延期或撤回 Proposal |
| 重建下一轮产品 Context | 提供可重建 Projection 的规范来源 |

正式关系不是：

> Runtime 判断应该如何成长，Kernel 判断这是否是真理。

正式关系是：

> Runtime 提出在当前证据和目标下值得验证或审查的改变；Kernel 判断对应规范变化是否满足来源、证据、权限、状态转换、确认和历史规则。

## 21. 复用现有 Kernel 能力

Runtime 必须复用以下冻结能力，不新增平行对象：

| Runtime 需要 | 既有 Kernel 承载 |
| --- | --- |
| Self Model Evolution | Self Model、Belief Claim、Experience、Memory、Model Update Proposal |
| World Model Evolution | World Observation、World Belief Claim、World Model Projection 重建 |
| Prediction | Decision 中的 Assumption / Prediction，或接受前的分析候选 |
| Reality Feedback | Outcome、Feedback、Reality Feedback Engine |
| Learning Compression | Experience、Learning Engine、Memory Candidate、Causal Hypothesis |
| Capability Evolution | 条件化 Capability Evidence / Claim + L3 Model Update |
| Identity Evolution | Self Model Identity + 用户明确表达与 L3 Confirmation |

## 22. 绝不新增的 Kernel 对象

- Evolution State Entity；
- Model Error Entity；
- Model Alignment Entity；
- Future Self Entity；
- Growth Gap Entity；
- Growth Challenge Entity；
- Reality Experiment Entity；
- Attention Budget Entity；
- Evolution Score Entity；
- Capability Upgrade Event；
- Autonomous Identity Evolution Engine；
- Human Evolution Kernel；
- 第七个 Kernel Engine。

Action、Outcome、Feedback、Experience 和合法 Self / Belief / Memory 更新继续使用现有唯一权威，不因被产品称为“实验”或“成长”而复制新 Entity。

---

# 第七部分：Runtime 与 AI

## 23. AI 的位置

AI 不是 Runtime。AI 是 Runtime 在明确目的、权限、Context 和 Contract 下调用的可替换智能能力。

```text
Evolution Orchestrator
→ Purpose-scoped Context
→ AI Capability
→ Analysis / Prediction / Candidate
→ Verification
→ User-visible Candidate
→ User Choice
→ Legal Command
→ Kernel / CSE
```

## 24. AI 可以做什么

- 识别事实与推断之间的冲突；
- 暴露隐藏 Assumption；
- 形成条件化 Prediction；
- 提出 Gap、Challenge、Experiment 或 Reflection Candidate；
- 比较 Prediction 与 Outcome；
- 识别 Pattern、Counter Example 与 Unknown；
- 形成 Model Update Proposal；
- 解释为什么建议当前下一步。

## 25. AI 绝对禁止

- 把 Provider Response 当作 Evidence；
- 定义用户是谁；
- 替用户确认 Meaning、Goal、Decision 或 Identity；
- 自动接受 Feedback、Experience、Memory 或 Model Update；
- 依据聊天长度、奖励或单次结果宣布成长；
- 绕过 Verification、Application Coordinator 或 CSE；
- 在未经授权的人生领域寻找所谓“真正原因”；
- 保存独立于 Kernel 的长期用户真相。

---

# 第八部分：Runtime 与游戏化

## 26. Evolution Environment

游戏化属于 Evolution Environment。它可以增强：

- 反馈密度；
- 行动动机；
- 进度可见性；
- 仪式感与身份表达；
- 长期参与感。

它不能创造成长事实。

```text
Kernel Canonical Facts
→ Runtime Evolution Process
→ Game Projection
→ Product Experience
```

金币、等级、徽章、胜率、连续天数或虚拟身份不能成为 Capability、Memory、Meaning 或 Identity 的证据捷径。

---

# 第九部分：Technical Architecture 映射

## 27. 五层映射

Personal Evolution Runtime 不是第六个技术层。它跨越 Product、Application、Kernel 查询/治理和 AI 能力，由 Technical Architecture 的既有五层承载。

| Runtime 能力 | 主要技术归属 | 规范权威 |
| --- | --- | --- |
| Evolution State Runtime | Projection Service + Application | 无；可重建 |
| Model Alignment Assessment | Projection Service + Feedback / Learning Use Case | Feedback 的规范部分由 Kernel 拥有；跨链路状态为 Projection |
| Evolution Gap Analysis | Application Service / Coordinator | 无；Growth Gap Candidate |
| Growth Challenge Runtime | Growth Challenge Service + Action Service | 用户承诺后由 Kernel Action 拥有 |
| Attention Capital Runtime | Resource Projection | 无；源事实由 Life State / Action 等拥有 |
| Feedback Learning Runtime | Learning Service + Reality Feedback / Learning / Causal Engine | 接受后的 Feedback / Experience / Memory 由 Kernel 拥有 |
| Identity Evolution Runtime | Application Governance Use Case + Model Update Pipeline | 接受后的 Self Model 由 Kernel 拥有 |
| Evolution Orchestrator | Application Coordinator | 只拥有流程 checkpoint，不拥有人生事实 |

## 28. Technical Architecture v1.1 最小新增

本文件冻结后，只向未来 Technical Architecture v1.1 提出以下最小映射要求：

1. 显式定义 `Model Alignment Projection`；
2. 把现有 Evolution Dynamics Coordinator 统一命名或映射为 Evolution Orchestrator；
3. 将 Growth Challenge 明确为 Reality Experiment Candidate 的产品化表达；
4. 增加 Prediction–Reality–Correction Data Flow；
5. 增加四类语义 Contract；
6. 补充来源撤回、观察未到期、环境变化和 No-update 的恢复语义；
7. 增加对应 ADR 与验收标准。

不得新增顶层 Layer、Kernel Plane、Kernel Entity、Kernel Engine、事实数据库或 AI 写入路径。

## 29. 最小语义 Contract

### 29.1 Prediction Snapshot Contract

必须表达：Purpose、Context Version、Model Source Versions、Assumption、Expected Outcome Range、Observation Window、Invalidation Condition、Uncertainty 与 Owner。

### 29.2 Reality Comparison Contract

必须表达：Prediction Snapshot、Executed Action、Accepted Outcome、Environment Change、Evidence Sufficiency、Difference Direction、Supported / Contradicted / Unknown Assumption 与 Missing Observation。

### 29.3 Model Correction Candidate Contract

必须表达：最小 Target、Current Version、Proposed Correction、Supporting Evidence、Counter Evidence、Alternative Explanation、Applicable Condition、Impact Level、Required Authority、No-update Option 与 Expiry。

### 29.4 Reality Experiment Candidate Contract

必须表达：Hypothesis、Competing Explanation、Action Candidate、Resource Requirement、Observation Window、Success Signal、Learning Goal、Risk、Reversibility、User Commitment Boundary 与 Expiry。

上述内容是架构级语义，不定义 API 字段、JSON Schema 或数据库结构。

## 30. Model Alignment Projection

Model Alignment Projection 回答：

> 当前有哪些 Prediction、Assumption 或 Model Claim 与已接受现实反馈之间存在尚未解决的差异？

它可以输出：

- Observed Difference；
- Alignment Status；
- Possible Correction Target；
- Alternative Explanations；
- Evidence Sufficiency；
- Information Value；
- Candidate Priority；
- Unknown / Conflict / Stale；
- source-version set 与策略版本。

它不能：

- 宣布某个 Self / World Model 必然错误；
- 成为 Model Update Target；
- 保存全局用户误差分数；
- 跨用户排名；
- 反向修改 Feedback、Belief、Self 或 World Observation；
- 在来源撤回后继续驱动实验。

---

# 第十部分：失败、冲突与恢复

## 31. 失败语义

| 情况 | Runtime 结果 | 禁止 |
| --- | --- | --- |
| Observation 不足 | Unknown / Needs Evidence | 猜测现实结果 |
| Observation Window 未到 | Pending | 提前判定实验失败 |
| Prediction 与 Outcome 不可比较 | Incomparable + 原因 | 强制计算误差 |
| Action 未按实验设计执行 | Execution Variance | 推断用户能力或人格 |
| Environment 发生变化 | Context Invalidated / New Observation | 把变化归因于用户 |
| 多种原因竞争 | Contested / Further Experiment | 输出确定因果 |
| Gap 证据不足 | Evidence Gap | 生成负面 Growth Gap |
| 资源不足 | Rescope / Recover / Defer | 自动取消 Goal |
| 用户拒绝 Challenge | Rejected disposition | 记为失败 Evidence |
| Experiment 无结论 | Inconclusive | 自动更新 Belief |
| Learning 过度泛化 | Reject / Defer Candidate | 自动写 Memory |
| Identity Proposal 被拒绝 | Target unchanged | 反复施压或静默更新 |
| 来源撤回 | 依赖重评估与 Projection 失效 | 自动接受相反结论 |

## 32. 恢复与幂等

- Orchestrator 从最近有效 checkpoint 和规范版本恢复；
- 重试不得重复创建 Action、Feedback、Experience、Proposal 或 Event；
- 已成立的现实事实不因下游失败回滚为“未发生”；
- 旧 Candidate 过期后必须重新锁定 Context 和版本；
- 来源撤回触发依赖重评估，不触发隐式级联改写；
- Reject、Defer、Withdraw、Expired 与 No-update 都是可恢复的合法终态或暂停态。

---

# 第十一部分：MVP 与执行边界

## 33. MVP 第一性目标

第一版只需要验证：

> 系统是否能把一个与用户当前目标有关的假设变成一次可执行现实实验，从结果中形成可解释的模型修正候选，并让新理解影响下一次建议。

## 34. 最小可验证循环

```text
One Goal
→ One Explicit Assumption / Prediction
→ One Reality Experiment Candidate
→ User Commit
→ One Action / Outcome
→ One Feedback
→ One Learning Candidate
→ One Model Update Proposal or No-update
→ User Governance
→ Next Context
```

MVP 不要求 Identity 发生变化。能够诚实返回 No-update、Unknown 或“需要更多证据”，同样属于成功。

## 35. MVP 明确延期

- 完整 Evolution Phase 体系；
- 自动 Future Self；
- 全人生领域 Model Alignment；
- 自动健康数据接入；
- 实时 Attention 自适应；
- 多 Challenge 并行优化；
- 自动 Capability Upgrade；
- 自动 Identity Evolution；
- 人口模型和跨用户排名；
- Autonomous Evolution Agent；
- 完整 Earth Online、八岛与游戏经济；
- 远端同步和微服务拆分。

## 36. 当前 Dashboard 边界

当前 Dashboard 只允许 `Closed Beta Preparation`。因此本文即使通过架构评审，也只允许：

- 作为未来 Product Runtime Authority 候选被审查；
- 为 Technical Architecture v1.1 提供上游输入候选；
- 形成未来 MDS 模块拆分建议。

不得据此直接实现 Evolution Orchestrator、Gap Analysis、Challenge、Feedback Learning、Model Alignment、Identity Evolution 或任何新 Engine。

---

# 第十二部分：长期演进

## 37. 演进路线

```text
Phase 0  Closed Beta Preparation
→ 稳定当前目标到行动基础

Phase 1  Minimum Reality Feedback Loop
→ Prediction、Outcome、Feedback、No-update

Phase 2  Learning Compression
→ Experience、Pattern、Strategy、Memory Candidate

Phase 3  Governed Model Alignment
→ Self / World Belief Correction、Context Rebuild

Phase 4  Personal Evolution Runtime
→ Gap、Experiment、Resource Fit、Orchestrator

Phase 5  Identity and Long-term Personal Model
→ 长期证据、用户主权身份演化

Phase 6  Personal Evolution Ecosystem
→ Earth Online、八岛、AI Companion 与外部现实连接
```

路线只表达依赖顺序，不创建 Milestone，也不覆盖 Dashboard。

## 38. 十年不变量

无论部署、AI、产品模块和数据规模如何变化，以下内容保持不变：

- 人生事实只有一个规范权威；
- Reality 永远通过有边界的 Observation / Evidence 进入；
- Prediction 永远不是未来事实；
- Feedback 永远区分差异与原因解释；
- Model Update 永远是最小、条件化、可撤销的；
- World Model Projection 永远可重建；
- Meaning、Goal、Decision 和 Identity 的用户主权不会被模型置信度取代；
- CSE 保持唯一提交权；
- Engine 保持无状态；
- AI 保持可替换且不拥有用户；
- Product Projection 和游戏化不成为成长事实；
- 新 Context 必须真实消费已接受的新版本。

---

# 第十三部分：Architecture Decision Records

## 39. ADR-001：Human Evolution Algorithm 是产品运行协议

- **Status：** Accepted。
- **Decision：** Human Evolution Algorithm 定义跨 Use Case 的运行顺序与不变量，不创建 Human Evolution Kernel、Autonomous Engine 或微服务集合。
- **Why：** 既有 Kernel 已拥有 Reality、Personal Model、Deliberation、Evolution 四平面和六个无状态 Engine；新增平行内核会破坏唯一权威。
- **Consequence：** Runtime 只能通过 Application、Projection、既有 Engine、治理和 CSE 实现。

## 40. ADR-002：Model Alignment 是 Projection

- **Status：** Accepted。
- **Decision：** 跨 Prediction、Outcome、Feedback 和 Model Claim 的当前误差状态建模为可重建 Model Alignment Projection。
- **Why：** 误差归因会随目的、证据、时间和竞争解释变化，不具备独立事实权威。
- **Consequence：** Projection 必须携带来源版本、时效、Unknown 与 Conflict，且不能成为 Model Update Target。

## 41. ADR-003：Reality Experiment 是 Application Candidate

- **Status：** Accepted。
- **Decision：** Experiment / Challenge Design 属于 Application；用户承诺后的实际 Action、Outcome 和 Feedback 复用 Kernel 既有权威。
- **Why：** 实验设计是建议，不是已发生事实。
- **Consequence：** Challenge 接受不等于 Action 开始，Experiment 完成不等于模型或身份改变。

## 42. ADR-004：不创建 Attention Budget Entity

- **Status：** Accepted。
- **Decision：** 注意力、能量、认知负荷、恢复和时间窗口作为 Resource Projection。
- **Why：** 它们高度时变、来源不完整且具有健康敏感性，不应固化为资本账户或人格评分。
- **Consequence：** 资源 Projection 只能调整候选，不直接改变 Goal、Self 或 Action 状态。

## 43. ADR-005：Identity Evolution 保持用户主权

- **Status：** Accepted。
- **Decision：** Runtime 可以形成 Identity Reflection / Expression / Update Proposal，但 Self-identification Evolution 必须由用户显式确认并经 CSE 提交。
- **Why：** 身份不是由行为统计或 AI 推断可以替用户拥有的结论。
- **Consequence：** 系统必须支持 No Change、Reject、Defer、Correction 和 Withdrawal。

## 44. ADR-006：v2.0 不覆盖冻结 v1.1

- **Status：** Accepted。
- **Decision：** v2.0 在冻结后继任 v1.0 的 Product Runtime Authority；现有冻结 v1.1 保持可追溯，需通过单独兼容决议确定其后续地位。
- **Why：** v1.1 已拥有独立冻结范围和未提交工作区变化，不能被静默覆盖。
- **Consequence：** v2.0 冻结前必须完成兼容矩阵，任何冲突均显式记录。

---

# 第十四部分：验收标准

## 45. 架构验收

本文件已按以下条件完成书面 Architecture Review，并经用户确认进入冻结状态：

1. 文档定位为 Product Runtime Architecture，不成为第六技术层或第二 Kernel。
2. Human Evolution Algorithm 被定义为运行协议，不被宣称为确定性人类科学定律。
3. Model Alignment Correction 是主循环，但 Prediction Error 不自动等于 Self Model Error。
4. Self Model Evolution 与 World Model Evolution 的更新目标和来源保持分离。
5. World Model Projection 不接受直接写入。
6. Evolution State、Model Alignment、Attention / Energy 均为可重建 Projection。
7. Growth Gap、Challenge 和 Reality Experiment 均为 Application Candidate。
8. Evolution Gap 使用 Capability / Analysis 命名，不新增 Kernel Engine。
9. Feedback 分类允许 Unknown、Environment Change、Execution Variance 和 Randomness。
10. Learning Compression 不把 AI Summary 自动提升为 Memory。
11. Principle 的 Meaning 语义与经验性 Strategy / Lesson 语义分离。
12. Identity Evolution 不由行为、奖励或 AI 自动触发。
13. Runtime 只产生 Candidate / Proposal，CSE 保持唯一提交权。
14. Engine 保持无状态，不能保存流程或规范状态。
15. Orchestrator 只拥有可恢复流程 checkpoint，不拥有人生事实。
16. 所有 Projection 都能在来源变化、撤回或权限变化后失效和重建。
17. Reject、Defer、Withdraw、Expired、Inconclusive 和 No-update 具有完整语义。
18. MVP 被限制为一个 Goal、一个 Prediction、一个 Experiment 和一次 Feedback / Correction 候选。
19. 文档不定义数据库字段、API 参数、UI、Prompt、Provider 或代码。
20. 文档不修改 M1–M6，不开放 M7，不改变 Dashboard 的 Allowed Next Step。
21. 与 v1.0、冻结 v1.1、Kernel v2.0 / v1.1 和 Technical Architecture 完成兼容审查。
22. 用户明确批准本文件并授权冻结。

---

# 第十五部分：向 Technical Architecture v1.1 的交付

## 46. 必须承载的运行能力

未来 Technical Architecture v1.1 需要说明：

- Evolution Orchestrator 如何作为 Application Coordinator 存在；
- Model Alignment Projection 如何基于规范源重建；
- Prediction Snapshot 如何保持 Context 与版本可追溯；
- Reality Experiment Candidate 如何转换为 Action Command；
- Feedback / Learning / Model Update 如何分别提交和恢复；
- Self 与 World 修正如何选择合法 Target；
- Identity Proposal 如何进入 L3 用户治理；
- Projection 过期、来源撤回与权限变化如何传播；
- AI Capability 如何经过 Gateway、Verification 和 Audit；
- 本地优先与未来云端部署如何保持同一运行语义。

## 47. 明确不能下推的内容

Technical Architecture v1.1 不得：

- 发明新的 Kernel Entity 或 Engine；
- 把 Runtime 实现成第二状态机权威；
- 把 Model Alignment 缓存升级为事实数据库；
- 让 AI Gateway 拥有 Context 扩张或写入权；
- 让 Event Consumer 自动修改 Personal Model；
- 用技术便利降低用户确认等级；
- 把产品运行阶段变成部署服务边界；
- 因本文存在而提前进入 Database / API / Implementation。

---

# 第十六部分：文档结论与冻结边界

## 48. 最终定义

> RMP Personal Evolution Runtime 是连接 Personal Evolution Theory 与 Kernel Governance 的产品运行架构。它持续组织现实输入、当前理解、预测、现实实验、反馈、学习和模型修正，使用户能够在保持主权的前提下形成更准确、更条件化且可用于未来选择的个人模型。

它不保证用户必然进化，也不把每次失败解释为模型错误。它保证的是：

- 判断可追溯；
- 假设可验证；
- 反馈可区分；
- 学习可质疑；
- 模型更新可治理；
- 身份变化归用户；
- 历史不被覆盖；
- 下一轮选择能够使用被合法接受的新理解。

## 49. 当前冻结边界

当前结论：

- 本文件是 `FROZEN / CANONICAL PRODUCT RUNTIME ARCHITECTURE`；
- 它正式继任 v1.0 的 Product Runtime Authority，但不删除或改写历史文件；
- 它不覆盖冻结 v1.1 中不冲突的下游协议与详细设计；冲突的旧版本关系以本次 Freeze Record 为准；
- 它不修改 Kernel Specification v2.0 或 Kernel Detailed Design v1.1；
- 它不修改当前 Technical Architecture v1.0；
- 它不授权任何实现；
- Database Design、API Design 和 M7 Gate 保持关闭；
- 未来 Technical Architecture v1.1 必须由用户另行启动，并继续受 Dashboard 与 MDS 约束。

```text
Personal Intelligence OS
→ Personal Evolution Theory
→ Personal Evolution Runtime Architecture v2.0
→ Existing Kernel Governance
→ Future Technical Architecture v1.1 Mapping
→ Dashboard-authorized Implementation
```
