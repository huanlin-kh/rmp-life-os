# RMP Library Specification

Status: Stable

Library 是 RMP 的固定知识资产，不是 Engine，不是 Prompt，不是 AI。

所有 Library 必须遵守：

```text
Engine 负责算法
Library 负责知识
Contract 负责边界
```

统一目录：

```text
src/core/{name}-library/
  types.ts
  library.ts
  validate-library.ts
  index.ts
  {name}-library.test.ts
```

每个 Library 必须：

- 有类型
- 有固定数据
- 有 `validateLibrary`
- 有单元测试
- 不调用 LLM
- 不修改 `ConversationState`
- 不修改 `currentStep`
- 不调用其他 Engine
