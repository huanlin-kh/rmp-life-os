# RMP Life OS Conceptual System Architecture v1.0 Design

中文名：RMP Life OS 概念系统架构 v1.0 设计

Status: CONFIRMED DESIGN

Date: 2026-07-29

User Confirmation: CONFIRMED

Target Document: `docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md`

Document Type: Architecture design specification

Implementation Status: Design only; this document does not authorize implementation

## 1. 设计目标

RMP Life OS 不是以页面、后端和数据库为中心的普通 App，而是一套 Personal Evolution OS。概念系统架构需要回答：RMP 由哪些概念系统共同构成，这些系统如何把用户的现实接触转化为受治理的理解、行动、反馈、学习和下一轮选择。

本设计建立 Product Architecture、Personal Evolution Theory 与既有 Runtime、Kernel、Technical Architecture 之间缺失的最高层系统概念桥梁。它提供统一的系统叙事、能力地图、主循环和权威边界，但不重新定义任何已经冻结的运行或技术规则。

## 2. 已确认决策

### 2.1 采用独立 Canonical Conceptual Authority

正式候选文档采用：

```text
RMP Life OS Conceptual System Architecture v1.0
Authority: CANDIDATE CANONICAL CONCEPTUAL SYSTEM ARCHITECTURE
```

候选文档只有经过独立 Architecture Review、用户最终确认和 Freeze Record 后，才能升级为 `FROZEN / CANONICAL`。

### 2.2 不采用的方案

| 方案 | 不采用原因 |
| --- | --- |
| 非权威 Reference Architecture | 无法正式约束未来产品和技术设计 |
| 仅作为 Umbrella Architecture Index | 能导航现有文档，但不足以承载 Personal Evolution OS 的完整系统模型 |
| 直接升级 Technical Architecture v1.2 | 会混淆概念解释权与工程实现权，并可能静默覆盖冻结 v1.1 |
| 原样采用十层线性架构 | 容易形成多个 Kernel、状态权威和数据库中心主义 |

## 3. 文档定位与权威关系

### 3.1 正式推导层级

```text
Personal Intelligence OS Product Architecture
↓
Personal Evolution Theory
↓
Conceptual System Architecture
↓
Personal Evolution Runtime Architecture
↓
Kernel Specification / Detailed Design
↓
Technical Architecture
↓
Database / API / Implementation
```

Conceptual System Architecture 的“最高层”表示最高层系统概念解释，不表示它能覆盖更具体架构已经冻结的治理规则。

### 3.2 拥有的解释权

- Personal Evolution OS 总体概念模型；
- 用户现实世界到持续进化循环的最高层解释；
- Experience、Runtime、Kernel、AI、Action、Memory、Game、Data 与 Projection 的能力地图；
- 产品理念到现有冻结架构的映射；
- 未来专项架构必须遵守的概念边界。

### 3.3 不拥有的权力

- Kernel Entity、Command、Event、Engine 或状态机定义权；
- CSE 提交权；
- Runtime 运行规则定义权；
- 技术分层或物理部署决策权；
- 数据库实体、表、字段和索引定义权；
- API、UI、Prompt、模型及基础设施选型；
- M1–M6 Frozen 模块修改权；
- M7 开放权或任何实现授权。

### 3.4 冲突优先级

```text
执行冲突：Dashboard > MDS > Conceptual System Architecture
事实与状态冲突：Kernel > Conceptual System Architecture
运行机制冲突：Frozen Runtime > Conceptual System Architecture
工程实现冲突：Technical Architecture > Conceptual System Architecture
```

## 4. 第一性系统定义

RMP Life OS 的核心不是“如何做一个 App”，而是：

> 如何构建一个能够持续接触用户现实、在权限范围内理解用户、协助用户形成可验证的下一步、记录现实反馈，并通过用户主权和 Kernel 治理推动个人模型持续校正的个人进化系统。

系统不承诺自动让用户成长，也不把所有人生变化压缩为单一进化分数。它提供的是一套可解释、可拒绝、可验证、可修正和可撤销的个人进化运行环境。

## 5. Conceptual System Architecture

RMP 采用“一个事实核心、多个受治理能力系统、一个持续现实闭环”，而不是十层线性技术架构。

```mermaid
flowchart TB
    REALITY["用户现实世界<br/>User Reality"]
    EXPERIENCE["RMP Experience System<br/>体验、Intent、确认与反馈"]
    RUNTIME["Personal Evolution Runtime<br/>组织个人进化循环"]
    KERNEL["Kernel Governance<br/>规范事实与合法变化"]
    AI["AI Intelligence<br/>分析、预测与提案"]
    ACTION["Action Execution<br/>现实实验与行为执行"]
    FEEDBACK["Reality Feedback Loop<br/>结果、观察与学习入口"]
    DATA["Data Infrastructure<br/>Repository、Event 与存储设施"]
    MEMORY["Memory Capability<br/>记忆候选、保留与检索"]
    ENV["Evolution Environment<br/>游戏化反馈与成长表现"]
    PROJECTION["Evolution Model Projections<br/>用途专属可重建读模型"]
    NEXT["下一轮现实交互"]

    REALITY --> EXPERIENCE --> RUNTIME
    RUNTIME --> KERNEL
    RUNTIME --> AI
    RUNTIME --> ACTION
    KERNEL --> FEEDBACK
    AI -. "Candidate / Proposal" .-> RUNTIME
    ACTION --> REALITY
    REALITY --> FEEDBACK
    FEEDBACK --> KERNEL
    KERNEL --> DATA
    KERNEL --> MEMORY
    KERNEL --> ENV
    DATA --> PROJECTION
    MEMORY --> PROJECTION
    ENV --> PROJECTION
    KERNEL --> PROJECTION
    PROJECTION --> EXPERIENCE
    EXPERIENCE --> NEXT --> REALITY
```

## 6. 十大概念能力系统

| 概念系统 | 核心职责 | 技术性质 | 不能成为 |
| --- | --- | --- | --- |
| User Reality | 用户行动、结果、环境和现实接触点 | 系统外现实来源 | 数据库记录本身 |
| Experience System | 呈现状态，接收 Intent、确认和反馈 | Product Experience | 事实写入入口 |
| Personal Evolution Runtime | 组织预测、实验、反馈、学习和下一轮选择 | 跨层运行协议 | 新 Kernel 或超级状态服务 |
| Kernel Governance | 管理规范事实、合法变化、版本、证据、权限和事件 | 唯一事实核心 | AI 或产品模块 |
| AI Intelligence | Context、推理、预测、候选生成和验证 | 受权限智能能力 | 决策者或事实权威 |
| Action Execution | 将已确认现实实验转为行动并收集结果 | Application + Product + Adapter | 独立状态权威 |
| Data Infrastructure | Repository、Event Ledger、存储、同步和外部连接 | Infrastructure | 业务规则拥有者 |
| Memory Capability | 记忆候选、检索、压缩和用途专属 Context | Application + AI + Infrastructure | 自动修改用户模型的系统 |
| Evolution Environment | XP、等级、角色、成就和反馈表现 | Product Projection | 真实成长判定系统 |
| Evolution Model Projections | Evolution State、Attention、Capability、Personal Model 等读模型 | 可重建 Projection | Entity 或 Digital Twin 事实源 |

这些是概念能力系统，不等于十个技术 Layer、十个微服务或十个独立数据库。

## 7. Personal Evolution 主循环

```text
1. Reality Contact
↓
2. Observation / Evidence Candidate
↓
3. Current Self / World Understanding
↓
4. Prediction / Assumption
↓
5. Reality Experiment Candidate
↓
6. User Choice
↓
7. Action Command
↓
8. CSE Commit
↓
9. Action / Outcome / Observation
↓
10. Feedback / Alignment Projection
↓
11. Learning / Memory Candidate
↓
12. Model Update Proposal
↓
13. Human Governance
↓
14. CSE Commit
↓
15. Rebuilt Context
↓
16. Next Reality Interaction
```

每一步都必须允许：`Unknown`、`No Change`、`Conflict`、`Reject`、`Defer`、`Withdraw` 和 `Needs More Evidence`。

## 8. 唯一事实与提交边界

所有规范变化遵循：

```text
UI / Runtime / AI / Memory / Game
↓
Candidate / Intent
↓
Application
↓
Validated Command
↓
CSE
↓
Entity Version + Event + Audit
```

强制不变量：

1. 系统只有一个 Personal Intelligence Kernel。
2. CSE 是唯一语义提交权威。
3. Runtime 不保存或直接修改规范事实。
4. Engine 无状态，不能保存结果或产生已提交 Event。
5. AI、Memory、Game、Projection 和 Database 均不是事实权威。
6. Event 描述已接受变化，不能被消费者当作绕过 CSE 的写入命令。
7. 高影响 Meaning、Goal、Decision 和 Identity 变化保留用户确认主权。

## 9. 原始概念重新归属

| 原始概念 | 正式归属 |
| --- | --- |
| Evolution State Manager | Evolution State Projection + Application Process State |
| Evolution Loop Engine | Evolution Orchestrator |
| Evolution Rule Engine | Application Policy / Kernel Rule Contract |
| Self Model Engine | Personal Model Domain + Stateless Engine |
| Future Self Engine | Future Self Projection / Goal Candidate Service |
| Gap Analysis Engine | Application Analysis Service |
| Path Planning Engine | PlanningCoordinator 唯一规划入口 |
| Action Engine | Action Domain Service + Kernel Command |
| Feedback Engine | Stateless Kernel Engine + Application Learning Service |
| Direction / Planning / Action / Reflection / Growth Agent | Agent Router 下的受限 AI Capability |
| Reward Engine | Evolution Environment Projection |
| Evolution Database | Repository 管理的规范事实存储 |
| AI Insight Database | AI Generation Audit + Proposal / Insight Store |
| Evolution Memory System | Memory Candidate Pipeline + Retrieval Capability |
| Personal Evolution Model | Versioned Projection，不是 Digital Twin Entity |

## 10. AI Intelligence 设计

```text
AI Gateway
↓
Purpose-scoped Context Builder
↓
Agent Router
↓
Reasoning / Prediction Capability
↓
Output Verification
↓
Candidate / Recommendation / Proposal
```

AI Gateway 负责权限与用途检查、Context 版本锁定、Provider 隔离、成本与超时、Prompt 和模型审计、原始输出保留、Schema 验证、业务规则验证以及当前请求指纹校验。

AI 不能直接调用 CSE、写 Repository、定义用户身份、把推理伪装成 Observation、自动接受 Memory 或 Model Update，或在旧 Context 上静默提交结果。

## 11. Action Execution 设计

```text
Experiment Candidate
→ User Commitment
→ Action Command
→ CSE
→ Action Runtime
→ Reality Execution
→ Outcome Candidate
→ Validation
→ CSE
```

Timer、Deep Focus、防干扰和设备能力属于执行 Adapter。它们可以产生执行证据，但不能自行判断 Capability 提升、Belief 更新或 Identity 变化。

## 12. Memory Capability 设计

```text
Accepted Event / Experience
→ Memory Extraction Candidate
→ Classification
→ Permission / Retention Check
→ Human Confirmation when required
→ Structured Memory Commit
→ Optional Embedding Index
→ Purpose-scoped Retrieval
```

向量索引是可删除、可重建的检索派生物。它不拥有原始 Memory，不参与事实冲突裁决，不能作为 Model Update 的唯一证据，Embedding 失败也不能破坏规范 Memory。

## 13. Evolution Environment 设计

Evolution Environment 包括 XP、Level、Achievement、Character、Equipment 以及成长反馈动画与叙事。

```text
Kernel Accepted Fact / Event
→ Game Projection Rule
→ XP / Level / Achievement ViewState
```

游戏状态不得反向证明用户已经成长，也不得通过奖励系统绕过 Kernel。删除全部游戏化体验后，Personal Evolution OS 的事实、Runtime 和学习闭环仍必须成立。

## 14. Data Infrastructure 设计

逻辑组成包括 Canonical Repository、Event Ledger、Projection Store、AI Generation Audit Store、Job / Outbox、Blob / Media Store、Optional Vector Index 与 Future Sync Adapter。

数据库负责保存不同类型的数据，但不决定其业务语义。SwiftData、PostgreSQL、Redis、Vector DB、Event Store、Node.js、NestJS 和 Python 均保留为下游候选，本概念架构不锁定产品选型。

## 15. 最小跨系统 Contract

| Contract | 用途 |
| --- | --- |
| Command Contract | 请求改变规范事实 |
| Query Contract | 读取事实或用途专属 Projection |
| Proposal Contract | AI、Runtime 或 Engine 提出候选变化 |
| Event Contract | 描述已经接受的变化 |
| Projection Contract | 定义非事实读模型及失效规则 |
| Context Contract | 固定权限、用途、来源和版本 |
| Experiment Contract | 绑定假设、预测、行动和成功信号 |
| Feedback Contract | 回指 Prediction、Action、Outcome 和环境 |
| Memory Contract | 区分事实、反思、模式、策略和推断 |

## 16. 故障、降级与恢复

| 故障 | 系统行为 |
| --- | --- |
| AI Provider 不可用 | 保留本地事实、行动与历史，允许无 AI 的受限流程 |
| AI 输出无效或过期 | 拒绝输出并记录 Generation Audit，不进入 Command |
| Context 版本漂移 | 标记 Stale，重新构建 Context，不静默重放 |
| Memory Extraction 失败 | 保留原 Event / Experience，不创建规范 Memory |
| Embedding 或 Vector Index 失败 | 降级为结构化检索，规范数据不受影响 |
| Action 执行中断 | 保留可恢复 Process State，不伪造完成或 Outcome |
| Event 消费失败 | 通过 Outbox / Retry 恢复派生处理，不重复规范提交 |
| Projection 损坏 | 从规范事实和 Event 重建，不反向修改 Entity |
| Sync 冲突 | 在冻结 Conflict Contract 前不自动选胜者 |
| 用户拒绝或撤回 | 形成完整 Reject / Withdraw 审计，不惩罚或暗中重提 |

## 17. 部署演进

### 17.1 Phase 1：Closed Beta Local-first

```text
iPhone
├─ SwiftUI Experience
├─ Application / Coordinator
├─ TypeScript Contract Authority + Swift Adapter
├─ Local Kernel Runtime
├─ SwiftData Repository
├─ Local Projection / Memory Index
└─ AI Gateway Adapter → External AI Provider
```

SwiftUI 是唯一正式产品交付端，Next.js 仅用于测试、预览和 Mock。本地 Kernel 在无云服务时仍能访问已确认事实、行动和历史。

### 17.2 Phase 2：受控云同步

```text
iPhone Local Runtime
→ Sync Outbox
→ Authenticated Sync Service
→ Cloud Canonical Replica / Backup
→ Conflict Resolution Contract
```

云同步实现前必须冻结身份、Version / Event 顺序、冲突语义、删除传播、加密、离线恢复和失败可见性。

### 17.3 Phase 3：Personal Intelligence Platform

只有出现独立扩缩容、故障隔离或安全边界需求，并且数据所有权与一致性模型已经冻结时，逻辑能力才允许拆分部署。拆分不能产生第二 CSE。

### 17.4 Phase 4：Agent Ecosystem

每个 Agent 必须具有 Agent Manifest、Purpose Permission、Input Contract、Output Contract、Budget、Timeout、Audit 和 Revocation。Agent 只能返回 Candidate、Recommendation、Proposal 或 External Action Request。

## 18. 安全、权限与用户数据主权

- 人生数据属于用户；
- 读取权限不等于写入、长期保存或跨用途复用权限；
- 敏感 Context 按 Purpose 最小化组装；
- 用户可导出、删除、更正和撤销；
- 派生 Projection、Embedding 和缓存必须响应删除传播；
- 高影响建议需要来源、版本、理由、证据和不确定性；
- AI、Agent 和外部 Connector 的访问可以单独撤销；
- 审计记录不能成为新的用户画像或惩罚机制。

## 19. 十年演进不变量

1. CSE 始终是唯一语义提交权威。
2. Kernel 事实与 Projection 永远分离。
3. AI、Agent、Memory 和 Game 永远不是事实权威。
4. 用户拥有高影响 Meaning、Goal、Decision 和 Identity 的确认权。
5. 所有规范变化保留版本、Event 和 Audit。
6. Local-first 可以演进为 Cloud-assisted，但不能损害用户数据主权。
7. AI Provider、数据库和消息系统必须可替换。
8. 物理服务数量不能决定 Domain 边界。
9. 删除、导出、更正和撤销必须贯穿所有派生数据。
10. Dashboard 与 MDS 始终控制实际开发顺序。

## 20. ADR

### ADR-001：Conceptual Architecture 独立成文

- Decision：新增独立概念系统架构，不修改 Technical Architecture v1.1。
- Why：区分 Personal Evolution OS 的最高层系统解释与软件工程实现边界。
- Consequence：未来专项架构需要显式映射本文，但仍受各自冻结权威约束。

### ADR-002：一个 Kernel，而不是六个 Kernel

- Decision：Self、Future Self、Gap、Path、Action、Feedback 重新映射为 Domain、Projection、Service 或 Stateless Engine。
- Why：避免多个事实权威与跨 Kernel 状态冲突。
- Consequence：所有规范提交继续统一经过 CSE。

### ADR-003：Personal Evolution Model 是 Projection

- Decision：个人进化模型是用途专属、版本锁定、可重建的 Projection。
- Why：避免 Digital Twin 变成第二套用户事实系统。
- Consequence：Projection 不能被直接更新，也不能成为 Model Update Target。

### ADR-004：Game 是 Evolution Environment

- Decision：XP、Level、Achievement、Character 与 Equipment 属于反馈和体验 Projection。
- Why：游戏化可以增强反馈，但不能判定真实成长。
- Consequence：游戏状态不能反向修改 Kernel 事实。

### ADR-005：Memory 是受治理能力而非自动学习管线

- Decision：Memory Extraction 先形成 Candidate，Embedding 仅作为检索派生物。
- Why：避免未经用户同意的长期画像和自动模型更新。
- Consequence：Memory、AI Insight 和 Model Update 保持类型分离。

### ADR-006：逻辑边界稳定，物理部署延后

- Decision：采用 Local-first Modular Monolith 起步，按明确触发条件演进云服务和 Agent 生态。
- Why：降低 MVP 复杂度并保护单一事实权威。
- Consequence：本文不锁定 Node.js、Python、PostgreSQL、Redis 或 Vector DB。

## 21. 验收标准

候选概念架构必须满足：

1. 只有一个 Personal Intelligence Kernel。
2. CSE 唯一提交权不变。
3. Runtime 不保存规范事实。
4. Engine 无状态。
5. AI 只形成受验证候选或提案。
6. Projection 不成为 Entity。
7. Personal Evolution Model 不成为 Digital Twin 事实源。
8. Memory 与向量索引不直接更新用户模型。
9. Game 不成为成长事实。
10. Database 不拥有业务规则。
11. Event 消费者不能直接提交新事实。
12. PlanningCoordinator 继续是规划链路唯一入口。
13. SwiftUI 继续是唯一正式产品交付端。
14. Next.js 不成为第二产品入口。
15. 不锁定数据库、AI Provider 或微服务产品。
16. 不修改 M1–M6 Frozen 模块。
17. 不开放 M7。
18. 不授权 Database、API、Runtime、Engine、AI 或 UI 实现。
19. Dashboard 与 MDS 权威不变。
20. 与 Product Architecture、Theory、Runtime v2、Kernel v2/v1.1 和 Technical Architecture v1.1 无冲突。

## 22. 正式产物与阶段门

本设计确认后的后续产物顺序为：

```text
1. 本设计文档
↓ 用户书面复核
2. Conceptual System Architecture v1.0 Candidate
↓ 独立 Architecture Review
3. Review Record
↓ 用户最终确认
4. Freeze Record + FROZEN / CANONICAL
```

计划文件、候选架构、评审记录和冻结记录均不得跳步创建。本设计提交本身不授权进入下一阶段；必须等待用户对本文件的书面复核。

## 23. 非目标

本设计不包含代码、数据库设计、API 设计、UI 设计、Prompt、模型选择、Provider 选择、商业规则、M1–M6 修改、M7 开放或任何产品实现。
