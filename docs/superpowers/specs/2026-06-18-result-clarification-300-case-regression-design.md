# 结果澄清 AI 300 例确定性回归与自动修复设计

## 目标

为 RMP Life OS 的“结果澄清 AI”建立一套直接调用生产 Swift 代码的确定性回归系统，完整执行用户给出的 300 个案例，自动定位失败类型，并通过修改具体目标库、关键词白名单、专属案例库、领域歧义树、状态机和新目标检测规则，将通过率提升到至少 90%。

远程 AI 不参与通过率计算。系统提示词仅做静态一致性检查，确保远程路径声明的优先级与本地确定性逻辑一致。

## 成功标准

每个案例按适用范围检查以下行为：

1. 一级领域正确，允许“考试/证书”等复合期望映射到测试定义的兼容领域集合。
2. 不进入与输入冲突的领域。
3. 具体目标不进入抽象表达库。
4. 除用户原话明确属于抽象表达或人生方向外，不进入“人生方向”。
5. 候选项不包含无关领域目标。
6. 候选项与输入中的对象、指标、限定词和否定约束强相关。
7. 需要澄清时，下一轮节点、问题或目标必须比上一轮更具体。
8. 新目标出现时清空旧分类、节点、选择路径、候选和草稿目标。
9. 连续两轮不得重复同一问题或返回同一节点。
10. 已足够具体的结果可直接进入“验证目标”；不够具体的结果必须经过有限轮澄清后具备进入条件。

全量通过率定义为：

`passedCases / 300`

一个案例只有在其全部适用断言通过时才计为通过。最终要求通过率不低于 90%，即至少 270 个案例通过。

## 测试范围

### 单轮分类与候选测试

案例 1–297 中不依赖前置会话的输入，调用本地结果澄清入口，检查：

- `primaryCategory`
- `secondaryCategory`
- `resultType`
- `isAbstract`
- `recommendedResult` 或 `draftGoal`
- `pendingOptions`
- `currentStage`
- `canProceed`
- `judgmentBasis`

### 多轮收敛测试

对期望“追问”或“继续区分”的案例，测试运行器从第一轮结果中选择一个与原输入最相关的合法选项，再调用同一个状态机入口推进至少一轮。检查：

- 节点向下移动，不能回到根节点。
- 新问题与上一轮不同。
- 草稿结果增加了对象、指标、数量、时间或统计口径中的至少一个维度。
- 候选保持在当前领域和当前对象内。

不要求测试运行器替用户虚构完整偏好。若案例本身信息不足，正确结果是提出强相关澄清问题，而不是强行进入验证。

### 新目标重置测试

案例 298–300 使用真实的两轮会话：

- 298：先建立“考公”路径，再输入“我想恋爱”。
- 299：先建立任意 A 选项路径，再输入“我想减肥”。
- 300：先建立“考公”路径，再输入“我要100付费用户”。

第二轮必须重新分类，并清空旧的 `currentCategory`、`currentNode`、`selectedPath`、`refinementStep`、`draftGoal` 和 `pendingOptions` 后再写入新目标状态。最终状态不得残留旧领域候选或判断依据。

## 架构

### 1. 结构化案例语料

新增 JSON 语料文件，固定包含 300 条记录。每条记录至少包含：

- `id`
- `input`
- `expectedCategories`
- `expectation`
- `mode`：`singleTurn`、`convergence` 或 `newGoalReset`
- `requiredTerms`
- `forbiddenTerms`
- `mustClarify`
- `mayProceedToValidation`
- `priorTurns`（仅多轮案例）

期望领域中的斜杠不是一个新的领域名称，而是兼容集合。例如“考试/职业”表示 `primaryCategory` 为“考试”或“职业”均可，但输出内容必须保留输入里的具体对象。

### 2. 生产级本地状态机入口

将当前散落在 `TerritoryPlanningAIChatPage.fastLocalTurn`、`resetForNewGoal` 和模型层私有方法中的确定性业务逻辑收束到模型层纯 Swift 类型中。入口接收：

- 当前用户输入
- 初始愿望
- 上一轮 `ClarifiedResult`

入口返回：

- 回复文本
- 新的 `ClarifiedResult`
- 是否可进入验证

UI 改为调用该入口，回归运行器也调用同一入口。这样测试不会复刻 UI 逻辑，也不会形成第二套规则。

### 3. 确定性评分器

评分器不调用模型。它根据案例元数据和状态机输出逐项判定：

- `categoryMatch`
- `specificityRouting`
- `lifeDirectionGuard`
- `candidateRelevance`
- `requiredTermsPreserved`
- `forbiddenTermsAbsent`
- `progressiveRefinement`
- `newGoalReset`
- `questionNotRepeated`
- `validationReadiness`

候选相关性采用确定性词项规则：

1. 从案例 `requiredTerms` 提取必须保留的对象和限定词。
2. 若输入含“不是 X”，将 X 写入 `forbiddenTerms`。
3. 每个候选必须属于兼容领域。
4. 强限定案例至少保留一个核心对象词；“不是”案例不得输出被排除对象作为推荐结果。
5. 明确数字、单位、城市、考试、证书、奖项、岗位、关系类型或产品指标不得被泛化掉。

### 4. 报告与修复循环

运行器每轮输出机器可读 JSON：

- 总案例数、通过数、失败数和通过率
- 每个案例的输出快照
- 每项断言结果
- 失败原因
- 按失败类型和领域聚合的统计

修复按失败簇进行，每轮遵循：

1. 运行全量基线。
2. 找出数量最多或风险最高的失败簇。
3. 为该失败簇保留失败案例作为回归测试。
4. 修改最小范围的生产规则或数据。
5. 重新运行受影响案例。
6. 运行全部 300 例，防止跨领域回归。
7. 重复直到通过率至少 90%。

“自动修复”表示 Codex 根据报告直接修改代码或配置并重新测试，不在运行时让程序自行改写源码。

## 规则优先级

本地链路必须统一执行以下顺序：

1. 新目标检测与旧状态重置。
2. 否定/纠正语义解析，例如“考公不是考研”。
3. 具体目标引擎与专有名词白名单。
4. 半具体目标和领域歧义树。
5. 仅对明确抽象表达启用抽象表达库。
6. 仅“成功、优秀、翻身、改变命运、证明自己、人生意义、活出价值、不平庸、有出息、厉害的人、人生方向”等明确表达可进入抽象或人生方向路径。

命中具体对象时，后半句的明确目标优先于前半句的抽象动机。例如“我想成功，具体是月入1万”必须进入财富领域。

## 数据与代码修改边界

预期只修改结果澄清相关文件：

- `mylifeos/mylifeos/Models/ResultClarificationClassifier.swift`
- `mylifeos/mylifeos/Models/ResultClarificationSpecificGoalEngine.swift`
- `mylifeos/mylifeos/Models/ResultClarificationRefinement.swift`
- `mylifeos/mylifeos/Models/ResultClarificationClarifyTree.swift`
- `mylifeos/mylifeos/Models/ResultClarificationCaseLibrary.swift`
- `mylifeos/mylifeos/Models/ResultClarificationV4Prompt.swift`
- `mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift`
- `mylifeos/mylifeos/Data/ResultClarification*.json`
- `scripts/` 下新增的 300 例运行、评分和报告文件

若无需修改某个文件则保持不动。不得触碰仓库中与本任务无关的页面、资源和已有未提交改动。

## 错误处理

- JSON 语料无法解码时测试立即失败，不跳过案例。
- 生产数据文件无法从命令行 Bundle 加载时，测试适配器必须显式注入仓库内数据路径；不得静默退回过小的 fallback 数据并宣称通过。
- 某案例执行异常时记录为失败并继续其余案例，以便生成完整报告。
- 案例数量不是 300 时测试立即失败。
- 报告必须记录运行时间、代码版本标识和评分规则版本，便于复现。

## TDD 与验证策略

实施遵循红—绿—重构：

1. 先建立 300 例语料完整性测试。
2. 编写可编译但会因缺少统一状态机入口而失败的行为测试。
3. 抽取最小生产入口使测试可运行。
4. 运行基线并保留失败报告。
5. 每个失败簇先补充精确断言，再修改规则。
6. 每次修复先跑受影响案例，再跑全量。

最终验证至少包括：

- 300 例全量运行，案例数为 300。
- 通过率至少 90%。
- 现有 `scripts/test-result-clarification-*.swift` 全部通过。
- 修改过的 Swift 源码可被测试运行器编译。
- 若 UI 入口发生改动，执行对应 Xcode target 的编译检查。
- 最终 JSON 报告符合用户指定字段，并额外保留详细失败清单文件。

## 最终交付

最终交付包括：

1. 可重复运行的 300 例结构化语料。
2. 调用生产本地链路的 Swift 回归运行器。
3. 确定性评分器与详细报告。
4. 为达到阈值所做的规则、案例库和歧义树修复。
5. 用户要求的最终摘要：

```json
{
  "totalCases": 300,
  "passed": 0,
  "failed": 0,
  "passRate": "",
  "mainFailureTypes": [],
  "fixedRules": [],
  "remainingRisks": [],
  "finalPrompt": ""
}
```

`finalPrompt` 返回最终生效的提示词版本或其完整可定位内容；本地链路通过率不依赖远程 AI。
