# RMP Life OS Personal Intelligence Evolution Kernel Specification v2.0

中文名：RMP Life OS 个人智能进化内核规范 v2.0

Status: FROZEN

Date: 2026-07-16

Document Type: Canonical Product-Semantic Kernel Specification

Supersedes: 《RMP Life OS Personal Intelligence Evolution Kernel Specification v1.0》外部草案

Archives as non-authoritative history:

- `docs/superpowers/specs/2026-07-16-rmp-life-os-kernel-v2-design.md`
- `docs/superpowers/specs/2026-07-16-rmp-life-os-kernel-v3-design.md`

Implementation Status: Specification only; this document does not authorize implementation

---

## 0. 文档权威与冻结边界

### 0.1 文档目的

本文档定义 RMP Life OS Personal Intelligence Evolution Kernel 的产品语义、核心组成、运行规则、变化规则和边界。

Kernel 不是数据库，不是功能集合，也不是某种技术框架。Kernel 定义的是：一个个人智能系统必须如何区分现实、认知、选择、行动、反馈和学习，才能在长期使用中持续理解用户而不篡改用户人生事实。

### 0.2 上游权威

本文档以 `docs/RMP-Life-OS-Product-Architecture-v1.1.md` 为产品架构上游权威，并遵守：

- RMP Life OS 是 AI 驱动的人生操作系统；
- AI 负责理解、分析、预测和建议，不替代用户选择；
- Earth Online、路径主页、八岛和 AI Agent 均为 Kernel 上层消费者；
- 所有核心人生状态只能通过合法入口改变；
- 长期数据必须形成反馈与学习闭环。

### 0.3 执行治理

- `docs/MilestoneDashboard.md` 是项目唯一执行入口；
- 当前 Allowed Next Step 仅为 Closed Beta Preparation；
- M1–M6 保持 Frozen；
- 本文档不得被解释为开放新 Milestone、授权开发或允许修改 Frozen 模块；
- 未来任何实现必须先由 Dashboard 开放，再完整遵循 MDS；
- 本文档冻结产品语义，不冻结 TypeScript、Swift、数据库、API、Schema、Prompt、Provider 或部署方式。

### 0.4 本次冻结内容

本次冻结：

- Kernel 要解决的根本问题；
- Kernel 的定义与成功标准；
- Personal Intelligence Model 的组成边界；
- 核心 Entity 及其语义责任；
- 核心 Engine 及其输入、处理和输出责任；
- Reality Feedback Loop；
- Decision 的一级核心地位；
- Model Update 的证据、确认与历史规则；
- Life State 合法变化与风险分级确认规则；
- Kernel Event 的语义、分类与完整性规则；
- 每类核心人生事实的唯一规范记录权威；
- World Model 与 Resource Availability 的 Projection 归属；
- 四平面正式架构与四类责任视图的唯一映射；
- Kernel 与上层产品的单向依赖；
- 长期 Kernel 与 MVP Kernel 的范围。

### 0.5 明确不包含

本文档不设计：

- 技术架构；
- 数据库与存储结构；
- API 与协议；
- JSON Schema；
- UI、页面与交互；
- AI Provider、模型与 Prompt；
- Earth Online 玩法；
- 八岛玩法；
- 代码、测试或实施计划。

---

# 第一部分：Kernel 第一性原理

## 1. RMP Life OS 真正要解决的问题

拖延、自律、目标管理和任务执行不是根本问题。它们是个人智能系统在某些环节失效后的表面表现。

更准确的问题定义是：

> 人在认知有限、环境变化、价值冲突、结果不确定且反馈长期延迟的现实世界中，缺少一套能够持续保持现实对齐的个人智能闭环：它既能区分事实与解释，理解自己与相关世界，支持用户做出可解释的选择，又能把行动后的现实证据转化为可修正的个人模型，使下一次判断建立在更好的认识之上，同时始终保留用户的人生主权。

原 v1.0 的定义方向正确，但仍不完整。它强调“有一个系统理解人”，却没有充分规定：

- 什么能够被视为事实；
- 系统如何处理错误观察和冲突证据；
- AI 的理解为何不能成为事实；
- 一次结果为何不能改写稳定自我；
- 谁拥有最终选择权；
- 如何判断个人模型真的变得更好；
- 如何撤回或修正过去的结论。

Kernel v2.0 的任务，是补上这些底层运行规则。

## 2. 为什么需要 Kernel

没有 Kernel，上层产品容易分别建立自己的“用户真相”：

- Earth Online 形成一套人生状态；
- 路径主页形成另一套目标与行动状态；
- 八岛根据玩法形成能力和成长判断；
- 不同 AI Agent 根据各自对话形成互相冲突的用户画像。

这会导致：

- 同一人生事实存在多个权威；
- AI 推断被误写成用户事实；
- 结果好坏被错误等同于决策质量；
- 单次失败被泛化成稳定人格；
- 新证据覆盖旧结论但没有历史；
- 产品积累了数据，却没有积累个人智慧。

Kernel 提供所有上层共同遵守的语义宪法，使它们面对的是同一个人、同一段历史和同一套变化规则。

## 3. Kernel 的正式定义

> RMP Life OS Personal Intelligence Evolution Kernel 是一套独立于产品形态和技术实现的个人智能运行规则。它把带来源的现实观察转化为可追溯的认知主张，把意义、目标与情境转化为用户拥有的选择，把行动结果转化为学习证据，并以可解释、可确认、可撤销和保留历史的方式更新个人模型。

Kernel 的核心不是“管理人生”，也不是“替用户得出正确答案”，而是提高个人智能持续接近现实、形成高质量选择并从结果中学习的能力。

## 4. Kernel 成功标准

Kernel 成功不以保存的数据量、AI 调用次数或功能数量判断，而以长期变化判断：

- 用户能够知道系统为何形成某项判断；
- 事实、观察、假设、预测、建议与用户选择保持可区分；
- 决策能够还原当时的信息、约束和理由；
- 行动结果能够回到相关决策和预测；
- 新证据能够修正旧模型而不抹除历史；
- 相同类型的判断逐渐更准确、更校准、更符合用户价值；
- 重复犯错的原因能够被识别，而不是只留下成败记录；
- 用户始终可以确认、拒绝、更正或撤销模型更新。

## 5. Kernel 宪法

以下是不允许被上层覆盖的底层原则。

### 5.1 用户主权

- AI 可以提出建议，不能替用户拥有意义、目标和最终选择；
- 用户声明、AI 推断和现实证据必须保持来源差异；
- 高影响或稳定模型更新必须允许用户审阅；
- 用户可以纠正系统，但纠正本身仍应保留来源与时间。

### 5.2 认识谦逊

- 现实本身不会完整进入系统，进入系统的是观察和证据；
- 自我报告是重要证据，但不是自动成立的客观事实；
- 行为证据通常更接近现实，但仍可能受情境影响；
- AI 生成内容不是人生事实来源；
- 相关性不能自动升级为因果关系；
- 没有证据不等于反面事实成立。

### 5.3 事实与解释分离

Kernel 必须区分：

| 语义类型 | 回答的问题 | 示例 |
| --- | --- | --- |
| Observation | 观察到了什么 | 连续三次行动未在计划时间开始 |
| Accepted Record | 当前接受记录是什么 | 用户确认某行动已完成 |
| Claim | 对自己或世界主张什么 | 我在探索阶段表现更好 |
| Hypothesis | 可能为什么发生 | 睡眠下降可能导致启动困难 |
| Prediction | 预计会发生什么 | 若连续熬夜，本周完成率可能下降 |
| Recommendation | 建议做什么 | 建议缩小下一步并提前休息 |
| Decision | 用户最终选择什么 | 用户决定先验证市场再离职 |

这些类型可以相互关联，但不能互相冒充。

### 5.4 所有变化可追踪、可解释、可更新

每一次有意义的模型变化都必须能够回答：

- 改变了什么；
- 基于什么证据；
- 谁提出；
- 谁确认；
- 为什么改变；
- 何时对用户人生有效；
- 它取代了哪个旧理解；
- 如果后来证明错误，如何更正或撤销。

### 5.5 稳定程度决定更新门槛

- 当前状态可以随直接证据快速变化；
- 行为模式需要重复证据；
- 能力、人格倾向等稳定 Self Claim 需要跨情境证据；
- Meaning、价值排序、Goal 和最终 Decision 属于用户主权，不由结果自动改写；
- 影响越大、稳定性越高，更新门槛和用户确认要求越高。

---

# 第二部分：Kernel 总体架构

## 6. 四平面个人智能进化系统

Kernel 由四个语义平面组成。

### 6.1 Reality Plane：现实平面

回答：系统实际观察到什么，人实际做了什么，随后发生了什么。

主要包括：

- World Observation；
- Action；
- Outcome；
- Evidence。

Reality Plane 不宣称等同于完整现实。它保存的是有来源、有时间、有范围的现实接触点。

### 6.2 Personal Model Plane：个人模型平面

回答：系统当前如何理解这个人及其相关世界。

主要包括：

- Self Model；
- Belief Claim；
- Life State；
- World Model Projection；
- Meaning；
- Goal；
- Memory。

Personal Model 是当前最佳理解，不是永恒真理。所有内容都必须允许被新证据修正。

### 6.3 Deliberation Plane：审议平面

回答：在当前问题、价值、目标、资源和不确定性下，如何形成选择。

主要包括：

- Life Context；
- Decision；
- 与 Decision 绑定的 Option、Assumption、Prediction 和 Trade-off。

审议的产物不是 AI 替用户作出的结论。AI 可以提供分析候选，最终 Decision 由用户拥有。

### 6.4 Evolution Plane：进化平面

回答：系统如何从选择与现实的差异中学习。

主要包括：

- Feedback；
- Experience；
- Causal Hypothesis；
- Memory Candidate；
- Model Update Proposal。

Evolution Plane 不直接覆盖 Personal Model。它提出可审阅的学习和更新。

### 6.5 四平面是唯一正式架构

Reality、Personal Model、Deliberation、Evolution 四平面是 Kernel 唯一正式组成架构。Life Model、Life Runtime、AI Intelligence、Infrastructure 不构成第二套平行架构，而是用于检查职责完整性的四类责任视图。

同一个 Kernel 规则可以同时出现在一个正式平面和一个横向责任视图中，但它只能拥有一个规范归属。

| 责任视图 | 映射到四平面 | Kernel 内责任 | Kernel 外责任 |
| --- | --- | --- | --- |
| Life Model | Reality + Personal Model + Evolution 中已接受的 Experience | Self、Belief、Life State、World Observation、Meaning、Goal、Decision、Action、Outcome、Experience、Memory 的规范语义 | 页面模型、玩法模型和业务模块私有状态 |
| Life Runtime | Reality + Deliberation + Evolution | Life State Transition、Feedback、Causal、Model Update、Resource Availability Projection 与合法变化宪法 | 工作流实现、任务调度和持久化机制 |
| AI Intelligence | Deliberation + Evolution | Life Context 的规范组装；Reasoning、Prediction 和 Recommendation 的输入、输出与权限边界 | AI Provider、Prompt、具体 Reasoning 实现、Prediction 实现和 Agent 编排 |
| Infrastructure | 横切全部四平面 | Event、Confidence、Time、Permission、Version 和 Audit 的产品语义不变量 | 数据库、API、事件总线、日志平台和权限技术实现 |

其中 Audit 不是独立人生 Entity。Audit 是通过 Event、版本、证据、权威决定、有效时间和记录时间，完整还原一次接受、拒绝、延期、更正或撤销的能力。

## 7. 四平面的关系

```text
Personal Model + 当前 Reality
→ Context
→ Prediction / Option / Trade-off
→ 用户 Decision
→ Action
→ 新 Outcome / Observation
→ Feedback
→ Experience / Causal Hypothesis
→ Model Update Proposal
→ 唯一权威与风险分级审查
→ 用户确认或适用治理规则接受
→ 新 Personal Model 版本 + Kernel Event
```

Kernel Event 是这条运行链路的横向历史轨迹，不是额外的业务步骤。Goal、Decision、Action、Outcome、Feedback、Experience、Memory 或 Personal Model 的每次规范变化，都必须在变化被接受时产生对应 Event。

## 8. Personal Intelligence Model 审查结论

Personal Intelligence Model 应当成为 Kernel 核心，但不能继续以八个平级“Model”组成。

| v1.0 概念 | v2.0 结论 | 归属 |
| --- | --- | --- |
| Self Model | 保留；区分稳定自我与当前表现 | Kernel Entity |
| Belief Model | 保留，但改为可验证、可冲突的 Belief Claim 集合 | Kernel Entity |
| World Model | 保留为可重建的 World Model Projection；唯一事实来源是 World Observation | Kernel Projection |
| State Model | 保留；只描述当前和随时间变化的状态 | Kernel Entity |
| Direction Model | 不作为独立根模型；拆为 Meaning 与 Goal | Kernel Entity |
| Decision Model | 拆为 Decision Entity 与 Decision Engine；均为一级核心 | Kernel |
| Action Model | 保留核心行动语义；任务拆解与玩法留在上层 | Kernel Entity |
| Learning Model | 不作为单一 Entity；拆为 Feedback、Experience、Memory、更新机制 | Kernel Entity + Engine |

以下不进入 Personal Intelligence Model：

- UI 所需的展示状态；
- Earth Online 的地图表达；
- 八岛训练与玩法状态；
- AI Agent 身份与路由；
- Prompt、Provider 与模型参数；
- 为某个页面临时拼接的展示字段。

## 9. Kernel Admission Rule

一个概念只有同时满足以下条件，才有资格成为 Kernel 一级 Entity：

1. 它描述核心人生事实、被接受的主张、用户选择或闭环必需记录；
2. 它被多个独立上层系统共同依赖；
3. 删除它会使个人智能循环无法完成或无法解释；
4. 它不能合理地留在单一业务模块；
5. 它不是由其他 Entity 可重建的临时投影。

“有价值”“以后可能用到”或“方便保存”都不足以让一个概念进入 Kernel。

---

# 第三部分：核心 Entity 设计

## 10. Entity 总则

Entity 回答“有什么、发生过什么、当前接受什么”。Engine 回答“如何分析、如何提出变化”。

Kernel Entity 是系统内对应人生事实或受治理主张的唯一规范记录。Engine 永远不能凭自己的输出把候选变成规范状态。

所有核心 Entity 都必须具备来源、时间、证据、置信度或确定性说明、版本与历史关系。本文只冻结这些语义要求，不规定技术字段。

任何规范 Entity 的合法变化都必须同时形成新 Entity 版本和对应 Kernel Event。只有新版本而没有 Event，或者只有 Event 而没有新版本，都不构成完整的规范变化。

### 10.1 三类权威必须分离

Kernel 对人生事实的治理必须区分：

- **人生主权：** 谁有权决定意义、目标和最终选择；
- **证据来源：** 谁或什么为现实情况提供依据；
- **规范记录权威：** 系统内哪一个 Kernel Entity 是该类事实的唯一当前记录。

Kernel 拥有的是系统内规范记录权威，不拥有用户的人生。外部来源能够提供证据，但不能直接成为 Kernel 写入者；AI 能够解释证据，但不能成为人生事实来源。

### 10.2 核心人生事实唯一权威矩阵

| 核心事实 | 人生主权或现实来源 | 唯一规范记录 | 合法变化方式 |
| --- | --- | --- | --- |
| Self Model | 用户本人；行为与 Experience 提供证据 | Kernel Self Model | 用户更正，或用户确认的 Model Update |
| Belief Claim | 用户陈述；现实证据可支持或反驳 | Kernel Belief Claim | 用户声明、更正，或合法 Model Update |
| Life State | 现实证据与用户输入 | Kernel Life State | 合法 Life State Transition |
| World Observation | 外部来源或用户观察 | Kernel World Observation | 来源、时效与权限审查后接受、更正或撤回 |
| Meaning | 用户唯一拥有 | Kernel Meaning | 仅由用户表达、确认或修正 |
| Goal | 用户唯一拥有 | Kernel Goal | 用户创建、确认、调整、完成或取消 |
| Decision | 用户唯一拥有最终选择 | Kernel Decision | 用户确认选择；AI 只能提供分析候选 |
| Action | 用户是行动主体 | Kernel Action | 用户承诺、执行、完成、取消，或由行动证据确认 |
| Outcome | 现实结果与可验证来源 | Kernel Outcome | 观察被接受、更正或撤回 |
| Feedback | 已接受的 Prediction、Action 与 Outcome | Kernel Feedback | Reality Feedback Engine 提案，经合法入口接受 |
| Experience | 已接受的人生链路与用户反思 | Kernel Experience | Learning Engine 提案，经合法入口接受 |
| Memory | 多次 Experience、重复证据或用户确认 | Kernel Memory | Memory Candidate 被接受、修正或撤销 |
| Model Update Proposal | 提案者与治理过程 | Kernel Model Update Proposal | 接受、拒绝、延期或撤回；永远不直接成为人生事实 |

### 10.3 唯一权威不变量

- 每类核心事实只能有一个 Kernel 权威 Entity；
- Earth Online、路径主页、八岛和 AI Agent 只能读取规范记录或提交请求、Observation 与 Proposal；
- Projection、Life Context、Recommendation、评分和玩法状态永远不是第二权威；
- Meaning、Goal 和最终 Decision 等用户主权 Entity 不得由系统自动改变；
- 外部来源只提供证据，必须经过合法入口才能成为规范记录；
- 冲突证据可以并存，但当前规范版本、来源和置信度必须唯一可识别；
- 所有规范变化必须由对应权威接受，形成新版本并产生 Kernel Event。
- World Model Projection 与 Resource Availability Projection 不拥有规范事实，不进入唯一权威矩阵，也不能成为写入入口。

## 11. Self Model

- **定义：** 对“我是谁”的相对稳定理解，包括身份、人生角色、价值倾向、偏好、稳定能力和跨时间行为倾向。
- **解决的问题：** 防止系统每次对话都重新猜测用户，也防止短期状态被误写成人格。
- **为什么属于 Kernel：** 方向、决策、行动建议、成长与 AI Context 都依赖同一份受治理的自我理解。
- **数据范围：** 相对稳定且具有长期解释力的内容；不包括当前情绪、今天精力和单次表现。
- **与其他 Entity 关系：** 由 Experience、Memory 和 Model Update Proposal 提供更新证据；被 Meaning、Decision、Context 和上层产品读取。

## 12. Belief Claim

- **定义：** 用户或系统对自己、能力、世界运行方式或因果关系所持的可修正主张。
- **解决的问题：** 让隐藏的决策前提变得可见，避免把“我认为”当作“事实如此”。
- **为什么属于 Kernel：** 信念直接影响 Goal、Decision 和 Action，也是学习最常需要修正的对象之一。
- **数据范围：** Self Belief、Capability Belief、World Belief、Causal Belief；必须带主体、适用条件、来源、支持与反对证据、置信度。
- **与其他 Entity 关系：** 由 Observation、Experience 和 Causal Hypothesis 检验；进入 Context；可成为 Model Update Proposal 的目标。

## 13. Life State

- **定义：** 对用户在特定时间的职业、财富、健康、关系、学习、精力、情绪、资源与能力表现的当前描述。
- **解决的问题：** 让系统知道用户此刻在哪里，而不是仅凭稳定画像给建议。
- **为什么属于 Kernel：** Goal 差距、Decision 可行性、Action 负荷、Context 和反馈学习都需要同一当前状态。
- **数据范围：** 会随时间变化的状态、趋势、约束和可用资源；不包含稳定人格结论。
- **与其他 Entity 关系：** 受 Outcome、Feedback 和合法更新影响；与 Self Model 分离；被 Goal、Decision、Action 和 Context 使用。

## 14. World Observation

- **定义：** 与用户人生问题相关、带来源和时效的外部世界观察。
- **解决的问题：** 防止个人规划脱离现实，也防止系统假装拥有完整、永久正确的世界模型。
- **为什么属于 Kernel：** Goal、Decision、Prediction、Risk、Opportunity 和 Context 都需要共享的现实外部依据。
- **数据范围：** 家庭、工作、城市、社交、行业、市场、技术、机会、风险和限制；只保存与用户相关的观察及其范围。
- **与其他 Entity 关系：** 是 World Model Projection 的唯一外部事实来源；进入 Context 和 Decision；可能产生 Outcome；可支持或反驳 Belief Claim 与 Causal Hypothesis。

## 15. Meaning

- **定义：** 用户认为什么值得创造、为什么行动，以及价值冲突时如何排序。
- **解决的问题：** 防止系统只优化可量化结果，却偏离用户真正重视的人生。
- **为什么属于 Kernel：** Goal 合法性、Decision 权衡和长期学习必须有稳定的价值参照。
- **数据范围：** 愿景、内在动机、人生原则、价值排序和长期方向；不包含页面故事包装。
- **与其他 Entity 关系：** 为 Goal 和 Decision 提供依据；只能由用户表达、确认或修正，不能由 Outcome 自动重写。

## 16. Goal

- **定义：** 用户确认的、面向未来、具有成功判断和时间范围的意图。
- **解决的问题：** 把 Meaning 转化为可选择、可行动和可反馈的方向。
- **为什么属于 Kernel：** 路径主页、规划、Action、Decision、Feedback 和学习共同依赖 Goal。
- **数据范围：** 目标陈述、理由、成功标准、优先级、期限或时间窗口及其生命周期；不包含上层 Stage、Quest、Milestone、Step 的全部产品编排细节。
- **与其他 Entity 关系：** 来源于 Meaning；约束 Decision 与 Action；通过 Feedback 判断进展；变更必须体现用户意图。

## 17. Decision

- **定义：** 用户在特定 Context 中，面对多个可能选项时形成并拥有的选择记录。
- **解决的问题：** 保存人生轨迹中真正改变路径的选择，并使系统能够区分判断过程和事后结果。
- **为什么属于 Kernel：** 人生轨迹由选择累积；没有 Decision，Action 无法解释，Outcome 也无法反向改善判断。
- **数据范围：** 问题、Context、选项、信息、假设、预测、收益、成本、风险、机会成本、价值冲突、理由、选择和当时的不确定性。
- **与其他 Entity 关系：** 读取 Meaning、Goal、Self、State、World 和 Belief；产生 Action；由 Outcome、Feedback 和 Experience 复盘。

Decision 是 Kernel 一级核心。Decision Quality 必须至少区分：

- **Process Quality：** 在当时可得信息下，是否充分识别选项、假设、权衡和风险；
- **Outcome Quality：** 结果后来是否有利；
- **Learning Quality：** 是否从结果中正确更新了认识。

好结果不证明决策过程一定好；坏结果也不证明当时的决策一定错误。

## 18. Action

- **定义：** 用户为了实现 Goal 或落实 Decision，对现实作出的承诺或已经执行的行为。
- **解决的问题：** 连接认知与现实，使系统不止停留在理解和建议。
- **为什么属于 Kernel：** Decision、Feedback、Experience 和状态变化都需要知道用户实际做了什么。
- **数据范围：** 行动意图、关联目标或决策、承诺、资源投入、执行证据和完成状态；不包含金币、动画或玩法结算。
- **与其他 Entity 关系：** 来源于 Goal 或 Decision；产生 Outcome；由 Feedback 评价；进入 Experience。

## 19. Outcome

- **定义：** Action 后被观察到、可能与行动有关的现实变化或未发生的预期变化。
- **解决的问题：** 把“做了什么”和“现实发生什么”分开，避免系统用完成状态代替真实效果。
- **为什么属于 Kernel：** Reality Feedback、Decision 复盘、Experience 和 Model Update 都依赖真实结果。
- **数据范围：** 可观察结果、测量、时间范围、来源、证据、不确定性和未观测项；不自动包含原因判断。
- **与其他 Entity 关系：** 关联 Action、Goal 和 Decision；由 Reality Feedback Engine 与 Prediction 比较；支持或反驳 Claim。

## 20. Feedback

- **定义：** 对预期、行动和 Outcome 之间差异的结构化解释记录。
- **解决的问题：** 让现实结果能够被理解，而不只是记录“成功/失败”。
- **为什么属于 Kernel：** 它是 Reality Plane 进入 Evolution Plane 的桥梁，多个成长与复盘系统共同依赖。
- **数据范围：** 预期与实际差异、进展、偏差方向、证据充分性、信息缺口和待验证问题。
- **与其他 Entity 关系：** 来源于 Decision、Action、Prediction 和 Outcome；进入 Experience、Causal Hypothesis 和 Model Update。

## 21. Experience

- **定义：** 将一次有学习价值的 Context、Decision、Action、Outcome、Feedback 和反思绑定起来的经历。
- **解决的问题：** 防止人生事件分散保存而无法形成可迁移经验。
- **为什么属于 Kernel：** Memory、Model Update、AI Context 和复盘都需要同一可追溯的学习单元。
- **数据范围：** 发生背景、做过的选择与行动、现实结果、反思、支持和反对证据、适用边界。
- **与其他 Entity 关系：** 汇集 Decision、Action、Outcome 和 Feedback；产生 Memory Candidate、Causal Hypothesis 和 Model Update Proposal。

## 22. Memory

- **定义：** 从多次 Experience、重复证据或用户明确确认中沉淀出的长期可复用认识。
- **解决的问题：** 让使用时间产生复利，而不是每次对话从零开始。
- **为什么属于 Kernel：** Self、Decision、Context、AI 和人生沉淀都依赖受治理的长期记忆。
- **数据范围：** 稳定模式、有效策略、失败条件、偏好规律、反复出现的约束及其适用范围；不保存未经验证的聊天结论。
- **与其他 Entity 关系：** 来源于 Experience；支持 Context、Decision 和 Model Update；其证据被撤回时必须允许重新评估。

## 23. Model Update Proposal

- **定义：** 根据新证据提出的、针对当前个人模型某个明确主张或状态的候选变化。
- **解决的问题：** 把“发现新证据”和“改变用户模型”分开，阻止 AI 或单次事件直接改写人生事实。
- **为什么属于 Kernel：** 更新治理是个人智能长期可信的必要条件，必须被所有上层共同遵守。
- **数据范围：** 更新目标、旧理解、新理解、证据、反证、适用条件、影响、置信度、提出者、确认要求和处置结果。
- **与其他 Entity 关系：** 由 Feedback、Experience、Memory 和 Causal Hypothesis 支持；接受后形成目标 Entity 新版本，拒绝或延期也保留记录。

## 24. 不作为一级 Entity 的核心概念

### 24.1 Life Context

Life Context 是基于当前问题、权限、时间和相关性临时形成的可重建视图。它不拥有新的事实，也不能成为第二份用户真相。

### 24.2 Prediction

Prediction 必须绑定到特定 Context、Decision Option、假设和时间范围。它是决策记录的一部分或分析候选，不独立成为用户人生事实。

### 24.3 Causal Hypothesis

Causal Hypothesis 是一种受治理的 Hypothesis。它必须保留竞争解释、证据和不确定性，不能被命名为“因果事实”。

### 24.4 Decision Pattern

Decision Pattern 是从多个 Decision 和 Outcome 中形成的 Memory Candidate。它不能由一次选择直接写入 Self Model。

### 24.5 World Model Projection

World Model Projection 回答：“在当前时间与问题中，与用户有关的外部世界呈现出什么状态？”

它由以下规范来源重建：

- 当前有效且已接受的 World Observation；
- 与当前问题相关的 World Belief Claim；
- Observation 的来源、时效、置信度与适用范围；
- 当前 Life Context 的问题与时间边界。

World Model Projection 必须：

- 区分外部 Observation 与用户对世界的 Belief；
- 显示冲突、过期信息和未知项；
- 保留所引用的规范来源版本；
- 在来源或 Context 改变后能够重建；
- 不拥有独立事实，不接受直接写入；
- 不成为 World Observation 或 Belief Claim 的第二权威。

Model Update 不直接修改 World Model Projection。合法更新只能改变其规范来源，例如接受、更正或撤回 World Observation，或者更新相关 Belief Claim；Projection 随来源变化而重建。

### 24.6 Resource Availability Projection

Resource Availability Projection 回答：“在当前时间与目标下，用户实际上还有什么资源可以投入？”

它由以下规范来源重建：

- Life State 中的时间、精力、健康、财富、关系和能力状态；
- 已确认 Goal 与优先级；
- 已承诺或正在执行的 Action；
- 已知约束、时间窗口和资源占用；
- 当前 Life Context。

Resource Availability Projection 属于 Life Runtime 责任视图，并进入 Deliberation Plane 支撑 Decision 与 Action。它不是独立 Entity，也不是新的资源事实来源。

资源可用性的变化必须来自源 Entity 的合法变化：

- Life State 变化通过 Life State Transition；
- Goal、Decision 或 Action 变化通过其唯一权威入口；
- 时间窗口与约束变化必须有对应 Observation 或规范记录。

任何页面、AI Agent 或玩法都不能直接修改 Resource Availability；它们只能提交源事实变化请求，然后由 Projection 重建。

---

# 第四部分：核心 Engine 设计

## 25. Engine 总则

Engine 只负责理解变化、评估变化或提出变化，不拥有规范人生状态。

所有 Engine 共同遵守：

- 输入必须来自明确版本和允许范围内的 Entity 或候选；
- 处理必须区分证据、假设和推断；
- 输出必须是结构化分析、Feedback、Hypothesis、Candidate 或 Proposal；
- 输出必须说明依据、不确定性和信息缺口；
- Engine 不能把自己的输出直接变成 Accepted Record；
- Engine 不能替用户改变 Meaning、Goal 或最终 Decision；
- Engine 不能因一次结果直接改变稳定 Self Model；
- Engine 不能依赖页面、岛屿、具体 Agent、AI Provider 或存储实现。

## 26. Reality Feedback Engine

### 输入

- Decision 中的预期与关键假设；
- 已执行 Action；
- Outcome 与相关 Observation；
- Goal 成功标准；
- 可用证据及其时间范围。

### 处理

- 判断预期是否可以与 Outcome 比较；
- 区分未发生、未观察、尚未到期和证据不足；
- 计算方向性差异，而不是只给成功或失败标签；
- 识别哪些假设得到支持、被反驳或仍未知；
- 标明可能受外部情境影响的结果。

### 输出

- Feedback；
- 预测误差或目标进展；
- 证据充分性；
- 信息缺口；
- 需要进一步验证的问题。

Reality Feedback Engine 不输出人格结论，也不直接更新模型。

## 27. Decision Engine

### 输入

- 当前 Life Context；
- Meaning 与 Goal；
- 用户提出或系统发现的选项；
- 当前 State、World Observation、资源与约束；
- 相关 Memory、Belief Claim 与历史 Decision。

### 处理

- 澄清真正的决策问题；
- 确认“暂不选择”是否也是有效选项；
- 识别收益、成本、风险、机会成本和可逆性；
- 暴露关键假设、信息缺口和价值冲突；
- 为选项形成带条件的 Prediction；
- 区分推荐理由与用户最终偏好。

### 输出

- 结构化决策分析候选；
- 选项比较；
- 风险和不确定性；
- 可补充的信息；
- 建议，但不是最终选择。

只有用户确认后，才形成归属于用户的最终 Decision。

## 28. Learning Engine

### 输入

- Decision；
- Action；
- Outcome；
- Feedback；
- 用户反思；
- 相关历史 Experience。

### 处理

- 还原当时 Context，避免事后聪明偏差；
- 区分过程问题、运气、环境变化和执行偏差；
- 识别可复用规律及其适用条件；
- 对单次事件限制泛化范围；
- 比较相似 Experience，寻找重复模式和反例。

### 输出

- Experience；
- Lesson Candidate；
- Memory Candidate；
- Model Update Candidate；
- 尚需验证的问题。

Learning Engine 不能把 Candidate 自动升级为长期 Memory 或稳定 Self Claim。

## 29. Model Update Engine

### 输入

- 当前目标模型及其历史版本；
- Observation、Outcome、Feedback、Experience 和 Memory；
- 支持证据与反对证据；
- 相关 Causal Hypothesis；
- 用户更正或确认。

### 处理

- 选择最具体、最小的更新目标；
- 判断新证据与目标主张是否真正相关；
- 检查证据是否跨时间、跨情境或仅为单次表现；
- 检查旧主张是否应修正、细化、降低置信度、暂停或保留；
- 判断更新的稳定性、影响和确认要求；
- 保留竞争解释和不确定性。

### 输出

- Model Update Proposal；
- 不更新的理由；
- 所需补充证据；
- 用户确认要求；
- 更新被接受后应取代或并存的旧主张说明。

Model Update Engine 的目标不是“频繁更新”，而是在证据允许时进行最小、准确且可逆的更新。

## 30. Causal Engine

### 输入

- 带时间关系的 Observation、State、Decision、Action、Outcome 和 Experience；
- 用户反思；
- 已有 Belief Claim；
- 可能的替代原因。

### 处理

- 判断时间顺序是否成立；
- 区分相关、条件关联和可能因果；
- 寻找反例与竞争解释；
- 说明证据支持强度和适用范围；
- 提出能够进一步区分原因的验证方式；
- 避免从单一样本形成确定性因果结论。

### 输出

- Causal Hypothesis；
- 替代解释；
- 支持与反对证据；
- 置信度与适用条件；
- 下一步验证建议。

## 31. Context Engine

### 输入

- 当前用户问题、目标或决策；
- 当前有效且在授权范围内的 Self、Belief、State、World、Meaning 和 Goal；
- 相关 Decision、Action、Experience 与 Memory；
- 时间范围和信息权限。

### 处理

- 只选择与当前问题相关的信息；
- 区分当前有效状态与历史状态；
- 暴露冲突主张和过期观察；
- 标明信息来源、置信度和缺口；
- 避免把不相关的敏感人生领域带入当前问题；
- 形成可供人或 AI 使用的一致情境。

### 输出

- Life Context；
- 相关来源与版本说明；
- 冲突和未知项；
- 可用约束、资源与适用边界。

Context Engine 不创造新人生事实。Context 是可重建投影，不能反向成为规范来源。

## 32. Engine 关系规则

六个 Engine 共同服务同一闭环，但它们不是一个可以任意互相调用的功能网络。

产品语义上，每一步只消费已经存在或已经被接受的输入，并产生下一步候选。任何候选要成为新的规范状态，都必须经过合法确认和状态变化入口。

因此：

```text
Engine Output ≠ Accepted Fact
AI Output ≠ Engine Authority
Proposal ≠ Model Update
Recommendation ≠ User Decision
Correlation ≠ Causation
```

## 32.1 Kernel Legal Change Constitution

Kernel Legal Change Constitution 定义任何人生规范状态如何合法变化。它不是数据库事务、事件总线或 API 流程，而是所有未来实现必须保持的产品语义。

一次合法变化必须依次回答：

1. 哪个事实、主张、意图、选择或记录正在被请求改变；
2. 当前唯一规范 Entity 及其当前版本是什么；
3. 谁提出变化，谁拥有决定权；
4. 变化依据的 Observation、Outcome、Evidence 或用户命令是什么；
5. 该变化是否符合目标 Entity 允许的变化方向；
6. 变化影响等级是什么，是否需要用户确认；
7. 变化被接受、拒绝、延期还是撤回；
8. 接受后形成什么新版本和 Kernel Event；
9. 拒绝、延期或撤回后如何保留 Governance Event；
10. 下一轮 Life Context 应读取哪个规范版本。

任何上层模块、AI 输出或 Engine Proposal 都不能跳过这些问题。

## 32.2 风险分级确认规则

| 等级 | 变化类型 | 接受条件 | 用户权利 |
| --- | --- | --- | --- |
| L0 现实记录 | Action 完成、Outcome 或 World Observation 等带来源记录 | 来源、时间、权限和目标关系明确 | 可查看、更正或撤回来源 |
| L1 低影响动态 State | 近期、直接、可逆的 Life State 变化 | 相关证据充分，符合允许变化方向和治理规则 | 必须可见、可解释、可更正、可撤销 |
| L2 推断性或跨领域 State | 由多项证据推断，或影响多个生活领域 | 多项相关证据、反证检查和用户确认 | 接受、拒绝或延期 |
| L3 稳定或主权变化 | 稳定 Self、长期 Memory、Meaning、Goal、最终 Decision 或其他高影响变化 | 稳定更新门槛；必须显式用户确认 | 用户拥有最终决定权 |

风险等级决定最低确认要求，不能被 AI 置信度、上层便利性或玩法结果降低。

## 32.3 合法变化流程

```text
Change Request / Observation / User Command
→ 识别目标 Entity 与变化类型
→ 读取当前唯一规范版本
→ 校验提出者、决定权、来源、时间与权限
→ 校验证据、反证和允许的变化方向
→ 评估影响等级
→ 获得所需用户确认
→ 接受 / 拒绝 / 延期 / 撤回
```

接受时：

```text
旧 Entity 版本保持历史
+ 新 Entity 版本成为当前规范记录
+ Kernel Event 记录变化及其依据
```

拒绝、延期或撤回时：

```text
当前规范 Entity 不变
+ Governance Event 记录处置与理由
```

如果变化所需的证据、权限、权威、当前版本或用户确认任一不成立，则变化不合法，规范状态必须保持不变。

## 32.4 Life State Transition

Life State Transition 是 Life State 从一个当前有效版本合法变为另一个版本的规范变化。

Life State Transition 只回答“用户当前状态是否可以依据现有证据发生变化”，不回答“用户稳定是谁”。

允许的变化来源包括：

- 用户对当前状态的直接声明或更正；
- 已接受的 Action 与 Outcome；
- 与当前状态直接相关、带时间范围的 Observation；
- 已接受的 Feedback 或 Experience 提供的近期动态证据；
- 已授权外部来源提供的有效证据。

每次 Life State Transition 必须：

- 指向一个明确的当前 Life State 版本；
- 说明改变的具体状态范围，不得顺带改变无关领域；
- 说明证据为何与该状态有关；
- 区分事实记录与推断性状态判断；
- 按 L0–L3 判断确认要求；
- 保留未变化的其他状态；
- 接受后形成新 Life State 版本和 `LifeStateTransitionedEvent`；
- 在下一轮 Life Context 中使用新版本。

Outcome、Feedback、AI 建议和玩法评分都不能直接改变 Life State。它们只能成为 Transition 的证据或 Proposal。

## 32.5 Life State Transition 与 Model Update 的边界

| 机制 | 回答的问题 | 典型目标 | 禁止事项 |
| --- | --- | --- | --- |
| Life State Transition | 用户现在的动态状态是否发生变化 | 精力、情绪、当前资源、近期能力表现、领域状态 | 不得把短期状态升级为稳定 Self |
| Model Update | 系统对用户或相关世界的长期理解是否应修正 | Self Claim、Belief、Memory、World Observation 接受状态 | 不得直接修改 World Model Projection，也不得绕过用户确认改变稳定或主权 Entity |

同一证据可以分别支持动态 State Transition 和长期 Model Update Proposal，但两种变化必须独立审查、分别产生版本与 Event。

## 32.6 Kernel Event 定义

> Kernel Event 是对一次规范变化、治理决定或现实记录被 Kernel 接受这一事实的不可覆盖历史说明。

Event 存在的目的，是让系统能够解释人生模型为什么成为今天的样子。它不是当前状态的替代品，也不是没有权威审查就能触发变化的命令。

Kernel Event 必须回答：

- 发生了什么；
- 哪个 Entity 或 Proposal 受到影响；
- 变化前后的规范版本是什么；
- 谁提出、谁拥有决定权、谁确认；
- 基于什么来源、证据和理由；
- 何时在人生中生效，何时被系统记录；
- 它与哪个 Decision、Action、Outcome、Experience 或 Proposal 相关；
- 它后来是否被更正、撤销或取代。

这些是产品语义要求，不是技术字段设计。

## 32.7 Kernel Event 分类

### Life Fact Event

记录规范人生事实、意图、选择或行动的变化。例如：

- `GoalCreatedEvent`；
- `GoalChangedEvent`；
- `DecisionMadeEvent`；
- `ActionCommittedEvent`；
- `ActionCompletedEvent`；
- `OutcomeObservedEvent`。

### Evolution Event

记录经验、记忆和个人模型的合法进化。例如：

- `ExperienceCreatedEvent`；
- `MemoryConsolidatedEvent`；
- `LifeStateTransitionedEvent`；
- `ModelUpdatedEvent`。

### Governance Event

记录候选、纠正、来源和权威决定的处置。例如：

- `ProposalAcceptedEvent`；
- `ProposalRejectedEvent`；
- `ProposalDeferredEvent`；
- `CorrectionAcceptedEvent`；
- `SourceRevokedEvent`。

Event 名称冻结的是共同语义，不规定程序命名、传输格式或存储结构。

## 32.8 Kernel Event 不变量

- Event 记录已接受变化或治理决定，不凭自身创造规范变化；
- Engine 只能提出 Proposed Event，不能产生已接受 Event；
- 每次规范 Entity 变化必须同时产生新版本和 Event，二者缺一则变化不完整；
- 拒绝、延期或撤回不会产生新的目标 Entity 版本，但必须产生 Governance Event；
- 更正创建新版本和新 Event，不修改或删除旧 Event；
- Event 必须引用来源、证据、决定权和理由；
- AI 输出只能作为 Proposal 或证据解释，不能被 Event 伪装成人生事实来源；
- Event Ledger、事件总线、消息格式、重试和持久化属于未来技术设计，不属于本文档。

---

# 第五部分：核心循环设计

## 33. Reality Feedback Loop 是 Kernel 的核心

Reality Feedback Loop 是 RMP Kernel 真正的核心，但 v1.0 的循环需要补充三项约束：

1. “现实结果”必须先作为带来源的 Outcome / Observation 进入，而不是直接当成真相；
2. “学习”不能直接修改模型，必须先形成可审阅的 Experience、Memory Candidate 或 Model Update Proposal；
3. 更新后的模型必须明确进入下一次 Context，否则循环并未真正闭合。

## 34. 三层闭环

### 34.1 行动闭环

```text
Goal / World Change
→ Context
→ Decision
→ Action
→ Outcome
```

回答：用户如何根据当前理解改变现实。

### 34.2 学习闭环

```text
Prediction + Outcome
→ Feedback
→ Experience
→ Memory Candidate / Causal Hypothesis
→ Model Update Proposal
```

回答：现实如何改变系统的理解。

### 34.3 治理闭环

```text
Model Update Proposal
→ 证据与影响审查
→ 用户确认或适用治理规则
→ 接受 / 拒绝 / 延期
→ 接受：新模型版本 + Kernel Event
→ 拒绝或延期：模型不变 + Governance Event
→ 下一轮 Context
```

回答：候选学习如何安全地成为新的个人模型。

三个闭环缺一不可。只有行动没有学习，RMP 会退化为任务工具；只有学习没有行动，会退化为日记或分析工具；没有治理，系统会被 AI 推断和偶然结果污染。

行动闭环和学习闭环中的每次规范变化同样受 Kernel Legal Change Constitution 约束。Decision、Action、Outcome、Feedback、Experience 或 Memory 被接受时，必须形成对应 Entity 版本与 Kernel Event；这条横向历史轨迹不改变闭环的业务顺序。

## 35. 现实如何进入系统

现实只能通过可说明来源的接触点进入：

- 用户声明；
- 用户确认；
- 行动记录；
- 可观察结果；
- 用户主动导入或授权的外部信息；
- 经来源审查的世界观察。

每个接触点都必须允许回答：谁提供、何时发生、何时被系统知道、适用于什么范围、是否可被验证、是否仍然有效。

AI 对现实的摘要、分类和解释，仍然是推断或候选，不会因为表达流畅而成为事实。

## 36. Model Update 机制

### 36.1 最小更新原则

新证据只更新它能够支持的最小主张。

一次行动失败可以影响“当前执行状态”的判断，但不能直接推出“用户执行力差”；一次项目成功可以支持某个情境下的能力表现，但不能自动推出“用户适合创业”。

### 36.2 条件化原则

模型尽可能表达“在什么条件下成立”，而不是给用户贴绝对标签。

优先：

> 用户在高自主、探索性、从零到一的环境中持续表现出较强的问题定义和创新能力。

避免：

> 用户是创业型人格。

### 36.3 证据累积原则

| 更新对象 | 典型稳定度 | 所需证据原则 | 用户角色 |
| --- | --- | --- | --- |
| Outcome / Observation | 已发生记录 | 来源明确、时间明确 | 可确认或更正 |
| 当前 Life State | 动态 | 直接或近期相关证据 | 可更正；高影响时确认 |
| Belief Claim | 可修正 | 支持与反证并存、说明适用条件 | 可接受、拒绝或保留 |
| Decision Pattern / Memory | 中长期 | 多次 Experience、反例检查 | 可确认或纠正 |
| 稳定 Self Claim | 高稳定 | 跨时间、跨情境、重复证据 | 必须可审阅；高影响更新需确认 |
| Meaning / Goal / 最终 Decision | 用户主权 | 用户表达与确认 | 用户是唯一最终拥有者 |

### 36.4 冲突共存原则

当自评、行为、他人反馈或不同情境的证据冲突时，系统不能强行合并成一个分数。它应保留：

- 各自主张；
- 各自来源；
- 适用情境；
- 支持与反对证据；
- 当前无法确定的部分。

### 36.5 历史不覆盖原则

接受更新意味着建立新的当前理解，不意味着删除过去。系统必须能解释：过去为什么那样理解，后来什么证据使理解发生变化。

### 36.6 可撤销原则

如果来源被撤回、证据被证明错误或新证据推翻旧结论，相关 Memory、Belief 和 Self Claim 必须能够被重新评估。撤销形成新的历史，不抹去曾经发生的判断。

## 37. 模型更新示例：从“适合创业”到条件化能力模型

### 37.1 旧理解

> 用户适合创业。

审查结果：这不是事实，而是范围过宽、条件不明的 Capability / Belief Claim。

### 37.2 新证据

- 用户多次在产品定义、创新和从零到一阶段表现出色；
- 在长期运营、规模化管理或重复流程中表现一般；
- 不同项目的资源、伙伴和生活状态存在差异；
- 证据尚不足以判断“创业整体适配度”。

### 37.3 合法更新

**Self Model：**

- 不直接改成“适合创业”或“不适合创业”；
- 在证据重复且跨情境后，可以提出“早期创新与问题定义能力较强”的稳定能力 Claim；
- 保留其适用环境和反例。

**Life State：**

- 更新当前阶段的创新表现、运营负荷、精力或资源状态；
- 这些动态变化不等同于稳定能力。

**Belief Claim：**

- 将“我适合创业”细化为多个可检验主张；
- 例如“我在高自主、探索性环境中表现更好”；
- 降低对“我适合完整承担创业全周期”的置信度。

**Decision Pattern：**

- 从多次 Decision 中提出 Memory Candidate：“用户偏好高新颖度选项，可能低估持续运营成本”；
- 必须寻找反例并由用户审阅，不能由 AI 直接写入。

**Causal Hypothesis：**

- 同时保留角色匹配、团队结构、资源不足、精力状态和样本偏差等竞争解释；
- 不将阶段表现直接解释为人格原因。

### 37.4 更新后的价值

下一次面对创业、职业或合作选择时，Context 不再使用一个粗糙标签，而是使用：

- 用户擅长的阶段；
- 当前资源与状态；
- 需要互补的能力；
- 过去选择模式；
- 证据强度和未知项。

这才是“系统越来越理解用户”，而不是标签越来越多。

---

# 第六部分：Kernel 边界设计

## 38. 属于 Kernel

- Self Model；
- Belief Claim；
- Life State；
- World Observation；
- Meaning；
- Goal；
- Decision；
- Action；
- Outcome；
- Feedback；
- Experience；
- Memory；
- Model Update Proposal；
- World Model Projection；
- Resource Availability Projection；
- Reality Feedback、Decision、Learning、Model Update、Causal、Context 六个 Engine 的产品语义责任；
- Kernel Legal Change Constitution 与风险分级确认规则；
- Life State Transition 的合法变化规则；
- Life Fact、Evolution、Governance 三类 Kernel Event；
- 核心人生事实唯一权威矩阵；
- 四平面正式架构与 Life Model、Life Runtime、AI Intelligence、Infrastructure 责任视图映射；
- Observation、Claim、Hypothesis、Prediction、Recommendation 与 Decision 的类型边界；
- 来源、证据、置信度、时间、版本、冲突、确认与撤销规则；
- 用户主权与 AI 只能提案的不变量。

## 39. 不属于 Kernel

### 39.1 产品体验

- Earth Online 的地图、小人和数字镜像呈现；
- 路径主页布局和今日步骤展示；
- 岛屿、关卡或空间玩法；
- 页面、导航、动效、UI 状态和文案。

### 39.2 游戏与激励

- 金币；
- 宝箱；
- 宠物；
- 等级；
- 排行榜；
- 徽章；
- 成长动画；
- PK、联盟玩法和社交竞争规则。

这些可以反映或使用 Kernel 结果，但不能成为人生事实权威。

### 39.3 AI 具体实现

- AI Provider；
- 模型名称；
- Prompt；
- Agent 名称；
- Agent Router；
- 工具调用；
- 对话编排；
- 生成参数。

### 39.4 技术基础设施

- 数据库；
- API；
- JSON Schema；
- 缓存；
- 消息队列；
- Event Ledger 与事件总线实现；
- 同步；
- 部署；
- 具体权限实现；
- 具体版本存储方式。

Kernel 要求“必须有来源、权限、版本、Event 和历史语义”，但不规定它们如何在技术上实现。

World Model Projection 与 Resource Availability Projection 属于 Kernel 产品语义，但其缓存、查询、物化和刷新方式属于未来技术设计。

### 39.5 外部系统

- 日历；
- 健康平台；
- 财务服务；
- 邮件；
- 社交网络；
- 企业工作系统。

外部系统可以在用户授权后提供 Observation，但不成为 Kernel 的组成部分。

## 40. 边界判定测试

任何新概念进入 Kernel 前必须回答：

1. 它是否直接承担个人智能闭环中不可替代的语义责任？
2. 至少三个独立上层系统是否需要共享它？
3. 删除它后，理解、选择、行动、反馈或学习是否无法完成或解释？
4. 它是否拥有规范状态，而不是可以重建的 Projection？
5. 它是否能独立于 UI、玩法、Agent 和技术实现存在？

任何一个关键答案为否，默认留在上层模块。

---

# 第七部分：Kernel 与产品关系

## 41. 单向依赖原则

```text
Earth Online / 路径主页 / 八岛 / AI Agent
→ 读取 Kernel Context 或规范 Entity
→ 提交 Observation、Decision、Action 或 Proposal
→ Kernel 按共同规则接受、拒绝或形成新版本
```

上层依赖 Kernel。Kernel 不知道任何上层产品名称或形态存在。

## 42. Earth Online

Earth Online 是 Personal Model、World Model Projection 和相关 World Observation 的产品级可视化与理解入口。

它可以：

- 展示“我是谁、我在哪里、相关世界如何变化”；
- 展示模型来源、变化和不确定性；
- 提供风险、机会与未来可能性的洞察；
- 让用户更正或提交更新请求。

它不能：

- 成为第二份 Self、State、World 或 Decision 权威；
- 把地图变化直接写成人生事实；
- 把 AI 推断直接变成模型更新。

## 43. 路径主页

路径主页把 Meaning、Goal、Decision、State 和当前 Action 压缩成用户此刻需要理解的下一步。

它可以：

- 读取当前 Goal、Context 和已确认计划结果；
- 展示当前唯一 Quest、Milestone 或 Step；
- 接收用户行动和结果反馈。

它不能：

- 重新定义用户 Meaning；
- 绕过 Decision 与 Goal 权威；
- 根据页面交互直接修改稳定 Self Model。

## 44. 八岛

八岛是能力训练、行动支持、恢复、复盘、反馈和沉淀的产品体验层。

它们可以：

- 使用 Kernel Context 提供适合当前用户的体验；
- 产生 Action、Outcome、Reflection 或 Observation；
- 展示 Feedback、Experience 和成长 Projection；
- 提交 Memory Candidate 或 Model Update Proposal。

它们不能：

- 用玩法分数直接定义用户真实能力；
- 用金币、等级或胜率覆盖 Life State；
- 各自建立独立用户画像。

## 45. AI Agent

AI Agent 是 Kernel 的受限智能消费者，不是 Kernel 本身。

AI Agent 可以：

- 在用户授权的 Life Context 中理解问题；
- 分析、预测、发现冲突和信息缺口；
- 提出 Decision Analysis、Recommendation、Hypothesis、Memory Candidate 或 Model Update Proposal；
- 解释为什么提出某项建议。

AI Agent 不能：

- 充当人生事实来源；
- 替用户拥有 Meaning、Goal 或最终 Decision；
- 绕过合法入口修改 Entity；
- 访问与当前问题无关或未经授权的人生领域；
- 把自己的历史对话当成已确认 Memory。

## 46. Kernel 支撑关系总表

| 上层产品 | 主要读取 | 主要提交 | Kernel 保证 |
| --- | --- | --- | --- |
| Earth Online | Self、State、World Model Projection、World Observation、Decision、Context | Observation、Correction、Proposal | 同一人生模型与可解释历史 |
| 路径主页 | Meaning、Goal、Decision、Action、State | Decision、Action、Outcome | 当前行动与人生方向一致 |
| 八岛 | Context、Action、Feedback、Experience | Action、Outcome、Reflection、Candidate | 玩法不能污染人生事实 |
| AI Agent | 授权 Context、相关 Memory 与历史 | Analysis、Hypothesis、Recommendation、Proposal | AI 只读受控 Context、只写候选 |

---

# 第八部分：MVP Kernel 范围

## 47. 长期 Kernel

长期 Kernel 完整支持：

- 可持续演化的 Self、Belief、State，以及可由规范来源重建的 World Model Projection；
- Meaning、Goal 与 Decision 的长期一致性；
- Action、Outcome、Feedback、Experience 和 Memory 闭环；
- 多来源证据与冲突管理；
- 条件化能力与行为模式；
- 世界变化相关性；
- 决策预测与长期结果复盘；
- 因果假设的积累、竞争和验证；
- 不同人生领域的权限与 Context 隔离；
- 高影响模型更新的用户治理；
- 长期历史中的修正、撤销和重新解释。

## 48. MVP Kernel 的唯一验证目标

MVP 不验证“是否建立完整数字人生”，而验证：

> RMP 能否完成一次薄而完整的个人智能学习闭环，使用户下一次面对相似问题时，使用比上一次更准确且可解释的 Context。

## 49. MVP 最小闭环

```text
已确认 Goal
→ 基础 Life Context
→ 基础 Decision
→ 复用已有 Action
→ Outcome / Feedback
→ Experience Candidate
→ 动态 State 或 Belief Update Proposal
→ 用户确认
→ 下一轮 Context 使用新版本
```

## 50. MVP 必须具备的产品语义

- 基础 Self Model，只保存用户确认的最小稳定信息；
- 基础 Life State，表达当前位置、约束和近期变化；
- 读取已有 Goal 权威；
- 基础 Decision，保留问题、选项、理由、假设与用户选择；
- 读取已有 Action 权威；
- Outcome 与 Feedback；
- 一次 Experience 的可追溯形成；
- 基础 Belief Claim；
- 动态 State 或 Belief 的 Model Update Proposal；
- 用户接受、拒绝、延期和更正；
- 下一轮 Context 能读取被接受的新理解；
- 全程区分 Observation、AI 推断和用户决定。

## 51. MVP 明确延后

- 自动外部世界数据接入；
- 完整 World Model Projection；
- 长期未来模拟；
- 自动因果发现；
- 自动稳定 Self Model 更新；
- 自动长期 Memory 改写；
- 多 Agent 系统；
- 主动人生 Agent；
- 跨用户模型；
- 人群基准；
- Earth Online 完整形态；
- 八岛完整生态；
- 远端同步。

## 52. MVP 接受场景

MVP 未来实现时，至少必须证明以下产品语义成立：

1. 一次行动失败可以影响动态 State 证据，但不会自动修改稳定 Self Claim；
2. 用户自评与行为证据可以同时存在，而不是强行合并为单一真相；
3. AI 建议不会在用户未确认时成为最终 Decision；
4. Outcome 能够回到当时的 Prediction、Decision 和 Action；
5. 决策过程质量与结果质量可以分别评价；
6. Experience 可以形成更新候选，但候选不会自动成为 Memory；
7. 用户拒绝 Model Update Proposal 后，当前模型保持不变；
8. 被接受的更新保留旧版本、证据和原因；
9. 证据不足时，系统明确回答“不知道”，而不是生成确定标签；
10. 下一轮 Context 实际使用被接受的新模型版本；
11. Earth Online、路径主页、八岛或 Agent 均不能直接改变 Kernel 事实；
12. L1 Life State 变化可以依治理规则接受，但必须可见、可解释、可更正和可撤销；
13. L2、L3 或用户主权变化在缺少必要确认时保持原状态；
14. 每次接受的规范变化同时形成新 Entity 版本和对应 Kernel Event；
15. Proposal 被拒绝时目标 Entity 不变，并形成 Governance Event；
16. 每类核心事实只有权威矩阵指定的唯一 Kernel 规范记录；
17. World Model Projection 只能由 World Observation、World Belief 与 Context 重建，不能被直接写入；
18. Resource Availability 只能由 Life State、Goal、Action、约束与 Context 重建，不能成为第二资源权威；
19. 四类责任视图能够完整映射到四平面，且不建立第二套架构；
20. Dashboard 未开放实现时，本规范不会被当作开发授权。

## 53. MVP 与当前项目状态

截至 2026-07-16：

- Dashboard 只允许 Closed Beta Preparation；
- M1–M6 保持 Frozen；
- 本文的 MVP 是未来产品语义范围，不代表已经实现；
- 不得根据本文直接开发 Feedback、Memory、Model Update 或任何新 Engine；
- 未来必须由 Dashboard 开放对应工作，并按 MDS 从 Knowledge Library 开始。

---

## 54. Kernel 不变量

以下规则构成 v2.0 的最终冻结摘要：

```text
Kernel 只定义个人智能的底层语义和变化规则。
Kernel 不依赖任何上层产品或具体技术实现。
Entity 描述有什么和发生过什么。
Engine 只分析和提出变化，不拥有规范事实。
每类核心人生事实只有一个 Kernel 规范记录权威。
Kernel 拥有规范记录，不拥有用户人生主权。
四平面是 Kernel 唯一正式组成架构，四类责任层只是职责检查视图。
World Observation 是外部世界规范记录，World Model 是可重建 Projection。
Resource Availability 是由规范源状态重建的 Projection，不是独立 Entity。
现实进入系统时首先是带来源的 Observation。
AI 不是人生事实来源。
Recommendation 不等于 Decision。
Prediction 不等于 Outcome。
Correlation 不等于 Causation。
单次表现不等于稳定 Self。
Decision 由用户拥有，并且是 Kernel 一级核心。
决策质量与结果质量必须分开评价。
学习候选不等于模型更新。
模型更新必须最小、条件化、可解释并保留历史。
稳定程度越高，证据和用户确认门槛越高。
Life State 只能通过合法 Life State Transition 改变。
Outcome、Feedback、AI 建议和玩法评分不能直接修改 Life State。
每次规范变化必须同时形成新 Entity 版本和 Kernel Event。
拒绝、延期或撤回必须保留 Governance Event，且目标规范状态不变。
更正创建新版本与新 Event，不覆盖旧历史。
更新后的模型必须进入下一轮 Context，循环才算闭合。
任何页面、岛屿、玩法或 Agent 都不能成为第二事实权威。
```

## 55. v1.0 审查结论

v1.0 找对了方向，但尚未真正完成 Kernel 定义，主要问题是：

- 把八个不同性质的概念都称为 Model；
- 没有明确 Observation、Claim、Hypothesis 与 Fact 的边界；
- 没有规定用户主权与更新确认；
- Reality Feedback Loop 缺少治理闭环；
- Truth System 过度暗示系统可以直接获得真相；
- Context、Reasoning、Prediction 和 Agent Router 与 Kernel 边界混杂；
- Model Update 缺少最小更新、条件化、冲突共存与撤销规则；
- MVP 仍偏向实体清单，没有先证明一次完整学习闭环。

v2.0 完成了这些修正。

## 56. 冻结结论

《RMP Life OS Personal Intelligence Evolution Kernel Specification v2.0》在产品语义层达到冻结标准。

它正式定义了：

- RMP Life OS 所解决的根本个人智能问题；
- Personal Intelligence Model 的正确组成；
- Reality、Personal Model、Deliberation、Evolution 四个平面；
- 核心 Entity 与六个核心 Engine；
- Kernel Legal Change Constitution 与风险分级确认；
- Life State Transition 的合法变化规则；
- Kernel Event 的定义、分类与完整性不变量；
- 每类核心人生事实的唯一权威矩阵；
- World Model Projection 与 Resource Availability Projection 的非权威归属；
- 四平面正式架构与四类责任视图的无冲突映射；
- Decision 的一级核心地位；
- Reality Feedback、Learning 与 Governance 三层闭环；
- 基于现实证据更新用户模型的机制；
- Kernel 与 Earth Online、路径主页、八岛和 AI Agent 的边界；
- 长期 Kernel 与 MVP Kernel 的范围。

本次冻结不等于实现授权。任何未来技术设计或实现不得改变本文的产品语义，也必须从当时 Dashboard 的 Allowed Next Step 开始。
