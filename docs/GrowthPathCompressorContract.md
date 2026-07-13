# Growth Path Strategist Contract

Status: READY

## Input

`goal` 与已验证的 `GoalDecomposition`，包含 `goalDomain`、`goalType`、`capabilityTree`、`milestones`。

## Output

```json
{
  "summaryPath": [
    { "title": "", "description": "" }
  ]
}
```

## Validation

- `summaryPath` 必须有 3～5 个节点。
- `title` 必须是 4～8 个汉字且唯一。
- `description` 必须为 8～24 个字符的可观察结果。
- 标题与描述不得包含任务清单、凭空编造的量化目标、百分比、时长、奖励或依赖。
- 拒绝「明确边界」、「产出成果」、「验收稳定」、「持续优化」、「稳步推进」、「达成目标」、「建立能力」、「验证成果」等脱离目标也成立的空泛节点。
- 最后一个节点必须直接表达用户原始目标的终点状态。
- 任何缺失字段或违规值都拒绝，Parser 不补造数据。

## Permission

- AI Service 只返回经校验的 Contract，不写状态。
- AI Service 必须使用专用 `growthPath` premium 路由，缺少高级线路密钥时失败，不得静默降级。
- `ExpeditionBlueprintStore` 是唯一持久化入口。
- View 只读取 Summary Growth Path，不从展示文案反向推导业务数据。
