# Blueprint Contract

## 一、文件定位

Blueprint Contract 定义 Blueprint Retrieval Engine 的输入、输出、Patch 权限和 Validation。

它不是 Blueprint Retrieval Engine。

它只规定 Blueprint Retrieval Engine 以后必须遵守什么。

## 二、职责

Blueprint Retrieval Engine 只能根据 Position Knowledge Library 读取 Blueprint Knowledge Library。

禁止自由生成。禁止调用 LLM。禁止修改 ConversationState。

## 三、输入

```ts
export interface BlueprintRetrievalInput {
  state: ConversationState;
  currentStageId: string;
  currentGateId: string;
  currentPositionId: string;
}
```

`state` 只读。

Position 必须来自 `ConversationState.currentPosition`。禁止重新解析 `userInput`。

## 四、输出

```ts
EngineResult<BlueprintPatch>
```

Patch：

```ts
export interface BlueprintPatch {
  blueprint: BlueprintResult;
}
```

BlueprintResult：

```ts
export interface BlueprintResult {
  currentStageId: string;
  currentGateId: string;
  currentPositionId: string;
  keySteps: BlueprintStep[];
}
```

## 五、BlueprintStep

```ts
export interface BlueprintStep {
  stepId: string;
  title: string;
  description: string;
  order: number;
  successCriteria: string;
  expectedEvidence: string;
  suggestedActionType:
    | "research"
    | "contact"
    | "create"
    | "practice"
    | "record"
    | "submit"
    | "review";
}
```

## 六、Patch

Patch 只能：

```ts
{
  blueprint
}
```

禁止返回 `stages`、`currentStageId`、`currentGateId`、`currentPosition`、`currentAction`、`verificationGoal`、`currentStep`、`version`、`history`。

## 七、Validation

实现 `validateBlueprintPatch()`，检查：

- `blueprint` 存在
- `keySteps` 是数组
- 至少 3 个 steps
- `order` 连续
- `stepId` 唯一
- `successCriteria` 存在
- `expectedEvidence` 存在
- `suggestedActionType` 合法
- Patch 没有越权字段
- Patch 通过 `validatePatchFields("blueprint_retrieval")`

## 八、错误

必须支持：

- `NO_ACTIVE_GOAL`
- `NO_POSITION`
- `BLUEPRINT_NOT_FOUND`
- `INVALID_BLUEPRINT_PATCH`

## 九、测试

`blueprint-contract.test.ts` 至少 20 个，包括 Patch、Validation、Boundary、Error。

## 十、禁止事项

禁止 LLM。禁止修改 ConversationState。禁止修改 Step。禁止生成 Action。禁止修改 Position。

## 十一、最终原则

Blueprint Contract 回答 Blueprint Retrieval Engine 允许输入什么、输出什么、修改什么、不能修改什么。

除此之外，什么都不能做。
