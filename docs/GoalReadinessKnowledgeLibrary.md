# Goal Readiness Knowledge Library

Status: FROZEN FOR CLOSED BETA

## Purpose

Goal Readiness 判断用户目标是否已经具备生成正式成长路径的最低信息。它不生成阶段、不生成任务、不保存状态，也不允许用模型推断补齐用户没有表达的事实。

## Required Dimensions

按信息增益优先级固定为：

1. `intendedOutcome`：用户最终想获得的具体能力或成果。
2. `applicationContext`：成果将用于什么现实情境、对象或范围。
3. `successEvidence`：什么可观察事实能够证明目标达成。

`deadline` 与可投入资源属于约束，不得代替上述三个就绪维度。

## Readiness Rules

- 三个必需维度全部具有用户明确表达的有效值时，状态为 `readyForArchitecture`。
- 任一必需维度缺失时，状态为 `needsClarification`，并只返回优先级最高的一个缺口。
- 已提问 5 次仍存在必需缺口时，状态为 `clarificationLimitReached`。
- 模型推断只能作为问题生成参考，不能写入就绪字段。
- 原始目标发生变化后，旧档案、旧问题和旧路径均失效。

## Patch Permission

允许影响就绪判断的来源：

- `explicitGoal`：从用户原始文本中忠实提取的事实。
- `userAnswer`：用户选择选项或自定义回答后确认的事实。

禁止影响就绪判断的来源：

- `modelInference`：模型猜测、常识补全或推荐内容。

## Question Rules

- 每次只询问一个维度。
- 提供 3～5 个互不重复的选项。
- 每个选项必须携带同一目标维度的结构化 Patch。
- 必须允许用户自定义填写。
- 已解决维度不得重复询问。
- 问题不能要求用户学习产品术语。

## Validation Fixtures

- `学会编程`：缺少具体成果、应用情境和成功证据，必须澄清。
- `学会编程并独立发布一个记账 App`：仍需确认成功证据，不能仅凭“发布”推断所有验收条件。
- `减重 10 公斤并维持三个月`：成果、情境和证据均明确，可进入架构生成。
- 连续五轮仍无成功证据：停止生成并要求重写目标。

## Frozen Boundary

- 模型前后附加说明时，可以提取其中 JSON；提取后仍必须通过完全相同的字段、来源与语义校验。
- 事实提取、问题生成、路径生成和路径审查均不得直接写 Store。
- 任何正式路径失败都必须显示重试或继续澄清，不允许用本地通用阶段伪装成功。
- 以上边界如需变化，必须先更新 Knowledge、Contract、失败测试与架构审查。
