# RMP Life OS Technical Architecture Specification v1.1

中文名：RMP Life OS 技术架构规范 v1.1

Status: FROZEN

Authority: CANONICAL TECHNICAL ARCHITECTURE

Date: 2026-07-28

Freeze Date: 2026-07-28

Approved Candidate Baseline: commit `c9e213687`

Architecture Review: `docs/TechnicalArchitectureV1.1Review.md`

Freeze Record: `docs/TechnicalArchitectureV1.1FreezeRecord.md`

User Confirmation: CONFIRMED

Predecessor Document: `docs/RMP-Life-OS-Technical-Architecture-Specification-v1.0.md`

Predecessor Revision Baseline: commit `f5feba0d8`

Prior Frozen v1.0 Baseline: commit `cdafb08a`

Document Type: System-level technical architecture specification

Source Product Architecture: `docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md`

Source Personal Evolution Theory: `docs/superpowers/specs/2026-07-27-personal-evolution-theory-design.md`

Source Personal Evolution Runtime: `docs/RMP-Life-OS-Personal-Evolution-Runtime-Architecture-v2.0.md` (`FROZEN / CANONICAL`)

Source Kernel Specification: `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Specification-v2.0.md`

Source Kernel Detailed Design: `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Detailed-Design-v1.1.md`

Scope: Product, Application, Kernel, AI, Infrastructure, data-flow, deployment, and MVP technical boundaries

Implementation Status: Architecture only; this document does not authorize implementation

Downstream: 可作为 Database Design 与 API Design 的正式上游依据，但任何下游工作仍须由 Dashboard 与用户明确授权

---

## 0. 文档定位与权威关系

### 0.1 文档目的

本文档承接《RMP Life OS Personal Intelligence OS Product Architecture v2.0》、《Personal Evolution Theory v1.0》、《Personal Evolution Runtime Architecture v2.0》、《Personal Intelligence Evolution Kernel Specification v2.0》与《Kernel Detailed Design v1.1》，定义可长期演进、可治理、可验证的系统级技术架构，回答以下问题：

- 产品五层架构如何映射为技术分层；
- Kernel、业务服务、AI 服务和基础设施的边界在哪里；
- SwiftUI 前端如何通过唯一应用入口调用系统能力；
- 规范人生事实如何在不绑定物理存储的前提下被保存、演进、审计和保护；
- Command、Query、Event 和异步 AI 任务在架构上如何协作；
- Personal Evolution Runtime 如何通过 Application、Projection、既有 Kernel Engine、Human Governance 与 CSE 被技术承载；
- Prediction、Reality、Model Alignment、Learning 与 Model Correction 如何形成可恢复闭环；
- Closed Beta、后续 MVP 闭环和十年架构如何严格分离。

本文档定义边界、依赖方向、技术原则和演进条件，不定义 UI、数据库字段、表与索引、API 具体参数与路径、Prompt 文本、AI 模型选择或业务代码。

### 0.2 权威层级

本规范是产品架构与各专项工程规范之间的系统级桥梁，其权威关系如下：

```text
Personal Intelligence OS Product Architecture
→ Personal Evolution Theory
→ Personal Evolution Runtime Architecture
→ Kernel Specification / Detailed Design
→ 本技术架构规范
→ Planning / Data / AI 等专项设计
→ MDS Knowledge Library 与 Contract
→ 实现与测试
```

- `docs/MilestoneDashboard.md` 是项目唯一执行入口，决定当前允许的下一步。
- `docs/RMP-Module-Development-Standard.md` 是任何未来模块开发的强制流程。
- `docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md` 是本规范的冻结产品架构上游权威。
- `docs/superpowers/specs/2026-07-27-personal-evolution-theory-design.md` 是个人进化理论约束，不直接保存运行状态。
- `docs/RMP-Life-OS-Personal-Evolution-Runtime-Architecture-v2.0.md` 是本规范对 Personal Evolution Runtime 进行技术映射的冻结上游权威。
- `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Specification-v2.0.md` 是 Kernel 产品语义边界权威。
- `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Detailed-Design-v1.1.md` 是 Kernel 运行规则、Command、Query、Event、Proposal、CSE 与权限语义权威。
- 本规范定义系统级技术边界，不取代 Dashboard 或 MDS。
- `docs/planning-system-spec.md` 与 `docs/data-schema.md` 继续负责规划协议和规划数据细节；本规范只规定其系统归属与集成边界。
- 发生执行冲突时，Dashboard 决定能否前进，MDS 决定如何开发；发生语义冲突时，冻结上游文档与已冻结 Contract 高于本规范，本规范高于下游专项草案。

### 0.3 当前治理边界

截至 2026-07-28：

- M1–M6 已冻结；
- 当前 `Allowed Next Step` 是 Closed Beta Preparation；
- M7 未开放；
- Personal Evolution Runtime Architecture v2.0 已冻结，但其冻结不构成 Runtime 实现授权；
- 本文档不得被解释为修改 M1–M6、开放 M7、实现新 Kernel 能力或启动新业务模块的授权。

### 0.4 非目标

本文档明确不包含：

- 业务代码或具体框架实现；
- SwiftUI 页面、交互与视觉设计；
- Earth Online 页面开发；
- 八岛功能开发；
- 数据库物理表、字段和索引设计；
- OpenAPI 端点清单；
- Prompt 内容；
- 云厂商、模型供应商或数据库产品选型；
- 未经 Dashboard 授权的开发计划。

---

## 第一部分：RMP Life OS 技术总体架构

## 1. 架构目标

RMP Life OS 技术架构需要同时满足两个不同时间尺度：

1. 当前：以最低系统复杂度验证用户是否能更清楚地得到唯一下一步。
2. 长期：支持 Earth Online、八岛、AI Agent、外部世界数据和数字人生模型，而不破坏 Kernel 独立性与用户数据主权。

因此采用“长期逻辑边界先行、物理部署按需演进”的策略：从第一天定义稳定模块、Contract、Port、Event 和数据所有权，但 MVP 不提前支付微服务和分布式系统成本。

系统必须持续支持长期用户数据积累、AI 对用户的长期且受权限约束的理解、Kernel 规则稳定运行、多产品模块扩展，以及十年以上不破坏事实权威的演进。RMP Life OS 因此不是以页面和功能集合为中心的普通 App，而是以 Personal Intelligence Kernel 为核心、由多个产品体验共同消费的长期软件系统。

## 2. 架构风格决策

### 2.1 采用：Modular Monolith + Domain Kernel Architecture

第一阶段采用模块化单体部署，以 Domain Kernel 作为规范事实与合法变化的核心。同时用 Hexagonal Architecture 的 Port / Adapter 边界隔离 SwiftUI、SwiftData、AI Provider、网络协议和外部服务。

核心特征：

- 五层逻辑边界从第一天存在，物理部署边界按需演进；
- Kernel 与 Application 定义 Port，Infrastructure 提供 Adapter；
- 规范事实、流程、分析、展示与存储各有唯一所有者；
- MVP 可以全部在单设备、单进程运行，但不省略 Contract 与依赖反转；
- 只有达到明确拆分条件后，逻辑模块才允许独立部署。

### 2.2 不采用：微服务优先

第一阶段不以微服务为默认部署单位。过早拆分会引入分布式事务、网络故障、事件一致性和运维成本，并增加多个状态权威的风险。

### 2.3 不采用：纯本地永久架构

Closed Beta 本地优先，但长期不假设所有能力永久在单设备运行。跨设备、外部世界数据、计算密集型 AI 与受控 Agent 能力通过稳定 Port 保留未来服务端边界。

## 3. 五层技术架构

```mermaid
flowchart TB
    subgraph PRODUCT["Layer 1 · Product Experience Layer"]
        IOS["SwiftUI App<br/>唯一正式产品交付端"]
        MODULES["Earth Online / 路径主页 / 八岛 / AI Agent Experience"]
        NEXT["Next.js Harness<br/>仅测试 / 预览 / Mock"]
    end

    subgraph APPLICATION["Layer 2 · Application Layer"]
        ENTRY["Application Contract<br/>Command / Query"]
        COORD["Coordinator / Use Case Handler<br/>流程唯一编排入口"]
        SERVICES["Planning / Action / Learning / World / Projection Services"]
    end

    subgraph KERNEL["Layer 3 · Kernel Layer"]
        FACADE["Kernel Facade"]
        ENTITY["Canonical Entity / Lifecycle"]
        ENGINE["Stateless Engine"]
        CSE["CSE<br/>唯一语义提交权威"]
        GOVERNANCE["Event / Evidence / Time / Version<br/>Confidence / Permission / Audit"]
    end

    subgraph AI["Layer 4 · AI Intelligence Layer"]
        CONTEXT["Context Engine"]
        REASON["Reasoning Engine"]
        PREDICT["Prediction Engine"]
        ROUTER["Agent Router"]
        VERIFY["Verification / Generation Audit"]
    end

    subgraph INFRA["Layer 5 · Infrastructure Layer"]
        REPO["Repository Adapters"]
        STORE["SwiftData Local Store<br/>Future Remote Store"]
        EVENTINFRA["Event Ledger / Outbox / Queue"]
        PROVIDER["AI Provider Adapters"]
        EXTERNAL["Calendar / Health / External Connectors"]
        SECURITY["Encryption / Identity / Observability"]
    end

    IOS --> MODULES --> ENTRY
    NEXT -. "仅通过同一测试契约" .-> ENTRY
    ENTRY --> COORD --> SERVICES --> FACADE
    FACADE --> CSE --> ENTITY
    FACADE -. "需要领域计算时" .-> ENGINE
    ENGINE -. "只返回 Proposal / Patch" .-> CSE
    CSE --> GOVERNANCE
    SERVICES --> ROUTER
    ROUTER --> CONTEXT
    CONTEXT --> FACADE
    CONTEXT --> REASON
    CONTEXT --> PREDICT
    PREDICT --> VERIFY
    REASON --> VERIFY
    VERIFY -. "只返回 Candidate / Proposal" .-> COORD
    SERVICES --> REPO
    CSE --> REPO
    REPO --> STORE
    CSE --> EVENTINFRA
    REASON --> PROVIDER
    PREDICT --> PROVIDER
    ROUTER --> PROVIDER
    SERVICES --> EXTERNAL
    SECURITY -. "横切能力" .-> APPLICATION
    SECURITY -. "横切能力" .-> AI
    SECURITY -. "横切能力" .-> INFRA
```

## 4. 五层职责

| 层级 | 拥有的责任 | 主要输出 | 不拥有的责任 |
| --- | --- | --- | --- |
| Product Experience Layer | 展示、交互、用户 Intent 与确认 | ViewState、Intent | 事实写入、领域规则、数据库访问 |
| Application Layer | Use Case、Command / Query Handler、Coordinator、流程与事务边界 | 用例结果、Commit Receipt、可恢复流程状态 | Kernel 领域判定、AI 推理、物理存储细节 |
| Kernel Layer | 规范实体、合法变化、状态机、事件、证据与权限治理 | 新规范版本、Kernel Event、结构化拒绝 | UI、流程编排、AI Provider、数据库实现 |
| AI Intelligence Layer | 上下文组装、推理、预测、路由、结果验证 | 可追溯 Recommendation、Candidate、Proposal | 规范事实、用户最终选择、直接落库权 |
| Infrastructure Layer | Repository、持久化、事件设施、Provider、外部连接、安全与观测 Adapter | 对 Port 的技术实现 | 业务真理、语义冲突裁决 |

Database 不是第六个业务层，而是 Infrastructure 中的持久化 Adapter。AI 是独立能力层，可读取授权 Context 并提出 Proposal，但不嵌入 Kernel 成为事实来源。

AI Intelligence Layer 是 Kernel 的受权限消费者，不是 Kernel 的组成部分。Recommendation、Candidate 与 Model Update Proposal 均属于“提案类输出”；它们只有经过 Application 编排、验证和所需用户确认，再转换为合法 Command，才可能改变规范事实。

## 5. 强制依赖与调用方向

产品写入路径必须是：

```text
Product Experience
→ Application Contract
→ Coordinator / Handler
→ Kernel Facade
→ CSE
```

AI 路径必须是：

```text
Application
→ Purpose-scoped Context
→ AI Capability
→ Verified Candidate / Proposal
→ Application
→ User Confirmation or Authorized Command
→ Kernel
```

Infrastructure 通过 Adapter 实现 Kernel 或 Application 定义的 Port。Kernel 不得反向依赖 Infrastructure。

禁止：

- UI 直接调用 Kernel Engine、AI Provider、Repository 或数据库；
- AI 直接写规范 Entity、确认主权变化或伪造 Event；
- Kernel 依赖页面、Earth Online、八岛、具体 Agent 或存储产品；
- Engine 互相调用、自行持久化或修改 `ConversationState`；
- 业务模块跨边界直接读写他方数据；
- Next.js 成为第二产品入口；
- Projection 被当作规范事实反向写回。

### 5.1 模块调用与权限矩阵

| 模块 | 允许调用 / 读取 | 允许输出 | 禁止 |
| --- | --- | --- | --- |
| UI / Product | Application Contract、用途专属 ViewState | User Intent、Confirmation | 直接调用 Kernel Engine、AI Provider、Repository 或 Database |
| Application | Kernel Facade、AI Capability Port、Repository Port、业务 Service | Command / Query、流程状态、受控 Job | 自行改规范事实、跨模块直接写表、复制领域规则 |
| Kernel | 调用方提供的已验证输入及自身 Domain Port | Entity Version、Event、Proposal、结构化拒绝 | 依赖 UI、AI Provider、存储产品或产品模块 |
| AI Intelligence | 经 Permission 与 Version 锁定的 Context、AI Provider Port | Recommendation / Candidate / Proposal、Generation Audit | 成为事实权威、直接提交状态、读取未授权全量数据 |
| Infrastructure / Database | Port 所需的技术输入 | 持久化、检索、事件传输、外部连接结果 | 决定业务语义、状态转换或冲突胜负 |

Permission Layer 在 Application 请求入口和 AI Context 读取入口执行用途、数据域、操作、时间范围与敏感度检查；CSE 在提交前再次验证改变事实所需的 authority。一次“允许读取”不自动授予写入、长期保存或跨用途复用权限。

## 6. 产品架构到技术架构的映射

| 产品架构 | 技术归属 | 核心输出 |
| --- | --- | --- |
| Personal Intelligence Model | Kernel Entity + Projection | 可版本化的个人模型事实与用途专属读模型 |
| Intelligence Runtime | Application + Kernel + AI | Context、Decision Support、Action Candidate 与合法提交 |
| Reality Feedback Loop | Application Coordinator + Kernel | Outcome、Feedback、Experience 与可追溯 Event |
| Personal Evolution System | Kernel + AI Proposal Pipeline | 受治理的 Model Update 与新一轮 Context |
| Earth Online / 路径主页 / 八岛 / AI Agent | Product Experience + Application Module | 上层体验与流程，不建立第二事实权威 |

产品体验职责进一步限定如下：

| 产品体验 | 回答的核心问题 | 主要读取 / 产生 | 技术边界 |
| --- | --- | --- | --- |
| Earth Online | “我的人生世界现在呈现什么状态？” | Self Model、Life State、World Model、Decision 等用途专属 Projection | 只展示与发出 Intent，不保存第二份人生事实 |
| 路径主页（Path） | “我当前沿哪条路径前进，下一步是什么？” | Goal、当前 Action、Current Context 与进度 Projection | 规划变化必须经 PlanningCoordinator；规范变化必须经 Kernel Command |
| 八岛（Eight Islands） | “我在具体人生领域如何行动并获得反馈？” | Action Intent、Outcome Observation、Feedback / Experience Candidate | 岛屿玩法、奖励和页面状态留在业务模块，不进入 Kernel |
| AI Agent Experience | “当前问题需要哪种智能协助？” | 用户问题、受限 Context、Recommendation / Proposal | 通过 Agent Router 与 Application 接入，不拥有选择权或事实写入权 |

### 6.1 Domain Architecture

Kernel 内部采用上游 Kernel Specification v2.0 冻结的四平面 Domain Architecture。四个 Domain 是同一 Kernel 内的逻辑语义边界，不等于四个微服务，也不能各自建立第二事实权威。

```mermaid
flowchart LR
    subgraph KERNEL["Personal Intelligence Kernel"]
        subgraph REALITY["Reality Domain · 现实"]
            R1["World Observation"]
            R2["Action"]
            R3["Outcome"]
            R4["Evidence"]
        end

        subgraph MODEL["Personal Model Domain · 个人模型"]
            M1["Self Model / Belief"]
            M2["Life State / Meaning"]
            M3["Goal / Memory"]
        end

        subgraph DELIBERATION["Deliberation Domain · 审议"]
            D1["Life Context Projection"]
            D2["Decision"]
            D3["Option / Assumption / Prediction / Trade-off"]
        end

        subgraph EVOLUTION["Evolution Domain · 进化"]
            E1["Feedback"]
            E2["Experience"]
            E3["Model Update Proposal"]
            E4["Causal Hypothesis"]
        end

        GOV["Shared Kernel Governance<br/>Command / Query · CSE · Version · Event<br/>Time · Permission · Confidence · Audit"]
    end

    R1 -->|"现实信息"| D1
    R3 -->|"Outcome"| D1
    M1 -->|"当前个人模型"| D1
    M2 --> D1
    M3 --> D1
    D2 -->|"Choice"| R2
    R3 -->|"现实差异"| E1
    R4 -->|"Evidence"| E1
    D2 -->|"Decision Context"| E2
    D3 -->|"Prediction"| E1
    E3 -. "只经 Proposal + CSE" .-> M1
    E3 -. "只经 Proposal + CSE" .-> M2
    E3 -. "只经 Proposal + CSE" .-> M3
    GOV --- R1
    GOV --- M1
    GOV --- D1
    GOV --- E1
```

Domain 所有权规则：

| Domain | 拥有 | 接受的主要输入 | 禁止 |
| --- | --- | --- | --- |
| Reality | 带来源的现实接触点与已发生行为/结果 | 用户输入、行为证据、授权来源 | 把推断伪装成 Observation 或 Outcome |
| Personal Model | 用户当前规范个人模型 | 已接受事实、用户主权表达、合法更新 | 被单次 Outcome 或 AI 输出直接改写 |
| Deliberation | 当时 Context、分析结构与用户 Choice | Reality、Personal Model、Goal、Constraint | 把 Recommendation 当作最终 Decision |
| Evolution | 差异、学习单元与更新提案 | Prediction、Action、Outcome、Reflection、Evidence | 直接覆盖 Personal Model |

跨 Domain 的事实变化必须通过稳定 Contract 和 CSE；Domain 可以读取明确版本或 Projection，但不能直接修改其他 Domain 的聚合。

### 6.2 Personal Evolution Runtime 的系统位置

Personal Evolution Runtime Architecture v2.0 是本技术架构的产品运行逻辑上游。它在 Kernel 已接受事实与用户下一次现实交互之间回答四个调度问题：

1. 当前处于什么进化状态；
2. 当前 Prediction、Assumption 或 Model Claim 与现实反馈之间存在哪些未解决差异；
3. 下一步最值得验证或训练的差距是什么；
4. 当前有什么注意力、能量和时间资源可以投入。

它不是新的技术 Layer、Kernel Plane、部署单元或事实系统，而是由 Application Orchestrator、Application Service、可重建 Projection、既有 Kernel Engine 与 Human Governance 共同承载的跨层运行协议。

```mermaid
flowchart TB
    THEORY["Personal Evolution Theory<br/>产品与领域理论约束"]
    ALGORITHM["Human Evolution Algorithm<br/>Prediction → Reality Experiment → Feedback<br/>→ Model Alignment → Learning → Governed Correction"]
    RUNTIME["Application · Evolution Orchestrator<br/>Evolution State · Model Alignment<br/>Gap · Challenge · Resource Fit"]
    KERNEL["Personal Intelligence Kernel<br/>Canonical Entity · Engine · CSE · Event · Governance"]
    PRODUCT["RMP Life OS Product Experience<br/>呈现判断、挑战候选与现实实验"]

    THEORY --> ALGORITHM
    KERNEL -->|"版本化事实、Evidence、Context"| RUNTIME
    ALGORITHM -->|"操作顺序与不变量"| RUNTIME
    RUNTIME -->|"Projection / Candidate"| PRODUCT
    PRODUCT -->|"User Choice / Observation"| RUNTIME
    RUNTIME -->|"合法 Command only"| KERNEL
```

这里的 Human Evolution Algorithm 是跨 Use Case 的操作协议，不是第七个 Kernel Engine，也不是可自由生成结论的 AI Agent。Evolution Orchestrator 是 Application 唯一进化流程编排入口，不拥有规范人生事实；Personal Evolution Theory 只提供“为什么可能改变”的产品理论约束，不直接参与运行时写入。

| 能力 | 技术归属 | 权威性质 |
| --- | --- | --- |
| Evolution State Projection | Projection Service / Evolution Dynamics | 非事实、可重建、用途专属 |
| Model Alignment Projection | Projection Service / Evolution Runtime | 跨 Prediction、Outcome、Feedback 与 Model Claim 的非权威差异视图 |
| Growth Gap / Challenge Candidate | Application / Growth Challenge Service | 建议性 Artifact，不是 Kernel Entity |
| Attention / Energy Resource Projection | Projection Service / Evolution Dynamics | 调度辅助，不是医学、人格或资源事实权威 |
| Reality Experiment Candidate | Application / Growth Challenge Service | 用户确认前不是 Action |
| 最终 Action / Outcome / Feedback | Kernel + Application Use Case | 经 Command / CSE 接受后才是规范事实 |
| Meaning / Identity / Capability 更新 | Kernel Model Update Governance | 只由合法 Proposal、证据门槛与所需用户确认产生 |

Evolution State、Growth Challenge 与 Attention / Energy 是调度辅助，不是 Personal Evolution 的事实核心。v1.1 将主运行链明确为 `Prediction → Reality → Feedback → Model Alignment → Learning → Governed Model Correction → Next Context`。

---

## 第二部分：系统模块边界

## 7. Kernel 边界

### 7.1 Kernel 的定义

Kernel 是完成和解释人生运行闭环所需的最小共享语义底座。它不是所有重要概念的集合，也不是通用业务代码仓库。

### 7.2 Kernel 准入门槛

任何候选规范实体必须同时满足：

1. 它表达 Kernel Detailed Design 已定义的人生事实、用户主权表达或治理对象；
2. 它需要跨上层产品模块保持唯一规范权威；
3. 将它下放到单一业务模块会破坏核心闭环、历史可解释性或权限一致性。

不满足任意一项时，实体必须留在业务模块、Value Object 或可重建 Projection 中。

### 7.3 Kernel 包含

- Self Model（包含 Identity、Capability、Preference 与稳定倾向）；
- Belief Claim；
- Meaning；
- Life State；
- World Observation；
- Goal；
- Decision；
- Action；
- Outcome；
- Feedback；
- Experience；
- Memory；
- Model Update Proposal；
- Kernel Event、Evidence、Confidence、Causal Hypothesis；
- Permission、Version、Audit 与时间语义；
- Kernel Facade、CSE、合法状态转换；
- 无状态领域 Engine。

Life Context、World Model 与 Resource Availability 属于由规范源重建的 Projection，不是可被 Command 直接修改的规范 Entity。Decision 等历史对象可以保存当时 Context 的不可变版本引用，但该引用不产生第二事实权威。

### 7.4 Kernel 不包含

- UI、导航、页面状态和展示文案；
- 岛屿、关卡视觉、奖励、徽章、货币、宠物与装饰；
- 具体 Agent 名称、Prompt 或模型供应商；
- HTTP、SwiftData、PostgreSQL、队列或对象存储实现；
- Roadmap 的产品生成体验；
- 通知投递、订阅计费、运营实验；
- Earth Online 或八岛专属数据模型。

## 8. Kernel 内部角色

| 角色 | 责任 | 是否拥有规范事实 |
| --- | --- | --- |
| Entity | 描述存在或已发生的事实 | 是 |
| Engine | 计算可能的变化 | 否 |
| Projection | 构建用途专属读模型 | 否，可重建 |
| CSE | 验证并提交合法语义变化 | 是，唯一提交权威 |
| Kernel Governance Contract / Record | 规定并记录事件、版本、权限和审计语义 | 只拥有治理事实 |

Engine 必须保持无状态，只能返回 Contract 允许的 Proposal、Patch、拟议事件和结构化解释。Engine 不得保存状态、修改 `ConversationState`、修改 `currentStep`、追加已提交事件或调用其他 Engine。

Kernel Specification v2.0 冻结的六个核心 Engine 必须在技术边界上保持独立：

| Kernel Engine | 技术责任 | 结构化输出 |
| --- | --- | --- |
| Context Engine | 按时间、权限、相关性与版本重建 Kernel Life Context | Context、引用版本、冲突、未知项与适用边界 |
| Decision Engine | 分析选项、假设、预测、成本、风险、机会成本与价值冲突 | Decision Analysis / Recommendation Candidate |
| Reality Feedback Engine | 比较 Prediction、Action、Outcome、Goal 与 Evidence | Feedback Proposal、差异、证据充分性与未知项 |
| Learning Engine | 从完整人生链路识别可学习内容 | Experience / Lesson / Memory / Model Update Candidate |
| Model Update Engine | 判断目标模型是否具备更新资格 | Model Update Proposal 或 No-update Reason |
| Causal Engine | 在时间关系与竞争解释约束下形成因果假设 | Causal Hypothesis 与验证建议 |

Kernel 不新增 Action Engine。由已确认 Goal / Decision 形成 Action Candidate 是 Application / Coordinator 的转换责任，最终仍须通过 Action Command 回到 Kernel 唯一提交入口。

上述 Kernel Engine 不调用 AI Provider。AI Intelligence Layer 可以为其提供结构化候选或辅助分析，但 Kernel Contract、Validation 与 CSE 不因模型供应商而改变。

## 9. 业务服务边界

| Service | 主要职责 | 数据所有权 | 明确禁止 |
| --- | --- | --- | --- |
| User Service | 账户、设备、偏好、同意、会话 | 用户账户与产品偏好 | 把账户资料当作 Kernel Identity 权威 |
| Goal & Planning Service | 目标用例与渐进式规划 | Roadmap、Stage、Quest、Milestone、Step 业务聚合 | 复制 Kernel Goal；首次生成全部未来细节 |
| Action Service | 今日行动、执行会话、完成证据、M6 兼容 | 执行会话与模块行为 | 直接更新 Experience、Memory 或 Life State |
| Evolution Orchestrator | 编排 Prediction → Reality Experiment → Feedback → Model Alignment → Learning → Model Correction → Next Context | 可恢复流程 checkpoint、correlation 与 causation；不拥有进化事实 | 成为第二状态机；把 Projection 写回 Kernel；绕过用户选择或 CSE |
| Growth Challenge Service | 将 Growth Gap、Bottleneck / Assumption Candidate 转化为资源适配、可验证的现实实验候选 | Growth Gap、Challenge Candidate 与 Recommendation 生命周期 | 把 Challenge 当 Kernel Entity；把任务完成等同能力或身份改变 |
| Learning Service | 反馈、复盘、Learning Compression 与模型修正候选用例 | 业务流程状态与 Candidate disposition | 绕过 Kernel 接受 Feedback、Experience、Memory 或 Model Update |
| World Service | 外部信息接入、暂存、来源和相关性流程 | Staging 与 Connector 状态 | Connector 直接写 Kernel World Observation |
| Projection Service | 构建产品读模型、Evolution State、Model Alignment 与 Attention / Energy Resource Projection | 可重建 Projection、source-version set、生成策略版本、时效与失效状态 | 成为事实权威、接受领域写入、成为 Model Update Target 或把资源估计升级为医学判断 |
| Notification Service | 本地/远端提醒和投递策略 | 通知计划与投递结果 | 决定 Goal、Action 或 Life State |
| Sync Service | 跨设备传输、冲突携带和恢复 | 同步元数据 | 自行裁决语义冲突 |

Earth Online 与八岛未来作为业务模块接入 Projection、Application API 与 Kernel Contract；它们不能向 Kernel 注入自身命名、状态或奖励逻辑。

## 10. AI 服务边界

AI 服务负责理解和提出候选，不拥有最终人生事实。

AI 服务包含：

- Context Assembly；
- Reasoning；
- Prediction；
- Planning Capability；
- Agent Routing；
- Response Verification；
- Memory Retrieval；
- Generation Audit。

AI 服务不包含：

- 规范实体的直接写入权；
- 用户最终决策权；
- 绕过状态机的自动执行；
- 未经授权的全量上下文读取；
- 将聊天记录自动提升为长期 Memory；
- 隐藏模型输出来源、版本或验证结果。

---

## 第三部分：前端架构

## 11. 前端定位

### 11.1 SwiftUI

SwiftUI 是 RMP Life OS 唯一正式产品交付端，负责：

- 渲染稳定 ViewState；
- 收集用户 Intent；
- 显示异步进度、冲突、失败和恢复状态；
- 承载用户确认；
- 通过 Application API 读取或改变系统状态。

SwiftUI 不负责：

- 领域状态转换；
- AI 输出校验；
- 直接持久化规范实体；
- 在页面内编排多个业务 Engine；
- 根据模型自由文本推断 UI 状态。

### 11.2 Next.js

Next.js 仅用于：

- 协议测试；
- 预览与 Mock；
- 管理测试数据；
- 开发期观测与调试工具。

Next.js 不得拥有第二套用户生命周期、规划状态机或生产数据权威。

## 12. 前端分层

```text
SwiftUI View
→ Presentation Model / ViewModel
→ Application Client
→ Application API
→ Coordinator
```

### 12.1 View

View 只接受 ViewState 并发送 Intent。显示状态必须来自结构化字段，不得解析 AI 自由文本决定路由、按钮权限或完成状态。

### 12.2 Presentation Model

Presentation Model 负责界面需要的加载、错误和临时交互状态，但不得复制领域状态机。服务端或 Core 返回的状态与权限才是业务权威。

### 12.3 Application Client

Application Client 负责：

- DTO 编解码；
- 身份凭证附加；
- correlation ID 与幂等键；
- 网络与本地 Adapter 切换；
- 超时、重试与取消；
- API 版本兼容。

## 13. 页面调用后端的标准路径

```mermaid
sequenceDiagram
    participant V as SwiftUI View
    participant VM as Presentation Model
    participant API as Application API
    participant C as Coordinator
    participant S as Business Service
    participant K as Kernel Facade
    participant P as Query Projection

    V->>VM: User Intent
    VM->>API: Command / Query DTO
    API->>C: Authorized Use Case
    C->>S: Execute Business Operation
    S->>K: Kernel Command when required
    K-->>S: Commit Receipt / Rejection
    S-->>P: Projection refresh through event
    P-->>API: Purpose-specific View DTO
    API-->>VM: Result / Job State
    VM-->>V: Render ViewState
```

用户确认与 AI 生成必须是两个独立步骤。AI Candidate 的展示不代表已提交；只有用户或合法策略发出的 Command 经 CSE 提交后，状态才发生变化。

## 14. 前端一致性与离线原则

- Closed Beta 本地优先，Application API 可以由进程内 Adapter 实现；调用契约不因本地运行而被省略。
- UI 可乐观更新纯展示状态，不得乐观确认高风险领域状态。
- 冲突必须显示为可恢复状态，不做静默覆盖。
- 页面离开、进程终止和设备重启后，异步 AI Job 与关键 Command 必须能恢复或明确终止。
- 客户端缓存是性能设施，不是事实权威。

---

## 第四部分：后端架构

## 15. 后端的两种含义

在本规范中，“Backend”表示 Application、Business Service、Kernel Adapter 与 Infrastructure 能力的逻辑集合，不等于第一版必须存在远端服务器。

- MVP：逻辑后端可运行在客户端进程内，并由本地 Repository 支撑。
- 长期：相同 Contract 可由远端部署实现，并按需拆分服务。

## 16. Application Layer

Application Layer 负责：

- 身份、权限与请求上下文；
- 用例级 Command / Query；
- Coordinator 编排；
- 事务边界选择；
- 异步 Job 生命周期；
- DTO 与领域 Contract 的映射；
- 统一错误与审计上下文。

Application Layer 不包含可复用领域知识，不直接修改规范实体。

## 17. 唯一编排入口

PlanningCoordinator 是规划链路唯一编排入口。Evolution Orchestrator 是 Personal Evolution Loop 唯一 Application 编排入口；当进化流程需要 Goal → Stage → Quest → Milestone → Step 或 Action Candidate 时，它只能通过 PlanningCoordinator 的稳定 Contract 请求，不能复制规划状态机。其他复杂用例也必须拥有明确、唯一的 Coordinator 或 Application Handler。

Coordinator 可以：

- 按已批准流程调用 Service；
- 将提交结果转换为下一 Command；
- 管理超时、取消和补偿；
- 聚合结构化结果。

Coordinator 不可以：

- 绕过 Contract；
- 自行实现领域判定；
- 直接写数据库；
- 让业务 Service 形成隐式互调链。

## 18. 服务间协作

同一事务内的强一致变化必须保持在一个 Aggregate 和一个提交权威内。跨 Service 协作采用：

```text
Command
→ Local Commit
→ Domain Event
→ Transactional Outbox
→ Idempotent Consumer
→ Next Command
```

跨 Aggregate 流程允许最终一致，但必须保留 correlation、causation、checkpoint、retry 和 dead-letter 状态。下游失败不得回滚已接受的人生事实。

## 19. 物理拆分触发条件

只有满足至少一项并经过架构评审时，逻辑 Service 才考虑独立部署：

- 独立扩缩容需求显著；
- 需要隔离高风险或高敏感数据；
- 故障隔离收益超过分布式成本；
- 独立团队需要自治发布；
- 计算负载或技术运行时明显不同；
- 合规要求强制分离。

“未来可能很大”不是拆分理由。

### 19.1 Deployment Architecture：Closed Beta 本地部署

Closed Beta 使用单设备、单应用、进程内逻辑后端。逻辑分层必须保留，但不为展示架构而引入网络边界。

```mermaid
flowchart TB
    subgraph IPHONE["iPhone · Local-first Runtime"]
        UI["SwiftUI Product Experience"]
        APP["Application / Coordinator"]
        CORE["Local Kernel Runtime<br/>TypeScript Contract Authority + Swift Adapter"]
        REPO["Repository Adapters"]
        STORE["SwiftData / Protected Local Storage"]
        AIPORT["AI Gateway Port"]

        UI --> APP --> CORE --> REPO --> STORE
        APP --> AIPORT
    end

    AIPORT -. "最小授权请求" .-> PROVIDER["Replaceable AI Provider"]
    PROVIDER -. "Raw Provider Response" .-> AIPORT
```

本地运行不允许 UI 绕过 Application，也不允许 AI Provider 直接访问 Local Store。AI 请求可经本地 Adapter 或受控远端 Gateway 实现，但必须服从同一 AI Gateway Contract。

### 19.2 Deployment Architecture：Cloud / Multi-device 演进

未来云化保留 iPhone 本地可用能力，并把同步、跨设备恢复、远端计算和 AI Provider 凭据移入受控云边界。云端是部署扩展，不是第二领域模型。

```mermaid
flowchart LR
    subgraph DEVICE["iPhone / Future Apple Devices"]
        DAPP["SwiftUI + Local Application"]
        DK["Local Kernel + Repository"]
        DS["Local Protected Store"]
        SYNCADAPTER["Sync Adapter"]
        DAPP --> DK --> DS
        DK --> SYNCADAPTER
    end

    subgraph CLOUD["RMP Cloud Boundary"]
        SYNC["Sync Service<br/>transport + conflict carriage"]
        REMOTE["Encrypted Remote Version / Event Store"]
        CLOUDAPP["Remote Application Capabilities"]
        AIGW["AI Gateway"]
        AUDIT["Audit / Observability"]
        SYNC --> REMOTE
        CLOUDAPP --> AIGW
        AIGW --> AUDIT
    end

    subgraph AICLOUD["External AI Services"]
        P1["Provider A"]
        P2["Provider B / Future Models"]
    end

    SYNCADAPTER <-->|"Committed Versions / Events<br/>Encrypted Sync Envelope"| SYNC
    DAPP -->|"Purpose-scoped AI Request"| CLOUDAPP
    AIGW --> P1
    AIGW --> P2
    AIGW -->|"Provider-neutral Response Envelope"| CLOUDAPP
    CLOUDAPP -->|"Verified Candidate / Proposal"| DAPP
```

### 19.3 部署权威规则

- Local-first 表示核心使用路径在网络不可用时仍可读取本地事实并执行已授权的本地能力，不表示所有未来数据永久只存在单机；
- Sync Service 只传输已提交 Version / Event、发现冲突并携带恢复信息，不以 last-write-wins 裁决人生语义；
- Cloud Store、备份和分析副本不得绕过 Kernel Contract 成为独立写入口；
- AI Gateway 与 AI Provider 永远位于 Kernel 事实提交边界之外；
- AI 返回路径止于 Verified Candidate / Proposal，最终变化仍在设备或权威 Kernel Runtime 中经 Command + CSE 提交；
- 物理拆分不得改变 Product → Application → Kernel 的逻辑依赖方向。

---

## 第五部分：Kernel 技术实现方式

## 20. Kernel 总体实现模型

Kernel 采用：

```text
Versioned Canonical Entity
+ Immutable Event Ledger
+ Stateless Engine
+ CSE Semantic Commit
+ Rebuildable Projection
```

当前快照用于高效读取；不可变事件用于解释变化原因；Engine 计算提案；CSE 负责合法提交；Projection 为不同消费者提供读模型。

## 21. Self Model 与 Identity

Self Model 表示系统当前对“这个用户是谁”的受治理理解。Identity 是 Self Model 中由用户确认的稳定身份主张；Capability、Preference、Personality Pattern 和 Value Tendency 与 Identity 同属 Self Model，但不得复制 Meaning 对愿景、原则和明确价值排序的独立权威。

实现原则：

- 稳定不等于不可变，但需要更高证据和确认阈值；
- 单次失败或短期表现不得直接改变稳定 Self / Identity 主张；
- AI 只能提出 Model Update Proposal；
- 更新产生新版本，保留来源、反证和历史。

## 22. Life State

Life State 表示“我现在怎么样”，覆盖职业、财富、健康、关系、学习、精力、情绪和当前能力表现。

实现原则：

- 使用有效时间和记录时间表达变化；
- 每次变化必须带证据、置信度与转换策略；
- 动态、低风险变化可以由版本化策略自动接受；
- 稳定或高风险影响必须由用户确认；
- Life State 与 Identity 严格分离。

## 23. Goal

Goal 表示由 Meaning 支撑的方向与成功定义。规划层级固定为：

```text
Goal → Stage → Quest → Milestone → Step
```

实现原则：

- Kernel 拥有 Goal 的规范身份和生命周期语义；
- Planning Service 拥有 Roadmap、Stage、Quest、Milestone 与 Step；
- 初次规划只生成 Goal、Roadmap 和 Stage 骨架；
- 定位后只生成当前唯一 Quest；
- 进入 Quest 后生成 Milestones；
- 进入单个 Milestone 后生成 Steps；
- 规划版本不可直接覆盖已确认版本。

## 24. Action

Action 是最小可承诺、可跟踪的执行单元。

实现原则：

- Kernel 保存规范 Action 引用与生命周期；
- 计时、专注模式、竞技、奖励和视觉表现属于 Action Service 或上层模块；
- 完成需要证据；
- Action 完成只产生后续 Feedback 流程，不直接修改 Experience、Memory 或 Identity；
- 未来 Kernel 实现通过兼容 Adapter 承接 M6 Action 权威，不制造第二权威。

## 25. Experience

Experience 把 Situation、Behavior、Outcome 和 Reflection 组合成可复用的经历记录。

实现原则：

- 原始事件、用户解释和 AI 推断分离；
- 新证据可以挑战旧解释，但不能擦除历史；
- Experience 遵循 Candidate → UnderReview → Accepted → Consolidated；Rejected、Superseded 与 Revoked 必须保留治理历史；
- 没有 Feedback 和证据的自由总结不能成为规范 Experience。

## 26. Memory

Memory 是从多个 Experience 和证据中沉淀的长期模式，包括适用条件、未来指导、反证与成熟度。

实现原则：

- Memory 是规范 Entity；向量、Embedding 和搜索索引只是检索设施；
- 单次事件通常只能增加 Memory Candidate 的证据；
- Memory 遵循 Candidate → UnderReview → Active；Suspended、Superseded 与 Revoked 由证据变化和合法 Command 驱动；
- 源数据撤回后，相关 Memory 必须标记并重新评估；
- 自动覆盖长期 Memory 被禁止。

## 27. Kernel 提交流程

```text
Command
→ Contract Validation
→ Permission Check
→ Expected Version Check
→ Optional Stateless Engine Proposal
→ Transition Validation
→ CSE Atomic Commit
→ Entity Version + Event + Audit + Outbox
→ Projection Update
```

非法转换不改变任何实体，必须返回结构化拒绝并写入必要的审计记录。

## 28. Kernel 与业务层关系

```mermaid
flowchart LR
    MOD["Business Module"]
    APP["Application Coordinator"]
    KF["Kernel Facade"]
    ENG["Stateless Engine"]
    CSE["CSE Commit"]
    EVT["Domain Event"]
    PROJ["Business Projection"]

    MOD --> APP --> KF --> ENG --> CSE --> EVT --> PROJ --> MOD
```

- 业务模块通过 Kernel Facade 使用规范能力；
- Kernel 只向上暴露稳定 Contract、Commit Receipt、Query 与 Event；
- 业务模块不得导入 Kernel 内部 Engine；
- Kernel 不识别业务模块的页面、岛屿或游戏名词；
- Projection 负责把 Kernel 事实翻译为产品展示语言。

---

## 第六部分：数据库架构原则

## 29. 数据分类

| 数据类别 | 例子 | 权威性 | 保存策略 |
| --- | --- | --- | --- |
| Canonical Entity | Goal、Action、Experience、Memory | 规范事实 | 版本化存储 |
| Domain Event | ActionCompletedEvent、GoalActivatedEvent | 不可变事实历史 | Append-only Ledger |
| Business Aggregate | Roadmap、Quest、Milestone | 服务内权威 | 由所属 Service 管理 |
| Application Candidate / Process | Growth Gap、Bottleneck、Challenge、Reality Experiment、Model Correction Candidate | 建议或流程记录，不是人生事实 | 由 Evolution Orchestrator / 相关 Application Service 管理；接受后仍须转为合法 Kernel Command |
| Projection | 首页路径、Earth Online、Evolution State、Model Alignment、Attention / Energy Resource | 非权威、可重建 | 保存 source-version set、目的、策略版本、时效与失效状态；可缓存、失效、删除重建 |
| AI Generation | 请求、原始结果、校验 | 审计事实 | 结构化记录 + 加密引用 |
| Sensitive Blob | 长文本、附件、原始模型结果 | 受保护内容 | 独立加密对象存储 |
| Search Index | Embedding、全文索引 | 非权威 | 从源数据重建 |

## 30. 时间与版本

核心实体的任何持久化表达都必须保留稳定身份、Schema 与 Entity 版本、有效时间与记录时间、来源、置信以及版本继任语义。具体字段名、类型、表和索引留给 Database Design。

迟到证据与历史纠正创建新版本，不重写旧事件。

## 31. 聚合与一致性

- 每个 Aggregate 只有一个写入权威；
- Aggregate 内使用强一致事务；
- Aggregate 间通过事件与流程管理器实现最终一致；
- Command 使用期望版本进行乐观并发控制；
- 相同幂等键最多产生一次领域变化；
- Command、实体版本、事件、审计、Outbox 和流程 checkpoint 原子提交。

## 32. Repository 原则

- Repository 接口由 Domain 或 Application 定义；
- SwiftData、远端数据库和测试内存实现都是 Adapter；
- UI、AI Adapter、Connector 和 Engine 不得直接访问数据库；
- Repository 返回领域或 Contract 类型，不泄露数据库行结构；
- 数据迁移必须可版本化、可回滚验证并保留审计。

## 33. 本地优先与未来同步

Closed Beta 使用 SwiftData Repository 作为本地权威。第一阶段不实现远端同步。

未来 Sync Service 只负责：

- 传输版本、事件与加密数据；
- 发现并携带冲突；
- 断点续传与设备恢复；
- 保持幂等性和顺序约束。

Sync Service 不得自行决定 Goal、Action、Memory 或 Life State 的语义胜负；冲突必须回到拥有该 Aggregate 的权威层处理。

## 34. 隐私与数据生命周期

- 按用户、数据域、用途、操作、时间范围和敏感度授权；
- 健康、财富和亲密关系默认视为敏感域；
- Context Engine 只读取完成当前目的所需的最少数据；
- 长文本、附件与原始 AI 结果单独加密；
- 撤回来源后，衍生 Memory、Context 和 AI 推断进入重新评估；
- 可通过加密擦除移除敏感载荷，同时保留不含敏感内容的审计拓扑；
- 数据导出必须保留版本与来源语义，不只导出当前界面文本。

---

## 第七部分：API 设计原则

## 35. API 类型

| API 类型 | 用途 | 一致性 |
| --- | --- | --- |
| Command API | 请求改变状态 | 经版本检查与提交确认 |
| Query API | 读取用途专属 Projection | 可缓存，不拥有写入权 |
| Async Job API | AI 生成与长任务 | 显式状态机 |
| Event Contract | 服务间传播已发生事实 | 至少一次传递 + 幂等消费 |

## 36. 外部与内部协议

- 客户端与远端服务长期采用版本化 HTTPS/JSON；
- 本地 MVP 可以通过进程内 Adapter 实现相同 Application Contract；
- 内部 Domain/Application Contract 不绑定 HTTP；
- API Version 与 Schema Version 独立演进；
- 破坏性变化创建新版本，兼容性新增优先。

## 37. Command 原则

每个 Command Contract 必须在语义上支持唯一请求与幂等性、actor 权限、目标聚合与期望版本、时间与因果追踪，以及结构化变更意图。具体参数名、编码和网络表示留给 API Design。

高风险、稳定 Identity 或长期方向变化必须由显式用户确认 Command 提交。AI Candidate 不能替代 Command。

## 38. Query 原则

- Query DTO 按用例设计；
- 不暴露持久化实体、内部事件结构或模型自由文本；
- 每个页面只读取回答当前核心问题所需的数据；
- Projection 必须标明生成时间、来源版本和陈旧状态；
- 敏感数据按用途过滤，不因用户已登录而默认全量返回。

## 39. AI Job 原则

AI 长任务使用显式状态：

```text
queued → running → succeeded
running → invalid → retrying → running
queued / running / retrying → cancelled
running / retrying → failed
running → stale
```

- 初始请求返回 Job 或 Generation ID；
- 流式内容只用于等待体验，不是已验证结果；
- 正式 Artifact 必须经过 Schema、指纹、版本、权限和业务规则校验；
- 页面关闭后 Job 状态仍可恢复；
- stale 结果禁止提交。

## 40. 事件原则

- Event 名称使用过去式事实；
- Event 包含 event version、aggregate version、actor、time、evidence、causation 和 correlation；
- Producer 通过 Transactional Outbox 发布；
- Consumer 必须幂等；
- 破坏性事件语义变化创建新 Event Type；
- Upcaster 只转换表示形式，不改变历史事实含义。

### 40.1 Event Governance Architecture

Event Governance 的目标不是把系统改造成纯 Event Sourcing，而是保证任何已接受变化可传播、可解释、可重放且不会形成第二提交入口。

```mermaid
flowchart LR
    CMD["Validated Command"] --> CSE["CSE Atomic Commit"]
    CSE --> VERSION["Canonical Entity Version"]
    CSE --> LEDGER["Immutable Kernel Event Ledger"]
    CSE --> OUTBOX["Transactional Outbox"]
    OUTBOX --> BUS["Local / Future Cloud Event Transport"]
    BUS --> PROJ["Projection Consumers"]
    BUS --> PROCESS["Coordinator / Process Manager"]
    PROCESS -. "需要改变状态时只产生 Next Command" .-> CMD
    BUS --> AUDIT["Audit / Observability"]
```

治理规则：

1. **分类：** Kernel Event 只分 Life Fact、Evolution、Governance 三类；Application Event、AI Generation Event 和技术遥测使用独立命名空间，禁止冒充 Kernel Event。
2. **产生权：** 只有 CSE 可在规范变化提交成功后产生 Kernel Event。Engine、UI、AI Gateway、Repository 和 Consumer 均无权伪造“已发生”事件。
3. **原子性：** 规范 Entity Version、Kernel Event、Audit 与 Outbox 必须在同一语义提交中一致成功或一致失败。
4. **不可变：** 已发布 Event 不更新、不删除；更正、撤回和取代使用新 Command、新 Version 与新 Event 表达。
5. **顺序：** 只保证单 Aggregate 内的版本顺序；跨 Aggregate 不假设全局总顺序，通过 correlation、causation 与流程 checkpoint 还原关系。
6. **投递：** 采用 at-least-once + 幂等 Consumer。重复投递不得产生重复 Projection、通知或人生变化。
7. **消费边界：** Consumer 可以更新可重建 Projection 或触发 Application 流程；需要改变规范事实时必须提交新的合法 Command，不得在 Event Handler 中直接改状态。
8. **版本演进：** Event Contract 独立版本化；兼容新增优先，破坏性语义变化创建新 Event Type。Upcaster 只改变表示，不重写历史含义。
9. **失败处理：** Consumer 失败保留 retry、checkpoint 与 dead-letter 状态；下游失败不回滚已提交事实，恢复后从最后确认位置幂等继续。
10. **重放：** Replay 只重建 Projection、索引或流程状态；默认禁止重放通知、外部动作、AI 调用等非幂等副作用。
11. **隐私：** Event 只携带最小必要事实与受控引用，不复制完整敏感 Context、Prompt、附件或模型原始输出。
12. **治理可见性：** 每个 Event 必须可追踪到 actor、authority、aggregate version、effective/recorded time、reason、evidence、command、correlation 与 causation；具体字段留给下游设计。

## 41. 错误与可观测性

错误结果必须是结构化的，在语义上支持稳定分类、请求追踪、重试/冲突/版本刷新等恢复指引，以及不泄露敏感数据的用户解释。具体错误参数留给 API Design。

所有关键请求必须可追踪到 Command、Event、AI Generation、模型与 Prompt 版本、权限快照和最终提交结果。

---

## 第八部分：AI 技术架构

## 42. AI 总体原则

```text
AI 负责理解与提出候选
Kernel 负责事实与合法转换
用户保留最终选择权
```

AI 不是状态权威、数据库写入方或隐藏的流程编排器。

## 43. AI 总体流程

```mermaid
sequenceDiagram
    participant U as User
    participant I as Input Gateway
    participant AR as Agent Router
    participant C as Context Engine
    participant R as Selected Reasoning / Prediction
    participant V as Response Verification
    participant A as Generation Audit
    participant CO as Coordinator
    participant K as Kernel / CSE

    U->>I: Question or Intent
    I->>AR: Intent + Purpose + Available Capabilities
    AR-->>I: Auditable Route Plan + Required Data Scope
    I->>C: Purpose-scoped Context Request
    C-->>I: Version-locked Life Context + Fingerprint
    I->>R: Route Plan + Structured Context
    R-->>I: Facts + Hypotheses + Uncertainty + Candidate
    I->>V: Candidate + Fingerprints + References
    V->>A: Model, Prompt, Latency, Validation
    alt Valid Candidate
        V-->>CO: Verified Artifact
        CO-->>U: Advice / Confirmation Request
    else Invalid or Stale
        V-->>U: Governed Fallback
    end
    opt User Confirms Change
        U->>CO: Explicit Command
        CO->>K: Validated Command
        K-->>U: Commit Receipt
    end
```

### 43.1 AI Gateway 边界

AI Gateway 是 Application / AI Intelligence 与具体 Provider 之间的唯一技术出口。它可以在 Closed Beta 作为进程内 Adapter 存在，未来可以独立部署；两种形态必须实现相同 Port，不能改变 Kernel 或 AI Capability 语义。

```mermaid
flowchart LR
    APP["Application Use Case"] --> CONTEXT["Context Engine<br/>purpose + permission + versions"]
    CONTEXT --> CAP["Reasoning / Prediction Capability"]
    CAP --> PORT["AI Gateway Port"]
    PORT --> GATEWAY["AI Gateway"]
    GATEWAY --> PA["Provider Adapter A"]
    GATEWAY --> PB["Provider Adapter B"]
    PA --> GATEWAY
    PB --> GATEWAY
    GATEWAY --> VERIFY["Response Verification"]
    VERIFY --> AUDIT["Generation Audit"]
    VERIFY -->|"Verified Candidate / Proposal"| APP
    APP -->|"Explicit Confirmed Command"| KERNEL["Kernel / CSE"]
```

AI Gateway 负责：

- Provider 身份验证、连接、超时、取消、限流、重试和熔断；
- 把抽象 Capability 请求映射为 Provider-specific 调用，并把结果规范化为 Provider-neutral Response Envelope；
- 记录 provider、model reference、latency、usage、route policy 与错误类别；
- 执行传输加密、敏感日志抑制、区域/Provider policy 和成本护栏；
- 支持 Provider 替换、降级与可审计路由。

AI Gateway 不负责：

- 选择人生目标、解释用户长期身份或决定最终行动；
- 自行扩张 Context、读取 Repository / Database 或绕过 Permission；
- 把 Provider 原始文本认定为已验证 Recommendation；
- 执行 Kernel 状态机、构造已接受 Event 或直接写规范事实；
- 保存长期 Memory、替代 Context Engine、Reasoning / Prediction Engine 或 Response Verification；
- 暴露 Provider 凭据给 UI、Kernel 或产品模块。

Gateway 输入必须已经过目的限定和最小 Context 组装；Gateway 输出仍是不受信任的 Provider Response，只有 Verification 通过后才成为 Candidate / Proposal。Provider 故障最多改变服务质量，不能改变事实权威和用户确认边界。

## 44. Context Engine

Context Engine 组装一次请求所需的最小充分人生上下文。

本节指 AI Intelligence Layer 的 Context Engine。它消费 Kernel Context Engine 或 Kernel Query 返回的受治理 Context，并转换成某次 AI 请求所需的最小输入；它不重新定义 Kernel 的 Context 规则，也不能绕过 Kernel Permission、Version、Conflict 与 Unknown 语义。

读取范围可包括：

- Identity；
- 当前 Life State；
- 相关 World Observation；
- Meaning 与活跃 Goal；
- 开放 Decision；
- 近期 Action 与 Event；
- Experience 与 Memory；
- 当前资源可用性 Projection。

Context Snapshot 必须锁定：

- 目的；
- 数据版本集合；
- 权限快照；
- 置信度与冲突；
- 被省略数据及原因；
- 组装策略版本；
- 输入与上下文指纹。

Context 不是把用户数据库全部复制进 Prompt。

## 45. Reasoning Engine

Reasoning Engine 输出结构化结果：

- 已观察事实；
- 可检验假设；
- 证据与反证；
- 上下文冲突；
- 缺失信息；
- 选项、收益、成本、风险与机会成本；
- 建议及置信度；
- 使结论失效的条件。

事实、推断和建议必须分离。低置信度推断不得表述为确定事实。

## 46. Prediction Engine

Prediction Engine 负责在明确假设、时间窗口与不确定性下模拟可能未来，输出：

- 场景与假设集；
- 可能结果范围；
- 主要风险、机会与敏感变量；
- 反事实对比；
- 置信范围与使结论失效的条件；
- 可绑定到 Decision / Experiment 的 Prediction Snapshot Candidate。

Prediction 始终是条件化的模拟结果，不是 World Fact、Outcome 或必然发生的事实。第一阶段可以不独立部署，但语义边界必须与 Reasoning 和 Kernel 分开。

Prediction Snapshot 必须锁定用途、当时 Context、Self / World 来源版本、Assumption、预期结果范围、观察窗口、不确定性与失效条件。接受后的历史 Prediction 使用 Snapshot Reference；后续模型变化不得回写成“当时已经知道”。

## 47. Agent Router

Agent Router 路由抽象能力，例如：

- meaning clarification；
- cognitive reframing；
- decision support；
- action planning；
- reflection。

Route Plan 必须包含主要能力、辅助能力、原因码、所需数据域、风险等级、是否需要用户确认和策略版本。

Kernel 不识别“蓝图岛 AI”“认知岛 AI”等产品名称。具体 Agent、页面或岛屿映射属于上层业务配置。

## 48. Memory System

AI Memory System 由三个严格分离的部分组成：

1. Canonical Memory：Kernel 中已治理、可追溯、带成熟度的长期知识。
2. Retrieval Index：Embedding、关键词与排序索引，可从规范数据重建。
3. Working Context：一次请求的临时上下文，请求结束后不自动成为长期记忆。

聊天内容只有经过 Feedback、Experience、证据与 Memory Consolidation 流程后，才可能成为 Memory Candidate。

## 49. AI 验证门

每个 AI 结果至少经过：

```text
JSON Schema Validation
→ Request Fingerprint Match
→ Context Fingerprint Match
→ Permission Recheck
→ Entity Version Freshness
→ Evidence Reference Validation
→ Confidence Language Check
→ Business Rule Validation
→ Safety Policy
```

失败结果不得进入 Command 流程。验证失败、过期或权限变化必须形成结构化状态和审计记录。

## 50. AI 审计

每次生成记录：

- provider、model ID 与可用模型版本；
- Prompt ID 与 Prompt Version；
- route policy 与 context policy 版本；
- 请求、上下文和目标实体指纹；
- 开始、结束与耗时；
- 原始结果加密引用；
- 解析结果；
- 校验结果、重试和最终状态；
- 结构化理由、证据、假设和省略项。

审计不保存或暴露模型隐藏思维链。

## 51. AI 降级策略

- 模型不可用：返回可恢复 Job 状态或确定性规则结果；
- Schema 无效：限制重试，之后进入 governed fallback；
- Context 过期：重新组装，不复用旧 Candidate；
- 权限撤回：取消 Job 并使衍生结果失效；
- 证据不足：明确要求补充信息，不伪造确定结论；
- 高风险请求：强制人工确认或拒绝自动执行。

MVP 不要求真实 LLM 才能验证核心状态闭环；确定性 Contract、Mock 与校验流程必须先成立。

---

## 第九部分：核心数据流

## 52. 数据流总则

所有改变都遵循“Intent 与事实分离”：

```text
Intent / Observation / Proposal
→ Application Use Case
→ Kernel Command
→ Validation + CSE Commit
→ Entity Version + Event
→ Projection / Next Context
```

Query 只读取当前规范版本或可重建 Projection，不改变状态。Proposal 是待审核对象，不是已发生事实。Event 只能描述经权威层确认已发生的结果。

### 52.1 End-to-End Data Flow Architecture

```mermaid
flowchart TB
    SOURCE["User / Device / Authorized External Source"]
    PRODUCT["Product Experience<br/>SwiftUI"]
    APP["Application Contract<br/>Use Case / Coordinator"]
    QUERY["Purpose-scoped Query"]
    CONTEXT["Kernel Context + Projection<br/>versions / permission / unknowns"]
    AIGW["AI Gateway + Provider"]
    VERIFY["Verification<br/>schema / fingerprint / freshness / policy"]
    CANDIDATE["Recommendation / Candidate / Proposal"]
    CONFIRM["User Confirmation or Authorized Policy"]
    COMMAND["Kernel Command"]
    CSE["Validation + CSE"]
    VERSION["Canonical Entity Version"]
    EVENT["Kernel Event + Outbox"]
    PROJECTION["Rebuildable Projection / Next Context"]
    INFRA["Repository / Local Store / Future Cloud / Audit"]

    SOURCE --> PRODUCT --> APP
    APP --> QUERY --> CONTEXT
    CONTEXT --> APP
    APP --> AIGW --> VERIFY --> CANDIDATE --> APP
    APP --> CONFIRM --> COMMAND --> CSE
    CSE --> VERSION
    CSE --> EVENT
    VERSION --> PROJECTION
    EVENT --> PROJECTION
    PROJECTION --> PRODUCT
    PROJECTION --> CONTEXT
    CSE --> INFRA
    EVENT --> INFRA
    AIGW --> INFRA
```

数据在不同边界的权威含义：

| 数据形态 | 所在边界 | 是否规范事实 | 下一步 |
| --- | --- | --- | --- |
| Intent / Observation Input | Product → Application | 否 | 转换为 Query、Command Candidate 或受审 Observation Command |
| Context / Projection | Kernel Query → Application / AI | 否；是规范源的用途专属视图 | 用于展示、分析或决策支持，不反写源数据 |
| Provider Response | AI Gateway → Verification | 否；不受信任 | 校验、拒绝、降级或形成 Candidate |
| Recommendation / Candidate / Proposal | AI → Application | 否；Proposal 仅是规范治理对象 | 展示、补证、用户确认或合法处置 |
| Command | Application → Kernel | 否；是改变请求 | 经权限、版本、证据和状态转换校验 |
| Entity Version + Kernel Event | CSE → Repository / Event Infrastructure | 是 | 成为当前/历史事实并驱动 Projection |
| Projection / Next Context | Projection Service / Context Engine | 否；可重建 | 返回 Product，或成为下一次受限 Query 输入 |

任何数据都不能因为跨越网络、进入云端、被 AI 处理或写入数据库而自动升级为规范事实；只有 CSE 接受的语义提交具有该权威。

## 53. Action Flow

```mermaid
sequenceDiagram
    participant U as User
    participant P as Product
    participant A as Application
    participant K as Kernel / CSE
    participant O as Outcome Use Case
    participant F as Feedback Use Case

    U->>P: 承诺 / 开始 / 完成行动
    P->>A: Action Intent
    A->>K: Action Command + Evidence Reference
    K->>K: Authority / Version / Transition Validation
    K-->>A: Action Version + Action Event
    A-->>P: Commit Receipt + Updated Projection
    A->>O: Start outcome capture from Action Event
    O->>K: Record Outcome Command + Evidence
    K-->>O: Outcome Version + Outcome Event
    O->>F: Start feedback from committed Outcome
```

Action 完成只在 Action 边界形成新版本与 Event，随后由独立 Outcome Use Case 基于证据记录 Outcome。系统不得从“已完成”自动推断行动效果，也不得同步改写 Feedback、Experience、Memory、Self 或 Life State。

## 54. Decision Flow

```mermaid
sequenceDiagram
    participant U as User
    participant A as Application
    participant C as Context Engine
    participant AI as Reasoning / Prediction
    participant V as Verification
    participant K as Kernel / CSE

    U->>A: 提出决策问题
    A->>C: Purpose + Permission Scope
    C->>K: Query authorized current facts
    K-->>C: Version-locked Context Inputs
    C->>AI: Life Context Snapshot
    AI-->>V: Options + Risks + Recommendation
    V-->>A: Verified Recommendation
    A-->>U: 展示建议并等待选择
    U->>A: Explicit Choice
    A->>K: Make Decision Command
    K-->>A: Decision Version + Decision Event
```

Recommendation 不是 Decision。只有用户或具备合法主权的 Human Agent 明确选择后，才能通过 Command 形成 Final Decision。

## 55. Feedback Flow

```text
Committed Action / Outcome Event
→ Feedback Coordinator
→ Relevant Context + Evidence Assembly
→ Reality Feedback Engine
→ Feedback Proposal
→ Review / Correction / Confirmation
→ Feedback Command
→ Feedback Version + Event
→ Experience Capture Use Case
```

Feedback 必须区分原始 Outcome、差异、解释、未知项和待验证假设。AI 可形成 Feedback Proposal，但不得替用户确认 Reflection，也不得因单次结果直接形成稳定个人结论。

## 56. Model Update Flow

```mermaid
sequenceDiagram
    participant E as Evidence / Experience
    participant A as Application
    participant L as Learning + Model Update Engine
    participant U as User / Governance
    participant K as Kernel / CSE
    participant C as Next Context

    E->>A: Accepted evidence chain
    A->>L: Version-locked inputs
    L-->>A: Model Update Proposal or No-update Reason
    A->>A: Prepare validation inputs + impact review
    A-->>U: Accept / Reject / Defer / Withdraw options
    alt Accept
        U->>A: Explicit confirmation when required
        A->>K: Target-specific Command
        K->>K: Enforce V1-V7 + authority + transition
        K-->>A: Target new version + Proposal/Event results
        A->>C: Rebuild from new canonical version
    else Reject / Defer / Withdraw
        U->>A: Governance disposition
        A->>K: Proposal disposition Command
        K->>K: Enforce V1-V7 + authority + transition
        K-->>A: Governance Event; target unchanged
    end
```

接受 Model Update 必须使目标 Entity 的新版本、Proposal 处置、对应 Event 与下一轮 Context 引用四者闭环。Reject、Defer 或 Withdraw 只改变 Proposal 治理状态，不得改变 Target。Correction 与 Source Revocation 必须触发依赖重评估，不做隐式级联覆盖。

---

## 第九-A部分：Personal Evolution Dynamics

### 56.1 总定义

Personal Intelligence Kernel 解决“如何理解、记录和受治理地更新一个人”。Personal Evolution Dynamics 在其上回答“为什么此刻应发生哪种成长、下一步突破什么、当前可投入什么资源”。

它由三个运行能力构成：

```text
Evolution State Projection
→ Growth Gap Identification
→ Growth Challenge Candidate
→ Attention / Energy Resource Fit
→ Reality Experiment Candidate
```

三项能力共同形成调度判断，但不形成新的事实权威：

- Evolution State 是 Projection，不是 Identity；
- Growth Gap 与 Challenge 是 Application Candidate，不是 Kernel Entity；
- Attention / Energy 是 Resource Projection，不是医学结论或稳定人格判断；
- Reality Experiment 在用户承诺前不是 Action；
- 任何规范变化仍必须回到 Kernel Command + CSE。

### 56.2 Evolution State Projection

Evolution State Projection 是对“用户在当前目标、现实反馈与能力条件下处于何种变化阶段”的用途专属、可解释、可重建理解。

主要输入：

- 当前 Self Model 与明确版本的 Identity / Capability Claim；
- Meaning、Goal、相关 Decision History；
- 当前 Life State、Constraint 与 Resource Availability；
- Action、Outcome、Feedback、Experience 和有效 Evidence；
- 当前或最近 Growth Challenge / Reality Experiment 的 Application 状态；
- 生成目的、时间窗口、权限、策略版本与 source-version set。

主要输出维度：

| 维度 | 回答 | 约束 |
| --- | --- | --- |
| Identity Position | 当前用户明确认同的角色/阶段是什么 | 只能引用 Self Model，不能由 Projection 发明身份 |
| Evolution Stage | 当前更接近探索、建立、稳定积累、突破、扩张、转型或重构中的哪种阶段 | 是条件化分类；允许 Unknown、Mixed、Contested |
| Dominant Challenge | 当前最限制目标进展的可干预瓶颈是什么 | 必须有 Goal、Evidence 与替代解释 |
| Capability Gap | 目标所需能力与当前受证据支持能力之间的差距 | 不是能力定罪；区分未测量、证据不足与真实差距 |
| Feedback Pattern | 近期现实反馈呈现何种重复模式 | 单次 Outcome 不得升级为稳定 Pattern |
| Transition Direction | 当前可能向哪个下一阶段移动 | 是趋势候选，不是未来事实或系统命令 |

阶段例子只作为版本化分类策略的可读标签，不构成永久枚举真理。Projection 还可以单独表达当前动力状态，例如 stalled、steady accumulation、breakthrough signal 或 transition pressure；动力状态不能被命名为用户身份或稳定人格。Projection 必须返回依据版本、支持与反对 Evidence、置信度、Unknown、Conflict、时效和失效条件。

重建触发条件包括 Goal / Meaning / Life State / Capability 的规范版本变化，关键 Outcome / Feedback / Experience 被接受或撤回，Challenge / Experiment 状态变化，资源 Projection 过期，以及权限或生成策略变化。

禁止：

- 修改 Self Model、Identity、Capability、Meaning、Goal 或 Life State；
- 把“停滞”“突破”“转型”等阶段标签作为用户身份；
- 用缺失行为数据推断懒惰、意志力或人格；
- 将旧 Projection 当作当前事实继续驱动挑战；
- 跨越未授权人生领域寻找所谓“真正瓶颈”。

### 56.3 Growth Gap 与 Growth Challenge Service

Growth Challenge Service 将目标未来状态与当前 Evolution State 之间最值得验证的差距，转化为一次有限、可逆、有反馈信号的现实成长实验。

```text
Target Goal / Desired Capability
− Current Evolution State
→ Candidate Growth Gaps
→ Bottleneck and Leverage Review
→ Resource Fit
→ Growth Challenge Candidate
→ User Choice
→ Action Candidate
→ Action Command
```

Growth Gap 必须区分：

- 已有证据支持的 Capability Gap；
- 当前 Constraint 或资源限制；
- Belief / Assumption 尚未验证；
- Goal、Meaning 或优先级冲突；
- 行动不足、反馈不足与观察窗口未到；
- 纯粹 Unknown，不允许系统补成负面结论。

Growth Challenge Candidate 至少表达以下语义：

| 组成 | 技术语义 |
| --- | --- |
| Evolution Gap | 当前状态与目标状态之间的最小可干预差距 |
| Target Capability / Assumption | 希望训练的能力或希望验证的假设；两者必须区分 |
| Reality Experiment | 在现实中获得新 Evidence 的有限行动设计 |
| Difficulty / Resource Fit | 与当前注意力、能量、时间、风险和可逆性相匹配的强度候选 |
| Success Criteria | 实验是否完成以及获得何种证据的判断，不等于用户已完成身份升级 |
| Feedback Signal | Outcome、反例、信息增益和后续复盘需要观察什么 |
| Identity / Meaning Relevance | 为什么值得做；只能引用用户拥有的 Meaning / Identity，不替用户发明意义 |

Recommendation 生命周期属于 Application，不是 Entity 生命周期：

```text
Generated
→ Validated
→ Presented
→ Accepted
→ Experimenting
→ Feedback Pending
→ Completed / Adjusted / Abandoned / Expired
```

规则：

- 默认只突出一个 Primary Challenge Candidate，以支持“唯一清晰下一步”；可保留少量可解释备选，但不得一次生成全部未来挑战；
- Accepted 只表示用户选择该 Challenge，不等于 Action 已开始、实验成功或能力已增长；
- Challenge 转为执行必须创建一个或多个合法 Action Candidate，并由用户承诺后经 Action Command 提交；
- Completed 只表示 Recommendation / Experiment 流程完成，真实 Outcome、Feedback、Experience 与 Model Update 分别治理；
- Adjusted 创建新候选版本或后继候选，不覆盖原始推荐与用户选择历史；
- Abandoned 不是失败人格证据，可以成为资源、假设或设计不匹配的 Feedback 输入。

### 56.4 Attention / Energy Resource Projection

Attention / Energy Resource Projection 估算“在当前时间窗口，用户可安全、现实地投入何种认知和行动资源”。它是行动调度辅助，不是注意力资本账户、金币系统、医学诊断或人格评分。

“注意力资本化”在技术上表示把注意力视为稀缺、时变、需要保护和配置的行动资源，而不是把注意力兑换成金币、等级或可交易数值。

允许输入：

- 获得授权的当前 Life State：Energy、Emotion、Health、Resource 与 Current Capability Performance；
- Action History、Focus / Recovery 行为和用户当前自述；
- Calendar Constraint、已承诺 Action 与可用时间窗口；
- 经明确授权的 Sleep / Recovery / Health Data；
- Environment Signal 与最近 Feedback；
- 输入时效、来源、置信度、冲突和 Unknown。

核心输出维度：

- Attention Capacity；
- Energy Availability；
- Cognitive Load；
- Recovery State；
- Available Time Window；
- Recommended Work Mode，例如 deep creation、social interaction、routine execution、recovery；
- Uncertainty、Conflict、Expiry 与 source-version set。

资源 Projection 可以影响：

- Challenge 候选的强度、粒度、可逆性和时间窗口；
- Action Candidate 的工作模式与切分方式；
- AI 是否延迟高认知负荷建议、减少上下文或优先提出澄清；
- Product 对休息、恢复或低负荷现实实验的展示建议。

资源 Projection 不可以：

- 自动降低或提高用户的 Goal、Meaning、Identity 或 Capability；
- 依据一次低能量状态生成稳定 Self Claim；
- 代替医疗建议、诊断或安全决策；
- 在来源过期、冲突或缺失时给出伪精确分数；
- 自动接受、开始或取消 Challenge / Action。

### 56.5 Personal Evolution Dynamics 调度子循环

本节描述如何从当前 Projection 调度下一次 Challenge，不再作为 v1.1 的最终 Model Correction 主链。最终主链由第 56.11 与第 56.17 节定义。

```mermaid
flowchart TB
    MODEL["Personal Model<br/>Self · Belief · Life State · Meaning · Goal · Memory"]
    REALITY["Reality<br/>Observation · Action · Outcome · Evidence"]
    EVSTATE["Evolution State Projection<br/>stage · bottleneck · gap · transition"]
    GAP["Growth Gap Identification"]
    RESOURCE["Attention / Energy Resource Projection"]
    CHALLENGE["Growth Challenge Candidate"]
    USER["User Choice"]
    EXPERIMENT["Reality Experiment / Action Candidate"]
    COMMAND["Action Command"]
    FEEDBACK["Outcome → Feedback → Experience"]
    UPDATE["Memory / Model Update Proposal"]
    CSE["Kernel Governance / CSE"]

    MODEL --> EVSTATE
    REALITY --> EVSTATE
    EVSTATE --> GAP
    RESOURCE --> CHALLENGE
    GAP --> CHALLENGE
    CHALLENGE --> USER
    USER --> EXPERIMENT --> COMMAND --> CSE
    CSE --> REALITY
    REALITY --> FEEDBACK --> UPDATE --> CSE
    CSE --> MODEL
    CSE -->|"版本变化后重建"| EVSTATE
```

这条闭环不保证用户必然“升级”。系统只保证每一次判断可解释、实验可验证、反馈可追踪、学习可质疑、模型变化可确认和撤销。

### 56.6 Human Evolution Algorithm

Human Evolution Algorithm 定义“一次不确定的人生经历如何成为可复用学习，并在证据充分时影响未来选择”的操作机制：

```text
Reality
→ Perception
→ Meaning Making
→ Experiment
→ Feedback
→ Learning Compression
→ Self Reconstruction
→ Future Context / Choice
```

它不是宣称存在普适的人类成长公式，而是 RMP 对进化闭环的可治理操作协议。每个步骤都允许 No Change、Unknown、Conflict、Reject、Defer 和用户退出。

五大机制是认知操作视图；v1.1 的权威技术数据流使用 `Prediction → Reality Experiment → Outcome / Feedback → Model Alignment → Learning → Governed Model Correction → Next Context`。两种视图共享同一 Kernel 事实、Engine 与 CSE，不形成两套 Runtime。

### 56.7 五大进化操作机制的技术映射

| 机制 | 核心问题 | 技术归属 | 输入 | 输出 | 权威边界 |
| --- | --- | --- | --- | --- | --- |
| Reality Perception | 我看见了什么 | World / Action Application + Reality Plane + Projection | 现实事件、行为结果、授权反馈、环境变化 | Observation Candidate、Signal、Pattern Candidate | 只有受治理的 World Observation / Action / Outcome / Evidence 是事实；Signal / Pattern 默认是 Projection 或 Candidate |
| Meaning Making | 这件事对我意味着什么 | Reflection Use Case + AI 辅助 + Personal Model / Evolution Plane | Experience、Belief、Identity、Meaning、用户 Reflection | Interpretation Candidate、Belief Question、Meaning Expression Candidate | Reflection 与 Meaning 属于用户；AI 不能替用户确认意义，Outcome 不能自动改 Meaning |
| Reality Experiment | 我如何在现实中验证理解 | Growth Challenge Service + Action Service | Belief / Assumption、Growth Gap、Goal、Resource Projection | Challenge Candidate、Experiment Candidate、Action Candidate | 用户承诺前不是 Action；Experiment 结果不自动证明因果或能力增长 |
| Learning Compression | 我提炼出什么可复用知识 | Learning Service + Learning / Causal Engine | Context、Decision、Action、Outcome、Feedback、Reflection、相似 Experience | Pattern / Lesson / Strategy / Memory Candidate、Causal Hypothesis | AI 总结不是 Memory；必须保留条件、反例、来源独立性和 Unknown |
| Self Reconstruction | 这些学习是否应改变当前模型 | Model Update Service + Model Update Engine + CSE | 目标 Entity 历史、Evidence、Counter Evidence、Memory、用户更正/确认 | Model Update Proposal、No-update Reason、所需证据 | Capability / Belief / Identity / Meaning 不直接改变；稳定 Self / Identity 更新属于 L3 用户确认 |

技术上不为五种机制分别创建微服务或 Kernel Engine。它们优先复用现有 Use Case、六个 Kernel Engine、Projection 与 CSE；只有独立负载、隔离、团队或合规条件满足第 19 节时，才考虑物理拆分。

五种机制的操作链分别为：

```text
Reality Perception
Reality Input
→ Observation Candidate / Signal
→ Source + Permission + Fact/Inference Validation
→ Accepted Observation or Rejected / Projection-only Pattern

Meaning Making
Experience + User Reflection
→ Interpretation / Conflict / Question Candidate
→ User Expression and Confirmation when applicable
→ Experience Reflection, Belief Review, Meaning Command or No Change

Reality Experiment
Belief / Assumption + Growth Gap + Resource Fit
→ Challenge Candidate
→ User Choice
→ Action Candidate / Command
→ Outcome + Feedback

Learning Compression
Experience Set + Feedback + Counter Evidence
→ Pattern Candidate
→ Lesson / Strategy Candidate
→ Memory Candidate or Causal Hypothesis
→ Review / Reject / Defer / Accept

Self Reconstruction
Accepted Learning + Target Model History
→ Minimal Model Update Proposal
→ Evidence / Counter Evidence + Impact Review
→ Required User Confirmation
→ New Target Version or No Change
```

### 56.8 Meaning Making 与 Self Reconstruction 特别边界

Meaning Making 不等于修改 Kernel Meaning Entity：

- AI 可以提出问题、冲突、替代表达或 Interpretation Candidate；
- 用户 Reflection 可以进入 Experience 的明确归属位置；
- Belief 可以通过证据和用户确认进入审查；
- 只有用户明确表达并确认，Meaning 才能通过 Meaning Command 形成新版本；
- “把失败解释成成长”不能成为系统强制的正向叙事。

Self Reconstruction 不等于系统给用户升级身份：

- Capability 变化必须区分当前表现、Evidence、条件化 Claim 与稳定能力；
- Identity 变化必须区分记录更正、角色变化与自我认同修订；
- 单次 Challenge、Action、Outcome 或奖励不能触发稳定 Self 更新；
- Model Update Engine 只能产生 Proposal 或 No-update Reason；
- 高影响变化必须展示支持证据、反证、替代解释、影响范围和撤销路径，并获得所需用户确认。

### 56.9 进化质量观测维度

系统可以为复盘和架构观测构建以下 Projection，但不得把它们转化为人格分数或跨用户排名：

| 观测维度 | 可观察信号 | 禁止解释 |
| --- | --- | --- |
| Perception Quality | 来源清晰度、事实/推断分离、Unknown 保留、纠正率 | “用户不善于感知” |
| Meaning Quality | 用户表达清晰度、价值冲突可见性、解释可修订性 | “系统知道这件事真正意味着什么” |
| Experiment Quality | 假设可检验性、反馈窗口、可逆性、信息增益 | 完成次数等于成长程度 |
| Learning Compression Quality | 条件、反例、独立 Evidence、跨时间复用 | AI 摘要数量等于智慧 |
| Reconstruction Integrity | Proposal 最小范围、确认等级、历史保留、撤销可达性 | 模型更新越多进化越快 |

这些质量 Projection 用于发现流程缺口和改进下一次实验，不用于自动改变用户模型。

### 56.10 失败、冲突与恢复语义

| 情况 | 系统结果 | 明确禁止 |
| --- | --- | --- |
| Evolution 输入不足或过期 | 返回 Unknown / Stale，并列缺失信息 | 猜测阶段或瓶颈 |
| 多种阶段或瓶颈证据冲突 | 返回 Mixed / Contested 与替代解释 | 强行压成单一标签 |
| 资源状态低或不确定 | 降低候选负荷、建议恢复或请求自述 | 自动取消 Goal 或评价意志力 |
| 用户拒绝 Challenge | 记录 Recommendation disposition；Target 不变 | 视为失败 Evidence |
| Experiment 调整或放弃 | 保留原因，允许后继候选 | 覆盖原承诺或自动生成负面 Self Claim |
| Outcome 未到期/未观察 | 保持 Pending / Unknown | 当作实验失败 |
| Feedback 证据冲突 | Feedback Proposal 进入审查 | 输出确定因果结论 |
| Learning 过度泛化 | Reject / Defer Memory Candidate，要求条件或反例 | 自动写长期 Memory |
| Model Update 被拒绝或延期 | Proposal 治理状态变化，Target 不变 | 静默修改 Identity / Capability / Meaning |
| 来源被撤回 | Projection 失效并触发依赖重评估 | 自动接受相反结论 |

恢复从最近的规范 Version、Recommendation / Process checkpoint 与有效 Evidence 继续。重复计算 Projection 或 Candidate 不得重复提交 Action、Event 或 Model Update。

---

## 第九-B部分：Model Alignment Correction Runtime 技术映射

### 56.11 v1.1 主运行链

Personal Evolution Runtime Architecture v2.0 将个人进化的最小运行单位定义为受治理的 Model Alignment Correction Cycle。Technical Architecture v1.1 使用以下主链承载该协议：

```text
Canonical Self / World Sources
→ Version-locked Life Context
→ Prediction Snapshot / Assumption
→ Reality Experiment Candidate
→ User Choice and Action Command
→ Accepted Outcome / Observation
→ Reality Feedback Proposal
→ Model Alignment Projection
→ Learning Compression
→ Target-specific Model Update Proposal or No-update
→ Human Governance
→ CSE
→ New Canonical Version
→ Projection and Next Context Rebuild
```

Evolution State、Growth Gap、Growth Challenge 与 Attention / Energy Resource Projection 继续存在，但只承担“当前如何调度下一次实验”的辅助责任。它们不得取代 Prediction、Outcome、Feedback、Evidence 和合法 Model Update 组成的事实与治理链。

### 56.12 Model Alignment Projection

Model Alignment Projection 回答：

> 在当前目的和时间窗口下，哪些 Prediction、Assumption 或 Model Claim 与已接受的 Outcome、Observation 和 Feedback 之间存在尚未解决的差异？

它由 Projection Service 根据明确版本的规范来源重建，不是 Kernel Entity、Feedback 的复制品或全局用户评分。

允许输入：

- Prediction Snapshot 与绑定的 Context、Assumption、时间窗口和失效条件；
- 已接受 Action、Outcome、World Observation 与 Evidence；
- 已接受 Feedback 或仍在审查的 Feedback Proposal；
- 与当前问题直接相关的 Self Claim、Belief Claim、Memory 和 World Model 来源；
- Environment Change、用户 Correction、Source Revocation 与当前权限；
- Projection purpose、策略版本和计算时间。

允许输出：

| 输出 | 技术语义 |
| --- | --- |
| Observed Difference | Prediction 与可比较 Outcome 的方向性差异 |
| Alignment Status | Aligned、Partially Aligned、Misaligned Candidate、Unknown、Conflict、Stale 或 Incomparable |
| Possible Correction Target | 需要审查的最小目标候选，不表示目标已错误 |
| Alternative Explanations | Strategy、Execution、Environment、Randomness、Observation Gap 等竞争解释 |
| Evidence Sufficiency | 当前证据是否有资格支持 Feedback、Learning 或 Model Update |
| Information Value | 进一步观察或实验可能区分多少未知项 |
| Candidate Priority | 在当前 Goal、风险、资源与用户意愿下的调度优先级 |
| Provenance | source-version set、purpose、policy version、freshness 与 expiry |

Model Alignment Projection 禁止：

- 宣布 Self Model、World Model 或用户本人“必然错误”；
- 成为 Model Update Target；
- 接受 Command 直接写入；
- 把一次差异压缩为全局 Evolution Score；
- 跨用户排名；
- 在关键来源撤回、权限失效或观察窗口变化后继续驱动 Candidate；
- 反向修改 Feedback、Belief、Self、Memory 或 World Observation。

### 56.13 Prediction Error 分类与路由

Prediction 与 Reality 不一致时，Evolution Orchestrator 必须先分类，再决定是否进入 Learning 或 Model Update。分类结果是 Candidate / Projection，不是事实判决。

| 候选分类 | 判断问题 | 技术路由 | 禁止 |
| --- | --- | --- | --- |
| Observation Gap | Outcome 是否尚未到期、未观察或来源不足 | 保持 Pending / Unknown，请求观察 | 猜测结果 |
| Prediction Error | Prediction 的条件、范围、概率或假设是否不准确 | Feedback → Belief / Prediction Review Candidate | 直接更新 Self |
| Strategy Mismatch | 方法是否与目标或环境不匹配 | Strategy / Experiment Candidate | 评价人格 |
| Execution Variance | 实际执行是否偏离实验设计 | Action / Process Feedback | 自动推断能力不足 |
| Environment Change | 外部条件是否改变了原 Context | World Observation / World Belief Review | 把环境变化归因于用户 |
| Randomness | 当前差异是否可能来自偶然性 | 保留不确定性，积累独立 Evidence | 强行形成规律 |
| Self Model Misalignment | Self / Capability / Preference Claim 是否过宽、过时或缺少条件 | Target-specific Model Update Proposal Candidate | 单次结果更新稳定 Self |
| World Model Misalignment | World Belief 或外部观察是否过时、不完整或冲突 | Source Correction / Belief Proposal；重建 World Projection | 直接改 World Model Projection |
| Causal Misattribution | 原因解释是否缺少时间顺序或竞争解释 | Causal Hypothesis / Further Experiment | 把相关性称为因果事实 |

同一次 Feedback 可以保留多个竞争分类。系统不强制选出唯一原因；证据不足时返回 Unknown 或 Further Experiment。

### 56.14 Evolution Orchestrator

Evolution Orchestrator 是 Application Layer 中 Personal Evolution Loop 的唯一流程编排入口。原 `Evolution Dynamics Coordinator` 的职责并入该 Orchestrator，不保留第二个并行入口。

职责：

- 接收用户 Intent、Reality Input 或已接受 Event；
- 选择当前 Use Case 所需的最小运行步骤；
- 请求 purpose-scoped、version-locked Context；
- 调用 Projection Service、Application Service、既有无状态 Kernel Engine 与受验证 AI Capability；
- 管理 Candidate、用户选择、治理请求和 target-specific Command 之间的转换；
- 保存流程 checkpoint、correlation、causation、retry 与 disposition；
- 在每次规范提交后触发必要 Projection / Context 重建；
- 验证新规范版本是否实际进入下一轮 Context。

Evolution Orchestrator 只拥有 Application Process State，不拥有 Self、World、Meaning、Goal、Decision、Action、Feedback、Experience、Memory 或 Identity。

禁止：

- 成为 CSE 之外的提交入口；
- 把 Engine 或 AI 输出自动接受为事实；
- 把 Projection 反写为 Entity；
- 自动承诺 Challenge / Action；
- 自动接受 Feedback、Memory 或 Model Update；
- 在一个隐式事务中级联更新多个 Kernel Aggregate；
- 因流程完成发布“用户已进化”“能力已升级”或“身份已改变”的虚假 Kernel Event。

PlanningCoordinator 继续是 Goal → Stage → Quest → Milestone → Step 规划链路唯一入口。Evolution Orchestrator 在需要规划或 Action Candidate 时调用 PlanningCoordinator 的稳定 Application Contract，不复制规划状态机。

### 56.15 四类最小语义 Contract

以下 Contract 是 Application、Projection、Kernel Query / Command 与 AI Verification 之间必须共享的语义边界。本节不定义 API 路径、JSON Schema、数据库字段或代码类型。

#### 56.15.1 Prediction Snapshot Contract

必须表达：

- Purpose 与 Owner；
- Context Snapshot / Fingerprint；
- Self / World / Goal / Meaning 等来源版本；
- Assumption 与适用条件；
- Expected Outcome Range；
- Observation Window；
- Uncertainty 与 Confidence Language；
- Invalidation Condition；
- Snapshot Time 与 Expiry。

历史 Prediction 使用 Snapshot Reference，后续模型变化不得回写当时 Context。

#### 56.15.2 Reality Comparison Contract

必须表达：

- Prediction Snapshot Reference；
- Action Commitment 与实际执行范围；
- Accepted Outcome / Observation Reference；
- Environment Change；
- Evidence Sufficiency；
- Difference Direction；
- Supported / Contradicted / Unknown Assumption；
- Missing Observation 与 Next Review Time；
- Alternative Explanation。

没有可比较输入时必须返回 Incomparable、Pending 或 Unknown，而不是伪造误差。

#### 56.15.3 Model Correction Candidate Contract

必须表达：

- 一个最小 Target 及 Current Version；
- Proposed Correction；
- Supporting Evidence 与 Counter Evidence；
- Applicable Condition；
- Alternative Explanation；
- Confidence 与 Information Gap；
- Impact Level 与 Required Authority；
- No-update Option；
- Expiry、Proposer 与 Reason。

Target 不能是 Life Context、World Model Projection、Resource Projection、Evolution State、Model Alignment、Prediction、Recommendation、页面状态或游戏状态。

#### 56.15.4 Reality Experiment Candidate Contract

必须表达：

- Hypothesis 与 Competing Explanation；
- Growth Gap / Goal / Belief 关系；
- Action Candidate；
- Resource Requirement 与 Resource Projection Reference；
- Observation Window；
- Success Signal 与 Learning Goal；
- Risk、Reversibility 与停止条件；
- User Commitment Boundary；
- 来源版本、策略版本与 Expiry。

Experiment Candidate 被接受后仍须由用户承诺并通过 Action Command；Candidate 本身不升级为 Kernel Entity。

### 56.16 Self / World Model 修正目标路由

Model Alignment 发现差异后，Application 必须选择合法的最小治理目标，而不是更新一个抽象的“总模型”。

| 观察到的变化 | 合法候选 Target | 不合法 Target |
| --- | --- | --- |
| 用户在特定情境下表现不同 | Life State Current Capability Performance、Capability Belief 或稳定 Capability Claim Proposal | Evolution State、全局能力分数 |
| 用户对自己的假设受到反证 | Self / Capability Belief Claim | Identity 自动更新 |
| 外部世界出现新事实 | World Observation Accept / Correct / Revoke | World Model Projection 直接写入 |
| 用户对世界运行方式的理解受到反证 | World Belief Claim | 把外部来源直接当 Belief 更新者 |
| 多次经验形成可复用策略 | Memory Candidate | AI Summary 直接成为 Memory |
| 原因解释需要修正 | Causal Hypothesis / Causal Belief Review | Causal Fact |
| 用户重新表达“我是谁” | Identity Expression / Self Model Proposal | 系统依据行为自动升级身份 |
| 用户价值或意义发生改变 | Meaning Command，只由用户表达和确认 | Outcome 自动重写 Meaning |

World Model Evolution 的唯一合法技术路径是：

```text
Accept / Correct / Revoke World Observation
or Review World Belief Claim
→ CSE commits valid source change
→ invalidate dependent World Model Projection
→ rebuild for current purpose and time
```

Self Model Evolution 的合法路径是：

```text
Accepted Evidence / Experience / Memory
→ Model Update Proposal for one minimal Self / Belief Claim
→ Evidence + Counter Evidence + Impact Review
→ Required User Confirmation
→ Target-specific Command
→ CSE
→ New Version or No Change
```

### 56.17 Prediction–Reality–Correction Data Flow

```mermaid
sequenceDiagram
    participant U as User
    participant EO as Evolution Orchestrator
    participant C as Context / Projection
    participant P as Prediction Capability
    participant GC as Growth Challenge Service
    participant K as Kernel / CSE
    participant RF as Reality Feedback Engine
    participant MA as Model Alignment Projection
    participant L as Learning / Model Update

    U->>EO: Intent / Reality Question
    EO->>C: Purpose + Permission + Version Scope
    C-->>EO: Context + source-version set
    EO->>P: Context + Assumption
    P-->>EO: Prediction Snapshot Candidate
    EO->>GC: Gap + Prediction + Resource Fit
    GC-->>U: Reality Experiment Candidate
    U->>EO: Accept / Adjust / Reject
    alt User commits experiment
        EO->>K: Action Command
        K-->>EO: Action Version + Event
        EO->>K: Outcome / Observation Command when evidence arrives
        K-->>EO: Outcome Version + Event
        EO->>RF: Version-locked comparison inputs
        RF-->>EO: Feedback Proposal
        EO->>K: Feedback Command after review
        K-->>EO: Feedback Version + Event
        EO->>MA: Rebuild from committed sources
        MA-->>EO: Alignment / Error Candidates
        EO->>L: Learning and target review
        L-->>U: Model Update Proposal or No-update
        U->>EO: Accept / Reject / Defer / Withdraw
        EO->>K: Target-specific governance Command
        K-->>EO: New Version or target unchanged + Event
        EO->>C: Rebuild next Context
    else Reject or adjust
        EO-->>U: Candidate disposition; Kernel facts unchanged
    end
```

这条数据流不保证产生 Model Update。No-update、Unknown、Inconclusive、Reject、Defer 和 Withdraw 都是合法结果。

### 56.18 Process State、恢复与幂等

Evolution Orchestrator 的 Process State 只记录流程事实，例如：当前步骤、输入版本集合、Candidate disposition、等待的 Observation Window、用户治理状态、retry、checkpoint、correlation 和 causation。

Process State 不得保存规范人生事实副本。恢复规则：

1. 从最近有效 checkpoint、规范版本和未过期 Candidate 恢复；
2. 每次恢复重新检查 Permission、Version、Freshness 与 Input Fingerprint；
3. 旧 Context 或 Prediction 过期时重建，不在旧结果上继续提交；
4. 重试不得重复创建 Action、Feedback、Experience、Proposal 或 Event；
5. 已成立的现实事实不因下游流程失败被回滚为“未发生”；
6. Source Revocation 触发依赖重评估，不自动接受相反结论；
7. Observation Window 未到保持 Pending，不当作失败；
8. 环境变化可以使原 Prediction / Experiment 失效，但不改写其历史 Snapshot；
9. 用户退出时保留必要 disposition，不生成负面 Self Evidence。

### 56.19 Runtime 权限矩阵

| 能力 | 可读 | 可产出 | 不可做 |
| --- | --- | --- | --- |
| Evolution Orchestrator | 授权 Context、Projection、Process State | Query、Candidate flow、用户确认后的 Command | 提交事实、调用 CSE 内部实现 |
| Projection Service | 明确版本的规范来源 | Evolution State、Model Alignment、Resource 等 Projection | 接受领域写入、成为 Model Update Target |
| Growth Challenge Service | Gap、Prediction、Goal、Resource Projection | Challenge / Experiment Candidate | 替用户承诺 Action |
| AI Capability | 最小授权 Context | Analysis、Prediction、Hypothesis、Candidate / Proposal | 成为 Evidence 或事实权威 |
| Kernel Engine | 明确版本的合法输入 | 结构化 Candidate / Proposal / Explanation | 保存状态、调用其他 Engine 提交变化 |
| Human Governance | Proposal、Evidence、Counter Evidence、影响 | Accept / Reject / Defer / Withdraw 意图 | 绕过 Target-specific Command |
| CSE | Command、Authority、Version、Transition、Evidence | Entity Version、Event、Audit、Outbox 或 Rejection | 替用户拥有人生主权 |

### 56.20 v1.1 技术不变量

1. Personal Evolution Runtime 不成为第六技术层。
2. Evolution Orchestrator 不成为第二状态权威或第二 CSE。
3. Model Alignment 是 Projection，不是 Entity 或 Feedback 副本。
4. Prediction Error 不自动等于 Self / World Model Error。
5. Reality Experiment Candidate 在用户承诺前不是 Action。
6. Challenge 完成不等于 Capability、Memory 或 Identity 更新。
7. World Model Projection 只能从 World Observation 与 World Belief 等规范来源重建。
8. Self 与 World 修正必须选择不同的 target-specific 路径。
9. AI 只能形成 Candidate / Proposal，不能成为 Evidence 或模型确认者。
10. Engine 保持无状态，只消费明确版本并输出 Contract 允许的结构。
11. 所有规范变化继续由 CSE 唯一提交。
12. 新模型版本必须进入下一轮 Context，循环才算闭合。
13. Projection、Candidate 和 Process State 的物理保存不改变其权威等级。
14. Dashboard 与 MDS 始终决定是否以及如何实施。

---

## 第十部分：MVP 技术范围

## 57. 范围分层原则

“十年架构中存在”不等于“MVP 现在实现”。任何能力必须同时满足：

1. 产品假设需要；
2. Dashboard 允许；
3. 上游 Contract 已冻结；
4. 能以最小完整闭环被验证；
5. 不引入暂时无收益的分布式复杂度。

## 58. 技术架构 MVP 目标

技术架构层面的 MVP 目标是建立最小但完整的 Personal Intelligence Kernel 基础与人生学习闭环。它定义“第一阶段最终需要证明什么”，不等于当前仓库已经获得实现授权。

Kernel Foundation 包含：

- 规范 Entity 与明确聚合边界；
- Command、Query、Event 与结构化拒绝；
- Version、Effective Time、Recorded Time、Evidence、Confidence 与 Permission；
- Stateless Engine、Kernel Facade 与 CSE 唯一语义提交；
- Repository Port 和可重建 Projection；
- 基础 Audit、幂等、并发与恢复语义。

Core Loop 必须能够表达并追踪：

```text
Goal
→ Decision
→ Action
→ Outcome
→ Feedback
→ Experience
→ Model Update Proposal
→ Accepted Target Version or No Change
→ Next Life Context
```

AI Context MVP 只实现目的受限、权限受限、版本锁定的基础用户上下文，以及结构化 AI 输入输出验证；不要求真实 LLM、多 Agent 或自动长期 Memory。

该 MVP 的目标是证明系统能从用户目标与现实行动中形成可解释、可治理、可撤销的学习闭环，而不是证明数字孪生、自主 Agent 或完整 World Model。

### 58.1 Personal Evolution Dynamics 最小切片

当 Dashboard 未来开放对应 Milestone 时，Evolution Dynamics 的第一可验证切片必须极度克制，只证明一句产品承诺：

> 系统基于我当前的目标、现实反馈和可用资源，理解了我此刻最值得突破的一个差距，并帮助我选择了一个正确、可执行、可验证的下一步。

最小切片只包含：

- 一个当前 Goal 与明确目的；
- 一个可解释的 Evolution State Projection，允许 Unknown / Mixed，不追求完整阶段分类；
- 一个 Primary Growth Gap 与一个 Primary Challenge Candidate；
- 一个轻量 Attention / Energy Resource Projection，优先使用用户当前自述、已承诺 Action 和可用时间，不要求健康设备数据；
- 一个用户确认的 Reality Experiment / Action；
- 一次 Outcome、Feedback 与 Experience 复盘；
- 一个 No Change 或受治理 Model Update Proposal，不自动形成 Memory、Capability 或 Identity 更新。

第一版不以 Projection 精度、挑战数量、AI 对话长度或模型更新次数作为成功。核心验证是：用户能否理解“为什么是这个差距、为什么是这个挑战、为什么适合当前资源”，并在现实反馈后愿意继续下一轮。

### 58.2 Model Alignment Correction 最小切片

当 Dashboard 未来开放对应 Milestone 时，v1.1 新增能力的最小验证只包含：

- 一个用户确认的 Goal；
- 一个绑定版本 Context、Assumption 与 Observation Window 的 Prediction Snapshot；
- 一个 Reality Experiment Candidate；
- 一个用户承诺后的 Action；
- 一个可观察 Outcome 或明确的 Pending / Unknown；
- 一个区分 Prediction、Strategy、Execution、Environment、Observation Gap 与 Randomness 的 Feedback Proposal；
- 一个可重建 Model Alignment Projection；
- 一个指向最小 Self / Belief / World Source / Memory Target 的 Model Correction Candidate，或者 No-update Reason；
- 一次 Accept / Reject / Defer / Withdraw 治理；
- 接受时由 CSE 提交新版本，之后重建下一轮 Context。

第一版不要求模型一定更新，更不要求 Capability 或 Identity 发生变化。能够诚实返回 Unknown、Inconclusive、No-update 或“需要更多证据”属于正确运行结果。

## 59. 当前允许的交付子集：Closed Beta Preparation

截至本文档日期，Dashboard 只允许准备和验证已冻结 M1–M6：

```text
目标理解
→ 结果确认
→ 验证目标
→ Stage
→ Position
→ Blueprint
→ Action
```

当前子集包含：

- SwiftUI 唯一正式交付端；
- TypeScript RMP Core 作为协议、JSON Schema 和状态机权威；
- PlanningCoordinator 作为规划链路唯一编排入口；
- Goal → Stage → Quest → Milestone → Step 的既定层级和渐进生成规则；
- 本地优先 Repository；
- 已冻结 M1–M6 Contract 的兼容调用；
- AI Schema、请求指纹、版本校验与生成审计；
- Closed Beta 必需的错误恢复、可观测性、隐私和数据导出基础；
- 验证用户是否更清楚地得到唯一下一步。

当前明确不做：

- 修改 M1–M6 Frozen 模块；
- 开放或实现 M7；
- 实现第 58 节尚未由 Dashboard 开放的 Kernel Foundation 与学习闭环；
- 新增远端同步；
- 物理拆分微服务；
- 开发 Earth Online 或八岛。

当 Dashboard 开放相应 Milestone 后，第 58 节能力仍必须逐模块遵循 MDS，不得因已写入技术架构而跳过 Knowledge Library、Contract、测试、评审或冻结。

## 60. 延期能力

以下能力不进入当前 Closed Beta，也不作为技术架构 MVP 学习闭环的必要条件：

- Earth Online 页面与完整人生数字镜像；
- 八岛具体功能、游戏经济和社交机制；
- 动态多 Agent 自主调度与自主执行；
- 自动修改稳定 Identity；
- 自动外部世界摄取；
- 长周期因果发现、人生预测和多场景模拟；
- 跨用户关系图谱；
- 远端同步、多租户和微服务拆分；
- 人群模型、联邦学习与数字人生孪生；
- 自动重写长期 Memory；
- 完整 Evolution Stage 分类体系与跨人生领域自动瓶颈诊断；
- 基于健康设备的自动 Attention / Energy 推断和实时自适应难度；
- 多 Challenge 并行优化、游戏经济驱动的挑战强度与跨用户比较；
- AI 自动 Meaning Making、自动 Capability 升级或 Identity Transformation；
- 将五大进化机制实现为五个独立服务、Agent 或新增 Kernel Engine；
- 全人生领域 Model Alignment、自动 Error Target 选择与单一 Evolution Score；
- 自动将 Prediction Error 归因为 Self / World Model Error；
- 自动 Identity Evolution 或“New Self”生成；
- 不可逆外部操作。

## 61. MVP 验收标准

### 61.1 技术架构 MVP

1. Goal → Decision → Action → Outcome → Feedback → Experience 可逐 Entity Version 与 Event 追踪。
2. 单次失败不会直接改变稳定 Identity。
3. Self-report 与 behavior evidence 可以共存并保留不同置信度。
4. Memory Candidate 可以被反证、拒绝、暂停、取代或撤销。
5. Life State 不能在缺少证据与转换策略时改变。
6. 重复 Command 不产生重复人生变化。
7. stale AI 结果与未授权 Context 被拒绝。
8. 来源撤回会触发衍生 Context、Memory 和推断的重新评估。

### 61.2 当前 Closed Beta Preparation

1. 用户能从目标理解稳定进入唯一当前 Action。
2. UI 不直接调用 AI、Repository 或 Kernel Engine。
3. PlanningCoordinator 是规划链路唯一入口。
4. 状态只能由合法 Command/Event 转换。
5. AI Schema 或指纹不匹配不能改变状态。
6. 进程恢复后关键状态不丢失、不重复提交。
7. M1–M6 Frozen 回归全部通过。
8. 用户敏感数据不会被无目的地发送给 AI。

### 61.3 Evolution Dynamics 最小切片

1. Evolution State、Attention / Energy 和进化质量均为可重建 Projection，不存在第二事实权威。
2. Growth Gap 与 Challenge Candidate 能回指 Goal、Context、Evidence、Projection 策略与生成原因。
3. 用户可以理解、拒绝、调整或放弃 Challenge，且这些处置不产生负面 Self / Capability 结论。
4. 资源不足时系统能降级挑战或返回 Unknown，不以伪精确分数驱动行动。
5. Challenge 接受不直接创建已开始 Action；Action 仍需用户承诺和合法 Command。
6. Reality Experiment 能区分完成、Outcome、Feedback、Learning 与 Model Update，不把任务完成等同进化。
7. Meaning Making 保留用户解释权；Self Reconstruction 只能形成受治理 Proposal，稳定 Identity 变化需要 L3 确认。
8. 用户能回答“为什么是这个差距、为什么是这个挑战、为什么适合我现在”，并感到系统帮助其做出更清晰的现实下一步。

### 61.4 Model Alignment Correction 最小切片

1. Prediction Snapshot 能回指当时 Context、Self / World 来源版本、Assumption、Observation Window 与失效条件。
2. Outcome 未到期、未观察、来源不足或不可比较时返回 Pending / Unknown / Incomparable，不伪造误差。
3. Prediction Error 不自动等于 Self Model Error；Strategy、Execution、Environment、Randomness 与 Observation Gap 保持竞争解释。
4. Model Alignment 是可重建 Projection，不接受 Command 写入，也不能成为 Model Update Target。
5. Self 与 World 修正使用不同 target-specific 路径；World Model Projection 只能由合法来源变化后重建。
6. Reality Experiment Candidate 被用户承诺后才形成 Action Command，实验完成不自动形成 Capability、Memory 或 Identity 更新。
7. Evolution Orchestrator 只保存流程 checkpoint，不保存规范人生事实，不绕过 PlanningCoordinator、Human Governance 或 CSE。
8. Model Correction Candidate 包含最小 Target、证据、反证、适用条件、替代解释、影响等级、确认要求和 No-update 选项。
9. Accept 产生目标新版本与 Event；Reject / Defer / Withdraw 保持 Target 不变；所有路径均可恢复且幂等。
10. 接受的新版本实际进入下一轮 Context；否则 Model Alignment Correction Loop 不算闭合。

---

## 第十一部分：十年演进与架构治理

## 62. 十年演进路线

| 阶段 | 技术重点 | 保持不变的核心原则 |
| --- | --- | --- |
| Closed Beta | 本地优先的 M1–M6 导航闭环 | 单一入口、状态机、Contract |
| Learning MVP | Feedback、Experience、Memory Candidate | AI 不直接写状态 |
| Evolution Runtime MVP | Prediction Snapshot、Reality Comparison、Model Alignment 与最小纠偏候选 | Projection 可重建、用户确认、CSE 提交 |
| Earth Online | 数字镜像 Projection 与历史查询 | Projection 非权威 |
| 八岛生态 | 上层能力模块与统一事件接入 | Kernel 不依赖岛屿 |
| Digital Life Model | 外部连接、时序模型、因果假设 | 来源、置信度、权限、版本 |
| AI Life Agent | 主动发现与受控执行 | 用户选择权、最小权限、可撤销 |

长期演进以兼容 Contract 和 Event 为主轴。任何阶段都不能以扩展速度为理由绕过 Kernel 准入、CSE 提交、权限、审计或 MDS。

## 63. 架构不变量

```text
Kernel 独立，不依赖任何上层产品模块。
SwiftUI 是唯一正式产品交付端。
Next.js 只用于测试、预览和 Mock。
PlanningCoordinator 是规划链路唯一编排入口。
Evolution Orchestrator 是 Personal Evolution Loop 唯一 Application 编排入口，并通过稳定 Contract 使用 PlanningCoordinator。
每个规范事实只有一个写入权威。
Entity 保存事实，Engine 计算提案，Projection 提供读模型。
Model Alignment、Evolution State 与 Attention / Energy 始终是可重建 Projection。
Prediction Error 不自动等于 Self / World Model Error。
CSE 是唯一语义提交权威。
Engine 无状态、不持久化、不互调。
UI 不直接依赖 AI 自由文本或持久化实现。
每个 AI 读取都经过 Context、Permission 与 Version。
每个 AI 写入都只是 Proposal，直到合法 Command 被提交。
每次重要变化都可追踪到 Event、Version、Time、Actor、Reason 与 Evidence。
MVP 部署复杂度与长期逻辑架构严格分离。
Dashboard 决定下一步，MDS 决定如何开发。
```

## 64. 架构风险与控制

| 风险 | 后果 | 控制措施 |
| --- | --- | --- |
| Kernel 膨胀 | 业务概念污染底层 | 三问准入门槛与消费者登记 |
| 多个状态权威 | 数据冲突、无法解释 | Kernel Facade、CSE、Service 数据所有权 |
| AI 直接落库 | 错误与幻觉成为事实 | Candidate → Verify → Confirm → Command |
| 过早微服务化 | 交付和运维成本失控 | 逻辑拆分、物理单体、触发条件评审 |
| 本地与远端双写 | 同步冲突与数据丢失 | Repository Port；后续事件化同步 |
| Memory 等于聊天记录 | 长期模型被噪声污染 | Experience/Memory 治理与成熟度 |
| Projection 反向写入 | 第二事实源 | Projection 只读、可删除重建 |
| Prediction Error 被过度归因 | 把随机性、执行偏差或环境变化误判为用户模型错误 | 保留竞争解释、置信度与“不更新模型”合法结论 |
| Evolution Orchestrator 膨胀 | 形成第二业务权威或超级服务 | 仅保存流程状态；领域判断委托 Kernel/Service；规划通过 PlanningCoordinator |
| Model Alignment 被物化为事实 | Projection 成为第二用户模型 | 只读、可失效、可重建；任何修正必须生成 Candidate 并经 CSE |
| 长期数据侵入隐私 | 用户信任与合规风险 | 目的限制、敏感域、加密与撤回传播 |
| 架构文档越权 | 绕过 Dashboard/MDS | 明确非授权状态与执行入口 |

## 65. 架构决策摘要

| Decision | 结论 |
| --- | --- |
| 系统形态 | 演进式模块化单体，按触发条件拆服务 |
| Kernel | 独立领域内核，不承载业务表现 |
| 状态权威 | CSE 单一语义提交 |
| 正式前端 | SwiftUI |
| TypeScript Core | 协议、JSON Schema 与状态机权威 |
| Next.js | 测试、预览、Mock |
| MVP 数据 | SwiftData、本地优先、Repository 隔离 |
| 长期数据 | 规范实体 + Event Ledger + Projection |
| API | Command / Query / Async Job / Event |
| AI | Context + Reasoning + Prediction + Router + Verification + Audit |
| Memory | 规范长期知识，与检索索引分离 |
| Evolution Dynamics | Application + Projection；阶段、差距、挑战与资源调度不形成第二事实层 |
| Human Evolution Algorithm | 五机制操作协议，不是新 Kernel Engine、AI Agent 或微服务集合 |
| Personal Evolution Runtime | 跨五层的运行协议，不是第六技术层；由 Evolution Orchestrator 编排 |
| Model Alignment | 可重建 Projection；Prediction Error 不自动等于 Model Error |
| Reality Experiment | Application Candidate；用户承诺后复用 Kernel Action / Outcome / Feedback |
| Model Correction | 选择最小 Self / Belief / World Source / Memory Target，经 Human Governance 与 CSE |
| 当前范围 | Closed Beta Preparation，仅 M1–M6 |
| 长期扩展 | Earth Online、八岛、Agent 均为 Kernel 上层消费者 |

### 65.1 Architecture Decision Records

以下 ADR 记录本规范已作出的系统级技术选择。ADR 冻结“为什么和边界”，不冻结具体库版本、物理字段或供应商。

#### ADR-001：Modular Monolith + Domain Kernel

- **Status：** Accepted。
- **Context：** 第一阶段需要快速验证单用户闭环，同时长期必须支持多个产品模块和未来服务拆分。
- **Decision：** 逻辑上从第一天区分 Product、Application、Kernel、AI、Infrastructure 与业务 Domain；物理上先以模块化单体部署。
- **Why：** 单体事务和调试成本低，能保护 CSE 单一权威；稳定 Contract 与 Port 又为未来拆分保留边界。
- **Rejected Alternative：** 微服务优先会提前引入分布式事务、网络故障、运维和多状态权威；无模块普通单体会使 Kernel 被页面与业务逻辑污染。
- **Consequence：** 模块依赖必须被架构测试约束；只有第 19 节触发条件成立才允许拆服务。

#### ADR-002：TypeScript RMP Core + Swift Adapter

- **Status：** Accepted for current architecture。
- **Context：** SwiftUI 是正式交付端，但仓库已明确 TypeScript RMP Core 是协议、JSON Schema 与状态机权威，Next.js 只用于测试/预览/Mock。
- **Decision：** 保持 TypeScript Core 为跨运行时 Contract 和状态机权威；SwiftUI 通过 Swift Adapter、生成/镜像类型和共享 fixtures 消费同一语义。
- **Why：** 避免 Swift 与 TypeScript 各维护一套状态机，复用现有冻结 Contract、验证和 Golden Dataset，并保持测试端不成为第二产品。
- **Rejected Alternative：** 当前直接改为 Swift-only Domain Core 会复制或迁移既有权威并增加语义漂移；让 Next.js 成为后端权威则违反运行时所有权。
- **Consequence：** Swift 与 TypeScript 必须通过相同有效/无效 fixtures 做一致性验证；若未来评估 Swift Native Domain Core，前提是存在单一生成源、完整迁移证据且不会形成双权威。

#### ADR-003：Local-first Persistence

- **Status：** Accepted。
- **Context：** 人生数据高敏感，Closed Beta 需要离线可用、低延迟、低运维复杂度，远端身份与同步冲突规则尚未冻结。
- **Decision：** 当前规范事实以本地受保护 Repository 为第一运行权威，远端同步延后；长期通过 Sync Port 传输 Version / Event 与冲突信息。
- **Why：** 减少隐私暴露与网络依赖，允许快速恢复和导出，同时避免在同步语义未明确前产生双写。
- **Rejected Alternative：** Cloud-first 会过早引入账号、合规、网络和合并复杂度；永久 local-only 无法支持跨设备与远端 AI/备份演进。
- **Consequence：** 必须设计可迁移 ID、版本、Event 和 Repository Port；Local-first 不等于备份、加密和删除治理可以延期。

#### ADR-004：Hexagonal Port / Adapter + Repository

- **Status：** Accepted。
- **Context：** Kernel 必须独立于 SwiftUI、SwiftData、HTTP、AI Provider 和未来云存储。
- **Decision：** Domain / Application 定义 Port，Infrastructure 提供 Adapter；所有数据访问经 Repository，所有外部能力经 Connector / Gateway Port。
- **Why：** 使 Kernel 可在内存、本地与未来远端环境中以同一 Contract 验证，并阻止存储和 Provider 反向塑造领域规则。
- **Rejected Alternative：** UI/Service 直接访问数据库或 SDK 会泄漏物理模型、分散事务边界并制造绕过入口。
- **Consequence：** Adapter 可以替换但 Contract 不随意变化；跨 Adapter 一致性必须由集成测试证明。

#### ADR-005：Versioned State + Immutable Event Ledger

- **Status：** Accepted。
- **Context：** 系统既需要高效读取当前人生状态，也需要解释十年内每次变化、撤回和更正。
- **Decision：** 当前规范版本用于读取，不可变 Kernel Event 用于历史解释与传播；二者由 CSE 在同一语义提交中闭环。
- **Why：** 避免每次读取都重放全部事件，也避免普通 CRUD 覆盖后只剩无法验证的审计日志。
- **Rejected Alternative：** 纯 Event Sourcing 增加重放和迁移成本；CRUD + Audit 无法保证历史语义与当前状态一致。
- **Consequence：** Event 不是第二状态权威；Version 与 Event 必须可互相追踪，Projection 可从规范源重建。

#### ADR-006：Provider-neutral AI Gateway

- **Status：** Accepted。
- **Context：** AI 模型、价格、能力、区域和安全策略会持续变化，但 Kernel 权威与用户数据边界必须稳定。
- **Decision：** 所有 Provider 调用通过 AI Gateway Port；Context、Reasoning/Prediction、Verification 与 Gateway 职责分离。
- **Why：** 隔离凭据和 Provider SDK，统一超时、审计、成本、降级与路由，同时阻止模型输出直接进入 Kernel。
- **Rejected Alternative：** Product、Engine 或页面直接调用 Provider 会造成凭据扩散、不可审计路由和 AI 直接写事实的风险。
- **Consequence：** 新 Provider 只能新增 Adapter；Gateway 输出仍需 Verification，Provider 替换不得改变 Domain Contract。

#### ADR-007：Evolution State 与 Attention / Energy 采用 Projection

- **Status：** Accepted。
- **Context：** 系统需要判断当前阶段、瓶颈和可投入资源，但这些判断会随目的、时间、证据与策略变化。
- **Decision：** Evolution State 与 Attention / Energy Resource 都作为用途专属、带来源版本的可重建 Projection，不创建 Kernel Entity。
- **Why：** 它们类似条件化预测而不是人生事实；Projection 可以表达 Unknown、Conflict、时效和策略变化而不污染 Self / Life State。
- **Rejected Alternative：** 把阶段或注意力写成 Entity 会固化暂时判断并形成新的用户画像；只放在 UI 则无法被 Challenge、Action 和 AI 一致复用。
- **Consequence：** Projection 必须可解释、可失效和重建，任何消费者不得反向写入规范模型。

#### ADR-008：Growth Challenge 是 Application Candidate

- **Status：** Accepted。
- **Context：** RMP 需要从成长差距生成现实实验，而不是从 Goal 直接生成待办任务。
- **Decision：** Growth Gap、Challenge Candidate 与 Recommendation 生命周期由 Application / Growth Challenge Service 管理；用户选择后才转换为 Action Candidate，最终经 Action Command 进入 Kernel。
- **Why：** Challenge 是建议和实验设计，不是已经发生的人生事实；保留 Application 边界可以支持拒绝、调整、过期和资源适配。
- **Rejected Alternative：** 将 Challenge 建模为 Kernel Entity 会扩大 Kernel 并把建议当事实；直接生成 Action 会绕过用户承诺和差距解释。
- **Consequence：** Challenge 完成不等于能力增长，Outcome、Feedback、Experience 和 Model Update 必须分别治理。

#### ADR-009：Human Evolution Algorithm 是受治理操作协议

- **Status：** Accepted。
- **Context：** Perception、Meaning Making、Experiment、Learning Compression、Self Reconstruction 描述一次经历如何进入未来选择，但跨越多个现有 Domain 与 Use Case。
- **Decision：** 五机制作为跨 Use Case 的操作顺序、输入输出与不变量，不新增一个 Autonomous Evolution Engine，也不为五步分别创建 Kernel Engine、Agent 或服务。
- **Why：** 复用既有 Reality、Personal Model、Deliberation、Evolution 四平面与六个 Kernel Engine，能保持单一权威并避免抽象重复。
- **Rejected Alternative：** 单一“进化 Engine”会集中巨大权力并绕过 Meaning / Identity 主权；五套独立服务会造成状态复制和过度工程。
- **Consequence：** 每一步允许 Unknown、Conflict、No Change、Reject、Defer 与用户退出；Meaning 和稳定 Self 更新始终经过原有 Command / CSE 治理。

#### ADR-010：Evolution Dynamics MVP 只验证一个正确下一步

- **Status：** Accepted。
- **Context：** 长期架构可支持复杂阶段、资源和学习模型，但第一版的产品风险是架构领先于用户价值。
- **Decision：** 首个获准切片只围绕一个 Goal、一个可解释 Gap、一个 Primary Challenge、一个轻量 Resource Projection 和一次 Reality Experiment。
- **Why：** 用户首先需要感受到“系统理解我并帮助我做出正确下一步”，而不是理解 Personal Evolution OS 的全部抽象。
- **Rejected Alternative：** 首版实现完整阶段体系、健康数据、自动难度、多挑战或自动 Identity 更新会放大验证成本与伤害风险。
- **Consequence：** 产品指标围绕解释清晰度、用户选择质量、现实反馈和下一轮意愿，不围绕功能数量、模型更新数或 AI 对话长度。

#### ADR-011：Personal Evolution Runtime 不成为第六技术层

- **Status：** Accepted。
- **Context：** 冻结 Runtime v2.0 定义了完整个人进化运行协议，但现有 Technical Architecture 已有 Product、Application、Kernel、AI、Infrastructure 五层。
- **Decision：** Runtime 作为跨层操作协议，由 Application Orchestrator、Projection、既有 Kernel Engine、Human Governance 和 CSE 共同承载，不创建第六技术层或独立部署单元。
- **Why：** Runtime 描述运行顺序而非新的状态所有者；新增顶层会重复 Application 与 Kernel 责任并制造第二权威。
- **Rejected Alternative：** 独立 Evolution Layer / Human Evolution Kernel 会复制状态、Engine 和提交路径。
- **Consequence：** 所有 Runtime 能力必须能映射回既有五层和唯一事实权威。

#### ADR-012：Model Alignment 采用 Projection

- **Status：** Accepted。
- **Context：** 系统需要跨 Prediction、Outcome、Feedback 和 Model Claim 显示尚未解决的差异，但误差归因会随目的、时间、证据与竞争解释变化。
- **Decision：** Model Alignment 建模为 purpose-specific、version-bound、可失效和重建的 Projection。
- **Why：** 它不是独立人生事实，也不能替代规范 Feedback 或 Model Update Proposal。
- **Rejected Alternative：** Model Error Entity 或全局误差分数会固化推断，并把 Projection 变成新的用户画像。
- **Consequence：** Projection 不能接受 Command、成为 Model Update Target、跨用户排名或反向修改源对象。

#### ADR-013：Evolution Orchestrator 是唯一进化流程编排入口

- **Status：** Accepted。
- **Context：** Prediction、Experiment、Feedback、Learning、Governance 与 Context Rebuild 跨多个 Use Case，需要可恢复编排，但不能由 Event Handler、AI Agent 或多个 Coordinator 分散控制。
- **Decision：** 将 v1.0 Evolution Dynamics Coordinator 统一升级为 Evolution Orchestrator；它只拥有 Process State，并通过稳定 Contract 使用 PlanningCoordinator、Application Service、Kernel Facade 和 Projection Service。
- **Why：** 单一入口可以保持 checkpoint、correlation、幂等与权限一致，同时避免复制规划状态机或 CSE。
- **Rejected Alternative：** 多 Agent 自由编排或 Event Consumer 直接级联更新会绕过用户选择和合法提交。
- **Consequence：** Orchestrator 不保存规范事实、不自动接受候选，也不能发布“用户已进化”事件。

#### ADR-014：Prediction–Reality–Correction 使用四类语义 Contract

- **Status：** Accepted。
- **Context：** 如果 Prediction、现实比较、实验和模型修正之间缺少稳定语义，AI、Application 与 Kernel 会对同一差异作出不一致解释。
- **Decision：** 冻结 Prediction Snapshot、Reality Comparison、Model Correction Candidate、Reality Experiment Candidate 四类架构级 Contract 边界。
- **Why：** Contract 能固定来源版本、观察窗口、失效条件、证据、反证、权限和 No-update，同时不提前定义 API 或数据库字段。
- **Rejected Alternative：** 只保存自由文本解释无法验证 freshness、target、authority 或闭环；直接设计 API 会越过当前阶段。
- **Consequence：** 未来实现必须先按 MDS 建立 Knowledge Library 与 Contract，再进入 Engine 或 Runtime。

#### ADR-015：Self 与 World Model Correction 使用不同 Target 路径

- **Status：** Accepted。
- **Context：** 相同 Prediction Error 可能来自 Self Claim、World Belief、World Observation、Strategy、Execution、Environment 或 Randomness。
- **Decision：** Application 必须先保留竞争解释，再选择一个合法最小 Target；World Model Projection 永不直接更新，Self / Identity 更新保持证据门槛和 L3 用户确认。
- **Why：** 把所有差异归因于用户会造成身份伤害，把所有世界变化写入 Projection 会形成第二事实权威。
- **Rejected Alternative：** 统一 `UpdateModel` 或自动 Error Target 选择会模糊权威、证据和撤销路径。
- **Consequence：** No-update、Further Experiment 和 Unknown 是一等结果；每次接受只改变一个主要 Aggregate。

## 66. 技术架构验收标准

本次书面审查必须确认本文档同时满足以下条件：

1. Kernel 可独立理解和验证，不依赖 UI、数据库、AI Provider 或具体产品模块。
2. UI 只能通过 Application Contract 提交 Intent 与读取 ViewState，不能直接访问 Kernel Engine、Repository 或 Database。
3. AI 只能产生可验证的 Recommendation、Candidate 或 Proposal，不能直接改变规范事实。
4. 所有规范变化都由合法 Command 发起，经 CSE 提交新 Entity Version 与对应 Event；拒绝不产生部分变化。
5. 数据访问全部经 Repository Port，物理存储细节不泄漏至 UI、Application Use Case、Kernel Engine 或 AI Capability。
6. Product、Application、Kernel、AI 与 Infrastructure 的权限、输入、输出、依赖方向和禁止越界行为明确。
7. Action、Decision、Feedback 与 Model Update 四条数据流可从 Intent 追溯到 Entity Version、Event、Projection 与下一轮 Context。
8. Closed Beta 本地优先边界与长期逻辑架构分离，未来云同步、Earth Online、八岛和 Agent 扩展不需改变 Kernel 基本权威规则。
9. 文档不越界定义数据库字段、API 具体参数、UI、Prompt、AI 模型或业务代码。
10. 任何未来实现仍从 Dashboard 的 `Allowed Next Step` 开始，且不能绕过 MDS、已冻结 Contract 和测试门禁。
11. Reality、Personal Model、Deliberation、Evolution 四个 Kernel Domain 的对象所有权、输入、输出与跨 Domain 写入规则明确。
12. 端到端 Data Flow 明确区分 Intent、Context、Provider Response、Candidate / Proposal、Command、Entity Version、Event 与 Projection 的权威等级。
13. Deployment Architecture 同时覆盖 iPhone Local-first、未来 Sync / Cloud 与外部 AI Service，并保持相同逻辑依赖和单一事实权威。
14. AI Gateway 是 Provider 的唯一技术出口，且不拥有 Context 扩张、领域推理、结果验证或 Kernel 写入权。
15. Event Governance 明确 Kernel Event 分类、产生权、原子性、不可变、顺序、投递、消费、版本、失败、重放、隐私与追踪规则。
16. 关键技术选择具备可追溯 ADR，记录 Context、Decision、Why、Rejected Alternative 与 Consequence。
17. Personal Evolution Dynamics 明确位于 Application + Projection，不新增 Kernel Plane、规范 Entity 或第二事实权威。
18. Evolution State Projection、Growth Challenge Service 与 Attention / Energy Resource Projection 的输入、输出、失效、禁止项和用户选择边界完整。
19. Human Evolution Algorithm 的 Perception、Meaning Making、Experiment、Learning Compression、Self Reconstruction 五机制均映射到现有 Domain、Use Case、Engine 与 CSE。
20. Meaning Making 不替用户确认意义，Self Reconstruction 不自动修改 Capability、Belief、Identity 或 Meaning；稳定 Self / Identity 变化保持 L3 用户确认。
21. Evolution Dynamics MVP 被限制为一个 Goal、一个 Primary Gap、一个 Primary Challenge、轻量 Resource Projection 和一次 Reality Experiment，不提前实现完整动力学平台。
22. Personal Evolution Runtime Architecture v2.0 被映射为跨五层运行协议，不新增第六技术层、Human Evolution Kernel 或部署权威。
23. Evolution Orchestrator 是 Personal Evolution Loop 唯一 Application 编排入口，只拥有可恢复 Process State，并通过稳定 Contract 使用 PlanningCoordinator。
24. Model Alignment Projection 的输入、输出、来源版本、失效、重建和禁止项明确，且不能成为 Entity、Feedback 副本或 Model Update Target。
25. Prediction Error 明确区分 Observation Gap、Strategy Mismatch、Execution Variance、Environment Change、Randomness、Self / World Model Misalignment 与 Causal Misattribution。
26. Prediction Snapshot、Reality Comparison、Model Correction Candidate、Reality Experiment Candidate 四类语义 Contract 完整，但不越界定义 API 参数、Schema 或数据库字段。
27. Self 与 World Model Correction 选择不同的合法最小 Target；World Model Projection 只在规范来源变化后重建。
28. Prediction–Reality–Correction Flow 覆盖 User Choice、Action / Outcome、Feedback、Alignment、Learning、Governance、CSE 与 Next Context，并允许 Unknown、Inconclusive 与 No-update。
29. Model Alignment Correction MVP 被限制为一个 Goal、一个 Prediction、一个 Experiment、一次 Reality Feedback 和一个 Correction Candidate / No-update，不自动实现 Capability 或 Identity Evolution。

## 67. v1.1 冻结与继任边界

Technical Architecture v1.1 以 `docs/RMP-Life-OS-Technical-Architecture-Specification-v1.0.md` 的完整内容为基线，承接已冻结的 Personal Evolution Runtime Architecture v2.0，对 Personal Evolution OS 的运行时技术映射进行最小、可审查升级。

继任关系：

- v1.0 文件继续保留，不被本规范修改或删除；
- v1.1 继承 v1.0 的五层架构、Kernel 边界、Deployment、AI Gateway、Event Governance、Data Flow、MVP 和 ADR-001 至 ADR-010；
- v1.1 新增 Model Alignment Correction Runtime 映射，但不改变 Kernel Specification v2.0 或 Kernel Detailed Design v1.1；
- v1.1 已完成 Architecture Review、用户确认和 Freeze Record，正式继任 v1.0 的 Technical Architecture Authority。

本次 v1.1 新增并冻结：

- Personal Evolution Runtime Architecture v2.0 的正式上游关系；
- Evolution Orchestrator 作为 Personal Evolution Loop 唯一 Application 编排入口；
- Model Alignment Projection；
- Prediction Error 的九类候选来源与路由；
- Prediction Snapshot、Reality Comparison、Model Correction Candidate、Reality Experiment Candidate 四类语义 Contract；
- Self 与 World Model Correction 的不同最小 Target 路径；
- Prediction–Reality–Correction Data Flow；
- Process State、checkpoint、retry、幂等、过期、来源撤回与恢复规则；
- Model Alignment Correction MVP 与十项验收；
- ADR-011 至 ADR-015；
- 技术架构总验收标准扩展至 29 项。

本规范仍不定义或授权：

- 代码；
- 数据库字段或物理存储产品；
- API 端点和具体参数；
- JSON Schema 细节；
- UI 设计；
- Prompt；
- AI 模型、云服务或供应商选择；
- 远端同步协议实现；
- Evolution Orchestrator、Model Alignment、Gap、Challenge、Feedback Learning 或 Identity Evolution 的开发；
- 任何尚未由 Dashboard 开放的模块。

任何未来实现仍必须从当时的 `docs/MilestoneDashboard.md` 开始，并完整遵循 MDS：

```text
Knowledge Library
→ Contract
→ Engine / Runtime
→ Unit Test
→ Integration Test
→ Architecture Review
→ Freeze
```

当前冻结结论：

- 本文件状态是 `FROZEN / CANONICAL TECHNICAL ARCHITECTURE`；
- Personal Evolution Runtime 不新增 Kernel Entity、Kernel Plane、第六技术 Layer、第二 CSE 或第二事实权威；
- Model Alignment、Evolution State 与 Attention / Energy 都是可重建 Projection；
- Database Design、API Design、M7 与 Implementation Gate 保持关闭；
- 本次修订不解冻 M1–M6，也不改变 Dashboard 的 `Allowed Next Step`；
- 未来修改必须通过 Architecture Exception、更新后的 Architecture Review、用户确认、Freeze Record 与专项回归，不得静默改变冻结边界。
