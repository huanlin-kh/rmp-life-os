# Growth Path Strategist AI Design

## Goal

Replace the generic Growth Path Compressor output with a goal-specific strategic path that tells the user what meaningful state changes must happen between the current idea and the chosen goal.

The first release keeps the existing single-screen confirmation UI and the existing `SummaryGrowthPath` JSON shape. It changes the AI role, model routing, quality contract, and validation only.

## Root Cause

The existing data flow is correct:

```text
Goal Decomposer
→ GrowthPathCompressorAIService
→ SummaryGrowthPathParser
→ ExpeditionBlueprintStore
→ StarterGuideGrowthPathConfirmationView
```

The poor output comes from the old contract:

- it orders the model to preserve only abstract growth meaning;
- titles are limited to four Han characters;
- descriptions are limited to 18 characters;
- concrete outcomes are discouraged;
- the service shares the Blueprint model route and may silently fall back to a weaker provider.

Those constraints make phrases such as `明确边界`, `产出成果`, and `验收稳定` legal even though they contain almost no goal-specific information.

## Product Meaning

The new component is `Growth Path Strategist AI`, not a task generator and not a generic compressor.

It receives the selected goal plus the complete Goal Decomposer result. It may merge, reorder, or reinterpret the supplied capability and milestone trees, but it may not invent a different goal. Its output is still a short roadmap, but every node must describe a meaningful and observable state transition.

For the goal `有一笔副业收入`, acceptable output is conceptually:

```text
锁定变现方向 — 说清能为谁解决什么问题
验证真实需求 — 确认潜在客户愿意为结果付费
形成可售方案 — 明确交付内容与成功标准
跑通首单闭环 — 完成获客成交交付并收到收入
```

## Model Routing

Add a dedicated `growthPath` AI use case.

- Default model: `claude-opus-4-8`, confirmed available from the configured relay model catalog on 2026-07-13.
- Environment override: `OPENAI_GROWTH_PATH_MODEL`.
- Provider: premium OpenAI-compatible relay only.
- Missing premium relay credentials: fail with the existing missing-key error.
- Never silently fall back to DeepSeek for this use case.

The request remains a single call so the existing route-generation latency budget is not doubled. The prompt requires an internal planning and self-review pass before emitting JSON.

## Output Contract

The JSON remains backward-compatible:

```json
{
  "summaryPath": [
    {
      "title": "",
      "description": ""
    }
  ]
}
```

Validation rules:

- 3 to 5 ordered nodes;
- title: 4 to 8 Han characters;
- description: 8 to 24 characters;
- titles are unique;
- each node expresses one observable state change;
- the final node must directly express the chosen goal's end condition;
- no invented amounts, durations, percentages, rewards, or dependencies;
- no implementation tools or technology names unless they are part of the user's goal;
- reject known empty phrases, including `明确边界`, `产出成果`, `验收稳定`, `持续优化`, `稳步推进`, `达成目标`, `建立能力`, and `验证成果`;
- reject descriptions that are only generic restatements such as `清晰定义目标范围` or `确认结果并关闭问题`.

## Prompt Reasoning Process

The model must reason privately through these checks before output:

1. Identify the exact end-state promised by the user's goal.
2. Extract the goal-specific actors, objects, constraints, and evidence from the decomposition.
3. Find the smallest causal sequence of state changes that makes the end-state possible.
4. Merge work items that produce the same state change.
5. Rewrite every stage using domain-specific nouns and an observable outcome.
6. Remove any node that could be pasted unchanged into an unrelated goal.
7. Verify that the final node closes the original goal and that no two nodes overlap.

Only JSON is returned; private reasoning is never exposed.

## Retry and Failure

The existing maximum of two attempts remains. The second attempt includes a concise correction instruction derived from the first validation failure. If both outputs fail the strategic-path contract, route publication fails visibly instead of publishing generic content.

## UI

No layout expansion is required. The confirmation view continues to render `node.title` and `node.description` in the existing compact single-screen card. Longer limits are supported by the existing one-line scaling and the path remains limited to five nodes.

## Testing

Tests must prove:

- the dedicated use case selects `claude-opus-4-8` and cannot choose DeepSeek;
- the screenshot's generic path is rejected;
- a goal-specific side-income path is accepted;
- overly short descriptions and overly generic titles are rejected;
- Prompt contains the internal causal-planning and replaceability checks;
- existing persistence, route gate, confirmation UI, and iOS Debug build remain green.

## Out of Scope

- The stage-selection popup requested immediately before this change remains paused.
- Position Engine, Position Knowledge Library, and Position Contract are not modified.
- The confirmation screen is not redesigned.
- No second AI critic call is introduced.
