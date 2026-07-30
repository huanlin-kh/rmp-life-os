# RMP Life OS Personal Evolution Enhancement Responsibilities Specification v1.0

中文名：RMP Life OS 个人进化增强职责规范 v1.0

Status: FROZEN

Authority: FROZEN CROSS-CUTTING PRODUCT AND AI RESPONSIBILITY SPECIFICATION; NON-CANONICAL FOR KERNEL FACTS AND RUNTIME STATE

Upstream Product Authority: `docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md`

Theory Authority: `docs/superpowers/specs/2026-07-27-personal-evolution-theory-design.md`

Science Principles Authority: `docs/superpowers/specs/2026-07-28-personal-evolution-science-principles-design.md`

Kernel Authority: `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Specification-v2.0.md`

Evolution Experience Authority: `docs/superpowers/specs/2026-07-29-rmp-life-os-evolution-experience-architecture-design.md`

Architecture Review: `docs/PersonalEvolutionEnhancementResponsibilitiesReview.md`

Freeze Record: `docs/PersonalEvolutionEnhancementResponsibilitiesFreezeRecord.md`

Design Date: 2026-07-29

Freeze Date: 2026-07-30

Type: Cross-cutting Product and AI Responsibility Supplement

Implementation Authorization: NONE

---

# 0. 文档目的

本规范补充 RMP Life OS 在个人进化过程中的四项跨层职责：

1. 真实成长如何被准确表达；
2. 长期变化如何形成连续的人生叙事；
3. AI 如何主动发现值得关注的变化；
4. 失败、停滞或资源不足后，用户如何恢复选择能力并继续适应。

本规范不替代 Personal Evolution Kernel，不创建新的事实系统，也不授权数据库、API、UI、算法或代码实现。

四项职责的正式名称为：

- Growth Representation Responsibility（成长表达职责）；
- Evolution Story Continuity Responsibility（进化故事连续性职责）；
- Proactive Evolution Insight Responsibility（主动进化洞察职责）；
- Adaptive Recovery Responsibility（适应性复原职责）。

---

# 第一部分：规范定位与权威关系

## 1. 规范性质

本规范是现有冻结架构的职责补充，而不是新的系统分层。

它只回答：

> Kernel 已治理的事实、可重建投影、AI 候选输出与用户体验，应如何协作，才能让成长被理解、保持连续、得到主动提示，并在失败后获得复原支持？

它不回答技术实现问题，也不改变任何既有事实权威、状态机或规划入口。

## 2. 不建立新的 Enhancement Layer

原提案中的四个业务问题成立，但不应被建模为四个新 Layer 或 Engine：

- Growth Projection 已由 Evolution State Projection 与 Experience Representation Profile 承担；
- AI Intelligence 已是现有架构组成；
- Evolution Experience Architecture 已定义事实到体验的表现边界；
- Failure Learning、Adaptive Evolution、Decision Revision 与 Recovery Support 已提供复原基础；
- Motivation 是用户心理结果，不是系统权威层。

因此，本规范不建立新的“五层进化架构”，也不创建第二套 Growth State、第二套规划结构或重复的 Kernel Engine。

## 3. 权威链

```mermaid
flowchart TD
    R["Reality<br/>产生行为、选择、环境与结果"]
    K["Personal Evolution Kernel<br/>治理规范人生事实与合法变化"]
    P["Rebuildable Projections<br/>计算状态、趋势、差距与表现依据"]
    AI["AI Intelligence<br/>形成洞察、假设、建议与提案"]
    E["Evolution Experience<br/>表达成长、叙事与复原支持"]
    U["User Authority<br/>确认意义、方向、身份与人生选择"]

    R --> K
    K --> P
    P --> AI
    P --> E
    AI --> E
    E --> U
    U --> R
```

## 4. 各组成的权限边界

| 组成 | 可以做什么 | 不能做什么 |
| --- | --- | --- |
| Reality | 产生现实变化与证据 | 不自动成为系统中的规范事实 |
| Kernel | 接纳、治理、追踪和更新规范事实 | 不保证用户已经真实成长；不负责游戏表现 |
| Projection | 从已接受记录计算状态与趋势 | 不保存第二套人生事实 |
| AI | 理解、分析、预测并提出候选解释 | 不直接修改 Kernel；不定义用户身份 |
| Experience | 让成长、连续性和复原过程可感知 | 不根据等级、装备或叙事标签反向定义人生 |
| User | 确认意义、方向、身份和关键人生选择 | 用户确认不能把缺乏证据的推断伪装成客观事实 |

## 5. Kernel 不是 Reality 本身

Reality 产生行为、环境、结果和证据。Kernel 负责规范事实的接纳、权限、版本、事件与合法变化治理。

因此：

```text
Reality Change
≠
Automatically Accepted Kernel Fact
```

同样：

```text
Kernel Record
≠
Guarantee of Real Growth
```

Kernel 可以确认记录、证据和经过合法流程接受的模型变化，但不能替现实宣告用户已经成长。

## 6. 正式概念归属

| 原提案概念 | 正式归属 | 原因 |
| --- | --- | --- |
| Growth State Projection Layer | Growth Representation Responsibility | 已有 Projection 能力，不需要第二事实状态 |
| Life Chapter System | Evolution Story Continuity Responsibility | 长期叙事是可重建、用户确认的表达，不是新规划层级 |
| Evolution Insight Engine | Proactive Evolution Insight Responsibility | 复用既有 Context、Causal、Decision、Learning 与 Model Update 能力 |
| Recovery System | Adaptive Recovery Responsibility | 复用 Failure Learning、Resource / Life State 与 Decision Revision |

## 7. 规划命名约束

正式规范不采用 Life Chapter / 人生章节作为规划结构。

RMP 的唯一规划层级保持：

```text
Goal → Stage → Quest → Milestone → Step
```

长期人生叙事统一使用：

```text
Evolution Story Segment
进化故事阶段
```

Evolution Story Segment 是叙事投影，不拥有 Goal、Stage、Quest、Milestone 或 Step，不创建新的规划入口，也不参与规划状态转换。

---

# 第二部分：Growth Representation Responsibility

## 8. 定义

成长表达职责回答：

> Kernel 接受的变化，可以被表达为什么成长状态？

它将已接受记录转换成用途专属、可重建、带证据等级与不确定性的表达结果，供 AI 与 Evolution Experience 使用。

## 9. 输入

- 已提交的 Kernel Event；
- 已接受的 Action、Outcome、Experience 与 Learning；
- Capability Claim 及其证据；
- Evolution State Projection；
- Self 与相关模型的历史版本；
- 时间范围、来源、置信度和版本信息。

## 10. 处理

成长表达职责可以：

1. 聚合指定时间范围内的变化；
2. 区分事实、推断、趋势与体验表现；
3. 计算变化方向、稳定性、速度和证据充分度；
4. 形成可重建的 Experience Representation Profile；
5. 标记哪些结果可进入体验表现，哪些只能作为候选解释；
6. 向 AI 和 Evolution Experience 提供同源、可追溯的表达依据。

## 11. 输出

- Growth Trend；
- Evolution Direction Candidate；
- Representation Eligibility；
- Evidence Summary；
- Uncertainty；
- Experience Representation Profile。

所有输出都是 Projection 或 Candidate，不是新的 Kernel Entity。

## 12. 核心判断规则

```text
行为发生 ≠ 能力已经提升
能力证据增加 ≠ 身份已经改变
成长表现 ≠ 人生事实
```

数量可以成为证据的一部分，但不能单独完成能力或身份判定。

例如：

```text
完成 10 次深度工作
```

可以支持“专注行为频率增加”的趋势表达，但不能自动推导为“专注能力 +5”。

## 13. 禁止事项

成长表达职责禁止：

- 创建可写的第二套 Growth State；
- 使用固定算术直接证明能力变化；
- 根据等级、经验、装备或晶石反推 Capability；
- 将行为数量直接等同于 Identity Transition；
- 覆盖 Kernel 记录；
- 绕过来源、证据、置信度与版本规则。

---

# 第三部分：Evolution Story Continuity Responsibility

## 14. 定义

进化故事连续性职责回答：

> 用户在时间中经历了怎样的变化，这些变化为何仍属于同一个持续演化的人？

它继承 Self Continuity Principle，把分散的版本、经历、学习和转折组织成用户能够理解和确认的长期叙事。

## 15. 输入

- Self Model 历史版本；
- Goal、Decision、Action 与 Outcome；
- Experience、Learning 与 Memory；
- Identity Transition Candidate；
- Evolution State Projection；
- 用户确认的意义、变化原因与转折点。

## 16. 处理

进化故事连续性职责可以：

1. 连接过去自我、当前自我与未来方向；
2. 识别持续主题、重要转折与未完成变化；
3. 保存为什么改变、什么没有改变、哪些旧经验仍然有效；
4. 形成可编辑、可撤回、可重建的叙事投影；
5. 邀请用户确认叙事名称、意义和边界；
6. 在用户否认或修正后保留版本关系，而不是覆盖历史。

## 17. 输出

- Evolution Story Segment；
- Transition Narrative；
- Continuity Link；
- Turning Point Candidate；
- User-confirmed Story Meaning。

## 18. 与规划系统的关系

一个 Evolution Story Segment 可以引用多个 Goal、Stage、Quest、Experience 或 Memory，但不能拥有、创建或修改它们。

```text
Evolution Story Segment
→ references planning and life records
→ does not become a planning parent
```

## 19. 禁止事项

进化故事连续性职责禁止：

- 建立第二套 Goal 或规划层级；
- 让 AI 自动宣布用户进入某个人生阶段；
- 依据年龄预设线性人生路线；
- 将不同故事阶段解释成高低等级；
- 用叙事名称修改 Self Model；
- 把用户人生强行压缩成单一英雄叙事；
- 因用户停止使用产品而判定故事中断或进化失败。

---

# 第四部分：Proactive Evolution Insight Responsibility

## 20. 定义

主动进化洞察职责回答：

> 系统在什么条件下，可以主动指出一个可能重要的变化？

它不是新的 Kernel Engine。它复用已有 Context、Causal、Decision、Learning、Prediction 与 Model Update 能力，并为主动输出增加授权、证据、时效、相关性和打扰控制。

## 21. 输入

- 带时间与版本的 Context；
- Evolution State 与 Growth Trend；
- 行动、结果和决策历史；
- Alignment Review；
- World Observation 及其来源和新鲜度；
- 用户授权、主动提醒偏好与已关闭主题；
- 近期已发送洞察和用户反馈。

## 22. 处理

主动进化洞察职责可以：

1. 发现重复行为模式；
2. 检测 Goal、Meaning、Value 与行动之间的 Alignment Tension；
3. 识别能力证据、资源与环境变化；
4. 形成可能的 Identity Reflection Candidate；
5. 发现与用户已确认方向相关的机会或风险；
6. 检查证据、置信度、时效性、相关性与打扰成本；
7. 在证据不足时明确输出 Unknown 或 Insufficient Evidence。

## 23. 输出

主动输出仅限：

- Insight；
- Hypothesis；
- Prediction；
- Recommendation；
- Proposal；
- Unknown；
- Insufficient Evidence。

身份类输出统一表达为：

```text
Identity Reflection Candidate
```

目标偏移类输出统一表达为：

```text
Alignment Tension Candidate
```

## 24. 主动触发条件

一次主动洞察必须同时满足：

1. 用户已经授权该类主动帮助；
2. 洞察与用户当前方向或安全直接相关；
3. 达到最低证据阈值；
4. 来源、时间和不确定性可见；
5. 同类洞察不处于冷却期；
6. 没有被用户关闭或明确否认；
7. 用户能够忽略、纠正或完全关闭该能力。

如果任一必要条件不满足，默认不主动输出。

## 25. 机会洞察约束

Opportunity Discovery 必须引用可追溯且仍具时效性的 World Observation。

```text
User Direction
+ Relevant Capability Evidence
+ Fresh World Observation
→ Opportunity Hypothesis
```

机会洞察始终是 Hypothesis 或 Recommendation，不能成为对世界或用户未来的确定判断。

## 26. 禁止事项

主动进化洞察职责禁止：

- 新增 Kernel Engine；
- 自动写入或修改 Kernel；
- 将相关性表达成因果关系；
- 把身份形成候选表达成既成事实；
- 在缺乏 World Observation 时生成机会事实；
- 使用持续监控、羞耻或恐惧制造心理压力；
- 在用户拒绝后换一种表达重复推送；
- 替用户作出 Goal、Direction、Identity 或 Decision。

---

# 第五部分：Adaptive Recovery Responsibility

## 27. 定义

适应性复原职责回答：

> 当结果不符合预期时，用户如何恢复资源与选择能力，并决定是否继续、调整、暂停或退出？

失败不是人格证明。复原也不等于强制重试。

## 28. 输入

- Decision、Prediction、Action 与 Outcome；
- Feedback 与 Failure Learning；
- Resource、Attention、Emotion 与 Life State；
- Environment Constraint；
- 用户当前意愿、安全边界与可用支持。

## 29. 失败分类

失败分类沿用既有 Failure Learning Taxonomy：

- Prediction / Model Failure；
- Strategy Failure；
- Execution / Commitment Failure；
- Environment / Constraint Failure；
- Mixed / Unknown。

Goal、Path、Action、Resource 与 Environment 可以作为检查视角，但不建立第二套失败分类。

## 30. 处理

适应性复原职责可以：

1. 分离结果失败与人格评价；
2. 识别失败可能发生的位置；
3. 检查证据是否足够，并保留 Mixed / Unknown；
4. 检查用户是否需要先恢复资源；
5. 比较继续、调整、缩小、暂停、退出和寻求支持；
6. 将有效认识形成 Learning Candidate；
7. 在用户选择调整时进入 Decision Revision；
8. 保留失败记录、原始背景与后续修订关系。

## 31. 合法输出

- Recover First；
- Reduce Load；
- Shrink Next Action；
- Change Strategy；
- Review Goal；
- Pause；
- Abandon or Replace；
- Seek Support；
- Retry；
- Learning Candidate；
- Insufficient Evidence。

## 32. 复原链路

```text
Unexpected Outcome
↓
Failure Learning
↓
Recovery Assessment
↓
User Choice
↓
Decision Revision / Learning Candidate / Pause / Exit
```

系统不得将链路固定为：

```text
失败 → 新行动 → 重新挑战
```

因为恢复资源、停止无效投入、改变方向或寻求外部支持都可能是更高质量的选择。

## 33. 禁止事项

适应性复原职责禁止：

- 强制用户立即重新挑战；
- 将停止、休息或改变方向定义为退化；
- 将失败归因为固定人格缺陷；
- 删除、隐藏或美化失败记录；
- 因一次失败修改 Identity 或 Capability 事实；
- 使用降级、扣分、连续记录清零等方式制造羞耻；
- 在健康、安全或资源风险明显时继续推动行动。

---

# 第六部分：职责协作与冲突规则

## 34. 完整增强闭环

```mermaid
flowchart TD
    A["现实行为、选择与结果"]
    B["Kernel 接纳规范记录"]
    C["可重建 Projection"]
    D{"变化类型"}
    E["成长表达"]
    F["故事连续性"]
    G["主动洞察"]
    H["复原评估"]
    I["体验呈现与用户理解"]
    J["用户确认、修正、忽略或选择"]
    K["合法 Command / Event"]
    L["下一轮现实行动"]

    A --> B
    B --> C
    C --> D
    D --> E
    D --> F
    D --> G
    D --> H
    E --> I
    F --> I
    G --> I
    H --> I
    I --> J
    J -->|需要改变规范事实| K
    J -->|不改变事实| L
    K --> B
    B --> L
    L --> A
```

## 35. 关键运行规则

- Projection、AI 与 Experience 都不能绕过 Kernel；
- 用户确认是进入模型变更流程的必要条件之一，但仍需满足证据、权限与合法状态转换规则；
- 忽略洞察、暂停行动、改变方向或停止使用产品都是合法结果；
- 用户修正必须保留修正前候选及其来源关系；
- 任何体验表现均不能反向成为 Kernel 事实来源。

## 36. 场景协作

| 场景 | 主职责 | 其他职责 |
| --- | --- | --- |
| 用户持续行动但能力证据不足 | 成长表达 | 主动洞察指出证据不足 |
| 用户发生长期身份变化 | 故事连续性 | 成长表达提供趋势；AI 形成身份反思候选 |
| 行动持续偏离已确认 Goal | 主动洞察 | 复原职责判断调整、暂停或重审 Goal |
| 用户连续失败且资源下降 | 适应性复原 | 成长表达停止制造升级暗示 |
| 用户完成重要转折 | 故事连续性 | Experience 表达成就，但不创造事实 |
| 世界出现相关机会 | 主动洞察 | 用户决定是否进入 Decision 流程 |

## 37. 冲突优先级

发生职责冲突时，使用以下优先级：

```text
用户安全与主体性
>
Kernel 事实完整性
>
证据质量
>
方向一致性
>
体验连续性
>
游戏表现
```

较低优先级不能覆盖较高优先级。

---

# 第七部分：长期价值原则

## 38. 长期价值不是长期依赖

RMP 不以让用户永久依赖、每天进入或维持无限连续记录为终极目标。

长期价值来自：

- **Continuity Value**：用户能够看见自己为何改变、保留了什么；
- **Interpretation Value**：系统能够解释重要变化，同时保留不确定性；
- **Adaptation Value**：方向、策略或资源变化时，系统能够帮助重新选择；
- **Memory Value**：重要经验不会因时间流逝而消失。

成功不等于“用户使用五年”。成功是：

> 用户在需要理解、选择、复盘或恢复时，系统仍能提供可信、连续且不剥夺主体性的支持。

## 39. 合法的低使用状态

以下情况不能被定义为产品或个人进化失败：

- 用户已经形成稳定的自我调节能力；
- 用户暂时不需要系统支持；
- 用户选择离开或减少使用；
- 用户把注意力转移到现实关系、恢复或行动；
- 用户拒绝某类洞察或游戏化表现。

系统不得通过损失厌恶、连续记录清零、人格否定或虚拟资产威胁阻止用户离开。

---

# 第八部分：MVP 与长期范围

## 40. MVP 规范范围

MVP 优先保留：

- 基于已接受记录的简单 Growth Trend；
- 证据等级与不确定性表达规则；
- 用户确认的 Evolution Story Segment；
- Alignment Tension 与重复模式洞察；
- 失败分类与 Recovery Assessment；
- 暂停、缩小行动、调整策略与重审 Goal 等合法选择。

## 41. 长期能力范围

长期可以逐步支持：

- 跨年 Self 版本连续性；
- 多来源长期趋势；
- 与 World Observation 相连的机会和风险洞察；
- 更复杂但仍保持候选身份的因果假设；
- 跨故事阶段的 Learning 与 Identity Transition 解释。

## 42. 明确排除

MVP 与本规范均不定义：

- 自动能力加点；
- 自动身份升级；
- 年龄驱动的人生阶段；
- 无证据的主动推送；
- 强制重试；
- 新的等级、货币、装备或排行榜规则；
- 数据库、API、UI、Prompt 或算法；
- 新 Engine、状态机或实现模块。

---

# 第九部分：规范验收标准

## 43. 冻结前验收清单

本规范达到冻结标准，必须同时满足：

1. 不新增 Kernel Entity；
2. 不新增 Kernel Engine；
3. 不建立第二套 Growth State；
4. 不建立第二套规划层级；
5. 不使用“章节”作为正式规划概念；
6. 所有 Projection 均可重建；
7. 所有 AI 输出保持 Candidate 身份；
8. Identity 变化必须由用户参与确认；
9. 主动洞察具备授权、证据、时效、冷却和关闭机制；
10. 机会洞察能够追溯 World Observation；
11. 失败分类与既有 Failure Learning Taxonomy 一致；
12. 复原允许暂停、退出和改变方向；
13. 一次失败不能修改 Identity 或 Capability 事实；
14. 游戏表现不能反向修改 Kernel；
15. 所有规范事实变化仍通过合法 Command / Event；
16. 不修改固定规划层级；
17. 不修改现有冻结 Kernel 与 Evolution Experience Architecture；
18. 不进入数据库、API、UI、算法或代码设计；
19. 用户减少使用或停止使用不被定义为失败；
20. 四项职责均明确输入、处理、输出和禁止事项。

---

# 第十部分：文档关系与冲突裁决

## 44. 继承关系

本规范补充但不取代：

- RMP Life OS Product Architecture；
- RMP Life OS Personal Intelligence OS Product Architecture；
- Personal Evolution Theory；
- Personal Evolution Science Principles；
- Personal Evolution Architecture；
- Personal Intelligence Evolution Kernel Specification；
- Personal Intelligence Evolution Kernel Detailed Design；
- Evolution Experience Architecture。

## 45. 冲突裁决

如果本规范与既有权威发生冲突：

1. Kernel 的事实、权限、事件与合法变化规则优先；
2. Frozen Product Architecture 的分层、规划入口与固定命名优先；
3. Personal Evolution Theory 与 Science Principles 的进化语义优先；
4. Evolution Experience Architecture 的事实到体验边界优先；
5. 本规范只能收窄增强职责，不能扩大上层权力。

## 46. 非实施声明

本规范处于 FROZEN 状态。

它不授权：

- 修改 M1–M6 Frozen 模块；
- 启动 M7；
- 新建开发模块；
- 实现 Engine；
- 修改数据库、API、UI 或 Prompt；
- 绕过 Milestone Dashboard 的 Allowed Next Step。

当前项目唯一允许的下一阶段仍以 Milestone Dashboard 为准。

---

# 最终定义

RMP Life OS 个人进化增强职责，是在不扩大 Kernel 权力、不创建第二事实系统的前提下，将已治理的人生变化转化为可信成长表达、连续人生叙事、受控主动洞察和尊重用户选择的复原支持。

它不负责制造成长，而负责让真实变化能够被理解、保持连续、得到适时解释，并在失败后重新获得选择空间。

最终边界：

```text
Reality produces change.
Kernel governs canonical records.
Projection computes interpretations.
AI proposes understanding.
Experience makes change perceptible.
User owns life choices.
```
