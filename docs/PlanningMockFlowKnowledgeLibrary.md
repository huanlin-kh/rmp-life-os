# Planning Mock Flow Knowledge Library

Status: Draft for CBP3

## Purpose

This Library is the sole declarative source for the CBP3 product flow from goal input to a Planning-side mock Today link. It defines route questions, legal navigation, progressive generation timing, resume precedence, and limits. It does not execute transitions or side effects.

The user-facing hierarchy remains:

```text
Goal → Stage → Quest → Milestone → Step
目标 → 成长阶段 → 关卡 → 通关目标 → 关键步骤
```

## Canonical routes

The ordered routes are:

1. `goal_input` — “你现在最想完成什么目标？”
2. `goal_understanding` — “我这样理解你的目标，对吗？”
3. `stage_selection` — “你现在最接近哪个成长阶段？”
4. `position_follow_up` — “再确认一个问题，帮助我定位你的起点。”
5. `quest_generation` — “正在为你生成当前唯一关卡。”
6. `current_quest` — “这是你现在要完成的唯一关卡。”
7. `milestones` — “完成这一关，需要达成哪些通关目标？”
8. `steps` — “这个通关目标下一步怎么做？”
9. `today_action` — “把哪个关键步骤加入今日行动？”

Every route has exactly one core question. A page may show status information, but it must not introduce a competing product question.

## Legal forward flow

```text
goal_input
→ goal_understanding
→ stage_selection
→ position_follow_up (only when positioning needs more evidence)
→ quest_generation
→ current_quest
→ milestones
→ steps
→ today_action
```

`stage_selection` may proceed directly to `quest_generation` only after position resolution is confirmed. The UI never skips positioning merely because no follow-up question is visible.

Back navigation is presentation-only. It preserves the aggregate and aggregate version; it never deletes confirmed history or decrements a version.

## Common statuses

Every route uses the same lifecycle vocabulary:

```text
idle | loading | content | empty | failed | retrying | stale
```

Running, failed, empty, and stale generation never count as confirmed business data. Retry creates a new request identity; an earlier response cannot advance the route.

## Progressive generation rules

- Initial generation may create only Goal, Roadmap, and 3–8 Stage skeletons.
- Positioning may ask at most three follow-up questions.
- Position confirmation may request exactly one current Quest. Future Quests are forbidden.
- `quest_generation` remains visible for at least 3000 ms; the Library states the minimum but does not own a clock.
- Entering the confirmed current Quest may create only its Milestones.
- Opening one Milestone may create only that Milestone’s Steps.
- Initial generation must not eagerly create Quest, Milestone, or Step data.
- Milestone generation must not create Steps.
- Step generation must not create Steps for unopened Milestones.

## Resume rules

Resume selects the deepest legal route supported by confirmed facts, in this precedence:

```text
today_action
steps
milestones
current_quest
quest_generation
position_follow_up
stage_selection
goal_understanding
goal_input
```

A running Quest request resumes `quest_generation`; it does not imply a confirmed Quest. Missing prerequisites force resume to the last legal earlier route rather than fabricating success.

## Ownership boundary

This Library contains no Engine, Command/Event implementation, UI layout, fixture business copy, AI/model invocation, clock/sleep, Repository, persistence, network call, or fallback generation. TypeScript Contract and Engine layers consume these rules; Swift observes equivalent outcomes through shared fixtures.

