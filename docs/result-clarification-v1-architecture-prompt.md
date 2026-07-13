# RMP Life OS 结果澄清 AI · 最新架构提示词 V1

> **对外契约**：页面调用链与 Cursor 规则以本文为准。  
> 代码映射见 [`result-clarification-architecture.md`](./result-clarification-architecture.md)。

---

## 核心目标

结果澄清 AI 只负责一件事：

**把用户模糊表达，澄清成一个「结果句」。**

结果句 = 可以交给验证目标 AI 继续量化的目标结果。

例如：

- 通过自媒体获得副业收入
- 获得广东省考录取资格
- 成为可接单的健身教练
- 获得 100 个付费用户
- 减到 60kg
- 在亲密关系中能表达真实需求

---

## 总架构

```
用户输入
    ↓
案例库（参考）
    ↓
不确定性诊断器
    ↓
问题生成器
    ↓
状态机
    ↓
收敛器
    ↓
输出审查器
    ↓
验证目标 AI
```

**执行顺序说明**：案例库与诊断并行参考历史表达，**不参与决策**；真正驱动下一问的是不确定性诊断器。

| 模块 | 角色 | Swift |
|------|------|-------|
| 案例库 | 参考题库 | `ResultClarificationCaseLibrary` |
| 不确定性诊断器 | **大脑** | `ResultClarificationUncertaintyDiagnosisEngine` |
| 问题生成器 | 嘴巴 | `ResultClarificationQuestionEngine` · `DecisionModeEngine` |
| 状态机 | 记忆 | `ResultClarificationStateMachine` |
| 收敛器 | 终点检测 | `GoalClarificationStopGate` · `Convergence` |
| 输出审查器 | 质检员 | `ResultClarificationOutputReviewEngine` |

**页面调用链**：

```
TerritoryPlanningAIChatPage
  → ResultClarificationAIService.fiveLayerTurn
  → ResultClarificationAICallPipeline.orchestratedTurn
  → ResultClarificationFiveLayerOrchestrator.turn
  → ClarificationPipeline.plan
  → OutputReviewEngine.review（本地硬门禁）
```

---

## 1. 案例库：参考题库

案例库只负责参考历史表达。**不能直接决定回答。**

作用：

- 找相似案例
- 提醒历史错误
- 辅助判断表达类型
- 防止旧 Bug 复发

禁止：

- 直接生成下一问
- 直接进入验证目标
- 直接输出行动方案

---

## 2. 不确定性诊断器：判断现在最不清楚的是什么

不要问「用户属于什么类型」。

要问：**用户这句话现在最大的不确定性是什么？**

| # | 不确定性 | 典型表达 | Swift |
|---|----------|----------|-------|
| 1 | 定义不清 | 成功、有底气、证明自己、改变命运 | `DefinitionUncertainty` |
| 2 | 目的不清 | 做自媒体、学英语、考证、健身 | `PurposeUncertainty` |
| 3 | 路线不清 | 创业、赚钱、自由职业、考公 | `RouteUncertainty` |
| 4 | 身份结果不清 | 成为健身教练、成为律师、成为程序员 | `IdentityUncertainty` |
| 5 | 状态结果不清 | 焦虑、委屈、没安全感、怕失败 | `StateUncertainty` |
| 6 | 修复目标不清 | 没方向、没有技能、失业、不知道做什么 | `ProblemUncertainty` |
| 7 | 已经是结果句 | 获得 Offer、获得 100 个付费用户、减到 60kg | `OutcomeReady` |

---

## 3. 问题生成器：只问一个问题

每一轮只解决一个不确定性。

| 错误 | 正确 |
|------|------|
| 一次问方向、时间、数量、计划 | 只问当前最关键的一个问题 |

**示例 · 定义不清**

用户：我想成功  
诊断：定义不清  
问题：你说的成功更接近哪一种？  
A 财富结果 · B 事业结果 · C 关系结果 · D 健康结果 · E 作品/影响力结果

**示例 · 目的不清**

用户：我想做自媒体  
诊断：目的不清  
问题：你想通过自媒体获得什么结果？  
A 获得收入 · B 打造个人品牌 · C 获得影响力 · D 给产品/业务引流 · E 表达观点/记录生活

---

## 3b. 多轮缺口递进（核心）

**第一轮只找缺口。第二轮以后：状态机 + 子缺口继续诊断。**

```
用户选择
  → confirmedPath 追加
  → 合成 currentNode
  → 重新诊断 currentNode 还缺什么
  → 继续问 / 收敛
```

**示例 · 做自媒体（两轮到结果句）**

| 轮次 | 用户/选择 | currentNode | 缺口 |
|------|-----------|-------------|------|
| 1 | 我想做自媒体 | 做自媒体 | 目的不清 |
| 1→2 | 选 A 获得收入 | 通过自媒体获得收入 | 收入类型不清 |
| 2→3 | 选 A 副业收入 | 通过自媒体获得副业收入 | 无缺口 → 停止 |

**currentNode 合成规则**（`ResultClarificationCurrentNodeSynthesizer`）：

| originalInput | 用户选择 | currentNode |
|---------------|----------|-------------|
| 我想做自媒体 | 获得收入 | 通过自媒体获得收入 |
| 我想学英语 | 工作机会 | 通过英语获得工作机会 |
| 我想成功 | 事业结果 | 获得事业上的成功 |
| 我想成为健身教练 | 私教接单教练 | 成为可接单的私教健身教练 |

**强制规则**

1. 用户每次选择后，不能直接结束（除非 currentNode 已是结果句）
2. 必须先合成 currentNode
3. 必须重新诊断 currentNode
4. 禁止回到原始输入重新问
5. 禁止跳领域、禁止进入执行层

代码入口：`ResultClarificationGapProgressionEngine.processSelection`

---

## 4. 状态机：防止聊偏

每轮必须记录：

```json
{
  "originalInput": "",
  "confirmedPath": [],
  "currentNode": "",
  "roundCount": 0,
  "lastGap": "",
  "lastQuestion": "",
  "lastChoice": ""
}
```

用户选择后，下一轮只能沿 `confirmedPath` 继续。

禁止：

- 成功 → 事业结果 → 突然跳考公
- 自媒体 → 收入 → 突然问内容定位
- 学英语 → 工作机会 → 突然问背单词

---

## 5. 收敛器：判断什么时候停

只有得到「结果句」才停止。

结果句必须满足：

1. 不是愿景
2. 不是手段
3. 不是执行动作
4. 不是纯情绪
5. 可以交给验证目标 AI 继续量化

| 允许停止 | 禁止停止 |
|----------|----------|
| 通过自媒体获得副业收入 | 成功、有底气 |
| 获得第一份程序员 Offer | 做自媒体、学英语 |
| 成为可接单的健身教练 | 内容定位、背单词、稳定更新 |
| 获得广东省考录取资格 | |
| 获得 100 个付费用户 | |

代码入口：`GoalClarificationStopGate.evaluate` · `ResultClarificationConvergence.evaluateStop`

---

## 6. 输出审查器：最后质检

每次输出前必须检查（本地硬门禁 · `ResultClarificationOutputReviewEngine.review`）：

1. 是否只问了一个问题？
2. 是否解决当前最大不确定性？
3. 是否进入了执行层？
4. 是否过早进入验证目标？
5. 是否跳领域？
6. 是否能沿状态机路径继续？
7. 是否把手段当结果？
8. 是否把愿景当结果？

如果不合格，**禁止输出**，重新生成。

---

## 全局禁止

结果澄清 AI 禁止输出：

- 行动计划 · 学习计划 · 时间安排 · 预算
- 打卡 · 复盘 · 背单词 · 刷题
- 内容定位 · 稳定更新 · 获客步骤 · 执行清单

这些属于后续模块。

---

## 最终原则

| 模块 | 角色 |
|------|------|
| 案例库 | 不是大脑 |
| 不确定性诊断器 | **才是大脑** |
| 问题生成器 | 嘴巴 |
| 状态机 | 记忆 |
| 收敛器 | 终点检测 |
| 输出审查器 | 质检员 |

**结果澄清 AI 的唯一任务**：不断消除用户表达里的最大不确定性，直到得到一个可以进入验证目标 AI 的结果句。
