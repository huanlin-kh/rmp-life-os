# RMP Life OS Personal Intelligence OS Product Architecture v2.0

中文名：RMP Life OS 个人智能操作系统产品架构 v2.0

Status: FROZEN

Authority: CANONICAL PRODUCT ARCHITECTURE

Date: 2026-07-17

Predecessor: `docs/RMP-Life-OS-Product-Architecture-v1.1.md` — ARCHIVED

Source Baseline: `docs/01-RMP-Life-OS-Product-Architecture-v2.0.md` — ARCHIVED SOURCE

Migration Design: `docs/superpowers/specs/2026-07-17-personal-intelligence-os-product-architecture-audit-design.md`

Downstream Compatibility Authority: `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Specification-v2.0.md`

Canonical Product Operating Architecture: `docs/RMP-Life-OS-Personal-Evolution-Architecture-v1.0.md`

Implementation Status: Product architecture only; this document does not authorize implementation

---

## 0. 架构继任决议

自本版本冻结起，RMP Life OS 的唯一正式产品架构权威为本文档。

```text
Product Architecture v2.0
Status: FROZEN
Authority: CANONICAL

supersedes

Product Architecture v1.1
Status: ARCHIVED
Authority: NON-AUTHORITATIVE HISTORY
```

Product Architecture v1.1 中已经成立的产品原则、Earth Online、路径主页、八岛、人生闭环、用户生命周期和长期路线继续有效，但其解释权统一迁移到本文档。

本次迁移不是新增一个上层功能，也不是重命名 RMP Life OS，而是补齐最高组织原则：Personal Intelligence OS 是最高理念与长期方向；Kernel 是事实和规则系统；RMP Life OS 是用户实际使用的产品；Earth Online、八岛、路径主页和 AI Agent 是产品能力。

治理边界保持不变：

- `docs/MilestoneDashboard.md` 仍是项目唯一执行入口；
- 冻结时 `Allowed Next Step` 为 `Closed Beta Preparation`；完成已认证的 CBP2-EX1 集成后，当前 `Allowed Next Step` 为 `Growth Path AI (CBP4)`；
- M1–M6 继续 Frozen；
- 本次继任不开放 M7，不授权开发 Kernel、Engine、UI、Earth Online、八岛或 AI Agent；
- 任何未来实现仍必须完整遵循 MDS；
- 本文档不修改已冻结 Kernel Specification v2.0 的语义内容。

---

# 第一部分：理念层——Personal Intelligence OS

## 1. 最高层定义

Personal Intelligence OS 是 RMP 的最高产品理念和十年组织原则，回答：

> 为什么这个系统存在？

正式定义：

> Personal Intelligence OS 是一套以用户主权和现实证据为基础、随着用户经历持续进化的个人智能系统。它帮助用户理解自己、理解与自己有关的世界、形成可解释的选择、将建议转化为行动，并从现实反馈中更新个人模型，使下一次判断建立在更好的理解之上。

## 2. 根本问题

拖延、自律不足、目标混乱、任务堆积和选择困难是表面现象。更底层的问题是：

- 用户缺少对自己的长期、可修正理解；
- 用户难以识别哪些世界变化与自己有关；
- 用户无法稳定地把价值、资源和现实条件放进同一次判断；
- 建议、行动和结果彼此断开；
- 经验没有沉淀为下一次选择可以复用的个人智能；
- 普通 AI 对话缺少连续、可追溯且由用户拥有的个人模型。

Personal Intelligence OS 不替用户管理一切，而是持续提高用户理解、选择、行动和学习的质量。

## 3. 用户主权原则

- 用户拥有自己的人生事实、价值排序和最终选择；
- AI 可以分析、预测和建议，但不能替用户决策；
- AI 推断不能自动成为个人事实；
- 用户可以确认、拒绝、更正或撤回模型更新；
- 系统必须保留证据、时间、版本和历史；
- 系统不知道时必须明确表达不确定。

## 4. Personal Intelligence OS 不是什么

它不是 Todo、项目管理、自律打卡、普通 AI 助手、自动替用户运行人生的 Agent，也不是由玩法等级定义用户能力的成长游戏。

RMP Life OS 中的规划、执行、反馈和成长能力，都服务于 Personal Intelligence OS 的长期个人智能闭环。

---

# 第二部分：三层架构关系

## 5. 固定层级

| 层级 | 名称 | 回答的问题 | 核心责任 |
| --- | --- | --- | --- |
| 第一层：理念层 | Personal Intelligence OS | 为什么存在 | 定义使命、用户价值、用户主权和长期进化方向 |
| 第二层：系统层 | Kernel | 底层规则是什么 | 管理规范事实、合法变化、证据、历史和唯一状态权威 |
| 第三层：产品层 | RMP Life OS | 用户使用什么 | 把 Kernel 能力组织为可理解、可选择、可行动的产品体验 |

## 6. 正式关系图

```mermaid
flowchart TD
    PIOS["第一层：理念层<br/>Personal Intelligence OS<br/>为什么存在"]
    KERNEL["第二层：系统层<br/>Kernel<br/>底层事实与规则"]
    RMP["第三层：产品层<br/>RMP Life OS<br/>用户使用的产品"]
    PRODUCTS["产品能力<br/>Earth Online / 八岛 / 路径主页 / AI Agent"]
    PIOS --> KERNEL --> RMP --> PRODUCTS
```

```text
Personal Intelligence OS
        ↓
Kernel
        ↓
RMP Life OS
        ↓
Earth Online / 八岛 / 路径主页 / AI Agent
```

## 7. 箭头语义

箭头表示产品语义的约束和继承顺序：理念规定为什么存在，Kernel 将理念转化为事实和变化规则，RMP Life OS 将能力转化为用户产品，具体模块承载产品体验。

箭头不表示 UI 在代码上直接依赖 Kernel 内部实现，也不允许产品模块绕过 Application、Coordinator 或 Kernel Facade。

## 8. 层级不变量

```text
Personal Intelligence OS 不保存业务状态。
Kernel 不负责 UI 和产品体验。
RMP Life OS 不建立第二套规范事实。
产品模块只能读取事实、提交 Command 或 Proposal、消费合法 Projection。
AI 不拥有用户最终选择。
```

---

# 第三部分：系统层——Kernel

## 9. Kernel 的正式职责

Kernel 回答“哪些事实成立、哪些变化合法、如何保留历史”，负责：

- Identity、Meaning、Life State、World、Goal、Decision、Action、Feedback、Experience 和 Memory 等规范语义；
- 事实、观察、解释、假设、预测、建议和用户选择的边界；
- 状态生命周期和合法转换；
- Evidence、Time、Confidence、Version、Permission 和 Audit；
- Model Update 的提出、确认、拒绝、撤回和历史规则；
- 每类核心人生事实的唯一权威；
- 上层提交 Command、Correction、Observation 或 Proposal 的统一边界。

## 10. Kernel 不负责

- UI、页面、动画、地图和交互体验；
- Earth Online 的展示逻辑；
- 八岛的训练方法、玩法和奖励；
- 路径主页的视觉表达；
- AI Agent 人设、Prompt、模型或供应商；
- 数据库、API、同步和部署实现；
- 替用户决定目标、方向或人生选择。

## 11. 唯一状态权威

Engine 是无状态计算器，只能返回 Contract 允许的 Patch、Proposal、拟议事件和结构化解释。CSE 保持唯一语义提交权威：

```text
Product Intent
→ Coordinator
→ Kernel Command / Proposal
→ Contract Validation
→ Engine Calculation
→ Transition Validation
→ CSE Commit
→ Canonical Fact + Event + Version + Audit
→ Product Projection
```

任何上层模块都不能直接修改 Kernel 事实。

---

# 第四部分：产品层——RMP Life OS

## 12. RMP Life OS 的正式定位

RMP Life OS 是 Personal Intelligence OS 的产品实现层，回答“用户实际使用什么”。

- Earth Online：看见并理解人生模型；
- 路径主页：知道当前路径和下一步；
- 八岛：通过现实活动产生训练、成长和反馈证据；
- AI Agent：基于受控 Context 提供连续分析和建议。

## 13. 产品能力关系

```mermaid
flowchart LR
    EO["Earth Online<br/>看见人生"]
    AGENT["AI Agent<br/>分析与建议"]
    PATH["路径主页<br/>导航下一步"]
    ISLANDS["八岛<br/>行动与成长环境"]
    FEEDBACK["Feedback<br/>现实结果"]
    KERNEL["Kernel / CSE<br/>合法更新事实"]
    EO --> AGENT --> PATH --> ISLANDS --> FEEDBACK --> KERNEL --> EO
```

## 14. 规划入口

规划层级继续固定为：

```text
Goal → Stage → Quest → Milestone → Step
```

PlanningCoordinator 继续是规划链路唯一编排入口。路径主页、AI Agent 和八岛不得建立第二套规划状态或直接修改规划事实。

---

# 第五部分：模块责任矩阵

## 15. 最终责任矩阵

| 模块 | 负责 | 输出 | 不负责 |
| --- | --- | --- | --- |
| Personal Intelligence OS | 定义使命、用户价值、个人智能闭环和长期方向 | 产品原则、成功标准、演进边界 | 保存事实、运行 UI、替用户决策 |
| Kernel | 管理事实、语义规则、合法转换、证据、版本和历史 | 规范事实、合法事件、Projection 来源 | UI 体验、玩法、Agent 人设 |
| RMP Life OS | 组织用户产品和完整使用体验 | 导航、展示、交互、确认入口 | 建立第二套事实权威 |
| Earth Online | 展示人生模型、状态、相关世界和选择影响 | 人生镜像、洞察、纠错入口 | 修改事实、执行行动 |
| 路径主页 | 展示当前路径、当前关卡和唯一下一步 | 下一步导航、行动入口 | 定义 Identity、能力或人生意义 |
| 八岛 | 提供训练、行动、恢复、复盘、沉淀和协作环境，产生成长证据 | 行为证据、反馈候选、Experience 候选 | 直接定义能力、人格或稳定成长事实 |
| AI Agent | 读取受控 Context，进行分析、预测、建议和能力路由 | 解释、选项、风险、建议、Proposal | 替用户决策、直接修改事实、绕过权限 |

## 16. 八岛责任边界

| 成长空间 | 负责 | 可贡献的证据 | 不负责 |
| --- | --- | --- | --- |
| 蓝图岛 | 方向澄清与规划训练 | Meaning、Goal 或规划 Proposal | 直接提交用户长期方向 |
| 认知岛 | 认知训练与思维反思 | Belief、Reflection 候选 | 直接改写 Belief 或 Life State |
| 竞技岛 | 行动和执行训练 | Action、Outcome、Capability Evidence | 用胜负直接定义能力 |
| 荣耀岛 | 成长反馈展示 | 已提交 Feedback 的 Projection | 创造不存在的成长事实 |
| 复盘岛 | 结果解释与经验学习 | Reflection、Experience、Memory Candidate | 把复盘文字自动写成规律 |
| 小屋基地 | 恢复和归属体验 | 恢复行为与用户自述 | 直接修改情绪或健康事实 |
| 人生沉淀岛 | 展示长期人生资产 | Experience、Memory、作品 Projection | 成为第二 Memory 权威 |
| 联盟岛 | 监督、协作和社会连接 | Relationship、Collaboration Evidence | 用社交等级定义关系能力 |

## 17. 强制边界

```text
Earth Online：负责展示人生模型，不负责修改事实。
八岛：负责产生成长数据与证据，不负责定义能力。
AI Agent：负责分析和建议，不负责替用户决策。
Kernel：负责管理事实与规则，不负责 UI 体验。
```

---

# 第六部分：Personal Intelligence 闭环

## 18. 完整闭环

```text
现实经历与用户输入
→ Kernel 中受治理的个人理解
→ AI Agent 形成个性化分析与建议
→ 用户接受、调整或拒绝
→ 路径主页与八岛承接行动
→ Outcome / Feedback
→ Experience / Memory Candidate
→ Model Update Proposal
→ 用户确认或合法治理规则
→ CSE 提交新模型版本
→ 下一轮 Context 使用新版本
```

## 19. 闭环成功条件

- 建议基于当前用户 Context，而不是通用答案；
- AI 建议与用户最终决定可区分；
- 行动产生现实结果和证据；
- Feedback 能回到原建议、选择和行动；
- 模型更新保留旧版本、证据和原因；
- 用户可以接受、拒绝或更正更新；
- 更新后的模型真实进入下一次建议过程。

---

# 第七部分：MVP 冻结边界

## 20. MVP 核心目标

Personal Intelligence OS 第一版不是完整人生 AI。

第一版只验证：系统能否在用户主权和现实反馈约束下，逐步形成更准确的用户理解，并据此给出更个性化、可行动的建议。

## 21. 第一版最小闭环

```text
理解用户
↓
给出个性化建议
↓
用户行动
↓
反馈
↓
模型更新
```

AI 建议到用户行动之间必须保留用户接受、调整或拒绝的权利。

## 22. MVP 必须证明

- 用户自述、行为证据和 AI 假设不会混为同一事实；
- 建议引用与当前用户有关的 Context；
- AI 不替用户做最终决定；
- 用户能够完成一个现实行动；
- Feedback 回到相关建议与行动；
- 单次结果不会直接改写稳定 Identity 或 Capability；
- Model Update 可解释、可确认、可拒绝并保留历史；
- 更新后的个人理解影响下一次建议。

## 23. MVP 不包含

- 完整人生 AI；
- Earth Online 完整形态；
- 八岛完整生态；
- 自动外部世界接入；
- 完整数字孪生与长期人生预测；
- 主动替用户执行的 AI Agent；
- 自动修改稳定 Identity、Value 或长期 Memory；
- 多用户比较、完整社交和远端同步。

## 24. 当前项目边界

产品 MVP 是未来产品完成边界，不是当前开发授权。截至 2026-07-17：

- M1–M6 Frozen；
- Dashboard 只允许 Closed Beta Preparation；
- 当前不得实现 Feedback、Memory、Model Update 或新 Engine；
- 未来只有 Dashboard 开放对应 Milestone 后，才能按 MDS 推进。

---

# 第八部分：继任兼容与长期方向

## 25. v1.1 继承映射

| Product Architecture v1.1 | Product Architecture v2.0 继任位置 | 处置 |
| --- | --- | --- |
| AI 驱动的人生操作系统 | Personal Intelligence OS 最高理念 | 升级定位 |
| 理解自己、理解世界 | Personal Intelligence Model + Earth Online | 保留并明确权威 |
| 分析选择 | AI Agent + Kernel Decision 规则 | 保留并强化用户选择权 |
| 路径主页 | RMP Life OS 行动导航 | 保留 |
| 八岛成长系统 | Personal Intelligence Improvement Environment | 保留并改为证据贡献者 |
| Feedback / Experience / Memory / Model Update | Personal Intelligence 闭环 | 保留并闭合下一轮 Context |
| 用户生命周期 | Personal Intelligence 长期积累 | 保留 |
| Earth Online / 八岛 / 数字孪生 / Agent 路线 | 长期产品演进 | 保留，MVP 延后完整形态 |

## 26. Kernel v2.0 一致性

本次继任不改变已冻结 Kernel Specification v2.0 的用户主权、事实与推断分离、Decision 归属、Engine 无状态、CSE 唯一提交、合法状态转换、证据与历史，以及所有产品模块均为 Kernel 上层消费者等不变量。

Kernel Specification v2.0 冻结时引用 v1.1 作为当时上游历史基线；其语义通过本节被新 Canonical Product Architecture 继承，不因此修改 Kernel Specification 文件。

## 27. 长期产品顺序

```text
Phase 0  Closed Beta：稳定现有导航与行动基础
Phase 1  Personal Intelligence MVP：理解→建议→行动→反馈→模型更新
Phase 2  Personal Model Accumulation：形成可追溯的长期个人理解
Phase 3  Life Digital Mirror：Earth Online 完整化
Phase 4  AI Life Companion：形成受用户主权约束的长期伙伴
Phase 5  Personal Intelligence OS Ecosystem：八岛、连接器与扩展生态
```

该顺序是产品路线，不改变 Dashboard 当前授权。

---

# 第九部分：正式冻结决议

## 28. 冻结结论

RMP Life OS 正式完成产品架构继任：

```text
Personal Intelligence OS
→ Kernel
→ RMP Life OS
→ Earth Online / 八岛 / 路径主页 / AI Agent
```

本版本正式冻结：

- Personal Intelligence OS 作为最高理念层；
- Kernel 作为系统规则层；
- RMP Life OS 作为产品层；
- Earth Online、八岛、路径主页和 AI Agent 的产品归属；
- 模块“负责 / 不负责”边界；
- 唯一事实权威和用户最终选择权；
- 第一版“理解用户 → 个性化建议 → 用户行动 → 反馈 → 模型更新”的 MVP；
- Product Architecture v1.1 的归档与兼容继承。

## 29. 冻结不等于实现

本文档是产品架构权威，不是实现计划。任何后续工作仍必须：

```text
Milestone Dashboard
→ Allowed Next Step
→ MDS
→ Knowledge Library
→ Contract
→ Engine
→ Unit Test
→ Integration Test
→ Architecture Review
→ Freeze
```

未经 Dashboard 授权，不得以本次产品架构冻结为理由启动 Kernel、UI、Earth Online、八岛、AI Agent 或同步开发。
