# Goal Path Architecture Contract

Status: READY

## Input

```json
{
  "goal": "",
  "deadline": "",
  "knownContext": ""
}
```

## Output

`GoalPathArchitecture` 包含 `goalUnderstanding`、`pathArchitecture`、`stages`、`tracks`、`loopRules`、`summaryPath`、`positioningSeeds` 和 `warnings`。

## Validation

- `pathType` 只能是 `linear | parallel | iterative | exploratory | maintenance | hybrid`。
- `stages` 数量为 3～8，ID 唯一，进入与完成证据不得为空。
- 所有阶段引用必须存在，`dependsOn` 不得成环。
- `parallel` 至少有两条非空轨道。
- 启用循环时，循环起点、反馈节点和重规划条件必须有效。
- `iterative` 和 `maintenance` 必须启用循环。
- `summaryPath` 数量为 3～6，每个 `sourceStageIds` 不得为空且必须引用真实阶段。
- `positioningSeeds` 不得为空，必须引用真实阶段并含有证据维度。
- `confidence` 在 `0...1`；低于 `0.6` 时 `warnings` 不得为空。

## Permission

- Architect Service 只返回校验后的数据，不写状态。
- `ExpeditionBlueprintStore.updateGoalPathArchitecture` 是唯一写入入口。
- 兼容 `GoalDecomposition` 和 `SummaryGrowthPath` 只能由纯函数适配器派生，不得再调用 AI。
- 新数据不得修改 `ConversationState`、Position 结果、Blueprint 或 Action。
