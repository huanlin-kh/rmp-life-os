# Goal Readiness Contract

Status: FROZEN FOR CLOSED BETA

## Input Profile

```json
{
  "originalGoal": "",
  "normalizedGoal": "",
  "goalDomain": "",
  "intendedOutcome": "",
  "applicationContext": "",
  "successEvidence": [],
  "deadline": "",
  "resolvedDimensions": [],
  "questionCount": 0
}
```

## Patch

```json
{
  "intendedOutcome": null,
  "applicationContext": null,
  "successEvidence": [],
  "source": "explicitGoal | userAnswer | modelInference"
}
```

Rules:

- `explicitGoal` 与 `userAnswer` 可以合并进档案。
- `modelInference` 合并必须失败。
- 空白值在合并前移除。
- 成功证据去重后保存。
- 每次用户回答只允许修改一个目标维度。

## Decision

```json
{
  "status": "needsClarification | readyForArchitecture | clarificationLimitReached",
  "nextDimension": "intendedOutcome | applicationContext | successEvidence | null"
}
```

## Question

```json
{
  "questionId": "",
  "targetDimension": "",
  "question": "",
  "options": [
    {
      "id": "",
      "title": "",
      "profilePatch": {}
    }
  ],
  "customAnswerAllowed": true
}
```

Validation:

- `questionId`、问题与选项字段不得为空。
- 选项数量为 3～5，ID 与标题不得重复。
- 所有选项 Patch 必须来自 `userAnswer` 且只修改 `targetDimension`。
- `customAnswerAllowed` 必须为 `true`。

## Permission

- `GoalReadinessEngine` 不调用 AI、不写 Store。
- 事实提取服务不决定是否就绪。
- 澄清服务不生成路径、不保存状态。
- 只有通过就绪门的 Profile 可以传入 Architect。
- 只有通过 Quality Gate 的 Architecture 可以写正式路径状态。

## Accepted Persistence

唯一正式写入方法为 `updateAcceptedGoalPathArchitecture`，一次写入：

- `goalReadinessProfile`
- `goalFingerprint`
- `goalPathArchitecture`
- `goalDecomposition` 兼容投影
- `summaryGrowthPath` 前台投影
- `ultimateGoal` 与 `pathMilestones`

目标发生编辑时，旧 Request ID、档案、问题、候选架构和摘要全部失效。失败或未通过 Critic 的候选不得调用此方法。

## Legal Flow

```text
analyzing → clarifying → readyForArchitecture
readyForArchitecture → generatingArchitecture → reviewingArchitecture
reviewingArchitecture → accepted | clarifying | failed
accepted → atomic persistence → route generation
```

禁止从 `failed`、解析失败、超时或 Critic 拒绝状态直接进入成功。
