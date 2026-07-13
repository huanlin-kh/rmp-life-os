# 新手引导路径图 2–3 秒可用设计

## 目标

用户在新手引导页点击「生成路径规划图」后，必须在 3 秒内进入一张完整、可使用的人生路线图。通常目标是 2–2.5 秒，3 秒是硬上限。

「完整可用」指首屏路线已包含有序关卡、关卡名称、完成标准和可验证证据，用户可立即开始第一步。「今日第一步」、路线精修和确认卡片属于增强内容，可以在进入路线图后从后台补齐，不得阻塞首屏。

## 根因

当前唯一入口为 `StarterGuidePage.generatePathPlanningMapWithAI()`，它会等待 `SOPAIService.expeditionGenerateLevels()` 全部完成后才保存路线并跳转。

该 AI 调用目前串行执行：

1. 生成路线 JSON。
2. Schema 不合法时再调用一次修复。
3. 单独生成今日第一步。
4. 单独执行质量精修。
5. 单独生成路线确认卡片。

因此耗时主要来自多次远程 AI 往返，而不是页面动画。单纯缩短动画或请求超时无法同时保证速度和质量。

## 方案

采用「预生成 + 2.2 秒竞速 + 确定性可用路线 + 后台增强」。

### 一、首屏路线与增强内容分离

`SOPAIService` 的路线生成拆成两个语义明确的阶段：

- **Primary Route**：只执行一次 AI 路线生成和必要的本地 Schema 校验，返回可展示的 `[ExpeditionGeneratedLevel]`。
- **Route Enrichment**：处理 Schema AI 修复、今日第一步、质量精修和确认卡片，它们不参与首屏跳转。

不修改 Blueprint/Position/Action Engine，不修改 Goal Decomposer Prompt，不绕过已有合法性校验。

### 二、提前预生成

Goal Decomposer 成功、路线页的生成按钮出现时，立即使用当前的目标、周期、Milestones 和 Evidence 启动 Primary Route 预生成。

预生成结果只保存在当前生成会话中，在用户点击按钮前不提前改写正式路线快照。目标、周期或方向改变时，必须取消旧会话并建立新的 request ID。

### 三、2.2 秒硬时限竞速

用户点击后：

1. 如果预生成的 Primary Route 已经通过校验，立即发布。
2. 如果仍在生成，最多等待到点击后 2.2 秒。
3. 2.2 秒内 AI 返回合法结果，使用 AI 路线。
4. 超过 2.2 秒、网络失败或结果不合法，立即使用确定性可用路线。
5. 将首屏路线一次性保存到 `ExpeditionBlueprintStore`，然后调用现有 `onRouteGenerated()` 唯一成功入口。

2.2 秒为 AI 等待预算，剩余约 0.8 秒留给本地映射、持久化、MainActor 调度和页面跳转，从而把用户可见时间限制在 3 秒内。

### 四、确定性可用路线

本地路线不使用通用四关模板。它必须严格由当前 `GoalDecomposition.milestones` 编译：

- 每个 Milestone 对应一个有序关卡。
- 关卡名称使用 Milestone title。
- 关卡详情至少包含 completion criteria。
- Evidence 并入可验证完成标准，不得丢失。
- 顺序保持 Capability Tree/Milestone 的依赖关系。
- 仅当 Goal Decomposition 已通过现有合法性验证时才能编译。

因此即使远程 AI 超时，首屏仍然是针对用户真实目标的结构化路线，而不是与目标无关的占位内容。

### 五、后台增强与原子更新

首屏发布后，未完成的 AI 结果继续作为后台增强运行。增强流程可以生成今日第一步、执行质量精修并补充确认卡片。

增强结果只有同时满足以下条件才能覆盖快照：

- request ID 仍属于同一目标生成会话。
- 目标文本、周期和方向指纹未变。
- 增强路线通过现有 Schema 校验。
- 关卡列表非空，顺序合法，且没有丢失首屏已展示的核心 Milestone。

更新时一次性写入整组关卡，不允许页面观察到半更新状态。如果 App 退到后台、会话过期或校验失败，保留已发布的可用路线，不显示失败弹窗。

## 状态闭环

生成会话至少包含：

- request ID。
- 由方向、目标和周期形成的不可变输入指纹。
- Primary Route 预生成状态。
- 是否已发布首屏路线。
- 增强任务状态。

同一会话只能调用一次 `onRouteGenerated()`。离开页面时取消未发布的预生成；已发布后的增强任务不得被视图 `onDisappear` 误取消，但必须受 request ID 和指纹校验限制。

## 异常处理

- Goal Decomposer 失败：保持现有错误页，不能生成无依据路线。
- Primary Route 超时或网络错误：发布 Milestone/Evidence 编译路线，不阻塞用户。
- Primary Route 返回非法 Schema：不在首屏前串行调用修复 AI，先发布本地路线，再在后台修复。
- 后台增强失败：保留首屏路线，不回退、不清空、不弹错误。
- 用户重复点击：按钮立即进入忙碌状态，同一会话禁止第二次发布。

## 性能与质量验收

### 性能

- 预生成已完成时，点击到调用 `onRouteGenerated()` 小于 300 毫秒。
- AI 仍在运行或网络无响应时，点击到调用 `onRouteGenerated()` 不超过 3 秒。
- 本地路线编译不执行网络、磁盘扫描或人为 sleep。
- 记录预生成命中、AI 命中、本地编译三种来源以及点击到发布耗时，日志不包含目标原文或 API Key。

### 质量

- 首屏关卡数与 Goal Decomposition Milestone 数一致，范围为 5–10。
- 每个关卡必须保留标题、completion criteria 和至少一条 Evidence。
- 顺序与已验证的 Milestone 依赖顺序一致。
- 后台结果不得用空数据、少关卡或旧请求覆盖当前路线。

## 测试

必须先增加失败测试，再修改生产代码：

1. 预生成结果已存在时立即发布。
2. 悬挂的 AI 请求在 2.2 秒预算后发布本地路线。
3. 网络错误时发布本地路线。
4. 本地路线一对一保留 Milestone title、completion criteria 和 Evidence。
5. 后台增强不阻塞 `onRouteGenerated()`。
6. 旧 request ID 的增强结果不能覆盖新目标。
7. 同一会话只能触发一次成功回调。
8. 现有 starter-guide 、Goal Decomposer 和 Blueprint 回归测试全部通过。
9. iOS Simulator Debug 构建通过。

## 非目标

- 不修改用户所见的生成页视觉结构。
- 不修改 Goal Decomposer Prompt 或业务领域规则。
- 不修改 Blueprint、Position、Action 等冻结 Engine。
- 不要求所有远程 AI 请求在 3 秒内结束。
- 不在本次改动中重构其他 SOP AI 入口。
