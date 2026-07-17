# RMP Life OS Personal Intelligence OS Product Architecture Audit & Successor Design

中文名：RMP Life OS 个人智能操作系统总架构差异审计与继任设计

Status: REVIEW CANDIDATE

Date: 2026-07-17

Document Type: Product Architecture Audit and Successor Design

Audit Baseline: `docs/RMP-Life-OS-Product-Architecture-v1.1.md`

Downstream Consistency Reference: `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Specification-v2.0.md`

Implementation Status: Architecture review only; this document does not authorize implementation

---

## 0. 文档目的与治理边界

### 0.1 文档目的

本文档审计《RMP Life OS Personal Intelligence OS Architecture v1.0》理念相对于现有正式 Product Architecture v1.1 的变化，并给出下一版正式 Product Architecture 的继任设计。

本次审计回答：

- 新理念是局部补充还是最高产品定义的变化；
- 哪些现有产品资产继续有效；
- 哪些概念必须升级、补回、重构或拒绝；
- Personal Intelligence OS 应采用怎样的总体分层；
- Kernel、Earth Online、八岛、规划和行动系统在新架构中的位置；
- 下一版 Product Architecture 的 MVP 和十年演进边界。

### 0.2 执行治理

- `docs/MilestoneDashboard.md` 仍是项目唯一执行入口；
- 当前 Allowed Next Step 仅为 Closed Beta Preparation；
- M1–M6 保持 Frozen；
- 本文档不修改、替换或解冻现有正式 Product Architecture v1.1；
- 本文档不授权开发 Kernel、Engine、UI、Earth Online、八岛、数据库、API 或同步能力；
- 若未来正式建立下一版 Product Architecture，必须经过独立审阅、明确冻结和下游一致性检查；
- 任何后续模块实现仍必须完整遵循 MDS。

### 0.3 审计对象纠正

《Personal Intelligence OS Architecture v1.0》是人生操作系统总架构，不是 Kernel 详情。

因此，本次主审计对象是：

```text
Personal Intelligence OS Architecture v1.0 理念
vs.
RMP Life OS Product Architecture v1.1
```

Kernel Specification v2.0 仅用于检查下游语义能否兼容，不作为本次主审计基线。

---

# 第一部分：审计结论

## 1. 总体结论

新理念不是对 Product Architecture v1.1 的局部补充，而是一次更高层的语义重构。

现有 v1.1 已经正确建立：

- RMP 不是 Todo、打卡、日记或普通目标管理工具；
- 人生由自我、世界、选择、行动、反馈和学习共同构成；
- AI 负责理解和建议，但不替代用户选择；
- Earth Online、路径主页、八岛和 AI Core 具有不同职责；
- 长期数据必须形成反馈和学习闭环。

但 v1.1 仍主要以“人生功能系统”组织产品，最高价值更接近理解、规划、行动和优化人生轨迹。新理念进一步回答了这些功能为什么存在：RMP 的核心不是管理人生事务，而是持续提升个人在复杂世界中的理解、判断、学习和适应能力。

因此，新理念具备成为下一版正式 Product Architecture 的资格，但不能原样复制。它必须补回 v1.1 中仍然必要的 Meaning & Values、Life State、Planning 和 Action，消除 AI 权威与 Memory 双重归属问题，并加入用户主权、证据、版本和合法更新治理。

## 2. 核心差异矩阵

| 维度 | Product Architecture v1.1 | Personal Intelligence OS 继任定义 |
| --- | --- | --- |
| 根本问题 | 人缺少完整的人生运行系统 | 人缺少持续理解、判断、学习和校准的个人智能闭环 |
| 核心价值 | 理解、规划、行动和成长 | 提高长期选择质量并减少重复错误 |
| 核心资产 | 个人数字人生模型 | 有证据、情境、历史和置信度的 Personal Intelligence Model |
| AI 定位 | 独立的人生智能层 | 横切的智能能力，不拥有用户人生事实 |
| 反馈重点 | 行动后形成经验并更新模型 | 比较预测与现实，识别误差并校准模型 |
| 成长定义 | 通过成长系统提升能力 | Capability、Belief、Decision 和 Strategy 的可验证进化 |
| Earth Online | 数字人生镜像系统 | Personal Intelligence Visualization & Sensemaking Layer |
| 八岛 | 人生成长层 | Personal Intelligence Improvement Environment |
| Kernel | 保存核心人生语义 | 保障个人智能闭环合法运行的语义内核 |
| MVP | 最小人生导航与反馈能力集合 | 一次完整且可验证的决策—行动—反馈—学习闭环 |

## 3. 差异处置结论

| 审计结果 | 内容 |
| --- | --- |
| 应保留 | 用户主权、理解自己与世界、长期数据价值、人生闭环、Earth Online、八岛、路径规划与行动 |
| 应升级 | 从人生功能管理升级为个人智能持续校准；从结果反馈升级为预测误差学习 |
| 应新增 | Belief Model、情境化 Capability、Decision Memory、Personal Evolution 成功标准 |
| 应补回 | Meaning & Values、Life State、Planning / Action 合法链路、证据与版本治理 |
| 应重构 | AI Layer 改为横切能力；Data & Memory Layer 消除双重 Memory 权威 |
| 应拒绝 | AI 推断直接成为事实、玩法评分直接定义能力、单次结果改写稳定 Self |
| 权威建议 | 发展为下一版正式 Product Architecture 候选，而不是作为 Kernel 补丁 |

---

# 第二部分：第一性原理与正式定义

## 4. RMP 真正解决的问题

现代人的根本困难不是信息、工具、目标或努力不足，而是在复杂、不确定、快速变化且反馈延迟的现实中，人的认知系统无法长期、系统化地完成以下工作：

- 理解自己；
- 理解与自己有关的世界；
- 区分事实、解释、假设和预测；
- 在价值冲突和资源约束下形成选择；
- 记录当时为什么这样选择；
- 将行动结果与原预测进行比较；
- 从误差中形成可复用经验；
- 修正旧理解而不篡改历史。

人生不是任务列表，也不是项目管理。人生是持续选择、行动、反馈和适应的过程。规划与执行很重要，但它们的产品价值来自其对选择的承接和对现实证据的产生，而不是来自完成数量本身。

## 5. 下一版最高层定义

> RMP Life OS 是一个以用户主权和现实证据为基础、随着用户人生经历持续进化的 Personal Intelligence OS。它帮助个人理解自己、理解相关世界、形成可解释的选择、从现实结果中校准判断，并将经验沉淀为下一次决策可复用的个人智能。

## 6. 产品成功标准

RMP 不以保存的数据量、AI 调用次数、完成任务数量或玩法等级判断成功。长期成功应表现为：

- 用户更清楚系统为什么形成某项判断；
- 预测逐渐更校准，而不是更确定；
- 建议逐渐更符合用户的价值、能力、资源和情境；
- 用户能够识别并减少重复错误模式；
- 决策过程质量持续提高；
- 新证据能够修正旧理解而不抹除历史；
- 用户始终能确认、拒绝、更正或撤回模型更新；
- 系统在不确定时能够明确表达“不知道”。

---

# 第三部分：Personal Intelligence OS 总体架构

## 7. 五层系统

Personal Intelligence OS 采用五层系统，而不是把 AI 放在最高权威位置的单向堆叠。

```text
Layer 5  Product Experience
         Earth Online / 人生导航 / 八岛 / AI 伙伴
                           ↓
Layer 4  Reality Feedback & Evolution
         预测误差 / 复盘 / 学习 / 模型更新 / 能力与策略进化
                           ↓
Layer 3  Intelligence Runtime
         Context / Reasoning / Prediction / Decision Support / Learning
                           ↓
Layer 2  Personal Intelligence Model
         Self / Meaning & Values / State / Capability / Belief / World / Memory
                           ↓
Layer 1  Trust & Evidence Foundation
         来源 / 证据 / 时间 / 置信度 / 版本 / 权限 / 历史
```

## 8. 两项横切能力

### 8.1 AI Capability

AI 为 Context、Reasoning、Prediction、Decision Support 和 Learning 提供计算能力，但：

- AI 不是人生事实来源；
- AI 不拥有用户价值与最终选择；
- AI 不直接修改 Personal Intelligence Model；
- AI 输出只能成为解释、假设、预测、建议或更新候选；
- AI Provider、模型和 Prompt 不进入产品语义架构。

### 8.2 Kernel Governance

Kernel Governance 横切整个系统，规定：

- 什么可以进入个人模型；
- 不同语义类型如何区分；
- 什么变化是合法变化；
- 哪些变化需要用户确认；
- 如何保留证据、时间、版本和历史；
- 如何拒绝、纠正、撤回或重新评估旧结论；
- 上层系统如何读取或提交变化请求。

## 9. 完整运行闭环

```text
现实经历
→ Observation
→ 当前 Personal Intelligence Model
→ Life Context
→ 选项、预测与权衡
→ 用户 Decision
→ Planning / Action
→ Outcome / Feedback
→ 预测误差与原因分析
→ Learning Candidate
→ 用户确认或治理规则
→ Model Update
→ 下一轮更准确的 Life Context
```

循环只有在更新后的模型实际进入下一轮 Context 时才算闭合。

---

# 第四部分：Personal Intelligence Model

## 10. 模型定义

Personal Intelligence Model 不是静态用户画像，而是系统在特定时间点对这个人的可追溯理解。它由七个互相关联但不可互相替代的模型组成。

| 模型 | 核心问题 | 主要内容 | 关键约束 |
| --- | --- | --- | --- |
| Self Model | 我是谁 | 身份、角色、长期倾向、兴趣、人格模式 | 单次表现不能改写稳定 Self |
| Meaning & Value Model | 什么对我重要 | 价值排序、人生原则、愿景、意义来源 | 由用户拥有，AI 只能帮助澄清 |
| Life State Model | 我现在怎样 | 职业、财富、健康、关系、学习、精力、情绪 | 必须有时间范围，不能当成永久身份 |
| Capability Model | 我在什么情境下能做什么 | 能力主张、适用情境、行为证据、限制条件、趋势 | 禁止用脱离证据的单一分数定义人 |
| Belief Model | 我相信什么 | Self、World 和 Capability Belief | 信念影响选择，但不等于现实事实 |
| World Model | 与我相关的世界怎样 | 环境、行业、趋势、机会、风险、约束 | 必须有相关性、来源和时效 |
| Memory Model | 我从过去学到了什么 | Episode、Decision、Knowledge、Pattern Memory | 记录不自动成为经验，相关性不自动成为规律 |

## 11. 模型关系不变量

```text
Self ≠ State
Capability ≠ Capability Belief
Belief ≠ World Fact
Episode ≠ Knowledge
Repeated Pattern ≠ Causation
AI Inference ≠ Accepted Personal Model
```

## 12. 模型主张最低要求

任何进入 Personal Intelligence Model 的重要主张都必须能够回答：

- 来源是什么；
- 在什么情境和时间下成立；
- 当前置信程度如何；
- 它是用户声明、现实观察、行为证据还是 AI 假设；
- 什么新证据可能推翻或修正它；
- 是否需要用户确认。

## 13. 一级运行记录

Goal、Decision、Action、Prediction、Outcome 和 Feedback 不继续扩张为个人模型。它们是人生运行过程中的一级记录，通过完整链路为 Personal Intelligence Model 提供证据：

```text
Meaning
→ Goal
→ Decision
→ Action
→ Outcome
→ Experience
→ Memory / Model Update
```

---

# 第五部分：Intelligence Runtime

## 14. Runtime 总则

Intelligence Runtime 的职责不是生成答案，而是把受治理的个人模型和当前现实转化为可解释的判断支持。

| Runtime 组件 | 输入 | 输出 | 禁止 |
| --- | --- | --- | --- |
| Context Engine | 当前问题、模型版本、目标、约束、相关记忆与世界信息 | 本次判断所需的 Life Context | 无限制读取全部人生数据；混用不同时间版本 |
| Reasoning Engine | Life Context、观察与问题 | 原因假设、证据链、未知项、冲突点 | 把相关性写成因果事实 |
| Prediction Engine | 选项、条件、时间范围、历史基线 | 条件化情景、概率范围、关键变量、可逆性 | 伪装成确定预言 |
| Decision Engine | 选项、预测、价值排序、风险与约束 | 权衡说明、建议、需用户决定的关键点 | 替用户做最终选择 |
| Learning Engine | 原预测、原决策、行动、结果与反馈 | 误差分析、经验候选、模型更新候选 | 直接修改 Self、Belief、Capability 或 Memory |

## 15. Planning 与 Action 的位置

Planning 与 Action 不属于个人智能推理组件，但它们是智能与现实之间不可缺少的连接。

```text
Decision
→ PlanningCoordinator
→ Goal / Stage / Quest / Milestone / Step
→ Action
→ Reality Feedback
```

`PlanningCoordinator` 继续是规划链路唯一入口。Runtime 不得生成第二套规划状态，不得绕过合法 Command / Event 改变人生状态，也不得改变既有前后台规划层级和命名。

---

# 第六部分：Reality Feedback Loop

## 16. 七步反馈循环

1. 记录当时的 Context、Prediction、Decision 和理由。
2. 记录实际 Action、Outcome 与环境变化。
3. 比较预测和现实，识别误差，而不只评价成功或失败。
4. 区分决策质量、执行质量、环境影响和随机性。
5. 形成多个原因假设，并标注证据强弱。
6. 生成 Experience、Memory 或 Model Update 候选。
7. 经用户确认和治理规则后更新模型，并验证下一轮 Context 实际采用新版本。

## 17. 闭环成功标准

```text
旧判断
→ 现实误差
→ 可解释学习
→ 合法模型更新
→ 下一次判断发生可验证变化
```

系统必须分开评价决策过程质量和结果质量。一次好结果不证明决策正确，一次坏结果也不证明用户能力不足。

---

# 第七部分：Personal Evolution System

## 18. 四类进化

| 进化维度 | 判断标准 |
| --- | --- |
| Capability Evolution | 在明确情境中的能力表现是否更稳定、可迁移 |
| Belief Evolution | 信念是否更接近现实、更少绝对化，并能解释其证据 |
| Decision Evolution | 预测是否更校准、权衡是否更完整、重复错误是否减少 |
| Strategy Evolution | 方法是否能根据反馈调整，而不是机械重复 |

## 19. 进化证据

每项进化必须关联：

- 旧状态；
- 新证据；
- 适用情境；
- 变化理由；
- 当前置信度；
- 需要时的用户确认。

一次完成任务、一次胜负或一个玩法等级不能直接证明个人进化。

---

# 第八部分：Kernel 边界

## 20. Kernel 属于什么

Kernel 是保障个人智能闭环合法运行的底层语义内核，负责：

- Observation、Claim、Hypothesis、Prediction、Decision、Action、Outcome、Experience、Memory 等核心语义；
- Personal Intelligence Model 的合法变化规则；
- 用户主权、证据、置信度、版本、历史和撤销规则；
- Reality Feedback 与 Model Update 的闭环不变量；
- 每类核心人生记录的唯一权威；
- 上层提交 Observation、Correction、Command 或 Proposal 的统一语义边界。

## 21. Kernel 不属于什么

Kernel 不负责：

- UI、页面、地图或玩法；
- Earth Online 和八岛的产品逻辑；
- AI 模型、Prompt、Agent 人设或供应商；
- 规划页面和任务交互；
- 数据库、API、同步与部署；
- 具体训练方法、奖励经济或社交关系。

该边界与冻结的 Kernel Specification v2.0 方向兼容。本次总架构继任不构成修改 Kernel v2.0 的授权。

---

# 第九部分：Earth Online、八岛与现有产品资产

## 22. Earth Online

Earth Online 定位为 Personal Intelligence Visualization & Sensemaking Layer，回答：

```text
我是谁
我现在在哪里
哪些世界变化与我有关
过去形成了什么模式
未来有哪些可能路径
```

Earth Online 读取受治理的 Self、State、World、Memory、Decision 和 Prediction，形成可视化、洞察和纠错入口。它可以提交新观察、更正和候选，但不能直接修改 Kernel 事实，也不能成为第二个人模型权威。

## 23. 八岛

八岛定位为 Personal Intelligence Improvement Environment，提供训练、行动、恢复、复盘、协作和经验沉淀场景。

- 认知活动可以产生 Belief 变化候选，但不能直接改写 Belief；
- 竞技表现可以成为 Capability Evidence，但胜负不能直接成为能力结论；
- 复盘可以形成 Memory Candidate，但复盘文字不能自动成为长期规律；
- 联盟互动可以产生 Social Capability Evidence，但社交等级不是社会能力事实。

## 24. 现有产品资产的新位置

```text
Personal Intelligence OS
├── Visualization：Earth Online
├── Navigation：路径主页与成长路线
├── Planning：Goal → Stage → Quest → Milestone → Step
├── Action：现实执行与反馈采集
├── Improvement：八岛
└── Companion：AI 长期智能伙伴
```

这些系统是 Personal Intelligence OS 的上层产品能力，不与 Kernel 或 Personal Intelligence Model 平级竞争。

---

# 第十部分：MVP 与十年演进

## 25. Personal Intelligence OS MVP

MVP 不以拥有多少模型或功能判断，而以是否跑通一次最小完整学习闭环判断：

```text
受治理的初始个人理解
→ 一个真实选择
→ 条件化预测与权衡
→ 用户确认 Decision
→ 现有规划与行动链路
→ Outcome / Feedback
→ 预测误差分析
→ 一个 Model Update 候选
→ 用户接受、拒绝或更正
→ 下一轮 Context 使用新版本
```

## 26. MVP 必须证明

- AI 建议不会自动成为用户决定；
- 用户自述、行为证据与 AI 假设可以并存；
- 单次结果不会直接改写稳定 Self；
- 决策质量和结果质量分开评价；
- 模型更新保留证据、旧版本与原因；
- 用户拒绝候选后，当前模型保持不变；
- 更新后的理解真实影响下一次判断。

## 27. MVP 暂不包含

- 完整 World Model 和自动外部世界接入；
- 自动因果发现；
- 长期未来数字孪生；
- 自动修改稳定 Self、Value 或长期 Memory；
- Earth Online 完整形态；
- 八岛完整生态；
- 多 Agent、主动人生 Agent、跨用户比较；
- 远端同步。

## 28. 当前项目边界

当前 M1–M6 Frozen，Dashboard 只允许 Closed Beta Preparation。上述 MVP 是下一阶段产品完成边界，不代表已经授权开发 Feedback、Learning、Memory、Model Update 或任何新 Engine。

## 29. 十年演进顺序

```text
Phase 0  Closed Beta：稳定现有导航与行动基础
Phase 1  Personal Intelligence MVP：跑通最小决策—反馈—学习闭环
Phase 2  Earth Online：让个人智能模型可理解、可探索、可纠正
Phase 3  八岛：建立多场景个人智能提升环境
Phase 4  World Intelligence + Life Simulation：增强外部理解与长期预测
Phase 5  Long-term Intelligence Partner：形成受用户主权约束的长期主动伙伴
```

---

# 第十一部分：继任与兼容策略

## 30. 推荐方案

采用“语义重构”，将 Personal Intelligence OS 设为下一版 Product Architecture 的最高组织原则，同时通过兼容映射保留现有有效资产。

不采用：

- 只在 v1.1 上追加一章的增量补丁，因为新理念会继续被旧功能层级吞没；
- 两份最高产品架构长期并存，因为会形成双重产品权威；
- 原样复制外部 v1.0，因为它缺少 Life State、Meaning & Values、Planning / Action 和治理边界。

## 31. 兼容原则

- 现有 Product Architecture v1.1 在正式继任版本冻结前继续保持唯一正式产品架构权威；
- Kernel v2.0 的用户主权、事实与解释分离、合法更新和历史治理继续有效；
- Technical Architecture v1.0 不因本次产品语义审计自动失效；
- M1–M6 Goal → Stage → Quest → Milestone → Step 与现有 PlanningCoordinator 不变；
- Earth Online、八岛、路径主页和 AI Agent 继续是 Kernel 上层消费者；
- 正式继任版本必须建立旧章节到新架构的完整映射，不允许静默删除现有责任。

## 32. 后续门槛

本文档获批后，下一步不是开发代码，而是由用户另行决定是否：

1. 编写正式的下一版 Product Architecture 候选；
2. 对候选做 Kernel、Technical Architecture、Planning 和 MVP 一致性审查；
3. 明确旧 Product Architecture 的归档与权威切换规则；
4. 冻结新的 Product Architecture；
5. 等待 Dashboard 开放相应实现步骤，再按 MDS 推进。

---

# 第十二部分：审计决议

## 33. 最终决议

《RMP Life OS Personal Intelligence OS Architecture v1.0》表达了比现有 Product Architecture v1.1 更清晰的长期产品本质：RMP 的长期壁垒不是任务管理、页面数量或 AI 对话能力，而是一个能够基于用户人生经历持续提高理解、判断和学习质量的个人智能系统。

它应被发展为下一版正式 Product Architecture，但必须采用本文定义的语义重构：

- 以 Personal Intelligence OS 为最高产品定位；
- 以 Personal Intelligence Model 为长期核心资产；
- 以 Intelligence Runtime 支持理解、推理、预测、选择和学习；
- 以 Reality Feedback Loop 发现预测误差；
- 以 Personal Evolution System 衡量长期变化；
- 以 Kernel Governance 保护用户主权、事实边界和合法更新；
- 以 Earth Online、人生导航、八岛和 AI 伙伴承载上层产品体验；
- 以最小完整学习闭环定义 MVP；
- 保留并映射现有冻结资产，不直接覆盖或绕过治理入口。

本决议是产品架构继任设计结论，不是实现授权。
