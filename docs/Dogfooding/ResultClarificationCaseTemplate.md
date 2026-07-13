# Result Clarification Case Template

每个 Result Clarification Dogfooding 案例必须按以下 JSON 结构记录。

```json
{
  "caseId": "RC-001",
  "rawInput": "我想赚钱但不知道做什么",
  "expectedRouteType": "specific_goal / abstract_wish / domain_unknown / option_choice / free_text_answer",
  "expectedCandidateSet": "wealth_unclear",
  "expectedResult": "找到可执行副业方向",
  "actualRouteType": "",
  "actualCandidateSet": "",
  "actualResult": "",
  "passed": true,
  "issueType": "",
  "notes": ""
}
```

## Field Rules

- `caseId`: 使用 `RC-001` 到 `RC-100`。
- `rawInput`: 真实用户输入，保留原始中文表达。
- `expectedRouteType`: Router 预期分类，只允许使用 `specific_goal`、`abstract_wish`、`domain_unknown`、`option_choice`、`free_text_answer`。
- `expectedCandidateSet`: 预期候选集 ID。
- `expectedResult`: 用户选择或自由输入后应得到的清晰结果。
- `actualRouteType`: 测试运行时记录。
- `actualCandidateSet`: 测试运行时记录。
- `actualResult`: 测试运行时记录。
- `passed`: 该案例是否满分通过。
- `issueType`: 失败维度，使用 `routeType`、`candidateSet`、`choiceEffective`、`resultAccurate`、`stableFlow`。
- `notes`: 记录是否进入 verification、是否重复提问、是否串目标、历史链路等。

