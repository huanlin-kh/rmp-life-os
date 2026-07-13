# Starter Guide Growth Path Compressor Design

**Date:** 2026-07-13
**Status:** Approved for planning
**Scope:** Goal Decomposer 与新手引导成长路径确认页之间的 Growth Path Compressor 模块，以及确认页的单屏压缩展示

## 1. 问题

当前确认页直接展示路线 AI 的 `ExpeditionGeneratedLevel.title`。这些标题仍然接近 Milestone 或项目计划，长度不稳定，数量可达 10 个，用户需要滚动和阅读才能理解。

新手第一次看到的不应是完整规划，而是一张 10 秒内能理解的成长地图。

## 2. 模块职责

Growth Path Compressor 是独立 AI 模块，不是 Planner、Task Generator 或普通 Summary。

唯一职责：

> 不按工作内容压缩，而是按用户认知阶段压缩，将复杂成长树转换成用户一眼能理解的成长地图。

完整 Capability Tree、Milestone Tree 仍由 Goal Decomposer 保留和持久化。Compressor 不覆盖、不裁剪底层完整数据，只生成一份用于首屏展示的 Summary Growth Path。

## 3. 固定开发顺序

本次是新 AI 模块，必须按 MDS 完成：

```text
Growth Path Compressor Knowledge Library
↓
Growth Path Compressor Contract
↓
AI Service / Orchestration
↓
Unit Test
↓
Starter Guide Integration Test
↓
Architecture Review
```

不改动 M1～M6 已冻结 Engine，不在旧 Engine 内硬编码模块知识。

## 4. 输入

输入来自已验证的 `GoalDecomposition`：

```json
{
  "goal": "",
  "goalDomain": "",
  "goalType": "",
  "capabilityTree": [],
  "milestones": []
}
```

- `goal` 来自用户确认的当前目标。
- `goalDomain`、`goalType`、`capabilityTree`、`milestones` 来自 Goal Decomposer Contract。
- 不向 Compressor 传入任务列表、今日计划、奖励、百分比或执行时长。

## 5. 输出 Contract

```swift
struct SummaryGrowthPath: Codable, Equatable, Sendable {
    let summaryPath: [SummaryGrowthPathNode]
}

struct SummaryGrowthPathNode: Codable, Equatable, Identifiable, Sendable {
    let title: String
    let description: String
    var id: String { title }
}
```

JSON 只允许：

```json
{
  "summaryPath": [
    {
      "title": "",
      "description": ""
    }
  ]
}
```

## 6. 知识库与校验规则

### 6.1 数量

- 最低 3 个节点。
- 默认与上限为 5 个节点。
- 任何情况都不允许超过 5 个节点；后台超过 30 个 Milestone 时仍必须聚合到 5 个以内。

### 6.2 标题

- 一个标题只表达一个成长阶段。
- 标题为 2～4 个汉字。
- 标题不得是具体任务或 ToDo。
- 标题不得包含百分比、预计时间、奖励、依赖关系或复杂解释。
- 禁止技术词，包括但不限于 `Prompt`、`API`、`Cursor`、`Flutter`、`React`、`Claude`。

### 6.3 描述

- 每个节点只有一句描述。
- 描述不超过 18 个字符。
- 描述说明用户完成该阶段后获得的成长意义，不枚举工作步骤。

### 6.4 认知聚合

知识库保留“多个后台工作 → 一个认知阶段”的样例：

- 需求分析、市场分析、产品定位、用户研究 → 明确方向。
- UI、原型、交互、视觉 → 产品设计。
- 登录、首页、数据库、AI 接口 → 核心开发。
- Bug、测试、优化、修复 → 测试验证。
- 审核、发布、运营 → 正式发布。

这些是 Prompt 知识示例，不是 View 层的固定文案。不同领域必须生成不同的认知阶段。

## 7. System Prompt

System Prompt 完整保留用户确认的 Role、输入、输出目标、六条压缩原则、自动合并示例、禁止项、Apple 路线图风格和最终目标。

System Prompt 的第一条最高优先级原则是：

> 不要按工作内容压缩，而要按用户认知阶段压缩。压缩的不是任务，而是成长意义。

User Prompt 只包含 Contract 定义的 Goal Decomposition 输入 JSON，不添加未经确认的用户背景。

## 8. AI Service 与状态闭环

### 8.1 调用时机

Goal Decomposer 完成并持久化后，立即开始 Growth Path Compressor 预取。它与现有路线 AI 预取并行，不等待用户点击按钮后才串行开始。

### 8.2 请求一致性

- 每次请求绑定独立 UUID 和 Goal Decomposition 指纹。
- 用户返回修改目标时取消旧任务。
- 旧请求不得覆盖新目标的 Summary Growth Path。
- 相同指纹不发起重复预取。

### 8.3 校验与重试

- AI 输出必须先解码，再经 Knowledge Library Validator 校验。
- 第一次输出不合法时，允许使用同一输入自动重试一次。
- 最多两次 AI 请求，禁止无限重试。
- 未配置、网络失败、空输出和两次校验失败都进入明确失败状态。

### 8.4 展示门禁

- 确认页只接收已经校验的 `SummaryGrowthPath`。
- 不再使用 `ExpeditionGeneratedLevel.title` 作为确认页成长节点。
- Compressor 尚未成功时，“生成路径规划图”保持忙碌状态或显示可重试错误，不用任务标题旁路。

## 9. 持久化

`ExpeditionTerritorySnapshot` 新增可选字段：

```swift
var summaryGrowthPath: SummaryGrowthPath?
```

旧快照缺少字段时解码为 `nil`，不更换 UserDefaults key。

`ExpeditionBlueprintStore` 增加唯一写入方法，一次写入 Summary Growth Path 与对应 Goal Decomposition 指纹，禁止 View 直接组装或修改节点。

## 10. 单屏 UI 设计

### 10.1 尺寸目标

- 按 393 × 852pt iPhone 基准尺寸设计。
- 页面不使用纵向 `ScrollView`。
- 在可视安全区内同时展示：标题、目标卡、5 个成长节点、下一步卡、CTA 和问题数提示。
- 节点为 3～4 个时保持相同卡片高度并放宽节点间距；5 个节点时使用最紧凑间距。

### 10.2 缩放

- 主标题从 29pt 缩小到约 24pt。
- 卡片标题从 20pt 缩小到约 16pt。
- 动态目标文案从 22pt 缩小到约 18pt。
- 成长节点标题从 17pt 缩小到 14～15pt。
- 节点圆形从 48pt 缩小到约 36pt，内部图标从 21pt 缩小到约 16pt。
- 三张卡的内边距、外间距、圆角和发光半径同比缩小。
- 底部 CTA 高度约 50pt，主文字约 17pt。

### 10.3 `3f30` 素材

- 目标卡右侧红框内容替换为 `Image("3f30")`。
- 该素材是透明背景的旗帜水晶岛，使用 `.scaledToFit()` 完整展示，不裁切、不使用渐变 mask。
- 素材显示尺寸约 62～70pt，保留透明边缘。

### 10.4 节点内容

- View 只使用 `summaryPath` 的 `title`。
- `description` 作为辅助说明存储，当前单屏主路径默认不显示，避免文字过多。
- View 不包含“明确方向”、“产品设计”等固定业务文案；所有节点来自 Compressor 输出。

## 11. 错误处理

- Compressor 失败时不清空完整 Goal Decomposition 和已生成路线。
- 页面不展示部分或未校验的 Summary Growth Path。
- 用户点击重试只重试 Compressor，不重复 Goal Decomposer 和路线 AI。
- 错误文案不显示原始 AI 输出、API key 或内部堆栈。

## 12. 测试

### 12.1 Knowledge Library / Contract

- 合法 3～5 节点 JSON 通过。
- 0～2 个或超过 5 个节点被拒绝。
- 标题超过 4 个汉字、描述超过 18 字符、重复标题被拒绝。
- 技术词、ToDo 语气、百分比、时间、奖励和依赖文案被拒绝。
- Markdown fence 内的合法 JSON 可解码，但不补造字段。

### 12.2 Prompt / Service

- System Prompt 以“按用户认知阶段压缩”为最高优先级原则。
- User Prompt 包含 goal 和完整 Goal Decomposition JSON。
- Service 只输出通过 Contract 的 `SummaryGrowthPath`。
- 首次无效自动重试一次，第二次失败后停止。

### 12.3 Persistence / Integration

- 旧快照兼容解码。
- Summary Growth Path 能持久化与恢复。
- Goal Decomposer 成功后 Compressor 自动预取。
- 旧请求无法覆盖新目标。
- 确认页不读取 `ExpeditionGeneratedLevel.title` 作为成长路径节点。

### 12.4 UI

- 393 × 852pt 内无纵向滚动容器。
- 标题、目标卡、5 个节点、下一步卡、CTA 和问题数提示同屏存在。
- 目标卡使用 `Image("3f30")`、`.scaledToFit()`，不再使用 `Image("7f11")` 作为卡内岛屿。
- 成长节点只展示 Compressor 动态标题。

## 13. 验收标准

1. 两个不同领域的 Goal Decomposition 生成明显不同的 3～5 个成长阶段。
2. 所有节点标题为 2～4 个汉字，描述不超过 18 字符。
3. 页面不显示 Milestone、ToDo、技术词、百分比、时间、奖励或依赖。
4. 393 × 852pt 屏幕内一次显示全部页面内容，无需滚动。
5. 目标卡右侧完整显示 `3f30` 透明素材。
6. 点击 CTA 仍进入现有 Position AI 2～5 问流程。
7. Knowledge Library、Contract、Service、Persistence、Integration 和 UI 回归测试全部通过，iOS Debug 构建成功。
