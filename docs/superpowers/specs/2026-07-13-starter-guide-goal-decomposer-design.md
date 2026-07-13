# Starter Guide Goal Decomposer Design

**Date:** 2026-07-13  
**Status:** Proposed  
**Scope:** 新手引导“正在生成远征路线”页面的目标拆解与后续路线生成衔接

## 1. 背景与问题

`StarterGuidePage` 进入生成页时，目前只启动本地进度动画。用户点击“生成路径规划图”后，页面再通过 `starterGuidePathMilestones(goal:)` 生成 4 条固定文案，并直接调用 `SOPAIService.expeditionGenerateLevels`。

这造成三个问题：

1. 页面显示“正在拆解”，但没有真实调用目标拆解 AI。
2. 不同目标共用固定里程碑模板，无法得到领域相关的 Capability Tree。
3. 目标拆解和路线／关卡生成没有形成两个独立、可验证的状态闭环。

本设计采用独立 Goal Decomposer 模块。目标拆解成功前，禁止进入路线生成；失败时禁止使用本地模板兜底。

## 2. 目标与非目标

### 2.1 目标

- 用户进入生成页后自动调用 Goal Decomposer AI。
- 输入仅包含用户目标和完成时间。
- 输出并持久化 Goal Domain、Goal Type、Capability Tree、5～10 个 Milestones、每个 Milestone 的 Evidence、依赖关系和 Position Seeds。
- 严格校验 AI JSON；失败时停留当前页并提供“重新生成”。
- 目标拆解成功后才完成页面动效并启用“生成路径规划图”。
- 用户点击按钮后，再调用现有路线／关卡生成 AI。
- 后续 Position AI 能读取完整拆解结果，而不是只能读取里程碑标题。

### 2.2 非目标

- Goal Decomposer 不生成 ToDo、执行计划、时间安排、每日任务或关卡。
- 本次不重写现有路线／关卡生成 AI。
- 本次不改变其他入口的 `expeditionExtractPlan` 行为。
- AI 失败时不提供本地固定模板、不静默跳过错误。

## 3. 方案选择

采用方案 A：新增独立 `GoalDecomposerAIService`、结构化 Contract 和持久化快照，并由 `StarterGuidePage` 串联两个 AI 阶段。

不扩展旧的 `expeditionExtractPlan`，因为旧接口只返回终极目标和字符串里程碑，且有其他页面调用。也不把目标拆解和关卡生成合并为一次请求，以保持职责、重试和状态边界清晰。

## 4. 数据契约

新增可编码、可比较的数据模型：

```swift
struct GoalDecomposition: Codable, Equatable {
    let goalDomain: String
    let goalType: String
    let capabilityTree: [GoalCapabilityNode]
    let milestones: [GoalMilestone]
    let positionSeeds: [String]
}

struct GoalCapabilityNode: Codable, Equatable, Identifiable {
    let id: String
    let title: String
    let description: String
    let dependsOn: String?
}

struct GoalMilestone: Codable, Equatable, Identifiable {
    let id: String
    let title: String
    let completionCriteria: String
    let evidence: [String]
}
```

AI 输出 JSON 使用 camelCase，并要求 `evidence` 成为里程碑必填字段：

```json
{
  "goalDomain": "",
  "goalType": "",
  "capabilityTree": [
    {
      "id": "",
      "title": "",
      "description": "",
      "dependsOn": ""
    }
  ],
  "milestones": [
    {
      "id": "",
      "title": "",
      "completionCriteria": "",
      "evidence": [""]
    }
  ],
  "positionSeeds": [""]
}
```

`dependsOn` 对首节点允许为空字符串或 `null`，解析后统一为 `nil`。

### 4.1 校验规则

服务返回成功前必须满足：

- `goalDomain`、`goalType` 非空。
- `capabilityTree` 非空；节点 ID 唯一，标题和描述非空。
- 非空的 `dependsOn` 必须指向当前树中已存在的节点 ID，且不得形成循环依赖。
- `milestones` 数量为 5～10；ID 唯一；标题和完成标准非空。
- 每个 Milestone 至少包含一条非空 Evidence。
- `positionSeeds` 至少一条，且每条非空。
- 输出必须能解码为完整 JSON 对象；缺字段、类型错误或规则错误均视为失败。

解析层可去除模型偶发附带的 Markdown code fence，但不得补造缺失数据或替换为本地模板。

## 5. AI Prompt 与职责边界

`GoalDecomposerAIService` 使用用户确认的 RMP Life OS Goal Decomposer 系统提示词，并追加以下机器约束：

- 只输出 JSON，不输出 Markdown 或说明。
- 输入只提供 `goal` 和 `completionTime`。
- Capability Tree 表达完成目标必须跨越的能力／成果节点。
- Milestone 必须可判断是否完成，并包含可观察的 Evidence。
- Position Seeds 只是供后续 Position AI 使用的问题种子，不是最终定位问题。
- 禁止输出今日动作、执行步骤、日程、每日任务或游戏关卡。
- 信息不足时输出对应领域的行业通用 Capability Tree，不虚构用户背景。

路线／关卡生成仍由 `SOPAIService.expeditionGenerateLevels` 负责。它只在目标拆解成功且用户主动点击按钮后运行，输入中的 `pathMilestones` 来自 `GoalDecomposition.milestones.map(\.title)`，不再来自 `starterGuidePathMilestones(goal:)`。

## 6. 页面状态机与交互

生成页使用单一状态枚举，避免多个布尔值组合出非法状态：

```swift
enum GoalDecompositionViewState: Equatable {
    case idle
    case loading
    case succeeded(GoalDecomposition)
    case failed(message: String)
    case generatingRoute(GoalDecomposition)
    case routeFailed(decomposition: GoalDecomposition, message: String)
}
```

状态流：

```mermaid
stateDiagram-v2
    [*] --> loading: 进入生成页
    loading --> succeeded: JSON 与业务校验通过并持久化
    loading --> failed: 未配置／网络／解码／校验失败
    failed --> loading: 点击重新生成
    succeeded --> generatingRoute: 点击生成路径规划图
    generatingRoute --> [*]: 路线生成成功并进入人生主线
    generatingRoute --> routeFailed: 路线生成失败
    routeFailed --> generatingRoute: 点击重试生成路线
```

交互规则：

- `goToGeneratingStep()` 切换页面后立即触发一次 Goal Decomposer 请求。
- 相同页面生命周期内只自动触发一次；失败重试必须由用户点击“重新生成”。
- 目标拆解请求进行时显示真实 loading 状态。阶段文案可以按视觉节奏逐项点亮，但最终 100% 和成功勾选必须由真实请求成功驱动。
- 原“即将生成今日第一步”改为“正在生成里程碑证据”，避免越过 Goal Decomposer 职责。
- `loading` 时主按钮禁用并显示生成中。
- `failed` 时显示明确错误和“重新生成”，主按钮不可用。
- `succeeded` 时动效到达 100%，主按钮启用。
- `generatingRoute` 时按钮显示路线生成中且防止重复点击。
- `routeFailed` 保留已成功的拆解结果，只重试路线生成，不重复调用 Goal Decomposer。
- 用户返回修改目标或完成时间后再次进入生成页，旧的页面级请求状态失效，并基于新输入重新拆解。

异步任务必须在页面退出、返回编辑步骤或输入上下文失效时取消；请求完成后还需核对请求 ID，禁止旧请求覆盖新目标状态。

## 7. 持久化与兼容

在 `ExpeditionTerritorySnapshot` 中增加可选字段：

```swift
var goalDecomposition: GoalDecomposition?
```

并在 `ExpeditionBlueprintStore` 增加专用更新方法。可选字段保证旧 `expedition_blueprint_v1` 数据仍可解码；若现有自定义解码方式不能自动兼容，则补充向后兼容解码默认值，但不更换或清空 storage key。

写入时机：

1. Goal Decomposer 校验成功。
2. 先持久化完整 `goalDecomposition`。
3. 同步更新现有 `ultimateGoal` 与 `pathMilestones`，供尚未迁移的消费方继续工作。
4. 只有以上写入完成后，页面进入 `succeeded`。

路线生成成功后继续使用现有 `setGeneratedLevels` 保存关卡。Position AI 后续直接读取 `goalDecomposition.positionSeeds`、Capability Tree 和 Evidence；不得从展示文案反向解析。

## 8. 错误处理

错误分类至少包含：

- AI 未配置。
- 网络或服务请求失败。
- 返回内容为空。
- JSON 解码失败。
- Contract 校验失败。
- 路线／关卡 AI 返回空结果。

页面向用户展示简短、可行动的错误，不显示密钥、原始响应或内部堆栈。诊断日志可记录错误类别和校验原因，但不得记录敏感配置。

Goal Decomposer 失败不会写入部分结果。路线生成失败不会删除已经成功持久化的 Goal Decomposition。

## 9. 测试策略

遵循 TDD，先写失败测试再实现。

### 9.1 Contract 单元测试

- 合法的领域化 JSON 能完整解码 Evidence 与依赖。
- 少于 5 个或多于 10 个 Milestones 被拒绝。
- 空 Evidence、重复 ID、悬空依赖、循环依赖被拒绝。
- 缺失字段或非 JSON 输出被拒绝。
- code fence 包裹的合法 JSON 可被解析，但不会补造字段。

### 9.2 Service 测试

- 请求只传目标和完成时间，并使用 Goal Decomposer 系统提示词。
- 成功返回经过校验的 `GoalDecomposition`。
- AI 未配置、网络失败、无效 JSON 映射为可识别错误。
- 不出现本地固定里程碑兜底。

### 9.3 Store 测试

- 完整拆解结果能够持久化和恢复。
- 旧版 snapshot 数据可以兼容读取。
- 同步写入的 `pathMilestones` 与结构化 Milestone 标题一致。

### 9.4 页面与流程测试

- 进入生成页自动发起一次拆解请求。
- 请求成功前按钮不可用，成功后达到 100% 并启用。
- 请求失败显示“重新生成”，且不触发路线 AI。
- 点击重新生成只重试 Goal Decomposer。
- 成功后点击主按钮才触发路线 AI，并传入真实 Milestone 标题。
- 路线失败只重试路线，不丢失拆解结果。
- 修改目标后旧请求结果无法覆盖新请求。
- 删除 `starterGuidePathMilestones(goal:)` 固定模板旁路。

## 10. 验收标准

1. 输入两个不同领域的目标，生成的 Capability Tree 和 Milestones 明显不同。
2. 进入生成页即能观察到真实 Goal Decomposer 请求，而不是仅播放假动画。
3. 返回内容完整包含 Goal Domain、Goal Type、Capability Tree、5～10 个 Milestones、Evidence 和 Position Seeds，并能从持久化层恢复。
4. AI 未配置、网络失败或 JSON 不合法时停留失败页，仅显示重试入口，不能进入路线页。
5. 成功前“生成路径规划图”不可点击；成功后点击才调用路线／关卡 AI。
6. 路线 AI 使用真实拆解的 Milestone 标题，不使用固定本地模板。
7. 现有 Blueprint 消费方和旧持久化数据不回归。

## 11. 预计代码影响范围

- 新增 Goal Decomposition Contract、校验器和 AI Service。
- 扩展 `ExpeditionTerritorySnapshot` 与 `ExpeditionBlueprintStore` 的可选结构化字段和写入 API。
- 重构 `StarterGuidePage` 生成页状态、自动请求、重试和按钮门禁。
- 删除新手引导固定 `starterGuidePathMilestones(goal:)` 旁路。
- 新增对应 Swift 单元／脚本测试及页面合同测试。

不修改其他页面的旧目标抽取入口，不直接重写现有路线 Engine。
