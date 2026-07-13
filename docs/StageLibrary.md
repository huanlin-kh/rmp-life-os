# Stage Library

Stage Library 是阶段路线知识库。

它负责定义：

```text
result / verificationTemplate
→ stageRoute
→ stages
→ gates
```

Stage Library 不是 Stage Retrieval Engine。

它不能根据输入动态生成阶段。

它只能存储固定阶段路线。

## 当前范围

本阶段禁止实现：

- Stage Retrieval Engine
- Position Evaluation Engine
- Blueprint Retrieval Engine
- Action Retrieval Engine
- UI 接入
- LLM 调用
- Kernel 或 M1/M2 Frozen 模块修改

## 数据结构

```ts
export interface StageRoute {
  id: string;
  domain: string;
  resultCandidateId: string;
  verificationTemplateId: string;
  title: string;
  description: string;
  stages: StageDefinition[];
}

export interface StageDefinition {
  stageId: string;
  name: string;
  order: number;
  purpose: string;
  evidenceGoal: string;
  gates: StageGate[];
}

export interface StageGate {
  gateId: string;
  name: string;
  evidence: string;
  required: boolean;
}
```

## 第一版支持 Result

第一版 Stage Library 至少支持以下 Result：

1. 获得副业收入
2. 获得Offer
3. 获得证书
4. 减重5kg
5. 改善家庭沟通

每个 Result 必须有 4 个阶段：

1. 现状确认
2. 路径验证
3. 结果推进
4. 结果验收

## 校验规则

validateStageLibrary() 必须检查：

1. 每个 route.id 唯一
2. 每个 route 必须绑定 resultCandidateId
3. 每个 route 必须绑定 verificationTemplateId
4. 每个 route 必须有 4 个 stages
5. stage.order 必须是 1、2、3、4
6. 每个 stage 至少有 1 个 gate
7. 每个 gate.gateId 唯一
8. 不允许空 purpose
9. 不允许空 evidenceGoal
10. route.domain 不为空
11. route.title 不为空
12. route.description 不为空

返回：

```ts
{
  ok: boolean;
  errors: string[];
}
```
