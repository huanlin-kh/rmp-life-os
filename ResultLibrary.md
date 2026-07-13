# Result Library

## 1. 文件定位

Result Library 是 RMP 的核心知识库。

它不是 Prompt。不是 AI。不是 Engine。

它是一份稳定的数据资产。所有 Engine 禁止自由生成 Result，必须从 Result Library 中读取。

## 2. 四层结构

```text
Domain
  -> Result Category
    -> Result Candidate
      -> Verification Template
```

### Domain

一级领域。当前核心库使用的 Domain 包括：

- `wealth_income`
- `career_job`
- `startup_business`
- `health_weight`
- `appearance`
- `relationship`
- `execution`
- `life_direction`
- `exam_certificate`
- `family_harmony`
- `emotion_state`

### Result Category

同一个 Domain 下的细分类型。

例如：

- 财富收入：`income`
- 健康体重：`weight_loss`、`exercise`、`diet`
- 关系：`dating`、`love`、`communication`

### Result Candidate

真正给用户选择的结果。

例如：

- 财富收入 -> 收入：获得副业收入、增加月收入、获得第一桶金、获得稳定现金流
- 健康体重 -> 减重：减重5kg、减重10kg
- 关系 -> 脱单/恋爱：脱单、建立稳定恋爱关系、完成第一次约会

### Verification Template

每一个 Candidate 必须绑定一个验证模板。

例如：

- Result：获得副业收入
- Verification Template：`30天副业收入≥{{amount}}元`

禁止 Result 没有 Verification Template。

## 3. ResultCandidate Schema

```ts
interface ResultCandidate {
  id: string;
  domain: Domain;
  category: string;
  title: string;
  description: string;
  verificationTemplateId: string;
}
```

## 4. VerificationTemplate Schema

```ts
interface VerificationTemplate {
  id: string;
  title: string;
  defaultGoal: string;
  variables: string[];
}
```

示例：

```text
defaultGoal: 30天收入增加{{amount}}
variables: amount
```

## 5. 检索规则

```text
Intent Engine
  -> Domain
    -> Result Retrieval
      -> Category
        -> Candidate
          -> Verification Template
```

禁止：

```text
Domain
  -> Candidate
```

直接结束。

## 6. 扩展原则

以后新增 Result 不用改 Engine。

只增加：

- Category
- Candidate
- Verification Template

## 7. 当前落地位置

- 固定知识库：`src/core/result-retrieval-engine/result-library.ts`
- Result Retrieval Engine：`src/core/result-retrieval-engine/result-retrieval-engine.ts`
- Contract 类型：`src/core/engine-contract/types.ts`
- Contract 校验：`src/core/engine-contract/validate-engine-result.ts`
- Conversation State 校验：`src/core/conversation-state/validators.ts`

## 8. 最终原则

Result Library 不是结果列表，而是整个 RMP 的知识图谱。

Engine 只是读取它。AI 不能创造它。

这样整个系统稳定、可测试、可维护、可扩展。
