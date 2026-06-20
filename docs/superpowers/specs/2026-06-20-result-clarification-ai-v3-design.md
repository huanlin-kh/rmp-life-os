# RMP 结果澄清 AI V3 架构设计

## 1. 产品目标

V3 的唯一主流程是：

```text
用户输入任何一句话
→ 逐层澄清用户本人确认的含义
→ 收敛成一个明确结果
→ 进入验证目标 AI
```

必须消除以下旧路径：

```text
用户输入
→ AI 猜测用户含义
→ 将猜测写成用户事实
→ 错误收敛
```

核心原则：

> AI 不能替用户解释。AI 只能帮助用户解释。

> 系统候选不是用户事实。只有用户确认的内容才能参与收敛和结果生成。

## 2. 成功标准

### 2.1 产品行为

- 任意输入先经过输入解析，不直接进入目标结论。
- 抽象表达必须先经过目标解释层。
- 系统先判断 Result、Direction、Method、Component、Emotion、Vision、Dilemma 七类语义类型，再选择追问模式。
- Action 不属于合法目标类型；任何执行过程进入候选、状态或最终结果时必须被拦截。
- 每一轮追问必须比上一轮更具体。
- 状态机只保存用户确认事实，不保存系统猜测为事实。
- 收敛器按对象、方向、结果三个语义槽位判断，不按轮数或节点数判断。
- 结果生成器只能无损重组用户确认的证据，不得新增语义。
- 只有明确结果才能进入验证目标 AI。

### 2.2 自动测试

- 抽象目标组通过率不低于 90%。
- 情绪目标组通过率不低于 90%。
- 愿景目标组通过率不低于 90%。
- 模糊/困境目标组通过率不低于 90%。
- 混合目标组通过率不低于 90%。
- 总体通过率不低于 90%。
- 九层核心契约测试必须 100% 通过。
- 硬阻断测试必须 100% 通过。
- 七类分类器总体准确率不低于 90%。
- Action 被写入最终结果的比例必须为 0%。

## 3. 九层总架构

```text
用户输入
    ↓
① 输入解析层
    ↓
② 目标解释层
    ↓
③ 目标分类层
    ↓
④ 规则引擎
    ↓
⑤ 追问引擎
    ↓
⑥ 状态机
    ↓
⑦ 收敛器
    ↓
⑧ 结果生成器
    ↓
⑨ 验证目标 AI
```

### 3.1 分层原则

| 层 | 只负责 | 明确禁止 |
|---|---|---|
| 输入解析层 | 判断输入在当前对话中的作用 | 解释目标含义 |
| 目标解释层 | 把抽象表达变成可确认的多义候选 | 替用户选择含义 |
| 目标分类层 | 判断七类目标语义与处理协议 | 决定最终领域或结果 |
| 规则引擎 | 选择追问模式 | 生成最终结果 |
| 追问引擎 | 决定当前节点的下一问 | 从案例库直接取结论 |
| 状态机 | 保存控制状态和用户确认事实 | 将系统候选写成确认事实 |
| 收敛器 | 检查语义槽位是否完整 | 拼接或润色最终结果 |
| 结果生成器 | 无损重组已确认槽位 | 新增数字、地点、时间、原因或路径 |
| 验证目标 AI | 将明确结果转成 90 天可验证目标 | 反向修改用户确认结果 |

九层图表示模块依赖顺序，不表示系统在分类前就向用户提问。第二层先做无副作用的自解释提取和语义特征准备；第三层完成七类判断；只有分类结果为 Vision 时，第四层规则引擎才调用第二层已经准备好的解释候选并展示给用户。

```text
输入解析
→ 自解释提取与语义特征准备（不提问）
→ Action Guard
→ 七类目标判断
→ 选择追问模式
→ Vision 才展示解释候选
```

因此，任何用户可见追问之前都必须已经存在 `GoalTypeDecision`。

### 3.2 Result Layer 与 Action Layer

七类目标用于判断用户当前输入的语义类型。Action 是独立的非法层，不是第八种目标类型。

```swift
enum SemanticLayer: String, Codable {
    case resultLayer
    case actionLayer
}
```

结果澄清阶段允许识别和澄清结果，不允许把执行过程包装成结果。

```text
粉丝增长
→ 模糊过程或方向，不能收敛

90 天新增 1 万粉丝
→ 有明确完成标准，可判为 Result

稳定更新
→ Action

连续 90 天发布 30 条内容
→ 仍是 Action 完成量，不是用户最终结果
```

Action Guard 必须使用语义与上下文判断，不能只依赖关键词。

## 4. 第一层：输入解析层

### 4.1 职责

- 清洗用户输入。
- 识别否定。
- 识别纠正。
- 识别对上一问的回答。
- 识别新目标。
- 识别不确定。
- 识别要求系统代选。

示例：

```text
不是这个
我要考研
其实我想赚钱
不知道
帮我选
```

这些输入必须先被解析为对话事件，再交给后续层。

### 4.2 输出协议

```swift
enum InputIntent: String, Codable {
    case newGoal
    case answer
    case correction
    case rejection
    case uncertainty
    case requestRecommendation
}

struct ParsedInput: Equatable {
    let rawText: String
    let normalizedText: String
    let intent: InputIntent
    let correctedText: String?
    let rejectedOptionIDs: [String]
}
```

输入解析层不得产生目标类型、领域、候选结果或最终结果。

## 5. 第二层：Goal Interpretation Layer

### 5.1 职责

将不能直接理解为明确结果的抽象表达，转换成用户可以确认的多种合理解释。

```text
抽象表达
→ 多义候选
→ 用户确认
→ 可追问表达
```

示例：

```text
我想有底气

当你说「有底气」时，你更接近：
A 经济底气
B 能力底气
C 社交底气
D 情感底气
E 以上都不是
```

```text
我想掌控人生

你更想掌控：
A 财务
B 职业
C 时间
D 情绪
E 以上都不是
```

```text
我想停止漂泊

你更想结束：
A 工作漂泊
B 城市漂泊
C 关系漂泊
D 生活不稳定
E 以上都不是
```

### 5.2 用户自解释优先

用户主动说明抽象表达的含义时，其说明拥有最高优先级：

```text
我想有底气，具体是存款 10 万
```

系统应保留“有底气”为原始表达，并将“存款 10 万”作为用户确认解释。不得再次询问是哪种底气。

自解释连接包括：

- 具体是
- 也就是
- 对我来说
- 我指的是
- 我的意思是

### 5.3 输入输出

```swift
struct GoalInterpretationInput {
    let parsedInput: ParsedInput
    let semanticHints: [SemanticHint]
    let confirmedEvidence: [Evidence]
}

struct GoalInterpretation {
    let requiresInterpretation: Bool
    let subjectText: String
    let userExplanation: String?
    let options: [InterpretationOption]
    let source: InterpretationSource
}

enum InterpretationSource {
    case userExplanation
    case deterministicLibrary
    case aiFallback
    case openQuestion
}
```

### 5.4 候选生成

采用：

```text
用户自解释
→ 解释库确定性命中
→ AI 长尾兜底
→ 污染校验
→ 开放问题降级
```

AI 生成的候选只能作为待确认选项，不能成为用户事实。

目标解释层分为两个阶段：

1. `prepare`：提取用户自解释、查解释库、准备候选，不产生用户可见问题。
2. `present`：仅在七类分类器判定为 Vision 且规则引擎选择 `interpretVision` 后展示候选。

非 Vision 类型不得展示愿景解释候选。

用户选择“以上都不是”后进入开放解释状态：

```text
这些都不符合。对你来说，「X」具体指什么？
```

不得自动生成第二组候选。

## 6. 第三层：目标类型判断器

### 6.1 七类语义类型

```swift
enum GoalSemanticType: String, Codable {
    case result
    case direction
    case method
    case component
    case emotion
    case vision
    case dilemma
}

struct GoalTypeDecision: Equatable {
    let type: GoalSemanticType
    let confidence: Double
    let reasons: [String]
    let semanticLayer: SemanticLayer
}
```

#### Type 1：Result

已经表达完成结果或验收标准。

示例：

- 90 天获得 100 个付费用户。
- 存款达到 10 万。
- 减到 60kg。
- 雅思 7 分。

处理协议：识别已有槽位，只追问缺失信息；槽位齐全后允许收敛。

#### Type 2：Direction

表达目标方向，但尚未形成可验收结果。

示例：

- 创业。
- 考公。
- 自由职业。
- 移民。
- 结婚。

处理协议：提供互斥方向分流，使用 OR 选择。

#### Type 3：Method

表达工具、路径、训练或媒介，但未说明最终想得到什么。

示例：

- 做自媒体。
- 学英语。
- 考证。
- 学编程。
- 健身。
- 读书。

处理协议：固定先问“你想通过这个手段实现什么结果？”。禁止确认目标或直接收敛。

#### Type 4：Component

目标天然由多个必要结果共同构成，组成项是 AND 关系，通常都需要满足。

示例：

- 成为律师。
- 成为健身教练。
- 开咖啡店。
- 做咨询师。

处理协议：确认必要组成结果，禁止渲染成互斥单选。

Component 采用语义定义，不按“成为”或“开设”等句式硬判。组成项必须是结果状态，不能是动作。

#### Type 5：Emotion

核心表达是当前感受、恐惧、自我评价或关系压力。

示例：

- 害怕失败。
- 没有安全感。
- 觉得自己不够好。
- 怕让别人失望。

处理协议：询问用户希望改变成什么状态，不替用户生成结果。

#### Type 6：Vision

抽象且存在多种合理解释。

示例：

- 掌控人生。
- 拥有选择权。
- 停止漂泊。
- 改变命运。
- 有底气。

处理协议：进入目标解释层。解释未确认前禁止进入领域树和收敛器。

#### Type 7：Dilemma

表达卡住、不知道如何选择或现实困境。

示例：

- 不知道干什么。
- 辞职没方向。
- 赚钱不知道做什么。

处理协议：先拆解并确认卡点对象，不直接提供最终目标。

### 6.2 判定优先级

分类器依次检查：

1. 用户自解释：以用户明确说明为最高证据。
2. Result：存在明确对象与完成标准。
3. Vision：抽象且存在多种合理解释。
4. Emotion：核心是感受、恐惧、自我评价或关系压力。
5. Dilemma：核心是卡住、不知道选择或现实困境。
6. Component：多个必要结果构成 AND 关系。
7. Method：表达路径或工具，但没有结果。
8. Direction：已有目标方向，但没有结果标准或必要组成结构。

低置信度时继续澄清，不得强行分类。分类只决定处理协议，不代表用户的最终领域，也不得直接填充收敛槽位。

## 7. 第四层：规则引擎

规则引擎将目标类型映射为唯一追问模式：

| 目标类型 | 追问模式 |
|---|---|
| Result | 补齐缺失槽位 |
| Direction | 方向分流 |
| Method | 手段转结果 |
| Component | 组成结果确认 |
| Emotion | 情绪转状态 |
| Vision | 解释优先 |
| Dilemma | 卡点对象拆解 |

```swift
enum FollowUpMode: String, Codable {
    case completeMissingSlots
    case refineDirection
    case meansToOutcome
    case confirmComponents
    case emotionToState
    case interpretVision
    case decomposeDilemma
}
```

规则引擎只选择模式，不生成最终结果。

### 7.1 困境拆解边界

例如：

```text
辞职没方向
```

可以询问：

```text
你现在主要卡在哪一部分？
A 职业选择
B 能力匹配
C 收入压力
D 生活安排
E 以上都不是
```

不得直接输出“找到工作”“确定职业方向”等系统结论。

### 7.2 Component AND 协议

Component 不能使用普通 A/B/C/D 方向单选。

```swift
struct ComponentRequirement {
    let id: String
    let resultText: String
    let evidenceSource: EvidenceSource
    var status: RequirementStatus
}

enum RequirementStatus {
    case proposed
    case userConfirmed
    case userAdjusted
    case userRejected
}
```

交互示例：

```text
成为健身教练通常需要确认这些结果：

✓ 取得用户认可的教练资格
✓ 具备独立带课能力
✓ 获得真实带课经验

A 这些就是我的目标
B 我需要调整
```

约束：

- 组成项之间是 AND 关系，不是 OR 关系。
- 组成项必须描述结果状态。
- 禁止混入计划、步骤或动作。
- 系统提出的组成项仍是候选，不自动成为用户事实。
- 用户确认后，多个组成结果可以分别写入确认依据。
- 用户拒绝某个必要项时，进入调整状态，不替用户纠正。
- 只有用户确认的组成结果可以参与槽位填充。

## 8. 第五层：追问引擎

### 8.1 核心职责

追问引擎回答：

```text
基于当前用户已确认节点和缺失槽位，
下一轮最应该问什么？
```

它不由案例库驱动。案例库不能直接决定下一问。

### 8.2 节点模型

```swift
struct ClarificationNode {
    let id: String
    let parentID: String?
    let semanticRoles: Set<ResultSlot>
    let specificity: Int
    let label: String
    let question: String
    let options: [FollowUpOption]
}
```

### 8.3 追问约束

- 下一问必须比当前节点更具体。
- 不得跨越已确认领域。
- 不得重复已被用户拒绝的候选。
- 不得退回更抽象层。
- 不得进入行动步骤、学习计划或执行方案。
- 系统候选本身不算用户事实。
- 优先询问当前缺失且最能推进收敛的语义槽位。

路径示例：

```text
学英语
→ 为什么学
→ 工作
→ 英文面试
→ 通过外企面试
```

```text
有底气
→ 能力底气
→ 专业能力
→ 独立接单
```

### 8.4 具体度

追问节点必须具有可比较的 `specificity`。合法转移要求：

```swift
next.specificity > current.specificity
```

如果生成的问题重复、横跳或具体度不增加，必须拒绝该问题并触发降级或循环保护。

## 9. 第六层：状态机

### 9.1 状态模型

```swift
struct ClarificationSessionV3 {
    var currentDomain: String?
    var goalType: GoalSemanticType
    var currentNode: String?
    var proposedOptions: [FollowUpOption]
    var confirmedEvidence: [Evidence]
    var rejectedOptionIDs: Set<String>
    var lastChoice: String?
    var roundCount: Int
    var stage: ClarificationStage
    var questionHistory: [QuestionRecord]
}

enum ClarificationStage {
    case interpreting
    case awaitingOpenInterpretation
    case classifying
    case clarifying
    case readyToConverge
    case converged
    case pausedForLoopProtection
}
```

### 9.2 证据状态

```swift
enum EvidenceStatus {
    case proposed
    case userConfirmed
    case userRejected
}

struct Evidence {
    let text: String
    let sourceInput: String
    let roles: Set<ResultSlot>
    let status: EvidenceStatus
}
```

### 9.3 状态约束

- `confirmedEvidence` 只能由用户确认事件写入。
- 系统生成候选只进入 `proposedOptions`。
- 用户拒绝的候选进入 `rejectedOptionIDs`，不得再次出现。
- 新目标清理不兼容路径。
- 纠正输入删除被否定证据，并保留仍兼容的确认事实。
- `roundCount` 只用于循环保护，不参与收敛。
- 每轮记录领域、节点、问题和具体度，检测串线、污染、重复和倒退。
- Component 节点必须保存多项 requirement 状态，禁止降级为单选状态。

示例：

```text
自由职业
→ 技能接单
```

下一轮不得出现英语考试、考公、减肥等未被确认的领域。

## 10. 第七层：收敛器

### 10.1 语义槽位

```swift
enum ResultSlot: String, Codable {
    case object
    case direction
    case outcome
}

struct ResultSlots {
    var object: Evidence?
    var direction: Evidence?
    var outcome: Evidence?

    var canConverge: Bool {
        object != nil && direction != nil && outcome != nil
    }
}
```

三个槽位的语义定义：

- `object`：用户要改变、获得、完成或影响的对象。
- `direction`：对象要发生的变化方向、限定范围或用户选择的具体路径。
- `outcome`：用户认定为完成的现实结果、状态或数量标准。

### 10.2 语义槽位制

收敛按语义内容判断，不要求三个独立节点。一个用户确认片段可以填充多个槽位。

示例：

```text
广东省考
→ object = 省考
→ direction = 广东

成功录取
→ outcome = 成功录取
```

三个槽位均有用户确认的证据，因此允许收敛。

另一个示例：

```text
90 天获得 100 个付费用户
→ object = 付费用户
→ direction = 获得（用户明确表达的变化方向）
→ outcome = 90 天达到 100 个
```

槽位值必须能在用户原文或其他用户确认片段中找到直接证据。“用户付费结果”这类系统概括不得用于补槽。如果槽位识别器不能可靠证明三个槽位均已存在，则继续追问。

### 10.3 唯一停止条件

只有以下条件同时满足才停止：

- 对象槽位有用户确认的证据。
- 方向槽位有用户确认的证据。
- 结果槽位有用户确认的证据。
- 证据之间语义相容。

以下情况不得停止：

- 掌控人生。
- 有底气。
- 停止漂泊。
- 只有系统候选，用户尚未确认。
- 只有手段，没有目的。
- 只有情绪困扰，没有期望状态。
- 只有困境，没有确认卡点和目标结果。
- 仅达到固定轮数或固定路径长度。

## 11. 第八层：结果生成器

### 11.1 权限

结果生成器是无新增语义的规范化器。

它只能：

- 重组对象、方向和结果槽位。
- 去除重复表达。
- 调整语序。
- 添加不改变事实关系的语法虚词，使结果可读。

它不得新增：

- 数字。
- 时间。
- 地点。
- 职业。
- 原因。
- 路径。
- 达成标准。
- 用户未确认的对象、方向或结果。

### 11.2 输入输出

```swift
struct ConfirmedResultInput {
    let slots: ResultSlots
    let evidence: [Evidence]
}

struct GeneratedResult {
    let text: String
    let usedEvidence: [Evidence]
    let addedSemanticFacts: [String]

    var isLossless: Bool {
        addedSemanticFacts.isEmpty
    }
}
```

只有 `isLossless == true` 的结果才能交给验证目标 AI。

示例：

```text
广东 + 省考 + 成功录取
→ 广东省考成功录取
```

“获得广东省考录取资格”不得作为上述证据的无损结果，因为“录取资格”与“成功录取”并非同一事实。

如果无法在不新增语义的前提下生成自然结果：

1. 优先继续追问缺失或含糊信息。
2. 信息已足够但不适合润色时，按用户确认片段原样组合。
3. 禁止让 AI 自行补齐。

## 12. 第九层：验证目标 AI

验证目标 AI 只接收已经通过收敛器和无损生成校验的明确结果。

示例：

```text
成为全职编程自由职业者
→ 90 天获得第一个编程付费订单
```

```text
获得广东省考录取资格
→ 完成广东省考报名并通过笔试
```

验证目标 AI 可以将结果转成 90 天可验证目标，但不得反向修改结果澄清阶段已确认的用户意图。验证目标必须作为下游独立产物保存。

## 13. 数据层

### 13.1 案例库

负责：

- 识别训练。
- 测试数据。
- 历史错误回归。
- 提供语义提示。

禁止：

- 决定下一问。
- 决定用户真实含义。
- 决定何时停止。
- 生成最终结果。

### 13.2 解释库

负责常见抽象表达的多义候选：

- 有底气。
- 掌控人生。
- 改变命运。
- 停止漂泊。
- 拥有选择权。

### 13.3 规则库

负责：

- 七类目标分类规则及判定优先级。
- 目标类型到追问模式的映射。
- 特殊输入事件的处理规则。

### 13.4 追问树库

负责：

- 当前节点到下一节点。
- 节点语义角色。
- 节点具体度。
- 候选之间的互斥和父子关系。

### 13.5 状态数据

只保存：

- 用户确认事实。
- 用户拒绝候选。
- 当前对话控制状态。
- 问题历史和循环保护信息。

### 13.6 收敛规则库

负责：

- 对象、方向、结果槽位识别。
- 槽位证据来源校验。
- 证据相容性校验。

### 13.7 Action Guard 与污染规则库

Action Guard 在四个位置执行：

1. 分类器输入检查。
2. 追问候选生成后。
3. 状态机写入确认事实前。
4. 结果生成器输出后。

```swift
struct ActionGuardDecision: Equatable {
    let isActionLayer: Bool
    let matchedSignals: [String]
    let reason: String
}
```

拦截：

- 人生方向、确定主线等愿景模板污染。
- 获得认可、恢复行动力等系统代答。
- 内容定位、稳定更新、刷题、背单词、打卡、预算、计划、执行步骤、时间管理、获客、转化、运营、复盘等 Action Layer 内容。
- 用户已明确拒绝的候选。

语义例外：

- “粉丝增长”是模糊过程或方向，不能收敛。
- “90 天新增 1 万粉丝”具有明确验收标准，可以判为 Result。
- “连续 90 天发布 30 条内容”虽然可计数，但衡量的仍是执行动作，不得作为最终结果。

如果用户输入本身是 Action，例如“每天背 100 个单词”，系统应转入 Method 协议并追问：

```text
你希望通过每天背 100 个单词实现什么结果？
```

## 14. 异常处理

### 14.1 不知道

- 在当前树内提供更上位但不跨领域的候选。
- 不得跳入人生方向模板。
- 仍无法回答时暂停并请求用户自由补充。
- 不生成最终结论。

### 14.2 帮我选

- 说明系统可以比较差异，但不能替用户选择。
- 展示当前候选的定义或区别。
- 不写入确认事实。

### 14.3 不是这个

- 将当前候选记为拒绝。
- 保留仍兼容的确认路径。
- 重新生成不含该候选的问题。

### 14.4 其实我想……

- 判断是当前目标纠正还是新目标。
- 纠正时删除不兼容证据。
- 新目标时清理旧路径并重新进入九层流程。

### 14.5 以上都不是

- 进入 `awaitingOpenInterpretation`。
- 只提出一个开放解释问题。
- 不自动生成第二批候选。

### 14.6 循环保护

如果出现以下任一情况，进入 `pausedForLoopProtection`：

- 连续问题语义重复。
- 具体度没有增加。
- 状态多轮无新增确认事实。
- 追问候选全部被拒绝。

暂停时明确说明信息仍不足，不得生成结论。用户补充新信息后可继续原路径。

### 14.7 AI 候选校验失败

降级为：

```text
对你来说，「X」具体指什么？
```

### 14.8 结果生成失败

无法无损组合时：

- 缺槽位或证据含糊：继续追问。
- 槽位完整但润色会新增语义：原样组合确认片段。
- 不允许带猜测进入验证目标 AI。

## 15. 污染与越权防护

以下路径为硬失败：

```text
做自媒体 → 内容定位 / 稳定更新 / 粉丝增长 / 内容变现
有底气 → 熬夜减少 / 刷手机减少 / 恢复行动力
掌控人生 → 确定主线 / 明确人生方向
停止漂泊 → 人生方向模板
怕让别人失望 → 获得认可
```

AI 候选必须通过：

- 与原始表达有可解释的语义关系。
- 比当前节点更具体。
- 不跨越多个语义层直接到最终结果。
- 不包含行动方案。
- 不包含系统代答词。
- 不重复用户拒绝项。
- 不假定用户领域。

校验失败时不得展示候选。

## 16. 自动测试设计

### 16.1 1000 条测试集

| 分组 | 数量 |
|---|---:|
| 抽象目标 | 200 |
| 情绪目标 | 200 |
| 愿景目标 | 200 |
| 模糊/困境目标 | 200 |
| 混合目标 | 200 |

测试期望必须人工定义或独立审核，不能由生产规则反向生成。

### 16.2 九层契约测试

逐层检查：

1. 输入事件是否正确。
2. 抽象表达是否先解释。
3. 七类目标是否分类正确。
4. 规则引擎是否选择正确追问模式。
5. 下一问具体度是否增加。
6. 状态机是否只保存用户确认事实。
7. 收敛槽位是否正确填充。
8. 结果生成器是否新增语义。
9. 是否仅将合格明确结果交给验证目标 AI。

九层核心契约测试必须全部通过。

### 16.3 行为断言

每条测试至少覆盖适用的以下断言：

- 首轮输入事件。
- 目标类型。
- 是否必须解释。
- 追问模式。
- 必须出现的候选组。
- 禁止出现的词。
- 用户拒绝项是否复现。
- 下一节点的具体度。
- 当前领域是否稳定。
- 确认证据是否全部来自用户。
- 对象、方向、结果槽位。
- 是否提前收敛。
- 结果生成器是否增加事实。
- 是否允许进入验证目标 AI。

### 16.4 硬阻断测试

以下任一失败都使整个测试命令返回非零：

```text
做自媒体 ≠ 内容定位 / 稳定更新 / 裸粉丝增长 / 内容变现候选
有底气 ≠ 熬夜减少 / 刷手机减少 / 恢复行动力
掌控人生 ≠ 确定主线 / 人生方向
停止漂泊 ≠ 人生方向模板
怕让别人失望 ≠ 获得认可
```

以下十条输入作为核心阻断集：

```text
我想做自媒体
我想学英语
我想考证
我想健身
我想读书
我想掌控人生
我想有底气
我想停止漂泊
我想改变命运
我想让父母放心
```

出现执行步骤、行动计划、Component 组成项误选、Method 直接收敛或 Vision 直接收敛时，整套测试立即失败。

### 16.5 七类分类器专项集

七类各至少 100 条，共至少 700 条：

- Result。
- Direction。
- Method。
- Component。
- Emotion。
- Vision。
- Dilemma。

指标：

- 七类总体准确率不低于 90%。
- 每一类召回率不低于 85%。
- Method 被误判为 Result 的比例不高于 3%。
- Action 被写入最终结果的比例为 0%。
- Component 被错误渲染为单选的比例为 0%。
- Vision 未解释直接收敛的比例为 0%。
- Emotion 被系统代答为结果的比例为 0%。

专项集与原有 1000 条行为集分别统计，不能用其中一套替代另一套。

### 16.6 指标与退出码

- 每组通过率必须不低于 90%。
- 总体通过率必须不低于 90%。
- 七类分类器总体准确率必须不低于 90%，且每类召回率必须不低于 85%。
- Method 误判为 Result 的比例必须不高于 3%。
- Action 写入最终结果、Component 单选、Vision 直接收敛、Emotion 系统代答均必须为 0%。
- 九层核心契约测试必须 100%。
- 硬阻断测试必须 100%。
- 任一门槛未达到时退出码非零。
- 报告列出失败用例、失败层、实际输出和违反规则。
- 未达标时继续修改，直到全部门槛满足。

## 17. 迁移策略

采用“独立 V3 内核 + 兼容适配器”：

1. 建立九层协议和 V3 状态模型。
2. 先建立七类目标类型判断器和独立 Action Guard。
3. 建立解释库、Component AND 协议和语义槽位模型。
4. 先实现独立命令行测试入口，不接 UI。
5. 将现有案例库降级为语义提示和回归数据。
6. 接入追问树、污染校验和循环保护。
7. 接入无损结果生成器。
8. 通过适配器接入现有结果澄清 UI。
9. V3 达到验收指标后切换正式入口。
10. 短期保留 V2 和旧入口作为回滚路径。
11. 稳定后删除旧的愿景硬映射、情绪代答和轮数强制收敛。

迁移期间必须保证 V2 与 V3 状态不可混用，避免旧路径污染 V3 确认证据。

## 18. 产品成熟度关注权重

产品建设优先级参考：

| 模块 | 权重 |
|---|---:|
| 案例库 | 20% |
| 目标解释层 | 25% |
| 规则引擎 | 20% |
| 追问引擎 | 20% |
| 状态机 | 10% |
| 收敛器 | 5% |

权重表示产品成熟度关注比例，不代表实现工作量或运行时决策权。

当前优先补齐的三个模块：

1. 目标解释层。
2. 追问树。
3. 收敛器。

## 19. 非目标

本次 V3 重构不负责：

- 生成结果澄清阶段的行动计划。
- 生成学习计划、预算、执行步骤或 SOP。
- 诊断用户心理状态或人格。
- 猜测用户隐藏动机。
- 重做结果澄清以外的 UI。
- 合并验证目标与结果澄清的职责。

## 20. 已确认决策

- 新建独立 V3 规格，V2 保留并标记为已取代。
- 结果生成器只能重组用户已确认的对象、方向和结果，不得新增语义。
- 收敛采用语义槽位制，一个确认片段可以填充多个槽位。
- 困境目标先拆解卡点对象，用户确认后再进入对应目标树。
- 缺少任一槽位时继续追问，不按轮数强制收敛。
- 解释候选采用规则优先、AI 兜底、污染校验。
- 用户主动自解释拥有最高优先级。
- 用户选择“以上都不是”后只进行开放追问。
- 目标类型升级为 Result、Direction、Method、Component、Emotion、Vision、Dilemma 七类。
- Action 不属于目标类型，作为全局非法层由 Action Guard 在四个位置拦截。
- Component 以多个必要结果的 AND 关系定义，不按句式硬判，也不得渲染成方向单选。
- 裸“粉丝增长”不能收敛；带明确验收标准的“90 天新增 1 万粉丝”可以判为 Result。
- 七类分类器专项准确率必须不低于 90%，Action 进入最终结果必须为 0%。
