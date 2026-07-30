# RMP Life OS Personal Evolution Architecture v1.0

中文名：RMP Life OS 个人进化操作系统架构 v1.0

Status: FROZEN

Authority: CANONICAL PRODUCT OPERATING ARCHITECTURE

Date: 2026-07-26

Upstream Product Authority: `docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md`

Kernel Semantic Authority: `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Specification-v2.0.md`

Kernel Runtime Authority: `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Detailed-Design-v1.1.md`

Technical Mapping Authority: `docs/RMP-Life-OS-Technical-Architecture-Specification-v1.0.md`

Implementation Status: Product operating architecture only; this document does not authorize implementation

---

## 0. 文档定位与治理边界

### 0.1 文档定位

本文档定义 RMP Life OS 如何持续产生用户价值，是 Product Architecture 与 Kernel/Technical Architecture 之间的正式产品运行架构。

它回答：

> RMP 如何通过理解、选择、行动、反馈和模型更新，推动一个人持续进化？

权威关系：

```text
Personal Intelligence OS Product Architecture v2.0
回答：为什么存在、产品是什么
                    ↓
Personal Evolution Architecture v1.0
回答：产品如何持续运行并产生用户价值
                    ↓
Kernel Specification / Detailed Design
回答：事实和模型如何合法变化
                    ↓
Technical Architecture
回答：如何映射为工程系统
```

### 0.2 不构成产品架构继任

本文档不替代 Product Architecture v2.0。Personal Intelligence OS 仍是最高产品理念，Personal Evolution Loop 是该理念的核心运行方式。

“第二自我”可以是长期使用后形成的结果，但不是当前系统的第一性原理。当前第一性原理是：

```text
理解自己
→ 理解世界
→ 做出决策
→ 采取行动
→ 获得反馈
→ 更新模型
→ 重新理解自己与世界
```

### 0.3 Engine 术语宪法

本文档保留“六大核心引擎”的产品命名，但这里的 Engine 表示产品能力系统，不表示一个可以自行保存状态的技术组件。

- 产品能力系统可以跨 Application、AI、Kernel Contract 和 Projection 组合实现；
- Kernel Engine 仍必须无状态，只能返回 Proposal、Patch 或结构化解释；
- Engine 不拥有规范事实，不直接写数据库，不产生已提交 Kernel Event；
- CSE 仍是唯一语义提交权威；
- 具体代码模块、API、数据库和部署方式由下游技术设计决定。

### 0.4 当前执行边界

- `docs/MilestoneDashboard.md` 是项目唯一执行入口；
- 冻结时 `Allowed Next Step` 为 `Closed Beta Preparation`；完成已认证的 CBP2-EX1 集成后，当前 `Allowed Next Step` 为 `Growth Path AI (CBP4)`；
- M1–M6 保持 Frozen，M7 未开放；
- 本文档不授权新增 Engine、修改 Frozen 模块、开发 UI、Earth Online、八岛、AI Agent、Database 或 API；
- 未来任何实现必须先由 Dashboard 开放，再完整遵循 MDS。

---

# 第一部分：System Vision

## 1. 核心定义

RMP Life OS 是一个 AI 驱动的个人进化系统。

它通过：

- 理解自己；
- 理解世界；
- 辅助决策；
- 推动行动；
- 获取反馈；
- 更新个人模型；

形成持续进化闭环。

## 2. 产品不是从工程对象开始

Entity、Event、API、Database 和 Model 是实现个人进化闭环所需的工程语言，不是产品第一性原理。

产品设计顺序必须固定为：

```text
人生问题
→ Personal Evolution Loop
→ 产品能力与用户体验
→ Kernel 语义与治理
→ 技术实现
```

禁止从数据库表、CRUD 页面或单个 AI Prompt 反推产品架构。

## 3. 产品成功标准

RMP 的成功不是任务数量、AI 对话次数、等级或页面数量，而是：

- 用户对自己的理解更准确且可修正；
- 用户能识别哪些世界变化与自己有关；
- 建议更符合用户的价值、能力、资源和情境；
- 用户保留最终选择权并能采取现实行动；
- 系统能从预测与结果的偏差中学习；
- 更新后的个人模型真实影响下一次判断；
- 用户逐渐减少重复错误并形成可复用的人生经验。

---

# 第二部分：Personal Evolution Loop

## 4. 核心循环

```mermaid
flowchart TD
    SELF["理解自己<br/>Self Understanding"]
    WORLD["理解世界<br/>World Understanding"]
    DECISION["做出决策<br/>Decision"]
    ACTION["采取行动<br/>Action"]
    FEEDBACK["获得反馈<br/>Feedback"]
    UPDATE["更新模型<br/>Model Update"]

    SELF --> WORLD --> DECISION --> ACTION --> FEEDBACK --> UPDATE --> SELF
```

这是 RMP 的第一性原理。

## 5. 六个阶段

| 阶段 | 核心问题 | 必要输入 | 产品结果 |
| --- | --- | --- | --- |
| 理解自己 | 我是谁、我重视什么、我现在怎样 | Identity、Value、Capability、Life State、Memory | 可解释的 Self Understanding |
| 理解世界 | 与我有关的世界正在发生什么 | World Observation、时间、来源、用户目标与情境 | Relevant World Understanding |
| 做出决策 | 在价值、资源与风险约束下如何选择 | Self + World + Goal + Options + Prediction | Recommendation + 用户 Decision |
| 采取行动 | 如何把选择变成现实 | Confirmed Decision、Planning、Resource、Next Step | Action 与执行证据 |
| 获得反馈 | 原判断和行动产生了什么结果 | Prediction、Action、Outcome、Evidence | Feedback 与偏差解释 |
| 更新模型 | 我学到了什么、什么需要修正 | Feedback、Experience、Counter-evidence、Confidence | Model Update Proposal 或 No-update |

## 6. 闭环完成条件

一次产品流程只有在以下条件全部满足时才算闭环：

1. 建议基于版本锁定且用途受控的个人 Context；
2. AI 建议与用户最终 Decision 分离；
3. Decision 被合法映射为现实 Action；
4. Action 产生 Outcome 和 Evidence；
5. Feedback 能追溯到原 Context、Prediction、Decision 和 Action；
6. Model Update 经过证据、规则和所需用户确认；
7. 更新后的模型进入下一轮 Context；
8. 历史版本没有被覆盖或抹除。

---

# 第三部分：Six Core Capability Engines

## 7. 六大能力总表

| 产品能力系统 | 产品目标 | 主要读取 | 产品输出 | 禁止 |
| --- | --- | --- | --- | --- |
| Self Intelligence Engine | 帮助用户理解自己 | Identity、Value、Capability、Life State、Memory | Self Understanding、冲突和澄清候选 | 把单次行为改写成稳定人格 |
| World Intelligence Engine | 帮助用户理解相关世界 | World、Goal、State、Location、Time | 相关变化、机会、风险和影响候选 | 把互联网信息直接写成人生事实 |
| Decision Intelligence Engine | 支持用户形成更优选择 | Self、World、Goal、Options、Constraints | Prediction、Trade-off、Recommendation | 替用户做最终决定 |
| Action Execution Engine | 把决定承接为现实行动 | Confirmed Decision、Plan、Resource | Next Best Action Candidate、Action Intent、执行证据 | 建立第二规划状态或直接完成 Action |
| Feedback Learning Engine | 比较预期与现实结果 | Prediction、Decision、Action、Outcome | Feedback、偏差、原因假设、Experience Candidate | 只用成功/失败评价用户能力 |
| Model Evolution Engine | 形成受治理的模型更新 | Feedback、Experience、Memory、Evidence | Model Update Proposal 或 No-update Reason | 直接更新 Personal Model |

## 8. Self Intelligence Engine

目标：帮助用户回答“我是谁”。

覆盖：

- Identity Model：当前身份、人生阶段、角色和相对稳定倾向；
- Value Model：价值排序、原则、意义和长期方向；
- Capability Model：认知、行动、创造、决策等能力及其适用情境；
- Life State Model：职业、财富、健康、关系、学习、精力与情绪的当前状态；
- Memory Model：重要事件、关键经历、人生节点和已验证模式。

它输出 Self Understanding Projection、冲突、未知项和澄清候选，不直接修改 Identity、Capability 或 Memory。

## 9. World Intelligence Engine

目标：帮助用户回答“世界正在发生什么，以及这与我有什么关系”。

覆盖：

- 行业变化；
- 城市与生活环境；
- 社会趋势；
- 技术变化；
- 机会和风险；
- 与当前 Goal、Decision 和 Life State 的相关性。

外部事实必须经过来源、时间、相关性、权限和置信度治理。Earth Online 是该能力的主要产品体验，不是 World Model 的事实权威。

## 10. Decision Intelligence Engine

目标：帮助用户在复杂环境中形成更可解释的选择。

```text
Self Model + Meaning & Values + Life State
+ World Model + Goal + Resource Constraints
→ Options
→ Conditional Prediction
→ Benefit / Cost / Risk / Opportunity Cost
→ Recommendation
→ User-owned Decision
```

系统评价决策过程质量和结果质量时必须分离。好结果不自动证明决策正确，坏结果也不自动证明用户能力不足。

## 11. Action Execution Engine

目标：把用户已经确认的 Decision 变成现实。

这是高频产品入口，但不是新的 Kernel Action Engine。

```text
Confirmed Decision
→ PlanningCoordinator
→ Goal → Stage → Quest → Milestone → Step
→ Next Best Action Candidate
→ User Commit
→ Action Command
→ Kernel / CSE
```

Next Best Action 是建议，不是事实。用户可以接受、调整或拒绝。Action 的规范状态仍只能通过现有合法 Command 和 CSE 改变。

## 12. Feedback Learning Engine

目标：回答“我的选择和行动产生了什么结果”。

它比较：

- 当时 Context；
- 原 Prediction；
- 用户 Decision；
- 实际 Action；
- Outcome；
- 环境变化与随机性。

输出包括 Feedback Proposal、偏差、成功因素、失败原因、竞争解释和 Experience Candidate。

## 13. Model Evolution Engine

目标：回答“我学到了什么，个人模型是否应该改变”。

它是 RMP 的长期护城河，但只拥有更新资格判断和 Proposal 生成责任。

```text
Feedback + Experience + Existing Model
→ Evidence Sufficiency
→ Counter-evidence
→ Confidence / Risk
→ Model Update Proposal
→ User Confirmation or Governed Policy
→ CSE Commit
```

稳定 Identity、Value、Capability 和长期 Memory 默认需要更高证据门槛和用户确认。

---

# 第四部分：Core Models

## 14. 模型责任表

| 模型 | 回答的问题 | 主要内容 | 规范权威 |
| --- | --- | --- | --- |
| Identity Model | 我是谁 | 身份、角色、人生阶段、长期倾向 | Kernel Identity |
| Value Model | 什么对我重要 | 价值排序、原则、意义、愿景 | Kernel Meaning / Value |
| Capability Model | 我在什么情境下能做什么 | 能力主张、证据、限制、趋势 | Kernel Capability Claim / Identity |
| Life State Model | 我现在怎样 | 职业、财富、健康、关系、学习、精力、情绪 | Kernel Life State |
| Goal Model | 我要去哪里 | 目标、成功标准、期限、Meaning 关联 | Kernel Goal；规划层拥有渐进路线 |
| Decision Model | 我为什么这样选择 | Context、Options、Prediction、依据、用户选择 | Kernel Decision |
| Action Model | 我实际做了什么 | Objective、Step、状态、时间、完成证据 | Kernel Action / M6 兼容权威 |
| Feedback Model | 结果与预期有何差异 | Outcome、Variance、Evidence、原因假设 | Kernel Feedback |
| Memory Model | 我从过去学到了什么 | Episode、Decision、Knowledge、Pattern、反证 | Kernel Memory |
| World Model | 与我有关的世界怎样 | Environment、Trend、Opportunity、Risk | Kernel World Observation |

## 15. 模型不变量

```text
Self ≠ State
Capability ≠ 单次表现
Belief ≠ World Fact
Recommendation ≠ Decision
Action Result ≠ Decision Quality
Episode ≠ Validated Memory
AI Inference ≠ Accepted Personal Model
Growth Level ≠ Capability Fact
```

## 16. 模型更新最低要求

任何重要更新必须回答：

- 更新目标是什么；
- 原值和建议值是什么；
- 来源与证据是什么；
- 在什么时间和情境下成立；
- 当前置信度如何；
- 存在哪些反证或替代解释；
- 什么新证据可能推翻它；
- 是否需要用户确认；
- 如何保留旧版本和撤回路径。

---

# 第五部分：Life Event Architecture

## 17. Life Event 定义

所有被系统接受的重要人生变化必须形成 Kernel Event。原始传感器信号、外部资讯、AI 建议、未确认观察和模型更新候选不是已发生 Event。

只有 CSE 在规范变化成功提交后，才能产生表示“已发生事实”的 Kernel Event。

## 18. Event Schema 原则

| 语义组 | 必须表达的内容 |
| --- | --- |
| Identity | Event ID、Event Type、Event Version、Owner、Aggregate、Aggregate Version |
| Time | occurred time、effective time、recorded time |
| Authority | actor、authority、permission snapshot、command reference |
| Meaning | 已接受的最小事实载荷、reason code |
| Evidence | evidence references、source references、confidence reference |
| Trace | correlation、causation、supersedes / correction reference |
| Governance | schema version、sensitivity、retention policy reference |

Event 不复制完整 Prompt、敏感 Context、附件或模型原始输出。

## 19. 六类 Life Event

| Event 类别 | 表达内容 | 示例 |
| --- | --- | --- |
| Self Event | 已接受的身份、价值或稳定能力变化 | IdentityRoleChanged、ValuePriorityConfirmed |
| World Event | 与用户有关的世界观察被接受或失效 | WorldOpportunityRecorded、WorldObservationExpired |
| Decision Event | 决策被开启、选择、取消或复盘 | DecisionCommitted、DecisionReviewed |
| Action Event | 行动被创建、开始、完成或失败 | ActionStarted、ActionCompleted |
| Feedback Event | 现实结果和偏差被接受 | FeedbackRecorded、PredictionVarianceObserved |
| Evolution Event | Experience、Memory 或模型更新被接受 | ExperienceCaptured、ModelUpdateApplied |

具体 Event Type 由下游 Contract 定义，本文档只冻结类别和语义边界。

## 20. Event Lifecycle

```text
Reality Signal / User Input
→ Observation or Intent
→ Command / Proposal
→ Contract + Permission + Version Validation
→ Optional Stateless Engine Calculation
→ Transition Validation
→ CSE Atomic Commit
→ Immutable Kernel Event
→ Projection / Process / Audit
→ Next governed Command when required
```

拒绝、过期或未确认的候选不能伪装成已发生 Event。已提交 Event 不覆盖、不删除；更正使用新 Command、新 Version 和新 Event 表达。

---

# 第六部分：Kernel Runtime

## 21. Runtime 责任

Kernel Runtime 负责将产品 Intent 转换为合法、可追溯的规范变化，而不是运行 UI 或自由生成产品内容。

```mermaid
flowchart LR
    INTENT["Product Intent"]
    COORD["Application Coordinator"]
    FACADE["Kernel Facade"]
    VALIDATE["Contract / Permission / Version"]
    ENGINE["Optional Stateless Engine"]
    CSE["CSE Commit"]
    EVENT["Entity Version + Event + Audit + Outbox"]
    PROJECTION["Purpose-specific Projection"]

    INTENT --> COORD --> FACADE --> VALIDATE --> ENGINE --> CSE --> EVENT --> PROJECTION
```

## 22. 事件进入系统

外部发生的事情首先是 Observation 或 Input，不是 Kernel Event。

```text
External / User Observation
→ Adapter Staging
→ Source / Permission / Freshness Validation
→ Application Command
→ Kernel Validation
→ CSE Commit
→ World / Self / Action / Feedback Event
```

Connector、AI、UI 和 Event Consumer 都不能直接写 Kernel。

## 23. 模型更新触发

已提交的 Feedback 或 Experience 可以由 Process Manager 转换为下一条受治理 Command，但 Engine 不能彼此调用。

```text
FeedbackRecorded
→ Process Manager
→ EvaluateLearning Command
→ Learning / Model Evolution Proposal
→ Evidence and Risk Validation
→ User Confirmation when required
→ ApplyModelUpdate Command
→ CSE Commit
→ ModelUpdateApplied
```

下游失败不回滚已经接受的现实事实，而是形成可重试且幂等的流程状态。

---

# 第七部分：AI Companion Architecture

## 24. AI Companion 定位

AI 不是聊天机器人，也不是用户人生事实的拥有者，而是个人进化伙伴。

AI Companion 是长期产品能力边界；AI Agent 是这些能力在具体场景中的产品化形态。无论存在多少 Agent，都必须共享同一受治理 Context、权限、验证和 Kernel 提交边界。

| 能力角色 | 职责 | 输出 | 不负责 |
| --- | --- | --- | --- |
| Observer | 识别变化、缺失信息和可能相关的观察 | Observation Candidate、Question | 宣布事实已经发生 |
| Interpreter | 分析意义、冲突、模式和可能原因 | Hypothesis、Explanation、Uncertainty | 把解释写成事实 |
| Strategist | 比较选项、预测情景和权衡 | Recommendation、Trade-off、Risk | 替用户 Decision |
| Coach | 把已确认方向转为可行动建议并支持执行 | Next Action Candidate、Reminder、Reflection Prompt | 直接完成 Action 或修改状态 |

## 25. AI Companion 调用链

```text
User Intent
→ Purpose + Permission
→ Version-locked Life Context
→ Observer / Interpreter / Strategist / Coach Capability
→ Structured Candidate
→ Schema + Fingerprint + Evidence + Policy Verification
→ User-visible Advice or Confirmation Request
→ Explicit Command when user accepts a change
```

AI 输出失败、过期、权限变化或指纹不匹配时，不得进入状态提交路径。

## 26. 长期连续性

AI Companion 的连续性来自受治理的 Identity、State、Decision、Action、Feedback、Experience 和 Memory，不来自无限保存聊天内容。

工作上下文、对话记录、长期 Memory 和规范事实必须分离。

---

# 第八部分：Character and Gamification Mapping

## 27. 游戏化定位

角色、等级、装备和战绩不是独立游戏系统的终点，而是 Personal Evolution 的可视化和激励 Projection。

| 游戏化表达 | 对应真实语义 | 数据来源 | 禁止 |
| --- | --- | --- | --- |
| 角色 | Self Model 的用户可见 Projection | Identity、Value、Life State | 用角色皮肤定义 Identity |
| 战绩 | 已完成行动与现实反馈 | Action、Outcome、Feedback、Experience | 用单次胜负定义能力 |
| 装备 | 已获得的成长资产与人生沉淀 | Experience、作品、方法、Memory Projection | 把装备直接写成能力事实 |
| 等级 | 一组透明规则产生的 Growth Projection | 多次行为与已提交证据 | 让等级成为 Kernel Capability 权威 |

## 28. 成长证据原则

- 八岛可以产生行为数据、Outcome 和 Evidence；
- 游戏化规则可以展示进度和鼓励行动；
- 能力结论必须经过情境、时间、重复证据、反证和置信度治理；
- 游戏币、徽章、装备和等级留在产品模块；
- 删除游戏化 Projection 不得导致 Kernel 人生事实丢失。

---

# 第九部分：Earth Online Architecture

## 29. Earth Online 定位

Earth Online 是 World Intelligence 与 Personal Intelligence 的可视化、解释和纠错入口。

它回答：

```text
世界发生了什么？
→ 与我有什么关系？
→ 对我的目标、状态和选择有什么影响？
→ 有哪些机会、风险和可能路径？
→ 我下一步可以考虑什么？
```

## 30. 输入与输出

Earth Online 读取用途专属 Projection：

- Identity 与 Life State；
- Goal 与 Decision；
- World Observation；
- Experience 与 Memory；
- Opportunity、Risk 和 Prediction Candidate。

Earth Online 输出：

- 人生与世界状态展示；
- 相关变化和影响解释；
- 机会、风险和未知项；
- Correction、Observation 或 Decision Intent；
- Next Action Candidate 的产品入口。

## 31. Earth Online 不变量

- 不直接修改 Self、World、Goal、Decision 或 Life State；
- 不把地图元素、角色位置或视觉状态当作人生事实；
- 不成为第二 World Model；
- 不替用户做 Decision；
- 任何事实更正必须回到 Kernel Command；
- 任何行动建议必须保留用户确认并进入合法 Action 链路。

---

# 第十部分：Database Mapping Principles

## 32. 映射目标

Database 是 Personal Evolution Loop 的持久化 Adapter，不是产品架构起点，也不是第七个能力系统。

| 数据平面 | 保存内容 | 权威性 |
| --- | --- | --- |
| Canonical Entity Store | Identity、State、Goal、Decision、Action、Feedback、Experience、Memory、World 的版本 | 规范事实 |
| Immutable Event Ledger | 已提交 Life Event、因果与版本历史 | 不可变事实历史 |
| Business Aggregate Store | Roadmap、Quest、Milestone、Step、游戏化和流程状态 | 所属业务模块权威 |
| Query Projection Store | Earth Online、路径主页、八岛和 AI Context 读模型 | 可重建、非权威 |
| AI Generation Audit | 模型、Prompt、Context 版本、原始结果引用和验证 | 审计事实 |
| Protected Blob Store | 敏感长文本、附件和原始 AI 结果 | 加密受控内容 |
| Search / Vector Index | 全文、Embedding 和排序索引 | 可重建检索设施 |

## 33. 数据原则

- 每个规范事实只有一个写入权威；
- Repository 是唯一持久化边界；
- Entity Version、Event、Audit 和 Outbox 在同一语义提交中保持一致；
- Projection 和向量索引可删除重建；
- Memory 不等于聊天记录或 Embedding；
- 历史更正创建新版本，不覆盖旧事件；
- MVP 保持 Local-first，远端同步不在后端方案确认前实现。

本文档不定义数据库产品、表、字段、索引或迁移脚本。

---

# 第十一部分：API Design Principles

## 34. API 类型

| API 类型 | 目的 | 结果 |
| --- | --- | --- |
| Command | 请求改变状态 | Commit Receipt 或结构化拒绝 |
| Query | 读取用途专属 Projection | View DTO + freshness/version |
| Async AI Job | 执行上下文组装、分析或生成 | Verified Candidate / Invalid / Stale / Failed |
| Event Contract | 传播已接受事实 | 幂等消费与下一受治理流程 |

## 35. API 原则

- UI 只能发送 Intent、Command 或 Query，不直接调用 Kernel Engine、AI Provider 或 Repository；
- Command 必须支持身份、权限、幂等、目标版本、时间与因果追踪；
- Query 不暴露数据库实体或模型自由文本；
- AI Candidate 与用户确认必须分离；
- Event Consumer 需要改变事实时必须发出新 Command；
- Schema、Request Fingerprint、Context Fingerprint、Permission 和 Entity Version 必须校验；
- API Version、Schema Version、Event Version 和 Model/Prompt Version 独立治理；
- 本地进程内 Adapter 与未来网络 API 必须实现相同语义 Contract。

本文档不定义 URL、HTTP 方法、参数名、响应字段或 OpenAPI 文件。

---

# 第十二部分：MVP Implementation Roadmap

## 36. MVP 第一性目标

第一版不是完整人生 AI，也不是完整 Earth Online 或八岛生态。

MVP 只验证：

```text
理解用户
→ 给出个性化建议
→ 用户接受、调整或拒绝
→ 用户行动
→ 反馈
→ 模型更新候选
→ 用户确认或拒绝
→ 下一次建议使用新模型版本
```

## 37. MVP 必须证明

- 系统能形成受证据约束的初始用户理解；
- 个性化建议能够解释为什么适合当前用户；
- AI 不替用户决定；
- 建议能够被现有规划和 Action 链路承接；
- 一个现实结果能形成 Feedback；
- 单次结果不会直接修改稳定 Self 或 Capability；
- Model Update 可接受、拒绝、更正、撤回并保留历史；
- 更新后的模型真实改变下一轮 Context 或建议。

## 38. 当前 Closed Beta 范围

截至 2026-07-26，Dashboard 只允许 Closed Beta Preparation。当前可以验证和准备的是已冻结 M1–M6：

```text
目标理解
→ 结果确认
→ 验证目标
→ Stage
→ Position
→ Blueprint
→ Action
```

Feedback、Learning、Memory 和 Model Update 属于完整 Personal Evolution MVP 的后续闭环，当前未获开发授权。

## 39. 后续 MVP 里程碑顺序

未来只有 Dashboard 开放后，才按 MDS 分模块推进：

1. Feedback Foundation；
2. Experience and Learning；
3. Model Update Governance；
4. Personal Evolution Context；
5. AI Companion Candidate Pipeline；
6. Earth Online 和游戏化 Projection。

该顺序是产品依赖建议，不创建或预先开放任何 Milestone。

## 40. 延期范围

- 完整 Earth Online；
- 八岛完整生态和社交系统；
- 自动外部世界接入；
- 长周期人生预测和数字孪生；
- 主动替用户执行的 Agent；
- 自动修改稳定 Identity、Value 或长期 Memory；
- 多用户比较、人口模型、联邦学习；
- 远端同步和微服务拆分。

## 41. 十年演进方向

```text
Phase 0  Closed Beta：稳定导航与行动基础
Phase 1  Personal Evolution MVP：闭合反馈与模型更新
Phase 2  Personal Model Accumulation：形成长期个人理解
Phase 3  Earth Online：让自我、世界和选择可见、可探索、可纠正
Phase 4  AI Companion：形成连续、受用户主权约束的长期伙伴
Phase 5  Personal Life OS：Personal Evolution 成为十年人生基础设施
```

---

## 42. 正式冻结结论

本文档正式冻结：

- Personal Evolution Loop 作为 RMP 产品运行第一性原理；
- 六大核心能力系统及其产品责任；
- Core Models 的语义边界与 Kernel 权威；
- Life Event 的类别、Schema 原则和生命周期；
- Kernel Runtime 的唯一提交边界；
- AI Companion 的 Observer、Interpreter、Strategist、Coach 四类能力；
- 游戏化作为真实成长 Projection 和 Evidence 的映射；
- Earth Online 作为 World/Personal Intelligence 的可视化与纠错入口；
- Database 和 API 作为 Personal Evolution Loop 的技术映射；
- MVP 与当前 Closed Beta 的严格分离。

本文档冻结产品运行架构，不冻结代码、数据库字段、API 端点、JSON Schema、Prompt、Provider、物理部署或未获 Dashboard 授权的模块。
