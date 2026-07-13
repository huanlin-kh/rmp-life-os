# Result Clarification Dogfooding

Status: ACTIVE

## Goal

建立结果澄清页自测体系，用 100 个真实用户输入判断 Result Clarification 是否能稳定把用户输入变成清晰结果。

这不是架构开发，不修改 Frozen Engine，不绕过 RCO，不凭感觉判断能否内测。

## Entry

- 测试文件：`tests/dogfooding/result-clarification-dogfooding.test.ts`
- 案例模板：`docs/Dogfooding/ResultClarificationCaseTemplate.md`
- 运行命令：

```bash
npx vitest run tests/dogfooding/result-clarification-dogfooding.test.ts
```

## Required Coverage

100 个案例至少覆盖：

1. 赚钱类
2. 学习考试类
3. 职业类
4. 内容创作类
5. 健康身材类
6. 关系情感类
7. 情绪抽象类
8. 人生方向类
9. 资产购买类
10. 自由输入 E 类

## Required Regression Cases

以下输入必须持续保留在 100 例中：

1. 我想成功
2. 我想有底气
3. 我想有选择权
4. 我想买别墅
5. 我想考第一名
6. 我想收获爱情
7. 我想有一个好身材
8. 学会编程
9. 做自媒体赚到钱
10. 我想赚钱但不知道做什么

重点防止复发：

- 默认人生方向
- E 后重复提示
- A/B/C/D 选择失效
- 买别墅转副业收入
- 候选结果绑定错误
- 旧页面绕过 RCO

## Per-Case Checks

每个案例记录：

1. 原始输入
2. Router routeType
3. 候选是否贴近
4. 用户选择是否生效
5. E 是否能自由输入
6. result 是否准确
7. 是否进入 verification
8. 是否重复提问
9. 是否串目标
10. 是否值得继续用

## Scoring

每个案例 10 分：

- routeType 正确：2 分
- 候选贴近：2 分
- A/B/C/D/E 生效：2 分
- result 准确：2 分
- 没有重复/串线/卡死：2 分

达标线：

- 90 分以上：可进入内测
- 80-89 分：继续修高频问题
- 低于 80 分：禁止内测

## Output Report

测试运行完成后输出：

```json
{
  "module": "Result Clarification Dogfooding",
  "totalCases": 100,
  "passedCases": 0,
  "score": 0,
  "status": "DOGFOODING_PASS or DOGFOODING_NOT_READY",
  "topIssues": [],
  "nextStep": "Closed Beta or Fix high-frequency failures"
}
```

## Decision Rule

只有当报告 `score >= 90` 且 `status = DOGFOODING_PASS` 时，Result Clarification 才能进入 Closed Beta。

如果报告为 `DOGFOODING_NOT_READY`，下一步只能修复高频失败，不进入内测。

