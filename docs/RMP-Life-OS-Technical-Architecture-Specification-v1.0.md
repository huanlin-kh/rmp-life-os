# RMP Life OS Technical Architecture Specification v1.0

中文名：RMP Life OS 技术架构规范 v1.0

Status: Draft for Written Review

Date: 2026-07-16

Document Type: System-level technical architecture specification

Source Product Architecture: `docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md`

Scope: Frontend, Backend, Kernel, Database, API, AI, Infrastructure, and MVP technical boundaries

Implementation Status: Architecture only; this document does not authorize implementation

---

## 0. 文档定位与权威关系

### 0.1 文档目的

本文档承接《RMP Life OS Personal Intelligence OS Product Architecture v2.0》，定义可长期演进、可治理、可验证的系统级技术架构，回答以下问题：

- 产品五层架构如何映射为技术分层；
- Kernel、业务服务、AI 服务和基础设施的边界在哪里；
- SwiftUI 前端如何通过唯一应用入口调用系统能力；
- 核心人生数据如何保存、演进、审计和保护；
- API、事件和异步 AI 任务如何协作；
- Closed Beta、后续 MVP 闭环和十年架构如何严格分离。

本文档定义边界、依赖方向、技术原则和演进条件，不定义 UI、数据库字段、具体接口路径、Prompt 文本或业务代码。

### 0.2 权威层级

本规范是产品架构与各专项工程规范之间的系统级桥梁，其权威关系如下：

```text
产品愿景与产品架构
→ 本技术架构规范
→ Kernel / Planning / Data / AI 等专项设计
→ MDS Knowledge Library 与 Contract
→ 实现与测试
```

- `docs/MilestoneDashboard.md` 是项目唯一执行入口，决定当前允许的下一步。
- `docs/RMP-Module-Development-Standard.md` 是任何未来模块开发的强制流程。
- `docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md` 是本规范当前的产品架构上游权威。
- 本规范定义系统级技术边界，不取代 Dashboard 或 MDS。
- `docs/superpowers/specs/2026-07-16-rmp-life-os-kernel-v3-design.md` 继续负责 Kernel 内部详细设计；本规范不复制或替代它。
- `docs/planning-system-spec.md` 与 `docs/data-schema.md` 继续负责规划协议和规划数据细节；本规范只规定其系统归属与集成边界。
- 发生冲突时，执行顺序是：Dashboard → MDS → 已冻结 Contract → 本规范 → 专项草案。

### 0.3 当前治理边界

截至 2026-07-16：

- M1–M6 已冻结；
- 当前 `Allowed Next Step` 是 Closed Beta Preparation；
- M7 未开放；
- 本文档不得被解释为修改 M1–M6、开放 M7、实现 Kernel v3 或启动新业务模块的授权。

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

## 2. 架构风格决策

### 2.1 采用：演进式模块化单体 + Hexagonal Architecture

核心特征：

- Domain 与 Application 不依赖 UI、数据库、模型供应商和网络协议；
- 外部系统通过 Port/Adapter 接入；
- 每个逻辑 Service 有独立职责和数据所有权；
- MVP 可以同进程部署；
- 达到明确拆分条件后，逻辑 Service 才独立部署。

### 2.2 不采用：微服务优先

第一阶段不以微服务为默认部署单位，因为它会过早引入分布式事务、网络故障、事件一致性、服务发现、可观测性和运维成本，并增加多个状态权威的风险。

### 2.3 不采用：纯本地永久架构

Closed Beta 本地优先，但长期不能假设所有能力永久在单设备运行。外部世界数据、跨设备协作、计算密集型 AI、Agent 调度与恢复能力需要预留服务端边界。

## 3. 技术总体架构图

```mermaid
flowchart TB
    subgraph FE["Frontend / Delivery"]
        IOS["SwiftUI App<br/>唯一正式产品交付端"]
        NEXT["Next.js Harness<br/>测试 / 预览 / Mock"]
    end

    subgraph APP["Application Layer"]
        API["Application API / BFF"]
        COORD["Application Coordinators<br/>用例唯一编排入口"]
    end

    subgraph BIZ["Business Services"]
        USER["User Service"]
        PLAN["Goal & Planning Service"]
        ACTION["Action Service"]
        LEARN["Learning Service"]
        WORLD["World Service"]
        PROJ["Projection Service"]
        NOTIFY["Notification Service"]
        SYNC["Sync Service<br/>长期"]
    end

    subgraph KERNEL["Independent Life OS Kernel"]
        KF["Kernel Facade<br/>唯一 Command / Query 入口"]
        ENTITY["Canonical Life Entities"]
        ENGINE["Stateless Engines"]
        CSE["CSE<br/>唯一语义提交权威"]
        GOV["Event / Time / Version / Confidence<br/>Permission / Audit"]
    end

    subgraph AI["AI Layer"]
        CONTEXT["Context Engine"]
        REASON["Reasoning / Planning Capabilities"]
        ROUTER["Agent Router"]
        VERIFY["Response Verification"]
        AIAUDIT["Generation Audit"]
    end

    subgraph DATA["Database / Data Layer"]
        LOCAL["SwiftData / Local Repositories<br/>MVP"]
        CANON["Canonical Stores<br/>长期服务端"]
        LEDGER["Event Ledger / Outbox"]
        OBJECT["Encrypted Object Storage"]
        INDEX["Search / Vector Index<br/>可重建"]
    end

    subgraph INFRA["Infrastructure"]
        IAM["Identity & Access"]
        OBS["Observability"]
        QUEUE["Queue / Event Bus"]
        CRYPTO["Secrets / Encryption"]
        CONNECT["External Connectors"]
    end

    IOS --> API
    NEXT -. "仅测试调用" .-> API
    API --> COORD
    COORD --> BIZ
    BIZ --> KF
    KF --> ENGINE
    ENGINE --> CSE
    CSE --> ENTITY
    CSE --> GOV

    BIZ --> CONTEXT
    CONTEXT --> KF
    CONTEXT --> REASON
    REASON --> ROUTER
    ROUTER --> VERIFY
    VERIFY -. "候选 / 建议" .-> COORD
    VERIFY --> AIAUDIT

    KERNEL --> DATA
    BIZ --> DATA
    AI --> DATA
    INFRA --> APP
    INFRA --> AI
    INFRA --> DATA
```

## 4. 强制依赖方向

允许的依赖方向：

```text
Delivery
→ Application
→ Business Services
→ Kernel Facade / Business Contracts
→ Domain
```

Infrastructure 通过 Adapter 实现 Domain 或 Application 定义的 Port。Domain 不得反向依赖 Infrastructure。

禁止：

- Kernel 依赖页面、Earth Online、八岛或具体 Agent；
- View 直接调用 AI Provider、Repository 或 Kernel Engine；
- AI 直接写规范数据；
- Engine 互相调用或自行持久化；
- 业务服务跨边界直接读写他方数据库；
- Next.js 成为第二产品入口；
- Projection 被当作规范事实反向写回。

## 5. 产品架构到技术架构的映射

| 产品架构 | 技术归属 | 核心输出 |
| --- | --- | --- |
| Life OS Core Layer | Kernel | 规范人生实体、状态转换、事件与治理 |
| Life Intelligence Layer | AI Layer + Kernel Context | 结构化分析、预测、候选和路由计划 |
| Life Navigation Layer | Goal & Planning Service + Action Service | 当前路径、当前关卡、关键步骤与今日行动 |
| Life Growth Layer | 上层业务模块 + Projection Service | 八岛能力与表现，不进入 Kernel |
| Life Evolution Layer | Kernel Learning + AI Layer | Feedback、Experience、Memory、Model Update |

---

## 第二部分：系统模块边界

## 6. Kernel 边界

### 6.1 Kernel 的定义

Kernel 是完成和解释人生运行闭环所需的最小共享语义底座。它不是所有重要概念的集合，也不是通用业务代码仓库。

### 6.2 Kernel 准入门槛

任何候选根实体必须同时满足：

1. 无法合理保留在普通业务模块；
2. 至少被三个独立核心系统消费；
3. 删除后会破坏核心人生闭环或使其无法被解释。

不满足任意一项时，实体必须留在业务模块、Value Object 或可重建 Projection 中。

### 6.3 Kernel 包含

- Identity；
- Meaning；
- Life State；
- World Observation；
- Goal；
- Decision；
- Action；
- Feedback；
- Reflection；
- Experience；
- Memory；
- Model Update Proposal；
- Life Context Snapshot；
- Kernel Event、Confidence、Causal Link；
- Permission、Version、Audit 与时间语义；
- Kernel Facade、CSE、合法状态转换；
- 无状态领域 Engine 与可重建 Kernel Projection。

### 6.4 Kernel 不包含

- UI、导航、页面状态和展示文案；
- 岛屿、关卡视觉、奖励、徽章、货币、宠物与装饰；
- 具体 Agent 名称、Prompt 或模型供应商；
- HTTP、SwiftData、PostgreSQL、队列或对象存储实现；
- Roadmap 的产品生成体验；
- 通知投递、订阅计费、运营实验；
- Earth Online 或八岛专属数据模型。

## 7. Kernel 内部角色

| 角色 | 责任 | 是否拥有规范事实 |
| --- | --- | --- |
| Entity | 描述存在或已发生的事实 | 是 |
| Engine | 计算可能的变化 | 否 |
| Projection | 构建用途专属读模型 | 否，可重建 |
| CSE | 验证并提交合法语义变化 | 是，唯一提交权威 |
| Infrastructure Contract | 规定事件、版本、权限和审计能力 | 只拥有治理事实 |

Engine 必须保持无状态，只能返回 Contract 允许的 Proposal、Patch、拟议事件和结构化解释。Engine 不得保存状态、修改 `ConversationState`、修改 `currentStep`、追加已提交事件或调用其他 Engine。

## 8. 业务服务边界

| Service | 主要职责 | 数据所有权 | 明确禁止 |
| --- | --- | --- | --- |
| User Service | 账户、设备、偏好、同意、会话 | 用户账户与产品偏好 | 把账户资料当作 Kernel Identity 权威 |
| Goal & Planning Service | 目标用例与渐进式规划 | Roadmap、Stage、Quest、Milestone、Step 业务聚合 | 复制 Kernel Goal；首次生成全部未来细节 |
| Action Service | 今日行动、执行会话、完成证据、M6 兼容 | 执行会话与模块行为 | 直接更新 Experience、Memory 或 Life State |
| Learning Service | 反馈、复盘和经验沉淀用例 | 业务流程状态 | 绕过 Kernel 提交规范学习事实 |
| World Service | 外部信息接入、暂存、来源和相关性流程 | Staging 与 Connector 状态 | Connector 直接写 Kernel World Observation |
| Projection Service | 为产品界面构建读模型 | 可重建 Projection | 成为事实权威或接受领域写入 |
| Notification Service | 本地/远端提醒和投递策略 | 通知计划与投递结果 | 决定 Goal、Action 或 Life State |
| Sync Service | 跨设备传输、冲突携带和恢复 | 同步元数据 | 自行裁决语义冲突 |

Earth Online 与八岛未来作为业务模块接入 Projection、Application API 与 Kernel Contract；它们不能向 Kernel 注入自身命名、状态或奖励逻辑。

## 9. AI 服务边界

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

## 10. 前端定位

### 10.1 SwiftUI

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

### 10.2 Next.js

Next.js 仅用于：

- 协议测试；
- 预览与 Mock；
- 管理测试数据；
- 开发期观测与调试工具。

Next.js 不得拥有第二套用户生命周期、规划状态机或生产数据权威。

## 11. 前端分层

```text
SwiftUI View
→ Presentation Model / ViewModel
→ Application Client
→ Application API
→ Coordinator
```

### 11.1 View

View 只接受 ViewState 并发送 Intent。显示状态必须来自结构化字段，不得解析 AI 自由文本决定路由、按钮权限或完成状态。

### 11.2 Presentation Model

Presentation Model 负责界面需要的加载、错误和临时交互状态，但不得复制领域状态机。服务端或 Core 返回的状态与权限才是业务权威。

### 11.3 Application Client

Application Client 负责：

- DTO 编解码；
- 身份凭证附加；
- correlation ID 与幂等键；
- 网络与本地 Adapter 切换；
- 超时、重试与取消；
- API 版本兼容。

## 12. 页面调用后端的标准路径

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

## 13. 前端一致性与离线原则

- Closed Beta 本地优先，Application API 可以由进程内 Adapter 实现；调用契约不因本地运行而被省略。
- UI 可乐观更新纯展示状态，不得乐观确认高风险领域状态。
- 冲突必须显示为可恢复状态，不做静默覆盖。
- 页面离开、进程终止和设备重启后，异步 AI Job 与关键 Command 必须能恢复或明确终止。
- 客户端缓存是性能设施，不是事实权威。

---

## 第四部分：后端架构

## 14. 后端的两种含义

在本规范中，“Backend”表示 Application、Business Service、Kernel Adapter 与 Infrastructure 能力的逻辑集合，不等于第一版必须存在远端服务器。

- MVP：逻辑后端可运行在客户端进程内，并由本地 Repository 支撑。
- 长期：相同 Contract 可由远端部署实现，并按需拆分服务。

## 15. Application Layer

Application Layer 负责：

- 身份、权限与请求上下文；
- 用例级 Command / Query；
- Coordinator 编排；
- 事务边界选择；
- 异步 Job 生命周期；
- DTO 与领域 Contract 的映射；
- 统一错误与审计上下文。

Application Layer 不包含可复用领域知识，不直接修改规范实体。

## 16. 唯一编排入口

PlanningCoordinator 是规划链路唯一编排入口。其他复杂用例也必须拥有明确、唯一的 Coordinator 或 Application Handler。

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

## 17. 服务间协作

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

## 18. 物理拆分触发条件

只有满足至少一项并经过架构评审时，逻辑 Service 才考虑独立部署：

- 独立扩缩容需求显著；
- 需要隔离高风险或高敏感数据；
- 故障隔离收益超过分布式成本；
- 独立团队需要自治发布；
- 计算负载或技术运行时明显不同；
- 合规要求强制分离。

“未来可能很大”不是拆分理由。

---

## 第五部分：Kernel 技术实现方式

## 19. Kernel 总体实现模型

Kernel 采用：

```text
Versioned Canonical Entity
+ Immutable Event Ledger
+ Stateless Engine
+ CSE Semantic Commit
+ Rebuildable Projection
```

当前快照用于高效读取；不可变事件用于解释变化原因；Engine 计算提案；CSE 负责合法提交；Projection 为不同消费者提供读模型。

## 20. Identity

Identity 表示相对稳定的“我是谁”，包括基本身份、人生角色、价值观、长期偏好、稳定能力和长期倾向。

实现原则：

- 稳定不等于不可变，但需要更高证据和确认阈值；
- 单次失败或短期表现不得直接改变稳定 Identity；
- AI 只能提出 Model Update Proposal；
- 更新产生新版本，保留来源、反证和历史。

## 21. Life State

Life State 表示“我现在怎么样”，覆盖职业、财富、健康、关系、学习、精力、情绪和当前能力表现。

实现原则：

- 使用有效时间和记录时间表达变化；
- 每次变化必须带证据、置信度与转换策略；
- 动态、低风险变化可以由版本化策略自动接受；
- 稳定或高风险影响必须由用户确认；
- Life State 与 Identity 严格分离。

## 22. Goal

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

## 23. Action

Action 是最小可承诺、可跟踪的执行单元。

实现原则：

- Kernel 保存规范 Action 引用与生命周期；
- 计时、专注模式、竞技、奖励和视觉表现属于 Action Service 或上层模块；
- 完成需要证据；
- Action 完成只产生后续 Feedback 流程，不直接修改 Experience、Memory 或 Identity；
- Kernel v3 通过兼容 Adapter 读取 M6 Action，不制造第二权威。

## 24. Experience

Experience 把 Situation、Behavior、Outcome 和 Reflection 组合成可复用的经历记录。

实现原则：

- 原始事件、用户解释和 AI 推断分离；
- 新证据可以挑战旧解释，但不能擦除历史；
- Experience 从 captured 逐步进入 reflected、consolidated 或 retired；
- 没有 Feedback 和证据的自由总结不能成为规范 Experience。

## 25. Memory

Memory 是从多个 Experience 和证据中沉淀的长期模式，包括适用条件、未来指导、反证与成熟度。

实现原则：

- Memory 是规范 Entity；向量、Embedding 和搜索索引只是检索设施；
- 单次事件通常只能增加 Memory Candidate 的证据；
- validated Memory 需要跨时间证据、反证检查和版本化策略；
- 源数据撤回后，相关 Memory 必须标记并重新评估；
- 自动覆盖长期 Memory 被禁止。

## 26. Kernel 提交流程

```text
Command
→ Contract Validation
→ Permission Check
→ Expected Version Check
→ Stateless Engine Proposal
→ Transition Validation
→ CSE Atomic Commit
→ Entity Version + Event + Audit + Outbox
→ Projection Update
```

非法转换不改变任何实体，必须返回结构化拒绝并写入必要的审计记录。

## 27. Kernel 与业务层关系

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

## 28. 数据分类

| 数据类别 | 例子 | 权威性 | 保存策略 |
| --- | --- | --- | --- |
| Canonical Entity | Goal、Action、Experience、Memory | 规范事实 | 版本化存储 |
| Domain Event | ActionCompleted、GoalPaused | 不可变事实历史 | Append-only Ledger |
| Business Aggregate | Roadmap、Quest、Milestone | 服务内权威 | 由所属 Service 管理 |
| Projection | 首页路径、Earth Online 视图 | 非权威、可重建 | 可缓存、可删除重建 |
| AI Generation | 请求、原始结果、校验 | 审计事实 | 结构化记录 + 加密引用 |
| Sensitive Blob | 长文本、附件、原始模型结果 | 受保护内容 | 独立加密对象存储 |
| Search Index | Embedding、全文索引 | 非权威 | 从源数据重建 |

## 29. 时间与版本

每个核心实体至少具有：

- 稳定 ID；
- Schema Version；
- Entity Version；
- created / updated 时间；
- effective time：事实在用户人生中何时成立；
- recorded time：系统何时知道该事实；
- 来源引用；
- 置信度引用；
- supersedes 关系。

迟到证据与历史纠正创建新版本，不重写旧事件。

## 30. 聚合与一致性

- 每个 Aggregate 只有一个写入权威；
- Aggregate 内使用强一致事务；
- Aggregate 间通过事件与流程管理器实现最终一致；
- Command 使用期望版本进行乐观并发控制；
- 相同幂等键最多产生一次领域变化；
- Command、实体版本、事件、审计、Outbox 和流程 checkpoint 原子提交。

## 31. Repository 原则

- Repository 接口由 Domain 或 Application 定义；
- SwiftData、远端数据库和测试内存实现都是 Adapter；
- UI、AI Adapter、Connector 和 Engine 不得直接访问数据库；
- Repository 返回领域或 Contract 类型，不泄露数据库行结构；
- 数据迁移必须可版本化、可回滚验证并保留审计。

## 32. 本地优先与未来同步

Closed Beta 使用 SwiftData Repository 作为本地权威。第一阶段不实现远端同步。

未来 Sync Service 只负责：

- 传输版本、事件与加密数据；
- 发现并携带冲突；
- 断点续传与设备恢复；
- 保持幂等性和顺序约束。

Sync Service 不得自行决定 Goal、Action、Memory 或 Life State 的语义胜负；冲突必须回到拥有该 Aggregate 的权威层处理。

## 33. 隐私与数据生命周期

- 按用户、数据域、用途、操作、时间范围和敏感度授权；
- 健康、财富和亲密关系默认视为敏感域；
- Context Engine 只读取完成当前目的所需的最少数据；
- 长文本、附件与原始 AI 结果单独加密；
- 撤回来源后，衍生 Memory、Context 和 AI 推断进入重新评估；
- 可通过加密擦除移除敏感载荷，同时保留不含敏感内容的审计拓扑；
- 数据导出必须保留版本与来源语义，不只导出当前界面文本。

---

## 第七部分：API 设计原则

## 34. API 类型

| API 类型 | 用途 | 一致性 |
| --- | --- | --- |
| Command API | 请求改变状态 | 经版本检查与提交确认 |
| Query API | 读取用途专属 Projection | 可缓存，不拥有写入权 |
| Async Job API | AI 生成与长任务 | 显式状态机 |
| Event Contract | 服务间传播已发生事实 | 至少一次传递 + 幂等消费 |

## 35. 外部与内部协议

- 客户端与远端服务长期采用版本化 HTTPS/JSON；
- 本地 MVP 可以通过进程内 Adapter 实现相同 Application Contract；
- 内部 Domain/Application Contract 不绑定 HTTP；
- API Version 与 Schema Version 独立演进；
- 破坏性变化创建新版本，兼容性新增优先。

## 36. Command 原则

每个 Command 必须携带：

- command ID；
- 幂等键；
- actor 与 owner；
- target Aggregate；
- expected version；
- requested time；
- correlation context；
- 结构化 payload。

高风险、稳定 Identity 或长期方向变化必须由显式用户确认 Command 提交。AI Candidate 不能替代 Command。

## 37. Query 原则

- Query DTO 按用例设计；
- 不暴露持久化实体、内部事件结构或模型自由文本；
- 每个页面只读取回答当前核心问题所需的数据；
- Projection 必须标明生成时间、来源版本和陈旧状态；
- 敏感数据按用途过滤，不因用户已登录而默认全量返回。

## 38. AI Job 原则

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

## 39. 事件原则

- Event 名称使用过去式事实；
- Event 包含 event version、aggregate version、actor、time、evidence、causation 和 correlation；
- Producer 通过 Transactional Outbox 发布；
- Consumer 必须幂等；
- 破坏性事件语义变化创建新 Event Type；
- Upcaster 只转换表示形式，不改变历史事实含义。

## 40. 错误与可观测性

错误响应必须包含：

- 稳定 error code；
- correlation ID；
- 是否可重试；
- 是否需要刷新版本；
- 用户可理解且不泄露敏感数据的提示。

所有关键请求必须可追踪到 Command、Event、AI Generation、模型与 Prompt 版本、权限快照和最终提交结果。

---

## 第八部分：AI 技术架构

## 41. AI 总体原则

```text
AI 负责理解与提出候选
Kernel 负责事实与合法转换
用户保留最终选择权
```

AI 不是状态权威、数据库写入方或隐藏的流程编排器。

## 42. AI 总体流程

```mermaid
sequenceDiagram
    participant U as User
    participant I as Input Gateway
    participant C as Context Engine
    participant R as Reasoning Engine
    participant AR as Agent Router
    participant V as Response Verification
    participant A as Generation Audit
    participant CO as Coordinator
    participant K as Kernel / CSE

    U->>I: Question or Intent
    I->>C: Purpose-scoped Context Request
    C-->>I: Version-locked Life Context + Fingerprint
    I->>R: Structured Context
    R-->>I: Facts + Hypotheses + Uncertainty + Candidate
    I->>AR: Capability Routing Request
    AR-->>I: Auditable Route Plan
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

## 43. Context Engine

Context Engine 组装一次请求所需的最小充分人生上下文。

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

## 44. Reasoning Engine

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

## 45. Agent Router

Agent Router 路由抽象能力，例如：

- meaning clarification；
- cognitive reframing；
- decision support；
- action planning；
- reflection。

Route Plan 必须包含主要能力、辅助能力、原因码、所需数据域、风险等级、是否需要用户确认和策略版本。

Kernel 不识别“蓝图岛 AI”“认知岛 AI”等产品名称。具体 Agent、页面或岛屿映射属于上层业务配置。

## 46. Memory System

AI Memory System 由三个严格分离的部分组成：

1. Canonical Memory：Kernel 中已治理、可追溯、带成熟度的长期知识。
2. Retrieval Index：Embedding、关键词与排序索引，可从规范数据重建。
3. Working Context：一次请求的临时上下文，请求结束后不自动成为长期记忆。

聊天内容只有经过 Feedback、Experience、证据与 Memory Consolidation 流程后，才可能成为 Memory Candidate。

## 47. AI 验证门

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

## 48. AI 审计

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

## 49. AI 降级策略

- 模型不可用：返回可恢复 Job 状态或确定性规则结果；
- Schema 无效：限制重试，之后进入 governed fallback；
- Context 过期：重新组装，不复用旧 Candidate；
- 权限撤回：取消 Job 并使衍生结果失效；
- 证据不足：明确要求补充信息，不伪造确定结论；
- 高风险请求：强制人工确认或拒绝自动执行。

MVP 不要求真实 LLM 才能验证核心状态闭环；确定性 Contract、Mock 与校验流程必须先成立。

---

## 第九部分：MVP 技术范围

## 50. 范围分层原则

“十年架构中存在”不等于“MVP 现在实现”。任何能力必须同时满足：

1. 产品假设需要；
2. Dashboard 允许；
3. 上游 Contract 已冻结；
4. 能以最小完整闭环被验证；
5. 不引入暂时无收益的分布式复杂度。

## 51. 当前可交付范围：Closed Beta Baseline

当前只准备和验证已冻结 M1–M6：

```text
目标理解
→ 结果确认
→ 验证目标
→ Stage
→ Position
→ Blueprint
→ Action
```

第一版应包含：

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
- 实现 Kernel v3；
- 新增远端同步；
- 物理拆分微服务；
- 开发 Earth Online 或八岛。

## 52. 后续 MVP 学习闭环

仅在 Dashboard 开放对应 Milestone 且逐项通过 MDS 后，才扩展：

```text
Action
→ Feedback
→ Experience
→ Memory Candidate
→ Model Update Proposal
→ Life State Transition
→ New Life State Version
→ New Life Context
```

这一阶段的目标是证明系统能从行动结果中形成受治理的学习，而不是证明多 Agent、自主执行或数字孪生。

建议的能力边界：

- temporal entity、Command、Event、Version、Audit、Confidence、Permission Contract；
- M1 Goal 与 M6 Action 的只读兼容 Adapter；
- Feedback、Experience、Memory Candidate 和 Model Update Proposal；
- Life State Transition 的证据与确认边界；
- Deterministic Context Assembly；
- AI 输入输出 Contract 与验证；
- 不强制接入真实 LLM。

## 53. 延期能力

以下能力不进入当前 Closed Beta，也不作为后续 MVP 学习闭环的必要条件：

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
- 不可逆外部操作。

## 54. MVP 验收标准

### 54.1 Closed Beta Baseline

1. 用户能从目标理解稳定进入唯一当前 Action。
2. UI 不直接调用 AI、Repository 或 Kernel Engine。
3. PlanningCoordinator 是规划链路唯一入口。
4. 状态只能由合法 Command/Event 转换。
5. AI Schema 或指纹不匹配不能改变状态。
6. 进程恢复后关键状态不丢失、不重复提交。
7. M1–M6 Frozen 回归全部通过。
8. 用户敏感数据不会被无目的地发送给 AI。

### 54.2 后续学习闭环

1. 一个 Action 完成可追踪到 Feedback 和 Experience。
2. 单次失败不会直接改变稳定 Identity。
3. Self-report 与 behavior evidence 可以共存并保留不同置信度。
4. Memory Candidate 可以被反证、拒绝和退休。
5. Life State 不能在缺少证据与转换策略时改变。
6. 重复 Command 不产生重复人生变化。
7. stale AI 结果与未授权 Context 被拒绝。
8. 来源撤回会触发衍生 Context、Memory 和推断的重新评估。

---

## 55. 十年演进路线

| 阶段 | 技术重点 | 保持不变的核心原则 |
| --- | --- | --- |
| Closed Beta | 本地优先的 M1–M6 导航闭环 | 单一入口、状态机、Contract |
| Learning MVP | Feedback、Experience、Memory Candidate | AI 不直接写状态 |
| Earth Online | 数字镜像 Projection 与历史查询 | Projection 非权威 |
| 八岛生态 | 上层能力模块与统一事件接入 | Kernel 不依赖岛屿 |
| Digital Life Model | 外部连接、时序模型、因果假设 | 来源、置信度、权限、版本 |
| AI Life Agent | 主动发现与受控执行 | 用户选择权、最小权限、可撤销 |

长期演进以兼容 Contract 和 Event 为主轴。任何阶段都不能以扩展速度为理由绕过 Kernel 准入、CSE 提交、权限、审计或 MDS。

## 56. 架构不变量

```text
Kernel 独立，不依赖任何上层产品模块。
SwiftUI 是唯一正式产品交付端。
Next.js 只用于测试、预览和 Mock。
PlanningCoordinator 是规划链路唯一编排入口。
每个规范事实只有一个写入权威。
Entity 保存事实，Engine 计算提案，Projection 提供读模型。
CSE 是唯一语义提交权威。
Engine 无状态、不持久化、不互调。
UI 不直接依赖 AI 自由文本或持久化实现。
每个 AI 读取都经过 Context、Permission 与 Version。
每个 AI 写入都只是 Proposal，直到合法 Command 被提交。
每次重要变化都可追踪到 Event、Version、Time、Actor、Reason 与 Evidence。
MVP 部署复杂度与长期逻辑架构严格分离。
Dashboard 决定下一步，MDS 决定如何开发。
```

## 57. 架构风险与控制

| 风险 | 后果 | 控制措施 |
| --- | --- | --- |
| Kernel 膨胀 | 业务概念污染底层 | 三问准入门槛与消费者登记 |
| 多个状态权威 | 数据冲突、无法解释 | Kernel Facade、CSE、Service 数据所有权 |
| AI 直接落库 | 错误与幻觉成为事实 | Candidate → Verify → Confirm → Command |
| 过早微服务化 | 交付和运维成本失控 | 逻辑拆分、物理单体、触发条件评审 |
| 本地与远端双写 | 同步冲突与数据丢失 | Repository Port；后续事件化同步 |
| Memory 等于聊天记录 | 长期模型被噪声污染 | Experience/Memory 治理与成熟度 |
| Projection 反向写入 | 第二事实源 | Projection 只读、可删除重建 |
| 长期数据侵入隐私 | 用户信任与合规风险 | 目的限制、敏感域、加密与撤回传播 |
| 架构文档越权 | 绕过 Dashboard/MDS | 明确非授权状态与执行入口 |

## 58. 架构决策摘要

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
| AI | Context + Reasoning + Router + Verification + Audit |
| Memory | 规范长期知识，与检索索引分离 |
| 当前范围 | Closed Beta Preparation，仅 M1–M6 |
| 长期扩展 | Earth Online、八岛、Agent 均为 Kernel 上层消费者 |

## 59. 文档冻结边界

经书面批准后，本规范可冻结以下系统级方向：

- 六大技术域及依赖方向；
- Kernel、业务服务和 AI 服务的边界；
- SwiftUI、TypeScript Core 与 Next.js 的运行时职责；
- 规范实体、事件历史和 Projection 的数据架构；
- Command、Query、Async Job 与 Event 的 API 分类；
- AI Context、Reasoning、Router、Memory 和 Verification 的边界；
- Closed Beta、后续学习闭环和长期架构的范围分离。

本规范不冻结：

- 代码；
- 数据库字段或物理存储产品；
- API 端点；
- JSON Schema 细节；
- Prompt；
- 模型、云服务或供应商；
- 置信度权重与状态转换阈值；
- 远端同步方案；
- 任何尚未由 Dashboard 开放的实现。

任何未来实现必须从当时的 `docs/MilestoneDashboard.md` 开始，并完整遵循 MDS：

```text
Knowledge Library
→ Contract
→ Engine
→ Unit Test
→ Integration Test
→ Architecture Review
→ Freeze
```
