# RMP Life OS Technical Architecture v1.1 Freeze Record

Status: FROZEN

Date: 2026-07-28

Frozen Document: `docs/RMP-Life-OS-Technical-Architecture-Specification-v1.1.md`

Approved Candidate Baseline: commit `c9e213687`

Architecture Review: `docs/TechnicalArchitectureV1.1Review.md`

User Confirmation: CONFIRMED

Authority: CANONICAL TECHNICAL ARCHITECTURE

Implementation Authority: NONE

## 1. Freeze Decision

RMP Life OS Technical Architecture Specification v1.1 正式冻结为：

> Product Architecture、Personal Evolution Runtime、Kernel Governance 与未来专项工程设计之间的 Canonical Technical Architecture。

它定义 RMP Life OS 如何通过 Product、Application、Kernel、AI、Infrastructure 五层，承载长期个人数据、Kernel 规则、Personal Evolution Runtime、AI 能力、事件治理、本地优先部署与未来扩展。

## 2. Succession Decision

- v1.1 正式继任 `RMP Life OS Technical Architecture Specification v1.0` 的 Technical Architecture Authority；
- v1.0 保留为历史基线，不删除、不覆盖；
- v1.1 继承 v1.0 全部不冲突的五层、Domain、Deployment、AI Gateway、Event Governance、Data Flow、MVP 与 ADR-001 至 ADR-010；
- v1.1 新增并冻结 Personal Evolution Runtime v2.0 的最小技术映射；
- 本次继任不改变 Product Architecture、Kernel Specification、Kernel Detailed Design、PlanningCoordinator、CSE、Dashboard 或 MDS 的权威。

## 3. Frozen Scope

- Modular Monolith + Domain Kernel Architecture；
- Product、Application、Kernel、AI、Infrastructure 五层及依赖方向；
- Domain Architecture 与对象所有权；
- SwiftUI、Application、TypeScript RMP Core、Repository 与 Persistence 边界；
- Local-first、未来 Sync / Cloud / AI Service Deployment Architecture；
- Command、Query、Async Job、Event 与 Projection 边界；
- AI Gateway、Context、Reasoning、Prediction、Verification、Permission 与 Audit 边界；
- Kernel 独立、CSE 唯一提交、Engine 无状态和 Projection 非事实；
- Event Governance、可靠性、恢复、幂等、重放和版本规则；
- Personal Evolution Runtime 跨五层映射；
- Evolution Orchestrator 唯一进化流程编排入口；
- Model Alignment Projection；
- Prediction Error 与 Model Error 分离；
- Prediction Snapshot、Reality Comparison、Model Correction Candidate、Reality Experiment Candidate 四类语义 Contract；
- Self / World Model Correction 的不同最小 Target 路径；
- Prediction–Reality–Correction Data Flow；
- Model Alignment Correction MVP；
- 安全、隐私、长期演进和服务拆分触发条件；
- ADR-001 至 ADR-015；
- 第 66 节 29 项技术架构验收标准。

## 4. Authority Invariants

1. Dashboard 是唯一项目执行入口，MDS 是最高开发流程规则。
2. CSE 是唯一语义提交权威。
3. 每个规范事实只有一个写入权威。
4. Kernel 不依赖 UI、Database、AI Provider 或具体产品模块。
5. UI 只提交 Intent 和消费 ViewState，不直接访问 Kernel、Repository 或 Database。
6. Engine 无状态、不持久化、不互调，只输出 Contract 允许的候选。
7. AI 只能生成 Candidate / Proposal / Recommendation，不能直接修改事实或用户模型。
8. Projection 不成为 Entity、Feedback 副本或 Model Update Target。
9. Evolution Orchestrator 只拥有 Process State，不成为第二状态机或事实权威。
10. PlanningCoordinator 仍是规划链路唯一入口。
11. Prediction Error 不自动等于 Self / World Model Error。
12. World Model Projection 只能由合法规范来源变化后重建。
13. Reality Experiment Candidate 在用户承诺前不是 Action。
14. Identity 和稳定 Self Model 更新保持 L3 用户显式确认。
15. Event Consumer 如需改变事实，只能产生新的合法 Command。
16. Database、API、Provider 与部署选择不得反向定义领域语义。

## 5. Non-frozen and Unauthorized Scope

本次冻结不冻结或授权：

- 数据库表、字段、索引或迁移；
- API 端点、参数、传输协议或 JSON Schema；
- SwiftUI 页面、交互、视觉或文案；
- Prompt、模型、Provider 或 Agent 实现；
- Evolution Orchestrator、Projection、Service、Engine 或 Runtime 代码；
- 自动 Bottleneck、Challenge、Capability、Identity 或健康推断；
- Sync Service、Cloud、微服务或部署变更；
- Earth Online、Eight Islands、Second Self 或 Agent 开发；
- M1–M6 Frozen 模块修改；
- M7 或任何新 Milestone。

## 6. Change Rule

未来修改本冻结架构必须：

- 说明受影响的 Layer、Domain、Authority、Contract、Projection、Data Flow、ADR 与不变量；
- 分析 Product Architecture、Personal Evolution Theory / Runtime、Kernel Specification / Detailed Design 的兼容性；
- 说明对 CSE、Engine、AI、Permission、Privacy、Event、Deployment 与 MVP 的影响；
- 使用 Architecture Exception 记录变更理由和被拒绝替代方案；
- 重新完成 Architecture Review、用户确认与 Freeze Record；
- 通过专项架构回归：

```bash
npx vitest run tests/kernel/technical-architecture-v1.1.acceptance.test.ts
```

- 通过当时 Dashboard 与 MDS 要求的完整 Gate。

## 7. Downstream Gate

Technical Architecture v1.1 现在可以作为未来 Database Design、API Design 与其他专项架构的正式上游依据，但不自动授权这些工作开始。

```text
Milestone Dashboard
→ Allowed Next Step: Closed Beta Preparation
```

因此当前仍不得进入 Database Design、API Design、M7 或 Implementation。任何下一阶段必须由用户明确请求，并首先通过 Dashboard / MDS Gate。
