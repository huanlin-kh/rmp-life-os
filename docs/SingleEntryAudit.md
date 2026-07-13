# Single Entry Audit

Status: RED

Module: Single Entry Audit

Entry: `ResultClarificationOrchestrator`

## Scope

This audit guards Result Clarification user input.

Every user input must enter:

```text
userInput
-> Input Router
-> ResultClarificationOrchestrator
-> one handler
-> Patch
-> ConversationState merge
-> Transition
```

No other user-input entry is allowed.

## Audit Objects

- `handleUserInput`
- `processMessage`
- `sendMessage`
- `chatPipeline`
- `resultClarification`
- `unknownFallback`
- `intentEngine`
- `resultRetrieval`
- `resultConfirm`
- `freeTextHandler`
- `goalSwitch`
- `InputRouter`
- `ResultClarificationOrchestrator`
- `ConversationStateEngine`

## Rules

1. Result Clarification user input must call `runResultClarificationOrchestrator()`.
2. User input must not directly call Intent Engine.
3. User input must not directly call UnknownFallback.
4. User input must not directly call Result Retrieval.
5. User input must not directly call Result Confirm.
6. User input must not directly call Goal Switch.
7. Legacy Chat Pipeline is forbidden.
8. Input Router is the only route selector.
9. One user input may call only one handler.
10. Handlers must not call other handlers.
11. Handlers must return Patch only.
12. ConversationState may be merged only by CSE/RCO apply layer.
13. SwiftUI message send must call Native RCO only.

## Current Findings

```json
{
  "module": "Single Entry Audit",
  "status": "RED",
  "issues": [
    {
      "file": "src/core/kernel/pipeline.ts",
      "type": "Legacy Entry / Direct Engine Call",
      "fix": "Remove or quarantine runKernelPipeline rawInput path; Result Clarification rawInput must enter runResultClarificationOrchestrator()."
    },
    {
      "file": "src/core/result-clarification-orchestrator/result-clarification-orchestrator.ts",
      "type": "Multiple Handler",
      "fix": "Make each handler return Patch directly; do not have one handler call another handler fallback path."
    },
    {
      "file": "mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift",
      "type": "Legacy Entry / AI Prompt Entry",
      "fix": "Replace fiveLayerTurn / AI fallback send path with a Native RCO bridge call."
    },
    {
      "file": "mylifeos/mylifeos/Models/ResultClarificationAIService.swift",
      "type": "Legacy Entry / AI Prompt Entry",
      "fix": "Remove AI call pipeline fallback from Result Clarification userInput handling."
    },
    {
      "file": "mylifeos/mylifeos/Models/ResultClarificationAICallPipeline.swift",
      "type": "Legacy Entry",
      "fix": "Do not allow AICallPipeline to consume Result Clarification userInput."
    },
    {
      "file": "mylifeos/mylifeos/Models/ResultClarificationFiveLayerOrchestrator.swift",
      "type": "Legacy Entry",
      "fix": "Collapse five-layer Result Clarification routing into Native RCO."
    }
  ]
}
```

## Test Gate

The executable guard is:

```bash
npx vitest run tests/kernel/single-entry-audit.test.ts
```

Expected final GREEN output after remediation:

```json
{
  "module": "Single Entry Audit",
  "status": "GREEN",
  "entry": "ResultClarificationOrchestrator",
  "legacyPipelines": 0,
  "directEngineCalls": 0,
  "multipleHandlers": 0,
  "nextStep": "Input Router Audit"
}
```
