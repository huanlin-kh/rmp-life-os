# Task Complexity Knowledge Library

Status: DESIGN

Task Complexity Knowledge Library is the RMP knowledge asset for converting a real-world action goal into a compact focus expedition scale.

It defines:

```text
User action goal
-> complexity signals
-> complexity band
-> recommended focus expedition stages
```

Task Complexity Knowledge Library is not an Engine. It does not call an LLM, generate UI, mutate `ConversationState`, start focus sessions, or decide settlement rewards.

## Responsibilities

Task Complexity Knowledge Library stores:

1. Complexity bands.
2. Signal rules for each band.
3. Stage count mapping.
4. Validation limits for expedition stage count.
5. Examples used for regression tests.

It answers:

```text
How complex is this real-world action goal, and how many UX-facing expedition stages should represent it?
```

## Data Shape

```ts
export type TaskComplexityBand = "low" | "medium" | "high";

export interface TaskComplexity {
  complexityScore: number; // 0-10
  estimatedMinutes: number;
  recommendedStages: number;
  band: TaskComplexityBand;
  reasons: string[];
}

export interface TaskComplexityRule {
  id: string;
  band: TaskComplexityBand;
  scoreRange: {
    min: number;
    max: number;
  };
  signalCriteria: string[];
  estimatedMinuteRange: {
    min: number;
    max: number;
  };
  recommendedStages: 2 | 3 | 5;
  examples: string[];
}
```

## Complexity Bands

### Low Complexity

Conditions:

1. Single action.
2. Usually within 5 minutes.
3. No obvious artifact or deliverable.
4. Low uncertainty.

Examples:

1. 喝水
2. 打开文件
3. 发送一条确认消息

Expected output:

```json
{
  "complexityScore": 2,
  "estimatedMinutes": 5,
  "recommendedStages": 2,
  "band": "low"
}
```

### Medium Complexity

Conditions:

1. Two to four actions.
2. Requires a simple artifact or visible change.
3. Usually within 15 to 30 minutes.
4. Moderate uncertainty.

Examples:

1. 修改首页 UI
2. 写 3 条市场反馈
3. 整理一段会议记录

Expected output:

```json
{
  "complexityScore": 5,
  "estimatedMinutes": 15,
  "recommendedStages": 3,
  "band": "medium"
}
```

### High Complexity

Conditions:

1. Multi-step task.
2. Long-cycle work.
3. High uncertainty or many dependencies.
4. Usually requires decomposition before execution.

Examples:

1. 开发 App
2. 完成产品上线方案
3. 搭建增长系统

Expected output:

```json
{
  "complexityScore": 8,
  "estimatedMinutes": 45,
  "recommendedStages": 5,
  "band": "high"
}
```

## Stage Mapping

Expedition stages are UX compression, not AI-generated task steps.

```ts
export function generateStages(complexityScore: number): 2 | 3 | 5 {
  if (complexityScore <= 3) return 2;
  if (complexityScore <= 6) return 3;
  return 5;
}
```

Limits:

1. Minimum stage count: 2.
2. Maximum stage count: 5.
3. UI must never show all backend reasoning steps.
4. UI stages must represent momentum, not a task tree.

## Regression Examples

| Input | Expected Band | Expected Score | Expected Stages |
| --- | --- | ---: | ---: |
| 喝水 | low | 2 | 2 |
| 打开设计文件 | low | 2 | 2 |
| 写 3 条市场反馈 | medium | 5 | 3 |
| 修改首页 UI | medium | 5 | 3 |
| 优化首页路线设计 | medium | 5 | 3 |
| 开发 App | high | 8 | 5 |
| 设计并上线完整增长系统 | high | 8 | 5 |

## Validation

`validateTaskComplexityKnowledgeLibrary()` returns:

```ts
{
  ok: boolean;
  errors: string[];
}
```

It checks:

1. Rule id is present.
2. Rule id is unique.
3. Band is one of `low`, `medium`, or `high`.
4. Score range is within `0...10`.
5. Score ranges do not overlap incorrectly.
6. Estimated minute range is positive.
7. Recommended stages is `2`, `3`, or `5`.
8. Each band has at least three examples.
9. Regression examples cover all bands.

## Prohibited

Task Complexity Knowledge Library must not:

- Call an LLM.
- Modify `ConversationState`.
- Create an `ExpeditionSession`.
- Save focus progress.
- Generate settlement rewards.
- Render UI.
- Implement Task Complexity Engine.
- Implement Prompt logic.
