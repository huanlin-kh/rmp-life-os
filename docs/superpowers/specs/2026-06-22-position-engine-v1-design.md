# RMP 当前位置引擎（Position Engine）V1 设计

日期：2026-06-22

## 1. 目标

将「当前位置」从可由用户选择的固定四阶段页面，重构为由验证目标和事实证据驱动的领域引擎。

新链路固定为：

```text
验证目标
→ 阶段生成器
→ 阶段地图
→ 证据收集器
→ AI 位置判断器
→ 差距分析器
→ 下一步行动生成器
→ 输出完整性门禁
```

Position Engine 的合法结果必须回答：

1. 我在哪。
2. 为什么在这里。
3. 距离下一阶段还差什么。
4. 下一步应该做什么。

缺少任意一项时，不得保存或交给当前位置页面展示。

## 2. 当前根因

现有实现不是完整的 Position Engine：

- 阶段虽有部分动态文案，但核心模型仍被固定的四阶段布局约束。
- 阶段只有名称、说明、目标和活动，没有进入条件、退出条件和证据条件。
- 位置判断主要依赖领域关键词映射到 1–4，未按当前目标的阶段契约判断。
- 后期关键词可能直接触发高阶段，缺少连续阶段校验。
- 页面允许用户点击阶段并确认，用户选择可以覆盖 AI 判断。
- 已保存结果主要是 `stageId + title + summary`，无法解释满足了哪些证据、缺少哪些证据。
- 输出不强制包含差距与下一步行动。

## 3. 已确认产品边界

### 3.1 动态阶段

- 阶段必须根据当前验证目标生成。
- 阶段数量由 AI 决定，V1 允许 3–5 个阶段。
- 不同验证目标不得共享一套通用阶段名称或通用完成条件。
- 页面布局只能消费阶段地图，不能决定阶段数量或阶段语义。

### 3.2 证据来源

证据采用以下优先级：

1. 系统已有结构化记录。
2. 系统已有用户文本中可提取的已完成事实。
3. 证据不足时，AI 只追问一个最关键的已完成事实。

计划、愿望、感受、推测和未来承诺不能作为已完成证据。

如果补充后仍不足以可靠定位，引擎返回 `needsMoreEvidence`，不得为了完成流程而猜测阶段。

### 3.3 本次范围

本次重构：

- Position Engine 领域模型。
- 动态阶段生成契约。
- 证据标准化与证据充分性判断。
- AI 位置判断。
- 差距分析。
- 下一步行动生成。
- 输出完整性门禁。
- 规划草稿中的 Position Engine 持久化结构。
- 现有规划流对新引擎结果的消费方式。
- 聚焦单元测试与运行链路测试。

本次不做：

- 视觉风格、插画、动画或排版美化。
- 与当前位置无关的结果澄清、障碍识别或蓝图生成重构。
- 通用知识图谱、长期行为预测或多目标依赖网络。
- 允许用户手动覆盖 AI 判断。

## 4. 方案选择

### 4.1 未采用：纯大模型一体化

一次调用同时生成阶段、判断位置、分析差距并生成行动，开发快，但存在：

- 阶段与判断无法独立验证。
- 同一证据重复运行容易漂移。
- 阶段变化后旧判断难以判定是否失效。
- 测试只能检查文本，无法检查领域约束。

### 4.2 未采用：纯本地规则

本地关键词和领域模板可预测，但无法覆盖任意验证目标，最终会继续堆积财富、产品、健康、职业等分支。

### 4.3 采用：AI 语义生成 + 本地确定性门禁

AI 负责：

- 根据验证目标生成目标专属阶段契约。
- 将非结构化用户材料提取为事实证据候选。
- 根据阶段契约解释当前位置。
- 生成差距和最小下一步行动。

本地代码负责：

- 模型结构校验。
- 阶段数量、顺序和 ID 稳定性。
- 证据类型过滤。
- 连续阶段约束。
- 输出完整性检查。
- 目标或阶段版本变化后的失效处理。
- 不合格 AI 输出的拒绝与安全降级。

## 5. 核心领域模型

### 5.1 PositionStageMap

```swift
struct PositionStageMap: Equatable, Codable {
    let id: UUID
    let verificationGoal: String
    let goalFingerprint: String
    let version: Int
    let stages: [PositionStage]
    let generatedAt: Date
}
```

约束：

- `verificationGoal` 必须非空。
- `stages.count` 必须在 3–5。
- `goalFingerprint` 由规范化验证目标生成，用于判断阶段图是否过期。
- 同一阶段图内的 `PositionStage.id` 必须唯一且稳定。
- `version` 在同一验证目标重新生成阶段图时递增。

### 5.2 PositionStage

```swift
struct PositionStage: Identifiable, Equatable, Codable {
    let id: String
    let order: Int
    let name: String
    let objective: String
    let entryConditions: [PositionCriterion]
    let exitConditions: [PositionCriterion]
    let evidenceRequirements: [PositionEvidenceRequirement]
}
```

语义：

- `entryConditions`：用户进入该阶段前必须已经成立的状态。
- `exitConditions`：用户完成该阶段并可进入下一阶段所需的状态。
- `evidenceRequirements`：哪些可观察事实可以证明条件成立。

约束：

- `order` 从 1 连续递增。
- 名称和目标必须与验证目标存在直接语义关系。
- 每个阶段至少有一个进入条件、一个退出条件和一个证据要求。
- 第 N 阶段的进入条件应与第 N-1 阶段的退出结果连续，不得出现无法解释的跳跃。
- 最后阶段的退出条件必须等价于验证目标的完成标准，不得擅自扩大目标。

### 5.3 PositionCriterion

```swift
struct PositionCriterion: Identifiable, Equatable, Codable {
    let id: String
    let description: String
    let required: Bool
}
```

V1 只区分必需条件与辅助条件：

- 所有 `required == true` 的进入条件满足，阶段才可被判定为已进入。
- 所有 `required == true` 的退出条件满足，阶段才可被判定为已完成。
- 辅助条件只参与解释和置信度，不得单独触发升级。

### 5.4 PositionEvidenceRequirement

```swift
struct PositionEvidenceRequirement: Identifiable, Equatable, Codable {
    let id: String
    let description: String
    let acceptedEvidenceKinds: [PositionEvidenceKind]
    let satisfiesCriterionIDs: [String]
}
```

证据要求必须绑定具体条件，禁止只写“有进展”“状态良好”等不可验证描述。

### 5.5 PositionEvidence

```swift
struct PositionEvidence: Identifiable, Equatable, Codable {
    let id: UUID
    let fact: String
    let kind: PositionEvidenceKind
    let source: PositionEvidenceSource
    let occurredAt: Date?
    let collectedAt: Date
    let confidence: Double
}
```

`PositionEvidenceKind` 至少支持：

- `artifact`：作品、产品、文档、记录等产物。
- `behavior`：已经发生的行动。
- `measurement`：体重、收入、投递数、覆盖率等测量。
- `externalValidation`：付款、Offer、用户反馈、考试结果等外部验证。
- `systemRecord`：应用内可核对记录。

`PositionEvidenceSource` 至少支持：

- `system`
- `userStatement`
- `aiExtracted`

证据有效性规则：

- 文本必须描述已经发生或当前已经存在的事实。
- “准备、计划、想要、打算、预计、应该”默认不视为完成证据。
- `confidence` 必须在 0–1。
- `confidence < 0.70` 的证据可以触发追问，但不能单独满足必需条件。

### 5.6 PositionAssessment

```swift
struct PositionAssessment: Equatable, Codable {
    let stageMapID: UUID
    let stageMapVersion: Int
    let status: PositionAssessmentStatus
    let currentStageID: String?
    let currentStageOrder: Int?
    let currentStageName: String?
    let satisfiedEvidence: [PositionEvidenceMatch]
    let unmetCriteria: [PositionCriterionGap]
    let reason: String?
    let nextStageGap: PositionNextStageGap?
    let nextAction: PositionNextAction?
    let confidence: Double
    let followUpQuestion: String?
}
```

`PositionAssessmentStatus`：

- `located`
- `needsMoreEvidence`
- `goalCompleted`
- `invalidStageMap`

`located` 和 `goalCompleted` 必须具备完整解释结果。

`needsMoreEvidence`：

- 不得包含伪造的当前阶段。
- 必须包含一个且仅一个最关键追问。
- 追问必须要求已完成事实，不能询问用户“觉得自己在哪”。

## 6. 阶段生成器

### 6.1 输入

- 验证目标。
- 终点完成证明。
- 北极星结果，仅用于理解目标上下文。
- 与目标有关的补充约束。

当前位置、用户自选阶段和旧阶段名称不得作为新阶段语义的主导输入，避免循环论证。

### 6.2 输出

输出完整 `PositionStageMap`，而非只输出阶段名称和活动建议。

AI 返回每个阶段：

- 稳定语义 key。
- 阶段名称。
- 阶段目标。
- 进入条件。
- 退出条件。
- 证据要求及其条件绑定。

### 6.3 本地校验

以下任一情况判为无效阶段图：

- 阶段少于 3 或多于 5。
- 阶段 ID 重复或顺序不连续。
- 条件或证据要求为空。
- 阶段名称明显是通用占位词。
- 多个阶段只是换词，没有可区分的退出证据。
- 最后阶段与验证目标完成标准不一致。
- 阶段之间存在明显倒序或跳跃。

无效输出不得进入位置判断器。引擎应进行一次定向重生成；再次失败则返回 `invalidStageMap`，不使用旧固定阶段冒充成功结果。

### 6.4 示例

验证目标：`获得足以覆盖生活费的被动收入`

合法阶段可以是：

1. 明确生活费与收入缺口。
2. 建立首个可产生被动收入的来源。
3. 被动收入稳定覆盖 50% 生活费。
4. 被动收入稳定覆盖 100% 生活费。

每个阶段仍必须补齐具体进入、退出和证据条件；上述名称本身不是完整阶段契约。

## 7. 证据收集器

### 7.1 系统证据优先

收集顺序：

1. 读取规划草稿、任务完成记录、目标相关测量和已有分析。
2. 只提取与当前验证目标和阶段条件有关的材料。
3. 将非结构化文本转换为 `PositionEvidence` 候选。
4. 去重、标记来源和置信度。

### 7.2 证据不足

判断器必须找出“最能区分相邻两个候选阶段”的缺失事实，生成一个追问。

例如：

```text
你已经有产品和 10 位体验用户。有人实际付过钱吗？
```

禁止：

```text
你觉得自己处于哪个阶段？
```

### 7.3 冲突证据

当证据相互冲突：

- 系统可核对记录优先于无佐证陈述。
- 更具体、更新且直接对应条件的证据优先。
- 无法消解时降低置信度并追问，不得静默选取更高阶段。

## 8. AI 位置判断器

### 8.1 输入

- 当前 `PositionStageMap`。
- 已标准化的 `PositionEvidence`。
- 与证据有关的简短上下文。

### 8.2 判断原则

采用“最高连续满足阶段”原则：

1. 从第一阶段开始顺序检查。
2. 只有阶段的必需进入条件全部满足，才能判定用户已进入该阶段。
3. 只有阶段的必需退出条件全部满足，才能继续检查下一阶段。
4. 某个后期证据不能绕过前序必需条件直接跳级。
5. 当前阶段是“已进入但尚未完成”的最高阶段。
6. 最后阶段退出条件全部满足时，状态为 `goalCompleted`。
7. 第一阶段进入条件也无法证明时，状态为 `needsMoreEvidence`，不是默认阶段 1。

### 8.3 AI 与本地责任

AI 输出：

- 每条证据对应的条件。
- 每个必需条件的满足状态。
- 建议当前位置。
- 自然语言原因。

本地代码重新计算：

- 是否存在阶段跳跃。
- 推荐阶段是否符合连续满足规则。
- 引用的证据和条件是否真实存在。
- 必需条件是否都至少有一条 `confidence >= 0.70` 的有效证据。

AI 推荐与本地校验冲突时，以本地门禁为准，并触发定向重试或 `needsMoreEvidence`。

## 9. 差距分析器

当状态为 `located`：

- 目标阶段是当前阶段的退出条件，或下一阶段的进入条件。
- `unmetCriteria` 必须来自阶段图中真实存在且尚未满足的必需条件。
- 差距描述必须对应证据缺口，不能生成泛化建议。

示例：

```text
当前阶段：建立收入来源
已满足：已有可交付产品；已有 10 位体验用户
未满足：尚无真实付款
距离下一阶段：缺少第一笔收入、定价验证和成交验证
```

当状态为 `goalCompleted`：

- 不伪造“下一阶段”。
- `nextStageGap` 明确表示验证目标已完成。
- 下一步行动可以是维持、复核或进入新目标，但不得修改当前目标的完成结论。

## 10. 下一步行动生成器

下一步行动必须：

- 直接缩小一个最高优先级必需条件缺口。
- 是用户可执行的单一最小动作。
- 包含对象、动作和可核对结果。
- 不得同时塞入完整项目计划。
- 不得与阶段目标无关。

合法示例：

```text
联系 3 位现有体验用户，提出一个明确价格，并记录是否愿意付款。
```

不合法示例：

```text
继续努力，优化产品并扩大影响力。
```

## 11. 输出完整性门禁

### 11.1 可展示结果

`located` 必须同时满足：

- `currentStageID`、阶段顺序和阶段名称存在。
- `satisfiedEvidence` 至少一项。
- `reason` 明确解释为什么在该阶段以及为什么尚未进入下一阶段。
- `nextStageGap` 至少包含一个真实缺口。
- `nextAction` 存在且指向一个真实缺口。
- 所有引用的条件 ID 和证据 ID 可在输入中找到。

### 11.2 四问映射

| 用户问题 | 必需字段 |
|---|---|
| 我在哪 | `currentStageID/currentStageName` |
| 为什么在这 | `satisfiedEvidence + reason` |
| 距离下一阶段差什么 | `nextStageGap + unmetCriteria` |
| 下一步干什么 | `nextAction` |

任一字段缺失，返回失败，不保存、不推进规划流。

### 11.3 证据不足结果

`needsMoreEvidence` 不属于可展示的“当前位置结论”，因此不强制伪造四问答案。它只能进入证据补充流程，并展示：

- 当前无法可靠定位。
- 缺少哪类关键证据。
- 一个最关键追问。

## 12. 状态失效与持久化

### 12.1 目标变化

验证目标规范化文本或完成证明变化时：

- 旧 `PositionStageMap` 失效。
- 旧 `PositionAssessment` 失效。
- 旧阶段 ID 不得迁移到新阶段图。
- 可复用原始证据，但必须针对新阶段条件重新匹配。

### 12.2 阶段图重生成

同一目标重生成阶段图时：

- `version` 递增。
- 旧判断保留为历史记录，但不能作为当前判断展示。
- 当前判断必须引用最新 `stageMapID + version`。

### 12.3 草稿字段迁移

现有：

- `aiPlanningStages`
- `planningStageId`
- `planningStageTitle`
- `evidencePhaseLabel`
- `positionEvidenceSummary`

本次实现由以下结构替代：

- `positionStageMap`
- `positionEvidence`
- `positionAssessment`

兼容期可以从新结构派生旧展示字段，但旧字段不得反向决定新引擎结果。

## 13. 规划流行为

### 13.1 自动定位

进入当前位置步骤时：

1. 确保存在与当前验证目标匹配的有效阶段图。
2. 自动收集系统证据。
3. 运行位置判断。
4. 若 `located` 或 `goalCompleted`，保存完整判断。
5. 若 `needsMoreEvidence`，进入证据补充对话。

### 13.2 禁止用户确认阶段

- 用户不能点击某阶段来改变当前位置。
- 用户只能补充或纠正事实证据。
- 用户对事实证据的纠正会触发重新判断，而不是直接设置阶段。
- 规划流只有在完整性门禁通过后才能进入下一步。

### 13.3 不修 UI 的含义

V1 可以对现有页面做最小接线改动，以消费新结构并移除手动阶段覆盖能力，但不进行视觉重设计。

任何布局适配都必须是支持动态 3–5 阶段所需的最小改动，不属于本次视觉优化范围。

## 14. 错误与降级

### 14.1 AI 不可用

- 已有有效阶段图时，可以使用阶段契约和本地连续性校验重新评估结构化证据。
- 没有有效阶段图时，不回退到旧固定阶段模板。
- 返回可恢复错误，保留用户证据，允许稍后重试。

### 14.2 AI 输出不完整

- 解析后先过结构门禁。
- 允许一次携带具体失败原因的定向重试。
- 第二次仍失败则返回结构化失败，不把半成品展示给用户。

### 14.3 无下一阶段

仅 `goalCompleted` 可以没有普通下一阶段；此时必须明确目标已经满足，并给出维持或复核行动。

## 15. 测试策略

### 15.1 阶段生成契约测试

至少覆盖：

- 被动收入覆盖生活费。
- 第一份程序员 Offer。
- 减重 10 公斤。

验证：

- 每个目标产生 3–5 个强绑定阶段。
- 三个目标的阶段名称与条件不能退化为同一模板。
- 每阶段具备进入、退出和证据条件。
- 最后阶段退出条件对应验证目标。

### 15.2 连续阶段判断测试

覆盖：

- 已有产品和体验用户、无付款，应停留在首次付费前的阶段。
- 单个“收到钱”文本但缺少前序必需证据，不得直接跳到后期阶段。
- 所有阶段退出条件满足，返回 `goalCompleted`。
- 第一阶段进入条件无证据，返回 `needsMoreEvidence`。

### 15.3 证据测试

覆盖：

- 系统记录优先。
- 计划和愿望被过滤。
- 冲突证据触发追问或降低置信度。
- 追问只问一个最能区分相邻阶段的已完成事实。

### 15.4 输出门禁测试

分别删除以下任一项，必须失败：

- 当前阶段。
- 判断原因。
- 下一阶段差距。
- 下一步行动。

同时验证所有条件和证据引用必须可解析。

### 15.5 失效测试

覆盖：

- 验证目标变化后旧阶段图和旧判断失效。
- 同目标阶段图版本变化后旧判断不可作为当前判断。
- 原始证据可以重新匹配，但旧阶段 ID 不可复用。

### 15.6 运行链路测试

验证：

- 用户不能通过页面交互覆盖阶段。
- 完整判断才能推进到障碍步骤。
- 证据不足时进入补充流程。
- 动态 3 阶段和 5 阶段都能被现有规划流消费。

## 16. V1 验收标准

全部满足才通过：

1. 阶段数量由 AI 在 3–5 内动态生成。
2. 阶段与当前验证目标强绑定。
3. 每阶段包含进入、退出和证据条件。
4. 当前位置不能由用户选择或确认覆盖。
5. 判断基于系统证据优先的事实集合。
6. 证据不足时只追问关键事实，不猜阶段。
7. 判断遵守连续阶段规则，不因关键词跳级。
8. 可展示结果完整回答四个问题。
9. 差距来自真实未满足条件。
10. 下一步行动直接缩小一个真实差距。
11. 目标或阶段图变化会使旧判断失效。
12. 不进行与引擎无关的 UI 重设计。

任一验收项失败，Position Engine V1 判定为 FAIL。
