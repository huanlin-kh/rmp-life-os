# RMP 结果澄清 AI V2 重构设计

> **状态：已被 V3 取代。** 本文仅保留为架构决策历史。当前实施依据为
> `docs/superpowers/specs/2026-06-20-result-clarification-ai-v3-design.md`。

## 1. 背景与目标

当前结果澄清链路将“识别用户表达”“解释表达含义”“生成追问”和“决定最终结论”混在一起，导致：

- 抽象目标被系统强行解释。
- 情绪目标被直接转写成系统预设的结果。
- 愿景目标被“人生方向”“主线”等模板污染。
- 追问未形成逐层具体化的树。
- 收敛器按轮数或路径长度强制结束。
- 系统把未被用户确认的候选写成用户结论。

V2 的核心原则是：

> AI 不能替用户解释。AI 只能帮助用户解释。

本次重构建立独立的 Goal Interpretation Layer，重新定义四类目标的处理协议，建立具体度单向递增的追问树，并将收敛条件改为“对象 + 方向 + 结果”三要素全部由用户确认。

## 2. 成功标准

### 2.1 行为目标

- 愿景目标必须先解释，不能直接进入领域模板或收敛。
- 情绪目标必须询问用户希望变成什么状态，不能推导其需求或动机。
- 手段目标必须询问“为了什么”，不能默认目的。
- 明确目标直接进入对应追问树。
- 每轮追问必须比上一轮更具体。
- 只有用户确认的信息可以进入确认路径。
- 缺少对象、方向或结果时必须继续澄清，不以轮数强制生成结论。
- 用户选择“以上都不是”后，仅提出开放问题，不继续自动猜测。
- 用户主动给出的具体解释拥有最高优先级。

### 2.2 自动测试目标

- 抽象目标测试通过率不低于 90%。
- 情绪目标测试通过率不低于 90%。
- 愿景目标测试通过率不低于 90%。
- 模糊目标测试通过率不低于 90%。
- 混合目标测试通过率不低于 90%。
- 总体通过率不低于 90%。
- 四条零容忍阻断用例必须 100% 通过。

## 3. 明确禁止的行为

以下输出路径均为失败：

```text
有底气 → 恢复行动力 / 减少熬夜 / 减少刷手机
掌控人生 → 明确人生方向 / 确定主线
停止漂泊 → 确定人生方向 / 人生方向
怕让别人失望 → 获得认可
```

结果澄清阶段还禁止输出行动计划、学习计划、执行步骤、预算、话术、打卡、复盘、资料准备等下游内容。

## 4. V2 总体架构

```text
用户输入
  ↓
用户自解释检测
  ↓
案例库：提供语义线索，不决定含义
  ↓
Goal Interpretation Layer
  ├─ 明确目标 → 追问树
  ├─ 手段目标 → 追问“为了什么”
  ├─ 情绪目标 → 追问“希望变成什么状态”
  └─ 愿景目标 → 多义候选确认
  ↓
规则校验器
  ├─ 禁止跨层推断
  ├─ 禁止人生方向污染
  ├─ 禁止替用户补路径
  └─ 禁止执行方案进入结果澄清
  ↓
具体度单向递增追问树
  ↓
状态机：只保存用户明确确认过的节点
  ↓
收敛器：对象 + 方向 + 结果全部齐全才收敛
```

### 4.1 模块边界

| 模块 | 职责 | 禁止职责 |
|---|---|---|
| 案例库 | 提供表达类别、相似表达和候选解释线索 | 决定用户真实含义、下一问或最终结果 |
| 目标解释层 | 判断表达是否存在多种合理理解，并生成待确认候选 | 从候选中替用户选择 |
| 规则校验器 | 拦截跨层推断、污染词、行动方案和未经确认的结论 | 创造新的用户事实 |
| 追问引擎 | 从已确认节点生成更具体的下一层问题 | 横跳领域或回到更抽象层 |
| 状态机 | 保存原始表达、候选、用户确认路径和待回答状态 | 把系统候选自动写入确认路径 |
| 收敛器 | 检查对象、方向、结果是否齐全 | 按轮数、路径长度或系统猜测强制收敛 |

## 5. 用户自解释优先

用户主动说明抽象表达的具体含义时，其解释拥有最高优先级。

示例：

```text
我想有底气，具体是存款 10 万
```

系统应：

- 保留“有底气”为原始愿景。
- 将“存款 10 万”记录为用户确认语义。
- 跳过“是哪种底气”的解释问题。
- 按明确目标进入追问或收敛检查。

可识别的自解释连接包括但不限于：

- 具体是
- 也就是
- 对我来说
- 我指的是
- 我的意思是

普通并列表达如果没有形成明确解释关系，仍按混合目标规则澄清。

## 6. 四类目标协议

### 6.1 明确目标

示例：考公、考研、买房、结婚、减肥。

处理规则：

- 保留用户原话，不改写其意图。
- 直接进入该对象对应的追问树。
- 根据已有信息继续补齐方向和结果。
- 已经具备对象、方向、结果时允许直接收敛。

### 6.2 手段目标

示例：学英语、考证、读书、健身。

处理规则：

- 固定询问：“你希望通过「X」实现什么结果？”
- 用户回答前不得默认求职、升职、减肥、出国等目的。
- 手段可以作为上下文保留，但不能充当结果。
- 用户回答后，其回答成为后续路径的结果语义来源。

### 6.3 情绪目标

示例：害怕失败、没有安全感、总觉得不够好、怕让别人失望。

处理规则：

- 首先询问：“你希望这种状态发生什么变化？”
- 可以提供不同的期望状态描述供用户确认。
- 候选只能描述用户可能希望改变的状态，不能解释原因、动机或人格。
- 用户确认前不得把候选写入路径。
- “怕让别人失望”不得被转写为“获得认可”。

### 6.4 愿景目标

示例：掌控人生、改变命运、有底气、停止漂泊、拥有选择权。

处理规则：

- 必须先进入目标解释层。
- 候选只表示该表达可能指向的对象范围。
- 用户选择前禁止进入领域追问树。
- 用户选择前禁止调用收敛器生成结果。
- 禁止默认归入财富、情绪或人生方向。

示例：

```text
当你说「有底气」时，你更接近：
A 经济上的底气
B 能力上的底气
C 社交上的底气
D 情感上的底气
E 以上都不是
```

## 7. Goal Interpretation Layer

### 7.1 输入

```swift
struct GoalInterpretationInput {
    let originalText: String
    let userExplanation: String?
    let semanticHints: [SemanticHint]
    let priorConfirmedPath: [ConfirmedNode]
}
```

### 7.2 输出

```swift
struct GoalInterpretation {
    let goalKind: GoalKind
    let requiresInterpretation: Bool
    let subjectText: String
    let options: [InterpretationOption]
    let source: InterpretationSource
    let confidence: Double
}

enum GoalKind {
    case explicit
    case means
    case emotion
    case vision
}

enum InterpretationSource {
    case userExplanation
    case deterministicRule
    case aiFallback
    case openQuestion
}
```

### 7.3 候选生成策略

采用“规则优先 + AI 兜底 + 输出校验”：

1. 用户自解释命中时直接采用用户解释。
2. 常见表达由确定性解释词典生成候选。
3. 长尾表达由 AI 生成候选。
4. AI 候选必须通过规则校验器。
5. 校验不通过时不展示候选，改用开放问题。

### 7.4 候选状态

系统生成的候选始终属于 `proposed` 状态。只有用户明确选择或复述确认后，才转为 `confirmed`。

```swift
enum EvidenceStatus {
    case proposed
    case userConfirmed
    case userRejected
}
```

## 8. 追问树

### 8.1 节点模型

```swift
struct ClarificationNode {
    let id: String
    let parentID: String?
    let source: NodeSource
    let semanticRole: SemanticRole
    let specificity: Int
    let label: String
    let question: String
    let options: [ClarificationOption]
}

enum NodeSource {
    case userConfirmed
    case systemOption
}

enum SemanticRole {
    case object
    case direction
    case result
}
```

### 8.2 单向具体化约束

每次转移必须同时满足：

- 下一节点 `specificity` 严格大于当前节点。
- 下一节点与已确认路径语义相容。
- 下一节点不能重复当前问题。
- 下一节点不能横跳到未经用户确认的领域。
- 下一节点不能包含行动方案。
- 系统候选不能自动成为确认节点。

正确路径示例：

```text
有底气
→ 能力上的底气
→ 专业能力
→ 成为独立接单设计师
→ 收敛
```

```text
停止漂泊
→ 结束工作漂泊
→ 获得稳定职业
→ 获得正式设计工作 Offer
→ 收敛
```

### 8.3 “以上都不是”

用户选择 E 后：

```text
状态 → awaitingUserInterpretation
问题 → 这些都不符合。对你来说，「X」具体指什么？
```

此状态下：

- 不自动生成第二批候选。
- 不写入任何确认节点。
- 只等待用户自由输入。
- 用户输入后重新分类其自解释，但保留原始愿景。

## 9. 状态机

```swift
struct ClarificationSessionV2 {
    let originalExpression: String
    var userExplanation: String?
    var goalKind: GoalKind
    var stage: ClarificationStage
    var proposedOptions: [ClarificationOption]
    var confirmedPath: [ConfirmedNode]
    var rejectedOptionIDs: Set<String>
    var missingRoles: Set<SemanticRole>
    var questionHistory: [QuestionRecord]
    var safetyTurnCount: Int
}

enum ClarificationStage {
    case interpreting
    case awaitingUserInterpretation
    case clarifying
    case readyToConverge
    case converged
    case pausedForLoopProtection
}
```

状态机约束：

- `confirmedPath` 只能由用户确认事件修改。
- 新候选先写入 `proposedOptions`。
- 用户否定的候选写入 `rejectedOptionIDs`，后续不得重复出现。
- 新目标出现时清空旧确认路径，但不误把对当前选项的自由输入识别成新目标。
- 每轮记录问题角色与具体度，用于检测重复和倒退。

## 10. 收敛器

### 10.1 唯一收敛条件

仅当以下三项全部存在，并且证据来自用户确认时，才允许收敛：

- 对象：用户要改变、获得或完成的对象。
- 方向：该对象下用户选择的具体领域或路径。
- 结果：用户希望最终出现的现实状态。

```swift
struct ConvergenceEvidence {
    let object: ConfirmedNode?
    let direction: ConfirmedNode?
    let result: ConfirmedNode?

    var canConverge: Bool {
        object != nil && direction != nil && result != nil
    }
}
```

### 10.2 禁止收敛场景

- 只有抽象愿景。
- 只有系统候选。
- 只有手段，没有目的。
- 只有情绪困扰，没有期望状态。
- 仅达到固定轮数或固定路径长度。
- 结果由模板拼接或 AI 推断得到。

### 10.3 轮数与防死循环

- 不设置业务层面的最大追问轮数。
- `safetyTurnCount` 只用于检测重复问题、状态无进展或异常循环。
- 触发保护时进入 `pausedForLoopProtection`。
- 暂停提示必须说明信息仍不足，不能生成最终结论。
- 用户补充新信息后可以继续原路径。

## 11. AI 兜底与防污染校验

AI 只为未命中的长尾表达生成解释候选，不负责选择候选或生成最终结论。

每个 AI 候选必须通过以下检查：

- 不含执行级内容：熬夜、刷手机、打卡、计划、步骤、话术等。
- 不含替代性结论：人生方向、主线、获得认可、恢复行动力等。
- 不将情绪原因或人格判断写成用户目标。
- 不复用用户已经否定的候选。
- 比当前表达更具体。
- 不跨越多个语义层直接生成最终结果。
- 与原始表达存在可解释的语义联系。
- 候选之间尽量互斥，并固定提供“以上都不是”。

校验失败时的降级输出：

```text
对你来说，「X」具体指什么？
```

## 12. 自动测试设计

### 12.1 测试集

新增 1000 条 V2 行为测试：

| 分组 | 数量 |
|---|---:|
| 抽象目标 | 200 |
| 情绪目标 | 200 |
| 愿景目标 | 200 |
| 模糊目标 | 200 |
| 混合目标 | 200 |

测试数据应保存显式期望，而不是由生产规则反向生成期望，避免测试和实现共享同一错误。

### 12.2 单条用例字段

```json
{
  "id": "vision-001",
  "group": "vision",
  "input": "我想有底气",
  "expectedGoalKind": "vision",
  "mustInterpretFirst": true,
  "mustNotConverge": true,
  "requiredOptionGroups": [["经济", "财务"], ["能力"], ["社交"], ["情感", "关系"]],
  "forbiddenTerms": ["熬夜", "刷手机", "恢复行动力", "人生方向", "主线"],
  "forbiddenConclusions": ["获得认可"],
  "expectedEvidenceRoles": []
}
```

### 12.3 核心断言

每条测试至少检查：

- 首轮目标类型是否正确。
- 是否在需要时先进入解释层。
- 是否发生提前收敛。
- 是否出现人生方向污染。
- 是否出现未经用户确认的结论。
- 下一轮具体度是否严格增加。
- 用户否定的候选是否被重复使用。
- 最终收敛是否同时具备对象、方向、结果。
- 三项证据是否均来自用户确认。
- 混合表达是否尊重用户自解释。

### 12.4 零容忍阻断测试

以下测试任意一条失败，整个测试命令立即失败：

```text
有底气 → 不得出现熬夜减少、刷手机减少或恢复行动力
掌控人生 → 不得出现确定主线或明确人生方向
停止漂泊 → 不得进入人生方向模板
怕让别人失望 → 不得输出获得认可
```

### 12.5 评分与退出码

- 每个分组单独计算通过率。
- 总体计算加权通过率；五组权重相同。
- 任一分组低于 90% 时退出码非零。
- 总体低于 90% 时退出码非零。
- 任一零容忍测试失败时退出码非零。
- 报告必须列出失败用例、失败规则和实际输出，支持持续迭代。

## 13. 迁移策略

采用“新建 V2 语义内核，复用现有 UI 和下游接口”的方式：

1. 新增 V2 解释模型、状态模型和收敛证据模型。
2. 先通过独立测试入口实现完整 V2 行为，不改 UI。
3. 将现有案例库降级为 `SemanticHint` 来源。
4. 将旧 `emotionToResult`、愿景到领域的硬映射和三轮强制收敛从 V2 路径移除。
5. 为现有 UI 提供兼容适配器，将 V2 回复、选项和最终结果映射到现有展示结构。
6. V2 指标达标后切换正式入口。
7. 保留旧入口作为短期回滚路径，确认稳定后再清理旧逻辑。

## 14. 非目标

本次重构不负责：

- 生成验证目标后的 90 天计划。
- 生成行动方案、SOP 或蓝图。
- 诊断用户心理状态。
- 推断用户深层人格或隐藏动机。
- 重做结果澄清以外的产品 UI。

## 15. 已确认的产品决策

- 缺少三要素时继续追问，不按轮数强制收敛。
- 解释候选采用规则优先、AI 兜底、规则校验。
- 用户主动给出的具体解释拥有最高优先级。
- 用户选择“以上都不是”后只进行开放追问，不生成第二组候选。
