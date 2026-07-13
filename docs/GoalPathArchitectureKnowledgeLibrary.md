# Goal Path Architecture Knowledge Library

Status: READY

## Purpose

Goal Path Architect 先判断目标的拓扑结构，再生成 3～8 个关键状态阶段。它产出路径骨架，不产出每日计划、任务、关卡或奖励。

## Path structures

- `linear`：前后依赖明确的线性路径。
- `parallel`：至少两条轨道同时推进。
- `iterative`：执行、反馈、调整、再执行的循环。
- `exploratory`：生成候选、小步试验、收集反馈、逐步收敛。
- `maintenance`：建立、稳定、维持与复发处理。
- `hybrid`：确实包含两种以上结构，单一结构无法表达。

## Stage rules

- 数量 3～8，不凑数、不遗漏决定性阶段。
- 每个阶段是可理解的成长或成果状态，粒度相对一致。
- `entryEvidence` 说明通常在什么证据出现时进入该阶段。
- `completionEvidence` 说明哪些现实证据意味着阶段完成。
- 禁止「基本完成」、「差不多」、「有一定进展」、「已经比较成熟」。

## Graph rules

- `dependsOn` 只表达硬依赖，必须引用真实阶段且不得成环。
- 循环通过 `loopRules` 表达，不得伪造成依赖环。
- `parallel` 必须有至少两条非空 `tracks`。
- `iterative` 和 `maintenance` 必须启用有效循环规则。

## Frontend summary

- `summaryPath` 只用于首次展示，包含 3～6 个节点。
- 标题 2～6 个汉字，说明 4～18 个字符。
- 必须保留方向感，不显示技术细节或具体任务。
- 每个摘要节点必须回指至少一个完整阶段。

## Information gaps

当目标信息不足时，允许输出低置信骨架，但必须同时输出 `warnings` 和可用的 `positioningSeeds`。不得编造用户当前资源、进度和成功标准。
