# RMP Golden Dataset V1

Status: PASS

## Purpose

RMP Golden Dataset V1 is the official regression standard for Result Clarification.

It replaces ad-hoc dogfooding as the merge gate for Result Clarification changes.

Any change to Prompt, Engine, Rule, Library, Router, Handler, or Result Clarification flow must run:

```bash
npm run test:golden-dataset
```

Merge is forbidden unless the Golden Dataset status is PASS.

## Entry

- Executable test: `tests/dogfooding/golden-dataset.test.ts`
- Legacy dogfooding baseline: `tests/dogfooding/result-clarification-dogfooding.test.ts`
- Command:

```bash
npm run test:golden-dataset
```

## Case Count

V1 contains exactly 100 real life scenario cases.

Fewer than 100 cases is invalid.

## Required Coverage

| Category | Count |
| --- | ---: |
| 财富 | 10 |
| 学习 | 10 |
| 职业 | 10 |
| 内容创作 | 10 |
| 健康 | 10 |
| 情感 | 10 |
| 抽象愿望 | 20 |
| Unknown | 20 |

## Case Template

Each case must conform to this shape:

```json
{
  "id": "RC-001",
  "rawInput": "我想赚钱",
  "expectedRouteType": "specific_goal",
  "expectedCandidateSet": "wealth_unclear",
  "expectedResult": "找到可执行副业方向",
  "expectedHandler": "result_retrieval_handler",
  "expectedStep": "result_selecting",
  "forbidden": [
    "找到明确人生方向",
    "连续执行计划30天"
  ]
}
```

## Scoring

Each case is worth 10 points:

| Dimension | Points |
| --- | ---: |
| Route | 2 |
| Candidate | 2 |
| Result | 2 |
| Step | 2 |
| No Regression | 2 |

Total score: 1000.

## Pass Standard

| Score | Status |
| ---: | --- |
| 950-1000 | PASS |
| 900-949 | Warning |
| 0-899 | FAIL |

Merge is forbidden for Warning or FAIL.

## Mandatory Checks

Every case checks:

1. Route is correct.
2. Handler is correct.
3. Candidate set is correct.
4. Result is correct.
5. Step advances.
6. History is complete.
7. Version increases.
8. No repeated question.
9. No wrong life-direction fallback.
10. No LLM/free guessing path.

## Current V1 Baseline

Current executable baseline:

```json
{
  "total": 100,
  "pass": 87,
  "fail": 13,
  "score": 970,
  "status": "PASS",
  "topRegression": [
    "RC-002",
    "RC-012",
    "RC-013",
    "RC-020",
    "RC-021"
  ]
}
```

The V1 baseline is intentionally stricter than the old Dogfooding score and uses the 1000-point Golden Dataset gate.

## Final Rule

For any Result Clarification change, the first question is:

Did Golden Dataset V1 pass?

If not, the change does not enter Closed Beta.
