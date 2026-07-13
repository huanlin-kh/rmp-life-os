# RMP Planning UI Flow

Status: DESIGN APPROVED

## 1. Presentation Rule

Every screen reads `PlanningViewState` and emits `PlanningCommand`. Screens do not read raw AI responses, repositories, SwiftData models, or legacy stores.

Common view states are `idle`, `loading`, `content`, `empty`, `failed`, `retrying`, and `stale`.

## 2. Goal Input

Core question: What result does the user want?

Required content: goal input, completion deadline, optional context, example, validation, and Start Planning action. Submission is disabled until valid, and repeated taps cannot start duplicate requests.

## 3. AI Goal Understanding

Core question: Did the system understand the intended result?

Required content: original goal, normalized goal, observable success definition, compact growth path, material warning, Reinterpret action, and Start Positioning action. The full Stage graph remains hidden.

## 4. Stage Selection

Core question: Which evidence-based description matches the user's current state?

Required content: current Goal, three to eight descriptive single-select options, None of These, and confirmation. Options must describe observable context rather than use labels such as `核心开发` alone.

## 5. Position Follow-up

This screen appears only when the primary selection is insufficient. It contains the selected Stage, one evidence question, three to five evidence options, Back, and Confirm Position. A session may contain no more than three follow-up questions.

## 6. Quest Generation Transition

The page shows that the Goal is understood, the position is confirmed, completed work is skipped, and the current Quest is being generated. It reflects real asynchronous state, has a short minimum display duration, and provides timeout and retry handling.

## 7. Current Quest

Core question: What is the one outcome to challenge now?

Required content: current Stage, Quest title and objective, one-sentence value, completion criteria summary, estimated scope, why this Quest is current, Start Challenge, and Adjust Quest. Future Quests and the full Step list are prohibited.

## 8. Milestones

Core question: What outcomes prove the current Quest is complete?

Required content: Quest title and progress, three to six Milestones, completion evidence, status, open action, declare-complete action, and AI redecompose. Declaring completion starts Evidence validation; it does not complete the Milestone directly.

## 9. Steps

Core question: What concrete work completes the selected Milestone?

Required content: parent Quest and Milestone, ordered Steps, recommended Step, estimated time, completion criterion, reorder, delete, add, regenerate, and Add to Today. User edits are Commands and create history.

## 10. Roadmap Overview

Show the Goal, growth Stages, completed/current/next Stage, and current Quest. Milestones and Steps remain collapsed by default.

## 11. Reusable Components

- GoalCard and GrowthStageTimeline;
- StageSelectionCard and AIGenerationStateView;
- CurrentQuestCard, MilestoneCard, and StepCard;
- CompletionEvidenceBadge, StatusBadge, and ProgressBar;
- PlanningEmptyState and PlanningErrorState;
- RegenerationDialog and AISuggestionBanner.

Components receive display DTOs and callbacks only.

## 12. Navigation and Recovery

- Navigation derives from legal aggregate state, not a manually incremented page counter.
- Back may edit unconfirmed input but cannot silently roll back confirmed state.
- Relaunch resumes the last legal screen.
- Stale AI output leaves the current screen unchanged.
- Every failure state explains whether user data was preserved.

## 13. Mock Acceptance Path

Use `上架 RMP Life OS` with a 180-day deadline:

```text
enter goal
→ confirm normalized goal and summary path
→ choose 正在进行核心开发
→ choose 核心流程已经跑通
→ observe Quest generation
→ open current Quest
→ open one Milestone
→ select 收集20条跨领域失败案例
→ add it to Today Action
```

The entire path runs without a network call in Phase 3.
