# Mission Director AI 当前主线设计

## 模块定位

Mission Director 是 RMP Life OS 的第三个 AI，位于 Goal Decomposer 和 Starting Point AI 之后。它只根据用户的已验证当前位置，生成此刻唯一应该挑战的主线关卡。

它不是 ToDo 生成器、时间管理器、全路线规划器或未来关卡列表。它永远只允许系统持有一个当前主线。

本模块属于 `Closed Beta Preparation`，建立在已冻结 M6 Action 之上。它不修改 M1–M6 的 Knowledge Library、Contract、Engine 或 Patch 权限，也不将 M7 Feedback 提前解锁。

## 唯一入口

第一次生成的唯一入口是 `HomeView.finishStartingPointPositioning(_:)`：

1. Starting Point AI 返回合法 `StartingPointCurrentPosition`。
2. `ExpeditionBlueprintStore` 先持久化当前位置。
3. Mission Director Pipeline 读取同一份 Goal Decomposition、当前位置和完成时间。
4. AI Adapter 只返回候选当前主线。
5. 本地 Mission Director Engine 校验候选内容并生成合法 Patch。
6. Mission Director Store 持久化当前主线。
7. Home 直接打开「当前主线关卡」详情页。

后续更新的唯一入口是现有 Action 完成且 Evidence 验证通过的结算事件。禁止通过手动「完成本关」按钮、页面消失、进度条或 AI 自述触发通关。

## MDS 开发顺序

本模块必须严格按以下顺序开发：

1. Mission Director Knowledge Library。
2. Mission Director Contract。
3. Mission Director Engine。
4. Engine Unit Test。
5. AI Adapter、Starting Point、Action/Evidence 和 UI Integration Test。
6. Architecture Review。
7. Freeze、Regression 和 Changelog。

Knowledge Library 和 Contract 完成前禁止编写 Engine；Engine 完成前禁止将 AI 接入页面。

## 输入

Mission Director Input 是只读快照：

```json
{
  "goal": "",
  "goalDomain": "",
  "goalType": "",
  "capabilityTree": [],
  "milestones": [],
  "currentPosition": {
    "completed": [],
    "currentMilestone": "",
    "confidence": 0.93
  },
  "completionTime": "",
  "verifiedMissionHistory": []
}
```

数据来源限制：

- Goal、Domain、Type、Capability Tree 和 Milestones 只能来自已验证的 `GoalDecomposition`。
- Current Position 只能来自已持久化的 `StartingPointCurrentPosition`。
- Completion Time 来自新手引导已持久化的完成周期。
- Verified Mission History 只能来自 Action 完成且 Evidence 验证通过的历史，不能来自 AI 自述或 UI 勾选。

## 输出

### 活动主线

```json
{
  "status": "active",
  "currentQuest": {
    "id": "",
    "sourceMilestoneId": "",
    "title": "",
    "description": "",
    "whyNow": "",
    "completionCriteria": [],
    "progress": 0,
    "nextAction": "",
    "reward": {
      "gold": 0,
      "exp": 0,
      "glory": 0,
      "unlock": ""
    },
    "worldChanges": [],
    "unlockHint": ""
  }
}
```

字段规则：

- `sourceMilestoneId` 必须存在于当前 Goal Decomposition。
- `title` 是一个可验证成果，不得是抽象方向、单个 ToDo 或未来路线。
- `description` 不超过 30 个用户可见字符，说明本关最终完成什么。
- `whyNow` 说明当前位置为什么使这一关成为现在的最优挑战。
- `completionCriteria` 至少一条，每条必须能由 Evidence 验证，禁止「基本完成」「差不多」等表述。
- `progress` 是当前关卡进度，范围为 `0...100`，不是整个人生目标进度。
- `nextAction` 是唯一下一步，不得包含编号列表、多个并列动作或每日计划。
- `worldChanges` 包含通关后世界的可感知变化，例如地图延伸、岛屿解锁、主线状态更新和 AI 重新决定下一关。
- `unlockHint` 必须明确说明未来关卡不会提前展示。

### 主线完成

```json
{
  "status": "completed",
  "completion": {
    "title": "恭喜完成主线",
    "message": "新的世界已经开启",
    "worldChanges": []
  }
}
```

当所有 Milestone 均已有通过 Evidence 验证的完成记录时，本地 Engine 直接返回完成状态，不再请求 AI，不再生成新关卡。

## 为什么不使用 AI 输出未来路线

Mission Director Contract 不定义未来关卡数组。任何 `quests`、`futureQuests`、`roadmap`、`taskList` 或第二个关卡字段都是非法输出。

Capability Tree 和 Milestones 只用于理解依赖与校验 `sourceMilestoneId`，不会在当前主线页显示为未来关卡。

## 修正关

如果最新 Evidence 证明用户尚不具备直接完成当前 Milestone 的条件，Mission Director 可以生成一个属于同一 `sourceMilestoneId` 的修正关，例如 Bug 修复、基础补齐或必要优化。

修正关仍然只能是当前唯一主线，不允许预先生成修正关列表。

## 奖励权限

AI 只能提议 `gold`、`exp`、`glory` 和解锁文案，不能调用 `GameState`、写入用户资产或标记已领取。

Mission Director Knowledge Library 根据当前主线复杂度定义奖励档位。Contract 只允许非负整数；Engine 将 AI 建议值限制到本地档位后再产生可结算奖励。

奖励只在以下条件同时满足时真实发放：

1. 当前 Mission ID 与 Store 一致。
2. Action 已完成。
3. 所有 Completion Criteria 已有合法 Evidence 通过。
4. `missionId + evidenceSettlementId` 尚未结算。

奖励资产变更与幂等记录必须通过现有公开结算入口形成同一个原子结果：两者同时成功，或同时不生效。结算成功后再触发下一次 Mission Director Pipeline，禁止重复领取。`glory` 通过现有荣耀/竞技积分公开结算入口映射，不新建第二套段位资产。

## 状态闭环

Mission Director Store 与冻结的 `ConversationState` 分离，不向其中增加 UI 或 AI 临时字段。Store 持有：

- 当前 Goal/Position 输入指纹。
- 当前唯一 Mission。
- 已验证的 Mission History。
- 已结算幂等 Key。
- 结算中的 Settlement ID；失败后可安全重试，不得把未到账奖励标记为已领取。
- 当前生成 Request ID。
- 主线完成状态。

新请求只有在 Request ID 与输入指纹仍匹配时才能写入。旧请求、旧目标、旧当前位置或非当前 Mission 的 Evidence 不能覆盖或结算当前状态。

## AI Adapter 与本地 Engine 边界

AI Adapter 负责：

- 组装已验证输入。
- 调用 Blueprint AI Provider。
- 解析 JSON 为候选 Proposal。
- 在网络或模型失败时返回失败，不保存状态。

本地 Engine 负责：

- 只读 Knowledge Library。
- 校验 Proposal 是否只有一个当前关卡。
- 校验 Milestone、Completion Criteria、Progress、Next Action 和奖励权限。
- 必要时使用当前 Milestone 的 completion criteria/evidence 生成本地保底关卡。
- 产生唯一合法 Mission Patch。

Engine 禁止调用 LLM、保存状态、修改 `ConversationState`、修改 Position/Blueprint/Action 或发放奖励。

## 异常处理

- 缺少 Goal Decomposition：不生成主线，保持在原页并显示可重试错误。
- 缺少 Starting Point：不调用第三 AI，回到第二 AI 定位。
- AI 缺失、超时或 JSON 非法：Engine 使用当前 Milestone 和 Evidence 生成完整本地关卡，用户仍可进入当前主线页。
- AI 返回未来关卡列表：Contract 拒绝整个 Proposal，使用本地保底。
- Evidence 不足：不结算，不发奖励，不请求下一关。
- 奖励重复结算：幂等层拒绝，不重复修改资产。
- 所有 Milestone 已完成：返回完成页，不调用 AI。

## UI 与路由

### 自动进入

Starting Point 定位成功后，Home 显示 Mission Director 生成状态。合法 Mission 或本地保底完成后，直接打开「当前主线关卡」详情页。

### 主页入口

主页「主线任务」入口优先读取 Mission Director Store：

- 存在 active Mission 时打开新的当前主线页。
- 主线已完成时打开主线完成页。
- 不存在 Mission Director 数据时保留现有 legacy mainline 页面。

### 当前主线页

新页面只展示：

- 当前主线名称与一句话描述。
- 为什么现在挑战。
- 可验证通关条件。
- 当前关卡进度。
- 唯一下一步。
- 本关奖励。
- 通关后的世界变化。
- 「下一关将在本关完成后由 AI 生成」的解锁提示。

页面禁止展示未来 Milestone 名称、未来关卡数量、未来任务列表或完整路线图。

「开始挑战」使用现有 Action 入口建立唯一下一步，不让 Mission Director 直接创建任务。

## 测试要求

### Knowledge Library

- 当前关卡、修正关、终止状态和奖励档位覆盖完整。
- 任何未来关卡知识、LLM 调用或状态写入均被禁止。

### Contract

- 输入必须有 Goal Decomposition、Starting Point 和 Completion Time。
- Active/Completed 是互斥输出。
- 未来关卡字段、空标准、多个 Next Action、越界 Progress 和非法 Reward 被拒绝。

### Engine Unit Test

- 正常当前关生成合法 Patch。
- AI 失败或非法 Proposal 生成本地保底。
- 修正关保持当前 `sourceMilestoneId`。
- 所有 Milestone 完成时返回终止状态且不请求 AI。
- Engine 不调用 LLM、不保存状态、不修改 `ConversationState`。

### Integration Test

- Starting Point 持久化完成后才生成 Mission。
- Mission 持久化完成后才打开当前主线页。
- 主页主线入口与自动入口使用同一 Store。
- 只有 Action + Evidence 通过才能结算。
- 奖励只结算一次。
- 通关后重新生成的仍然只有一个当前关。
- 旧 Request ID 无法覆盖新 Mission。
- 现有 M1–M6 回归、Starting Point 回归、主线页回归和 iOS Debug 构建全部通过。

## 非目标

- 不修改 Goal Decomposer 的 Capability Tree 生成规则。
- 不修改 Starting Point AI 的定位算法。
- 不修改冻结的 Position、Blueprint 或 Action Engine。
- 不生成全部关卡、未来任务、每日计划或时间表。
- 不新建第二套奖励经济。
- 不将 Mission Director 作为 M7 Feedback Engine。
