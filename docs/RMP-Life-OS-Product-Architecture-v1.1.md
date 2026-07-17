# RMP Life OS Product Architecture v1.1

中文名：RMP Life OS 产品架构规范 v1.1

Status: ARCHIVED

Date: 2026-07-16

Document Type: Archived Product Architecture

Canonical Successor: `docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md`

Source Baseline: `docs/01-RMP-Life-OS-Product-Architecture-v2.0.md`

Historical Role: Predecessor to Personal Intelligence OS Product Architecture v2.0

Implementation Status: Non-authoritative history; do not use as current product architecture authority

---

## 0. 文档权威与冻结边界

### 0.1 文档目的

本文档曾定义 RMP Life OS 的正式产品架构，现已由 `docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md` 继任并归档。本文件仅用于历史追溯。

其历史内容曾用于指导：

- Kernel 设计；
- 技术架构设计；
- 数据模型设计；
- AI 系统设计；
- MVP 规划；
- 长期产品演进。

本文档回答产品是什么、为谁解决什么问题、各系统承担什么职责，以及完整人生闭环如何运行。

### 0.2 文档不包含

- UI 设计与页面布局；
- 数据库字段；
- API 接口；
- Prompt；
- 具体代码实现；
- 未经治理入口授权的开发计划。

### 0.3 权威关系

```text
Product Architecture（本文档）
→ Technical Architecture Specification
→ Kernel / Planning / Data / AI 专项规范
→ MDS Knowledge Library 与 Contract
→ 实现与测试
```

执行治理不因本文档冻结而改变：

- `docs/MilestoneDashboard.md` 仍是项目唯一执行入口；
- `docs/RMP-Module-Development-Standard.md` 仍是任何新模块的强制开发流程；
- 当前 Dashboard 只允许 Closed Beta Preparation；
- 本文档不得被解释为开放 M7、修改 M1–M6 Frozen 模块或授权 Kernel v3 开发；
- 产品架构序列中的下一份规范是 Kernel Specification，但只有 Dashboard 明确允许后才能进入相应执行阶段。

### 0.4 冻结含义

本次冻结的是：

- 产品定位；
- 产品原则；
- 五层产品架构；
- 产品层、Kernel 层和基础设施层边界；
- 用户问题与产品能力映射；
- Earth Online、路径主页、八岛和 AI Core 的产品职责；
- 核心系统数据流；
- 产品 MVP 与长期路线边界。

本次冻结不代表相关功能已经实现，也不冻结技术实现细节。

---

## 第一章：产品定义

### 1.1 产品名称

RMP Life OS

### 1.2 一句话定义

RMP Life OS 是一个 AI 驱动的人生操作系统，通过建立个人数字人生模型，帮助用户理解自己、理解世界、辅助决策、推动行动，并通过持续反馈不断优化人生轨迹。

### 1.3 产品本质

RMP 不是：

- Todo 工具；
- 自律打卡工具；
- 日记工具；
- 普通目标管理工具。

RMP 是人生运行系统。它管理：

```text
我是谁
→ 我现在在哪里
→ 我要去哪里
→ 我如何选择
→ 我如何行动
→ 我如何成长
→ 我如何进化
```

---

## 第二章：核心产品理念

### 2.1 人生是一套复杂系统

人的人生由自我、世界、选择、行动、反馈和学习共同决定。

传统工具通常只管理行动；RMP 管理完整人生系统。

### 2.2 核心人生闭环

```text
理解自己
→ 理解世界
→ 明确方向
→ 分析选择
→ 制定路径
→ 执行行动
→ 获得反馈
→ 形成经验
→ 更新人生模型
→ 下一次更优选择
```

### 2.3 产品设计原则

#### 原则一：系统复杂，用户简单

后台可以运行 AI 模型、人生数据库、因果分析和状态预测，但用户每天只需要清楚：下一步是什么。

#### 原则二：AI 负责理解，不替代用户选择

AI 负责分析、模拟、建议和提醒；用户拥有最终决定权。

#### 原则三：所有功能必须服务人生闭环

任何新增功能都必须回答它是否帮助用户完成理解、选择、行动、反馈和成长。不能服务人生闭环的功能不进入核心系统。

#### 原则四：长期数据产生价值

RMP 不是一次性工具。用户持续使用 30 天、1 年和 10 年后，AI 应当基于受治理的长期数据越来越理解用户。

---

## 第三章：RMP 五层产品架构

## 3.1 Layer 1：人生操作系统核心层

Life OS Core Layer 回答“人生是什么”，是整个系统底层。

### 3.1.1 Self Model

回答“我是谁”。包含：

- 身份：年龄、阶段、职业、人生角色；
- 能力：技能、优势、短板、潜力；
- 性格：行为模式、偏好；
- 价值观：什么重要、什么值得；
- 经历：成功、失败、转变。

### 3.1.2 Meaning Model

回答“为什么做”。包含：

- 人生愿景；
- 长期使命；
- 内在动力；
- 价值排序；
- 人生原则。

### 3.1.3 Life State Model

回答“我现在在哪里”。包含：

- 职业状态；
- 财富状态；
- 健康状态；
- 关系状态；
- 学习状态；
- 精力状态；
- 情绪状态。

Life State 支持过去、现在和未来预测的时间变化表达。

### 3.1.4 World Model

回答“我所在世界如何变化”。包含：

- Environment：城市、家庭、工作、社交；
- Industry：趋势、技术、市场；
- Opportunity：机会窗口、新方向；
- Risk：外部风险、竞争风险。

## 3.2 Layer 2：人生智能层

Life Intelligence Layer 回答“我应该如何理解和选择”。

### 3.2.1 AI Context Engine

读取 Self、State、World、Goal、Experience 和 Action，建立当前 Life Context。

### 3.2.2 AI Reasoning Engine

分析失败、拖延、选择困难等问题的可能原因，并区分事实、假设和不确定性。

### 3.2.3 AI Decision System

围绕问题、选项、收益、成本、风险、预测、选择和结果记录提供决策辅助。

### 3.2.4 AI Planning System

生成路线、阶段、当前关卡、里程碑和下一步的候选方案，并遵守渐进生成原则。

### 3.2.5 AI Agent System

根据用户问题调度抽象 AI 能力。Agent 负责理解与建议，不拥有用户最终选择权或规范状态写入权。

## 3.3 Layer 3：人生导航层

Life Navigation Layer 的核心产品入口是路径主页，回答“我今天应该做什么”。

```text
人生愿景
→ 长期目标
→ 当前阶段
→ 当前关卡
→ 关键步骤
→ 今日行动
```

路径主页把复杂规划压缩为用户当前唯一需要理解和执行的下一步。

## 3.4 Layer 4：人生成长层

Life Growth Layer 对应八岛成长系统，定位是提升人的能力。

| 成长空间 | 核心能力 | 回答的问题 | 主要内容 |
| --- | --- | --- | --- |
| 蓝图岛 | 方向能力 | 我要去哪里 | 愿景、价值观、规划、年度目标 |
| 认知岛 | 思考能力 | 如何理解问题 | AI 思考、转念、思维模型、认知库 |
| 竞技岛 | 执行能力 | 如何做到 | 专注、深渊模式、契约、原子任务 |
| 荣耀岛 | 反馈能力 | 我有没有成长 | 成长值、等级、徽章、战报 |
| 复盘岛 | 学习能力 | 如何变强 | 日复盘、周复盘、AI 总结、因果分析 |
| 小屋基地 | 恢复能力 | 如何获得情绪恢复和归属 | 宠物、家园、装饰 |
| 人生沉淀岛 | 资产能力 | 我留下什么 | 人生档案、作品、方法、经验 |
| 联盟岛 | 关系能力 | 如何借助别人 | 监督、好友、团队 |

## 3.5 Layer 5：人生进化层

Life Evolution Layer 回答“系统如何越来越懂我”，是 RMP 区别普通 App 的核心。

### 3.5.1 Experience System

记录事件、行动、结果、反思和经验。

### 3.5.2 Feedback System

记录行动产生的真实变化。

### 3.5.3 Memory System

保存从受治理的 Experience 中形成的长期人生模式，而不是直接保存未经验证的聊天结论。

### 3.5.4 Model Update System

基于证据提出对用户模型的更新，使下一次理解和选择使用更准确的人生模型。AI 只能提出更新候选，规范状态必须经过合法提交。

---

## 第四章：系统边界

### 4.1 产品层

用户直接感知：

- Earth Online；
- 路径主页；
- 八岛成长系统。

### 4.2 Kernel 层

Kernel 保存核心人生语义：

- Identity；
- Meaning；
- Life State；
- World；
- Goal；
- Decision；
- Action；
- Feedback；
- Experience；
- Memory。

Kernel 独立于 Earth Online、路径主页、八岛、页面和具体 Agent。

### 4.3 AI 能力层

AI 能力层负责 Context、Reasoning、Decision Support、Planning 和 Agent Routing。它读取经过权限控制的 Kernel Context，产生候选、洞察和建议，不直接修改规范人生状态。

### 4.4 基础设施层

基础设施层支撑：

- AI 模型接入；
- Database；
- Event；
- Permission；
- Security；
- Version；
- Audit。

AI 产品能力与 AI 模型基础设施是两个不同层次：前者定义用户能力，后者提供技术运行支撑。

---

## 第五章：用户生命周期

| 使用阶段 | 用户目标 | 核心体验 |
| --- | --- | --- |
| 第一次使用 | 找到方向 | AI 开始理解用户 |
| 30 天 | 形成行动闭环 | 知道下一步、完成行动、获得反馈 |
| 1 年 | 形成个人成长模型 | AI 基于长期证据越来越理解用户 |
| 10 年 | 成为人生 AI 伙伴 | AI 在用户授权下辅助运行人生 |

---

## 第六章：十年发展路线

### Phase 1：AI 人生导航 MVP

验证用户是否因为 RMP 更清楚下一步。核心包括目标理解、当前定位、第一关和行动反馈。

### Phase 2：Earth Online

建立人生数字镜像，逐步呈现 Self、State、World 和 Decision。

### Phase 3：八岛生态

建立人生能力成长系统。

### Phase 4：人生数字孪生

在明确授权和技术方案后连接日历、健康、工作、学习和财务数据。

### Phase 5：AI 人生 Agent

在受控、可撤销和用户确认的前提下，支持主动发现问题、调整建议、人生预测和决策辅助。

---

## 第七章：最终愿景

RMP Life OS 的最终目标，是让每个人拥有一个理解自己、理解世界、辅助选择、推动行动、持续进化的 AI 人生操作系统。

---

## 第八章：用户问题—解决方案映射

### 8.1 核心用户问题模型

RMP Life OS 不从功能出发，而从人生问题出发：

```text
用户人生问题
→ 问题根因
→ RMP 系统能力
→ 用户获得结果
```

### 8.2 问题一：不知道自己是谁

| 项目 | 定义 |
| --- | --- |
| 用户表现 | 不知道自己的优势、适合方向和价值，容易跟随外部标准选择人生 |
| 根本原因 | 缺少个人认知模型，无法准确理解自己是谁、擅长什么、适合什么环境 |
| RMP 解决方案 | Self Model |
| 所属系统 | Earth Online + Kernel |
| 提供能力 | 身份、能力、兴趣、价值观、经历模型 |
| 成功判断 | 用户能够回答“我是谁、我的优势是什么、我适合什么方向” |

### 8.3 问题二：不知道自己在哪里

| 项目 | 定义 |
| --- | --- |
| 用户表现 | 不知道当前人生阶段、距离目标多远、最大差距和当前风险 |
| 根本原因 | 现实人生缺少实时状态地图 |
| RMP 解决方案 | Life State Model |
| 所属系统 | Earth Online + Kernel |
| 提供能力 | 职业、财富、健康、能力和资源状态 |
| 成功判断 | 用户能够回答“我现在处于人生什么阶段” |

### 8.4 问题三：不知道世界如何变化

| 项目 | 定义 |
| --- | --- |
| 用户表现 | 不知道行业机会、未来趋势，以及选择是否符合现实变化 |
| 根本原因 | 个人决策脱离外部环境 |
| RMP 解决方案 | World Model |
| 所属系统 | Earth Online + Kernel |
| 提供能力 | 环境分析、行业趋势、机会发现、风险识别 |
| 成功判断 | 用户能够理解自己的选择与现实世界是否匹配 |

### 8.5 问题四：不知道如何选择

| 项目 | 定义 |
| --- | --- |
| 用户表现 | 职业、创业和人生方向选择困难 |
| 根本原因 | 缺少结构化选择模拟系统 |
| RMP 解决方案 | AI Decision System |
| 所属系统 | Earth Online + AI Core |
| 提供能力 | 方案比较、收益分析、风险分析、长期影响预测 |
| 成功判断 | 用户能够看到不同选择可能产生的结果，并保留最终选择权 |

### 8.6 问题五：知道方向，但是无法行动

| 项目 | 定义 |
| --- | --- |
| 用户表现 | 拖延、无法启动、缺少反馈、容易放弃 |
| 根本原因 | 行动缺少即时反馈、成长感和适当动力 |
| RMP 解决方案 | 路径主页 + 竞技岛 |
| 提供能力 | 第一关、今日行动、专注、挑战、反馈 |
| 成功判断 | 用户知道下一步并真正开始行动 |

### 8.7 问题六：努力没有沉淀

| 项目 | 定义 |
| --- | --- |
| 用户表现 | 重复失败、忘记经验、不知道自己是否成长 |
| 根本原因 | 经历没有形成个人智慧资产 |
| RMP 解决方案 | Experience + Memory System |
| 处理流程 | 事件 → 反思 → 经验 → 规律 → 未来建议 |
| 成功判断 | 一年后的 AI 基于可追溯证据比第一天更了解用户 |

---

## 第九章：Earth Online 详细职责

### 9.1 定位

Earth Online 是用户现实人生的数字镜像系统。

它不是游戏地图、虚拟世界或社交地图。它的核心价值是让用户看见真实人生状态。

### 9.2 核心问题

Earth Online 回答：

1. 我是谁？——Self；
2. 我现在在哪里？——State；
3. 我所在世界如何变化？——World；
4. 我的选择意味着什么？——Decision。

### 9.3 输入

Earth Online 只读取经过权限和版本治理的 Kernel 数据及 Projection：

- Identity；
- Life State；
- World Observation；
- Goal；
- Decision；
- Experience；
- Memory。

### 9.4 输出

- 人生状态展示，例如当前阶段；
- 风险提醒，例如目标风险；
- 机会发现，例如新的可能方向；
- 决策辅助，例如选择影响。

这些输出是洞察、展示或候选，不是对 Kernel 状态的直接修改。

### 9.5 职责边界

Earth Online 负责：

- 理解人生；
- 展示状态；
- 分析选择；
- 提供洞察。

Earth Online 不负责：

- 执行动作——属于路径主页、Action System 和竞技岛；
- 修改成长值——属于成长系统的展示与结算边界；
- 直接改变用户状态——必须提交请求并经过 Kernel/CSE 合法提交；
- 成为 Identity、State、Goal、Decision、Experience 或 Memory 的第二权威。

---

## 第十章：产品模块责任矩阵

### 10.1 模块职责总表

| 模块 | 核心职责 | 读取 | 输出 | 不负责 |
| --- | --- | --- | --- | --- |
| Earth Online | 理解人生 | Identity / State / World / Decision | 洞察、状态展示、候选 | 执行与直接改状态 |
| 路径主页 | 导航行动 | Goal / State / Planning Projection | 当前关卡、今日步骤 | 定义 Identity 或人生意义 |
| 蓝图岛 | 方向规划 | Meaning / Goal | 目标与规划提案 | 执行与直接提交 Goal |
| 认知岛 | 思维升级 | Decision / Experience | 认知与反思候选 | 直接修改状态 |
| 竞技岛 | 行动训练 | Action / Resource Projection | 行动结果与完成证据 | 定义目标 |
| 荣耀岛 | 成长反馈 | Feedback Projection | 成长展示 | 产生或修改 Action |
| 复盘岛 | 经验学习 | Feedback / Experience | Reflection 与经验候选 | 执行决策 |
| 小屋基地 | 情感恢复 | Reward / Preference Projection | 恢复体验与情绪价值 | 写入核心人生事实 |
| 人生沉淀岛 | 人生资产 | Experience / Memory | 长期资产展示 | 实时行动执行 |
| 联盟岛 | 社会连接 | Relationship Projection | 协作请求与关系体验 | 修改核心状态 |

### 10.2 状态权威规则

任何规范事实只能有一个权威来源：

| 规范事实 | 权威归属 | 合法改变方式 |
| --- | --- | --- |
| Identity | Kernel Identity Entity | Model Update Proposal → 用户确认/策略 → CSE Commit |
| Goal | Kernel Goal Entity | Goal Command → Contract Validation → CSE Commit |
| Action | Kernel Action Entity / M6 兼容权威 | Action Command → 合法转换 → CSE Commit |
| Life State | Kernel Life State Entity | State Engine Proposal → Transition Validation → CSE Commit |
| Feedback | Kernel Feedback Entity | Feedback Command → Contract Validation → CSE Commit |
| Experience | Kernel Experience Entity | Experience Proposal → Validation → CSE Commit |
| Memory | Kernel Memory Entity | Consolidation Proposal → Evidence Review → CSE Commit |

所有产品模块只能：

- 读取经过授权的数据；
- 提交 Command 或 Proposal；
- 读取合法提交后的 Projection。

产品模块不能直接修改 Kernel 状态。Engine 是无状态计算器，不是状态权威；CSE 是唯一语义提交权威。

---

## 第十一章：系统数据流与闭环

RMP 不是功能集合，而是一套持续进化系统。

### 11.1 总数据流

```text
现实人生
→ 用户行为与外部证据
→ Kernel 合法记录
→ AI 基于受控 Context 理解
→ 人生模型与决策候选
→ 用户选择
→ 行动执行
→ 反馈产生
→ 经验沉淀
→ Memory Candidate / Update Proposal
→ Kernel 合法模型更新
→ 下一次更好的决策
```

### 11.2 完整系统循环

```text
1. 用户提出目标
→ 2. Goal 经 Kernel 建立
→ 3. Earth Online 展示并分析当前位置
→ 4. AI 生成路径候选
→ 5. 用户确认后，路径主页展示下一步
→ 6. 八岛提供相应成长与执行支持
→ 7. Action 产生结果与证据
→ 8. Feedback 记录结果
→ 9. Experience 形成经验候选
→ 10. Memory 保存经验证的长期模式
→ 11. Model Update 提出并合法提交用户模型更新
→ 12. Earth Online 基于新 Projection 重新展示人生状态
```

### 11.3 模块关系

```mermaid
flowchart TD
    EO1["Earth Online<br/>发现与呈现问题"]
    AI["AI Core<br/>分析并提出候选"]
    PATH["路径主页<br/>呈现确认后的下一步"]
    ISLAND["八岛<br/>支持行动与成长"]
    FB["Feedback<br/>记录结果"]
    K["Kernel / CSE<br/>合法提交人生事实"]
    EO2["Earth Online<br/>基于新状态重新理解人生"]

    EO1 --> AI --> PATH --> ISLAND --> FB --> K --> EO2
    EO2 --> EO1
```

### 11.4 数据流不变量

- Earth Online、路径主页和八岛不直接修改 Kernel；
- AI 输出首先是 Candidate 或 Proposal；
- 用户选择与 AI 建议严格分离；
- Feedback、Experience、Memory 和 Model Update 必须保留证据与版本；
- 每轮模型更新必须进入下一轮 Context，闭合人生循环。

---

## 第十二章：MVP 边界

### 12.1 长期产品目标

最终目标是 AI 人生操作系统，长期包含：

- Earth Online；
- 八岛生态；
- 数字孪生；
- AI Agent。

MVP 不开发全部长期形态。

### 12.2 MVP 核心验证目标

验证 RMP 是否能够帮助用户从“不知道下一步”走到“明确并完成下一步”。

### 12.3 MVP 产品闭环

```text
目标输入
→ AI 理解目标
→ 当前位置判断
→ 生成第一关
→ 用户行动
→ 反馈
→ 成长记录
```

### 12.4 MVP 产品范围

目标 MVP 必须包含：

- AI 目标理解；
- Goal Model；
- Life State 基础模型；
- Action System；
- Feedback 基础系统；
- Memory 基础系统；
- 路径主页。

这里定义的是产品 MVP 的完成边界，不代表这些能力当前均已由 Dashboard 授权或实现。

### 12.5 当前交付边界

截至 2026-07-16，Dashboard 只允许 Closed Beta Preparation。当前交付基线是已冻结的 M1–M6：

```text
目标理解
→ 结果确认
→ 验证目标
→ Stage
→ Position
→ Blueprint
→ Action
```

Feedback 与 Memory 属于产品 MVP 的后续闭环，只能在 Dashboard 开放对应 Milestone 后按 MDS 顺序推进。

### 12.6 MVP 暂不包含

Earth Online 完整形态延后：

- 地图化完整呈现；
- 小人模拟；
- 实时世界同步。

八岛完整生态延后：

- 联盟完整能力；
- 小屋完整能力；
- 社交生态。

高级 AI 延后：

- 完整预测；
- 数字孪生；
- 主动 Agent。

### 12.7 MVP 成功标准

成功标准不是页面数量或功能数量，而是用户是否完成：

```text
知道目标
→ 知道当前位置
→ 知道下一步
→ 完成行动
→ 看到成长反馈
```

### 12.8 产品 MVP 与长期架构的关系

- MVP 验证最小完整用户价值，不实现全部长期形态；
- 长期架构边界从第一天保持稳定，但物理系统不提前复杂化；
- Earth Online、八岛和 Agent 永远是 Kernel 上层消费者；
- 任何 MVP 扩展必须继续服务核心人生闭环。

---

## 13. 产品架构冻结结论

本版本已经定义并闭合：

- 用户痛点到产品能力的映射；
- Earth Online 的定位、输入、输出和禁止职责；
- 产品模块职责及唯一状态权威；
- Earth Online、AI、路径主页、八岛、Feedback 和 Kernel 的完整数据流；
- 产品 MVP、当前 Closed Beta 和长期产品目标的边界；
- AI 产品能力与 AI 基础设施的层次差异。

因此，《RMP Life OS Product Architecture v1.1》在产品架构层达到冻结标准。

冻结不等于实现授权。任何后续规范或开发仍必须从当前 `docs/MilestoneDashboard.md` 的 `Allowed Next Step` 开始，并遵循 MDS。
