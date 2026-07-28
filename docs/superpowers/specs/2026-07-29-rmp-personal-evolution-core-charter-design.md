# RMP Personal Evolution Core Charter v1.0

中文名：RMP 个人进化核心总纲 v1.0

Status: FROZEN

Authority: FROZEN CROSS-ARCHITECTURE CONCEPTUAL CHARTER; NON-CANONICAL FOR RUNTIME STATE

Upstream Mission Authority: `docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md`

Theory Authority: `docs/superpowers/specs/2026-07-27-personal-evolution-theory-design.md`

Theory Supplement: `docs/superpowers/specs/2026-07-28-personal-evolution-science-principles-design.md`

Kernel Authority: `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Specification-v2.0.md`

Kernel Detailed Authority: `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Detailed-Design-v1.1.md`

Operating Authority: `docs/RMP-Life-OS-Personal-Evolution-Architecture-v1.0.md`

Runtime Reference: `docs/RMP-Life-OS-Personal-Evolution-Architecture-v1.1.md`

Architecture Review: `docs/PersonalEvolutionCoreCharterReview.md`

Freeze Record: `docs/PersonalEvolutionCoreCharterFreezeRecord.md`

Implementation Authority: NONE

Date: 2026-07-29

---

## 0. 文档定位

### 0.1 核心定义

RMP Personal Evolution Core 是贯穿 Personal Intelligence OS、Personal Evolution Theory、Kernel、Runtime 与产品体验的生命规律总纲。

它描述：

> 同一用户如何从当前个人语境出发，在自主确认的方向上识别进化差距、选择动态路径、采取现实行动、吸收真实反馈、形成受证据约束的学习，并经过连续性、方向校准与人类治理形成下一版本的自己。

它管理的不是事情完成了多少，而是：

> 用户对自己和世界的理解，是否因为现实而变得更准确；用户的选择与行动，是否因此变得更自主、更有效、更可持续。

### 0.2 为什么称为 Core，而不是新 Kernel

Personal Evolution Core 是产品哲学和跨架构解释意义上的核心，不是技术架构、运行时或事实权威意义上的第二 Kernel。

它：

- 统一解释 RMP 各层为何共同服务个人进化；
- 给出从 Current Self 到 Successor Self 的完整生命循环；
- 将通俗产品语言映射到现有 Frozen Authority；
- 冻结不得被产品、AI 和游戏化违反的生命规律。

它不：

- 新增 Entity、Engine、Command、Event 或状态机；
- 拥有 Goal、Decision、Action、Memory 或任何人生事实；
- 建立第二套 Planning、Runtime、Memory 或 Identity 系统；
- 替代现有 Frozen Product、Theory、Kernel 或 Evolution Architecture；
- 定义数据库、API、UI、Provider、Prompt 或代码；
- 构成当前实现授权。

### 0.3 品牌隐喻边界

可以使用以下品牌隐喻：

- AI 是大脑；
- 游戏化是心脏；
- 行动系统是身体；
- 记忆系统是 DNA；
- Personal Evolution Core 是生命运行规则。

但隐喻只用于解释产品协作关系，不代表事实所有权或运行权限。

AI 不是事实权威，游戏化不是进化证据，行动系统不能绕过 Decision，记忆系统不能自动定义用户。

---

# 第一部分：权威位置

## 1. 架构关系

```text
Personal Intelligence OS
定义：RMP 为什么存在

Personal Evolution Core Charter
定义：一个人如何从当前版本持续走向未来版本
性质：跨理论、Kernel、Runtime 和产品的统一解释总纲

Personal Evolution Theory
定义：什么变化才算进化

Personal Evolution Science Principles
定义：进化如何保持连续、对齐、适应和主体性

Personal Intelligence Evolution Kernel
定义：人生事实、合法变化、Event 和唯一所有权

Personal Evolution Architecture
定义：理解、决策、行动、反馈和更新如何协作

RMP Life OS
定义：用户如何体验这套生命规律
```

Core Charter 是横向总纲，不是新增的纵向运行层。

## 2. 冲突解决规则

发生概念冲突时：

1. 产品使命与用户价值，以 Personal Intelligence OS Product Architecture 为准；
2. 什么构成进化，以 Personal Evolution Theory 与 Science Principles 为准；
3. Entity、Authority、合法变化、Event 和状态机，以 Kernel Specification / Detailed Design 为准；
4. 运行协作，以 Personal Evolution Architecture 为准；
5. 规划层级与入口，以 `Goal → Stage → Quest → Milestone → Step` 和 PlanningCoordinator 为准；
6. 本总纲不得通过通俗表述改变任何上游领域权威。

## 3. 总纲拥有的内容

总纲只拥有三类内容：

### 3.1 核心命题

RMP 管理的不是任务，而是人在现实中的可验证变化。

### 3.2 统一循环

将 Current Personal Context、Evolution Direction、Gap、Path、Decision、Action、Feedback、Learning、Model Update 与 Successor Personal Context 串成一条可解释生命循环。

### 3.3 概念映射

说明每个通俗概念由哪个既有权威承接，以及它明确不是什么。

---

# 第二部分：第一性原理

## 4. 人为什么需要个人进化核心

人生活在认知有限、环境变化、价值冲突、结果不确定且反馈长期延迟的现实世界中。

普通工具通常只管理：

```text
Goal
→ Task
→ Completion
```

但任务完成不能回答：

- 方向是否仍然正确；
- 选择依据是否可靠；
- 行动是否真正改变现实；
- 成功来自能力、策略、环境还是运气；
- 失败应修改预测、策略、执行方式还是目标；
- 学习是否能迁移；
- 用户是否真的成为了自己认同的新版本。

RMP 因此管理：

```text
Personal Context
→ Direction
→ Gap
→ Decision and Path
→ Reality Action
→ Outcome and Evidence
→ Learning
→ Governed Model Update
→ Successor Personal Context
```

## 5. 个人进化的最低条件

一次变化只有同时满足以下条件，才能成为个人进化候选：

- 用户方向对齐；
- 经过现实行动和反馈；
- 有可追踪证据；
- 事实、解释、假设和未知被区分；
- 具有一定可迁移性和持续性；
- 没有以不可接受的健康、关系、资源或主体性损耗为代价；
- 高影响更新经过所需用户确认；
- 可以被反证、修正、撤回和重新解释；
- 新版本与旧版本保持历史连续性。

## 6. 核心不等式

```text
Task Completion ≠ Personal Evolution
Model Update ≠ New Self
Capability Growth ≠ Life Progress
Positive Outcome ≠ Correct Decision
Failure Outcome ≠ Personal Defect
Future Self ≠ Current Identity Fact
Game Progress ≠ Reality Evidence
AI Recommendation ≠ User Decision
```

---

# 第三部分：Personal Evolution Core Loop

## 7. 完整生命循环

```mermaid
flowchart TD
    CONTEXT["Current Personal Context<br/>当前版本与现实处境"]
    DIRECTION["User-confirmed Evolution Direction<br/>意义、目标与未来身份方向"]
    GAP["Evolution State and Gap<br/>差距、瓶颈候选与关键未知"]
    CHALLENGE["Challenge and Path Candidates<br/>当前阶段路径候选"]
    DECISION["User Decision<br/>接受、调整或拒绝"]
    PLAN["PlanningCoordinator<br/>当前唯一规划链"]
    PREDICT["Prediction and Key Action<br/>预期与现实行动"]
    OUTCOME["Outcome and Evidence<br/>现实结果与证据"]
    REVIEW["Feedback and Failure Review<br/>误差与竞争解释"]
    LEARNING["Experience and Learning Candidate<br/>有边界的学习候选"]
    UPDATE["Model Update Proposal<br/>最小、可逆更新"]
    GOVERN["Alignment and Human Governance<br/>方向、连续性与用户确认"]
    SUCCESSOR["Successor Personal Context<br/>下一版本或不更新"]

    CONTEXT --> DIRECTION --> GAP --> CHALLENGE --> DECISION --> PLAN
    PLAN --> PREDICT --> OUTCOME --> REVIEW --> LEARNING --> UPDATE --> GOVERN --> SUCCESSOR
    SUCCESSOR --> DIRECTION
```

这不是第二套 Kernel 闭环。每一步都映射到既有 Entity、Projection、Engine、Coordinator 或 Governance。

## 8. Current Self 的正式语义

“当前自我”不是单一 Self State，也不是一张静态人物卡。

正式使用 `Current Personal Context`，它可以包含：

- 已接受的 Identity、Value 与 Capability Claim；
- 当前 Life State；
- 当前 Belief 与相关 World Observation；
- 当前 Goal、Decision、Action 与资源约束；
- 相关 Experience、Memory 与历史版本；
- 当前目的下的 Evolution State Projection；
- 来源版本、新鲜度、冲突和未知项。

## 9. Future Self 的正式语义

Future Self 是用户确认的方向表达，不是未来已经存在的事实对象。

```text
Meaning
→ Value
→ Vision
→ Future Identity Direction
→ Goal
```

AI 可以帮助具体化、指出冲突、呈现代价和提出可能版本，但不能替用户决定应该成为什么人，也不能把 Future Identity 直接写入 Current Identity。

## 10. Evolution Gap 的正式语义

Evolution Gap 是当前 Personal Context 与用户确认方向之间的结构化差异，包括：

- 结果差距；
- 能力差距；
- 知识与认知差距；
- 资源差距；
- 环境和机会差距；
- 行为稳定性差距；
- Alignment Gap；
- 待验证假设和关键未知项。

Gap 是 Projection 与 Hypothesis 的组合，不是人的缺陷，也不是独立 Kernel Entity。

## 11. Evolution Path 的正式语义

Path 是根据当前信息形成的动态规划，不是固定人生等级树。

正式层级：

```text
Goal
→ Stage
→ Current Quest
→ Milestones
→ Current Milestone Steps
```

生成纪律：

- 初次只生成 Goal、Roadmap 和 Stage 骨架；
- 定位完成后只生成当前唯一 Quest；
- 进入 Quest 后才生成 Milestones；
- 进入单个 Milestone 后才生成 Steps；
- 不首次生成全部未来关卡或详细任务；
- 所有规划必须经过 PlanningCoordinator；
- Level、地图节点和升级路线只能是产品 Projection。

## 12. Key Action 的正式语义

进化行动不是普通待办，而是有现实意图、选择依据、预期和可观察结果的改变尝试：

```text
Direction
→ Decision
→ Prediction
→ Action Intent
→ Commitment
→ Reality Action
→ Outcome
```

Challenge 是可接受、调整或拒绝的 Recommendation；Deep Focus 是产品执行环境；AI Next Step 是候选建议；只有经合法入口接受的 Action 才是规范事实。

## 13. Feedback、Learning 与 Identity Transition

```text
Action and Outcome
→ Feedback
→ Experience
→ Learning Candidate
→ Repeated and Cross-context Validation
→ Capability Update Proposal
→ Identity Implication or No Identity Change
→ Explicit User Governance when required
→ Successor Model Version
```

一次成功、一次失败、连续天数或产品奖励都不能直接证明 Capability 或 Identity 改变。

## 14. Successor Self 的正式语义

New Self 不是系统创造的新人物，而是同一 Human Agent 的后继 Personal Context。

每次高影响 Self Transition 必须能够说明：

- Changed：哪些主张发生变化及原因；
- Preserved：哪些内容仍然有效；
- Unresolved：哪些冲突、边界和未知仍需验证；
- Lineage：新版本引用哪个旧版本；
- Governance：用户如何确认、纠正或拒绝。

证据不足时，“不更新稳定模型”是合法且可能更正确的结果。

---

# 第四部分：七类核心能力

## 15. 能力总表

| 核心能力 | 回答的问题 | 正式承接 | 明确不是什么 |
| --- | --- | --- | --- |
| Self Understanding | 我现在是谁、处于什么状态？ | Self、Belief、Life State、Context | 单一 Self State 或 AI 人物标签 |
| Evolution Direction | 我想创造什么未来？ | Meaning、Value、Goal、Future Identity Direction | 独立 Future Self Entity |
| Gap Understanding | 当前与方向之间差在哪里？ | Evolution State、Gap Projection、Bottleneck Hypothesis | 缺陷事实或 Gap Engine 权威 |
| Path Formation | 当前应走哪一段路径？ | PlanningCoordinator 与固定规划层级 | 第二规划系统或人生等级树 |
| Reality Action | 当前采取什么现实行动？ | Decision、Prediction、Action、Commitment | 自动写事实的 Evolution Action Engine |
| Feedback and Learning | 现实说明了什么？ | Outcome、Feedback、Experience、Learning、Causal、Model Update | 成败评分或自动身份升级 |
| Evolution Memory | 过去如何改善下一轮？ | Memory、Evidence、History、Version、Event | 第二 Memory Layer |

七类能力是生命规律中的职责域，不意味着新增七个 Kernel Engine。

## 16. Self Understanding

原通俗 Self Model 内容必须按权威拆分：

### 16.1 Identity

进入用户拥有并受治理的 Self / Identity。系统不能根据职业、完成记录或游戏状态自动授予身份。

### 16.2 Capability

稳定能力进入带情境和证据边界的 Capability Claim；短期能力表现进入 Life State。Capability 不是无条件总分。

### 16.3 Resource

时间、金钱、精力与注意力进入 Life State / Resource Availability；环境、机会和人脉进入 World Context。Resource 不全部属于 Self。

### 16.4 Behavior Pattern

行为模式必须经过多次 Experience、跨时间或情境证据与反证检查，才能形成 Memory Candidate 或 Self Claim。一次拖延、焦虑或高效表现不能定义人格。

## 17. Evolution Direction

方向必须持续接受 Alignment Review：

- Meaning 与 Value 是否仍一致；
- 用户是否仍愿意成为该方向上的自己；
- 现实环境和责任是否变化；
- 健康、注意力、精力、财务和关系代价是否可接受；
- 所谓进步是否改善现实，而不只是指标；
- 用户是否仍保留暂停、拒绝和重新选择的权利。

## 18. Gap Understanding

系统可以提出 Bottleneck Hypothesis 和 Challenge Candidate，但必须保留：

- 支持证据；
- 竞争解释；
- 反证；
- 可控与不可控因素；
- 错误判断成本；
- 下一验证方式；
- 用户接受、调整或拒绝路径。

## 19. Path Formation

Path Formation 只编排用户确认的当前必要层级。它不能：

- 把 Future Identity 自动拆成完整任务树；
- 建立 `Level 1–4` 人生等级事实；
- 将 AI 自由文本直接保存为 Path；
- 绕过 PlanningCoordinator；
- 覆盖用户已确认的历史版本。

## 20. Reality Action

Action 必须能够追溯到：

- 用户确认的 Goal 或现实意图；
- 当时的 Decision Context；
- 预期结果或学习目的；
- Commitment 与资源条件；
- 实际 Outcome 和 Evidence。

Action 的价值不仅是完成，还包括产生能够改善下一轮理解的现实信息。

## 21. Feedback and Learning

现实反馈必须区分：

- 预测或模型错误；
- 策略错误；
- 执行或承诺未成立；
- 环境或约束变化；
- 混合原因或证据不足。

失败分类只是 Hypothesis。Learning Candidate 必须包含适用条件、来源、支持证据、反证、竞争解释、置信度、未知项和下一验证方式。

## 22. Evolution Memory

不新建第二个 Evolution Memory Layer：

| 通俗表达 | 正式映射 |
| --- | --- |
| Experience Memory | Experience |
| Decision Memory | Decision + Context + Prediction + Outcome |
| Failure Memory | Experience / Memory Candidate，保留失败假设与未知项 |
| Success Pattern | 多次证据支持的 Memory Candidate |
| Growth History | Version + Event + Audit Timeline |

Memory 的价值不是保存更多，而是让下一轮 Context、Decision、Prediction 和 Recommendation 真正不同。

---

# 第五部分：产品服务关系

## 23. 产品映射

| 产品能力 | 服务 Core 的方式 | 不得成为 |
| --- | --- | --- |
| AI | 理解 Context、分析 Gap、提出选择、解释反馈 | 人生事实来源或最终决策者 |
| 游戏化 | 让行动、反馈和阶段进展更可见 | 能力、身份或人生价值证明 |
| 行动系统 | 承接用户确认的现实行动 | 普通任务堆积系统 |
| 记忆系统 | 让过去经验改善下一次判断 | 无限保存或自动定性用户 |
| Earth Online | 可视化当前世界、路径和模型变化 | 第二人生事实系统 |
| 路径主页 | 显示当前唯一 Quest 和下一关键步骤 | 第二规划入口 |
| 八岛 | 提供行动、训练、反馈、复盘和恢复环境 | 自动成长工厂 |
| 角色系统 | 映射已确认的身份与成长轨迹 | Identity 事实来源 |
| 宠物、装备、徽章 | 表达陪伴、进度和产品成就 | Capability 证据 |
| AI Agent | 提供候选、提醒、解释和复盘 | 自动运行用户人生 |

## 24. AI 边界

AI 可以：

- 理解受控 Context；
- 提出 Gap、Bottleneck、Challenge 和 Path Candidate；
- 分析 Option、Prediction、Tradeoff 和风险；
- 比较 Outcome 与 Prediction；
- 提出 Failure、Causal、Learning 和 Model Update Hypothesis；
- 解释新旧版本的变化关系。

AI 不能：

- 直接修改任何人生事实；
- 替用户定义 Meaning、Future Identity 或最终 Decision；
- 自动提交 Goal、Action、Memory、Capability 或 Identity 更新；
- 把自身对话历史当成已确认 Memory；
- 利用情绪、游戏奖励或产品环境强迫用户继续。

## 25. 游戏化边界

XP、等级、徽章、装备、成就、宠物、金币、宝箱、战力和排行榜只能属于产品表现与激励层。

它们可以：

- 展示产品内进度；
- 增强反馈可见性；
- 支持用户反思；
- 映射已经被接受的成长证据或产品成就。

它们不能：

- 创建 Capability 或 Identity；
- 证明现实世界能力；
- 修改 Kernel State；
- 替代 Meaning 与 Reality Feedback；
- 把使用 RMP 本身当作个人进化。

---

# 第六部分：不可违反的生命规律

## 26. 十项核心不变量

1. 用户是进化方向的最终所有者。
2. Future Self 是方向，不是系统强加的标准答案。
3. Evolution Gap 是差异和未知，不是人的缺陷。
4. Decision 是当前最佳假设，可以继续、调整、放弃或替代。
5. Path 是动态路线，不是固定人生等级树。
6. Action 必须连接现实意图、预测和可观察结果。
7. Outcome 不能直接证明能力、身份或因果。
8. Learning 必须保留适用条件、反证和竞争解释。
9. Identity Evolution 必须保持版本连续并由用户显式确认。
10. 游戏反馈、产品使用和平台留存永远不能代替现实进化。

## 27. 五项系统级禁止

严禁建立：

- 第二 Self、Goal、Decision、Action 或 Memory 权威；
- 第二套规划层级或绕过 PlanningCoordinator；
- 自动 Capability / Identity 升级机制；
- 用 XP、等级、战力、连续天数证明现实成长；
- 用 AI 推荐直接提交规范人生变化。

## 28. 合法变化原则

本总纲中的任何通俗“升级”最终都必须还原为：

```text
Authorized Actor
→ Legal Command
→ Correct Aggregate
→ Precondition and Evidence Check
→ Required Human Governance
→ CSE Commit
→ New Entity Version
→ Kernel Event
→ Audit and History
```

Engine Output、AI Output、Projection 和游戏状态都不等于 Accepted Fact。

---

# 第七部分：验收标准

## 29. 单次 Personal Evolution Cycle 验收

一次完整循环至少能够回答：

1. 当前使用的是哪个 Personal Context 版本？
2. 用户确认的 Direction 是什么？
3. Gap 中哪些是事实、推断、假设和未知？
4. 为什么当前 Challenge 或 Action 值得选择？
5. 用户是否接受、调整或拒绝？
6. 行动前预测了什么？
7. 现实中实际发生了什么？
8. Prediction 与 Outcome 有什么误差？
9. 失败属于预测、策略、执行、环境还是未知？
10. 提炼出了什么有边界的 Learning Candidate？
11. 是否有足够证据修改 Capability、Belief、Memory 或 Identity？
12. 用户是否完成所需确认？
13. 新版本改变了什么、保留了什么、还有什么未解决？
14. 下一轮建议是否真正引用了新版本？

## 30. 最小成功闭环

```text
Personal Context V1
→ 一个可解释的 Gap 或 Bottleneck Hypothesis
→ 一个可选择的 Challenge / Action Candidate
→ 用户接受、调整或拒绝
→ 现实行动和 Outcome
→ Prediction Error 与 Reflection
→ 一个有边界的 Learning / Strategy Update Proposal
→ 用户接受或拒绝
→ Personal Context V2
→ 下一次建议明确使用 V2 中的新理解
```

如果证据不足，系统保留 V1 并记录“不更新”的原因，也可以构成正确闭环。

## 31. 总纲完成度验收

本总纲只有在满足以下条件时才可以冻结：

- Core 被明确为横向解释总纲，而不是第二 Kernel；
- 原六个 Kernel 和隐藏第七层已全部映射到既有权威；
- Future Self、Gap、Path、Action、Feedback 和 Memory 没有产生第二事实源；
- PlanningCoordinator 仍是规划链唯一入口；
- Capability 与 Identity 不会被行动次数或游戏状态自动升级；
- New Self 保持版本连续性、证据链和用户治理；
- AI、游戏化、Earth Online、路径主页、八岛和角色系统均保持上层消费者身份；
- 没有授权技术架构、数据库、API、UI、Prompt、Engine 或代码；
- 当前 Dashboard Gate 没有改变。

---

# 第八部分：当前范围

## 32. 当前交付边界

当前 Milestone Dashboard 的 Allowed Next Step 仍为：

```text
Closed Beta Preparation
```

本文档：

- 不开放 M7；
- 不修改 M1–M6 Frozen 模块；
- 不建立 Exception Rule；
- 不授权开发任何新模块；
- 不构成 Kernel Detailed Design、Technical Architecture 或 Implementation Plan；
- 只冻结获批后可作为全产品共同遵守的概念总纲。

## 33. 最终一句话

> RMP 不以完成更多任务定义成长，而以用户在自主方向上通过现实行动获得反馈、形成受证据约束的学习，并使下一版本的理解、选择和行动真正不同，定义个人进化。
