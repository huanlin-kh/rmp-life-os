# Position Knowledge Library

Position Knowledge Library（PKL）是 RMP 的位置判断知识库。

它负责定义：

```text
Stage
↓
Evidence
↓
Decision Rules
↓
Position Result
```

Position Evaluation Engine 只能读取 PKL。

禁止自由推理。禁止调用 LLM。

## 核心原则

PKL 是知识，不是算法。Position Evaluation Engine 才是算法。

PKL 回答的是：

```text
什么证据意味着用户已经到了这里？
```

Position Evaluation Engine 回答的是：

```text
根据 PKL，这个用户现在在哪。
```

## 数据结构

```ts
interface PositionKnowledge {
  id: string;
  domain: Domain;
  resultCandidateId: string;
  verificationTemplateId: string;
  stageId: string;
  gateId: string;
  requiredEvidence: EvidenceRequirement[];
  decisionRule: DecisionRule;
  output: PositionOutput;
}
```

## EvidenceRequirement

```ts
interface EvidenceRequirement {
  id: string;
  type: "boolean" | "count" | "text" | "number";
  title: string;
  description: string;
  required: boolean;
}
```

## DecisionRule

```ts
interface DecisionRule {
  logic: "AND" | "OR";
  minimumConfidence: number;
  conditions: RuleCondition[];
}

interface RuleCondition {
  evidenceId: string;
  operator: ">=" | ">" | "<" | "==" | "value";
  expected: unknown;
}
```

## PositionOutput

```ts
interface PositionOutput {
  currentStageId: string;
  currentGateId: string;
  confidence: number;
  reasonTemplate: string;
  missingEvidence: string[];
}
```

## validatePositionKnowledgeLibrary

`validatePositionKnowledgeLibrary()` 检查：

- `id` 唯一
- `stageId` 存在
- `gateId` 存在
- Evidence 唯一
- Rule 合法
- confidence 在 `0~1`
- `reasonTemplate` 不为空
- `missingEvidence` 合法
- 没有孤立节点

## 禁止事项

禁止：

- 调用 LLM
- 修改 ConversationState
- 修改 Step
- 实现 Position Evaluation Engine
- 写 Blueprint
- 写 Action
