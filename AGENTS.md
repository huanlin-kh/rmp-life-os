<!-- BEGIN:nextjs-agent-rules -->
# This is NOT the Next.js you know

This version has breaking changes — APIs, conventions, and file structure may all differ from your training data. Read the relevant guide in `node_modules/next/dist/docs/` before writing any code. Heed deprecation notices.
<!-- END:nextjs-agent-rules -->

## RMP Life OS Planning Rules

### Product principle

- 复杂留给后台，简单留给用户。
- 一个页面只回答一个核心问题。

### Planning hierarchy

- Goal → Stage → Quest → Milestone → Step。
- 后台使用 Stage / Quest / Milestone / Step；前台使用成长阶段 / 关卡 / 通关目标 / 关键步骤。
- 禁止引入 Boss、章节、能力树、任务树等竞争命名。

### Generation timing

- 初次规划只生成 Goal、Roadmap 和 Stage 骨架。
- 定位完成后只生成当前唯一 Quest。
- 进入 Quest 后才生成 Milestones。
- 进入单个 Milestone 后才生成 Steps。
- 禁止首次生成全部未来关卡或详细任务。

### Runtime ownership

- SwiftUI 是产品交付端。
- TypeScript RMP Core 是协议、JSON Schema 和状态机权威层。
- Next.js 只用于测试、预览和 Mock，不得成为第二产品入口。
- PlanningCoordinator 是规划链路唯一编排入口。

### Engineering rules

- UI 不得直接依赖模型自由文本、AI Service 或持久化实现。
- 所有 AI 输出必须通过 JSON Schema、业务规则和当前请求指纹校验。
- Prompt 必须版本化；AI Generation 必须记录模型、耗时、原始结果和校验结果。
- AI 生成结果必须保存历史版本，禁止直接覆盖用户已确认数据。
- 状态只能通过合法 Command / Event 转换，不得由 UI 直接赋值。
- Closed Beta 本地优先，SwiftData 通过 Repository 使用；远端同步不得在未确认后端方案前实现。
- 每个变更必须运行适用的类型检查、测试和 iOS Debug Build。
- 不得修改任务范围外模块；不得修改 M1–M6 Frozen 模块，除非通过 Exception Rule。
