# Growth Path AI Contract

Status: CBP4 Step 2

Contract Version: 1.0.0

## 1. Purpose

本 Contract 定义 CBP4 初始增长路径候选的输入、输出、Patch、权限和校验边界。候选不是真相；只有经过 `PlanningCoordinator`、当前请求指纹校验和冻结 Planning Command 生命周期后，候选才可能成为规范状态。

## 2. Single Entry

唯一调用链是：

```text
PlanningCoordinator
→ GrowthPathAIRequest
→ untrusted GrowthPathAIResponse
→ Contract validation
→ GrowthPathAIPatch
→ accept_goal_analysis_candidate Command
```

View、Provider 和 Contract 均无权直接写 Aggregate、发布规范 Event 或推进 Route。

## 3. Input Contract

`GrowthPathAIRequest` 必须携带 `schemaVersion`、`requestId`、`generationId`、Aggregate ID、期望 Aggregate Version、`requestFingerprint`、`knowledgeVersion`、`promptVersion`、输出 schemaVersion，以及用户目标、截止日期和可选上下文。

输入只包含完成 `goal_analysis` 所需的最小证据，不接受 Memory、Positioning、Quest、Milestone、Step 或任意 UI 状态。

## 4. Output Contract

成功输出是内部 `GrowthPathAIResponse`，包含与请求关联的身份字段、唯一责任 `goal_analysis`、冻结 CBP1 `GoalAnalysisCandidate` 和完整生成审计。

它不是 ViewState，也不能被 UI 直接消费。任何额外字段都会被 JSON Schema 拒绝。

## 5. Patch Contract

`GrowthPathAIPatch` 与冻结 CBP1 `goal_analysis` Patch 完全兼容；`allowedPatchKeys` 仅允许：

```text
candidate
generationId
requestFingerprint
```

Patch 不包含 Command ID、Aggregate Version、Event、History、Route、Status、持久化字段、ViewState、Quest、Milestone、Step、Today Action 或 M7 字段。

## 6. Permission Boundary

- `goal_analysis` 是唯一允许的 responsibility；
- 只允许 Goal Understanding、Roadmap Summary 与 3–8 个 Stage Skeleton；
- Summary Path 必须有 3–6 个节点，且每个 Stage 都包含至少一条非空白 entry/completion evidence 与 dependencies；
- 禁止 Positioning、Quest、Milestone、Step、Today Action 与动态重规划输出；
- 禁止 Provider、Engine 或 View 直接写状态；
- 禁止把 API Key、Provider Secret、内部错误或原始响应放入公开 DTO。

## 7. Validation Order

```text
JSON Schema
→ CBP4 exact-field permissions
→ frozen CBP1 GoalAnalysisCandidate business validation
→ requestId / generationId / requestFingerprint correlation
→ knowledgeVersion / promptVersion / schemaVersion correlation
→ originalText input binding
→ legal Planning Command
```

任一步失败都不得生成可提交 Patch；所有 malformed `unknown` 输入 fail closed，且不得抛出未处理异常。

## 8. Audit and Redaction

内部审计记录 knowledgeVersion、promptVersion、输出 schemaVersion、模型标识、Provider Request ID、开始/结束时间、耗时、原始响应和验证结果。

原始响应与 Provider 诊断仅进入受保护的生成历史，不进入 ViewState。用户侧错误只允许稳定错误码、安全消息和是否可重试标记。

## 9. Failure Semantics

Malformed、Invalid、Timeout、Provider Failed 与 Stale 结果均 fail closed。最后确认的 Aggregate 保持有效；Retry 必须创建新的 requestId、generationId 和审计记录。

## 10. Non-goals

本 Contract 不实现 Engine、Provider、Prompt、网络、持久化、SwiftUI、Personal Evolution Runtime、Human Governance Runtime、Second Self 或 M7。
