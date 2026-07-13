# Result Clarification Single Entry Audit Report

Audit date: 2026-06-27

Scope: SwiftUI, Native Chat, ConversationState, Input Router, Result Clarification, Result Confirm, Unknown Fallback, Intent Engine, Goal Switch, Free Text, LLM Fallback, Result Retrieval, ConversationLifecycle, RCO.

## Final Verdict

```json
{
  "singleEntry": "FAIL",
  "legacyEntryCount": 7,
  "multipleHandlerCount": 2,
  "directEngineCallCount": 4,
  "conversationStateDirectMutation": 6,
  "uiBypass": 1,
  "overall": "RED"
}
```

Answer: **No. Result Clarification is not currently guaranteed to have only one entry.**

RCO itself has a single switch-based router and returns one `handlerCalled` per call, but the whole project still exposes and uses legacy/non-RCO paths.

## Required Entry Checklist

| Entry / Engine | Expected path | Actual path | Result |
| --- | --- | --- | --- |
| UI `sendMessage` | SwiftUI -> RCO -> InputRouter -> one handler -> CSE/apply -> response | `TerritoryPlanningAIChatPage.sendMessage()` first calls `immediateRCOGate()`, but if it returns nil it calls `dispatchLocalTurn()` -> `fiveLayerTurn()` -> legacy local/AI pipeline | FAIL |
| ResultRetrieval | Only RCO may call it for Result Clarification | RCO calls it at `result-clarification-orchestrator.ts:412`, but `runKernelPipeline()` also calls it directly at `pipeline.ts:159` and `pipeline.ts:220` | FAIL |
| UnknownFallback | Only RCO may call it | Production TS core calls it only inside RCO at `result-clarification-orchestrator.ts:439`; tests call it directly | PASS for runtime, FAIL under literal whole-repo rule |
| Intent | Only RCO may call it for Result Clarification | RCO calls it at `result-clarification-orchestrator.ts:410`, but `runKernelPipeline()` directly calls it at `pipeline.ts:152` | FAIL |
| Goal Switch | Only RCO may route it | TS RCO routes goal switch via `routeInput()` and `goalSwitchHandler()`, but legacy `handleUserInputForGoalSwitch()` still exists in `src/core/conversation-state/state.ts:367` and `lib/rmp-conversation-state/conversation-state.ts:181`; tests still call it directly | FAIL |
| Free Text | Only RCO may consume it | RCO has `freeTextHandler()` at `result-clarification-orchestrator.ts:300`, but legacy kernel still has `consumeFreeTextAnswer()` directly mutating state at `pipeline.ts:609` | FAIL |
| Result Confirm | Only RCO may call/route it | RCO uses `optionChoiceHandler()` to enter `result_confirming`, but `runKernelPipeline()` uses local `runResultConfirmEngine()` directly at `pipeline.ts:164` and defines it at `pipeline.ts:344` | FAIL |
| LLM Fallback | Must not bypass RCO | Swift `clarificationTurn()` can call `ResultClarificationAICallPipeline.orchestratedTurn()` at `ResultClarificationAIService.swift:648`; pipeline can call remote JSON at `ResultClarificationAICallPipeline.swift:141` and `:164` | FAIL |

## Real Call Chains Found

### Chain A: TS RCO path

```text
runResultClarificationPipeline()
  -> createGoal(createConversationState())
  -> runResultClarificationOrchestrator()
  -> routeInput()
  -> one switch branch:
       optionChoiceHandler | freeTextHandler | goalSwitchHandler |
       fixedCandidateHandler | resultRetrievalHandler
  -> applyResultClarificationOrchestratorResult()
  -> ConversationState response
```

Status: **PASS inside RCO**. `runResultClarificationOrchestrator()` uses one `switch` and `success()/failure()` records a single `handlerCalled`.

### Chain B: TS legacy kernel path

```text
app/page.tsx
  -> runKernelPipeline()
  -> runIntentEngine()
  -> transitionStep()
  -> runResultRetrievalEngine()
  -> runResultConfirmEngine()
  -> confirmActiveResult()
  -> verification/stage/position/blueprint/action engines
```

Status: **FAIL**. This is a second production call chain that bypasses `runResultClarificationOrchestrator()`.

Files:
- `app/page.tsx:5`
- `src/core/kernel/pipeline.ts:148`
- `src/core/kernel/pipeline.ts:152`
- `src/core/kernel/pipeline.ts:159`
- `src/core/kernel/pipeline.ts:164`

### Chain C: rmp-core public API path

```text
rmp-core/app/api.ts or rmp-core/engine/pipeline.ts
  -> runKernelPipeline()
  -> direct Intent/Retrieval/Confirm path
```

Status: **FAIL**.

Files:
- `rmp-core/app/api.ts:3`
- `rmp-core/engine/pipeline.ts:3`

### Chain D: Swift UI Native Chat path

```text
TerritoryPlanningAIChatPage.sendMessage()
  -> ResultClarificationAIService.immediateRCOGate()
  -> if nil: dispatchLocalTurn()
  -> ResultClarificationAIService.fiveLayerTurn()
  -> nativeRCOGate()
  -> if nil: ResultClarificationAICallPipeline.localOrchestratedTurn()
  -> ResultClarificationFiveLayerOrchestrator.turn()
```

Status: **FAIL**. The UI does not force every user input through one RCO. Native RCO is a partial gate, not the only entry.

Files:
- `mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift:654`
- `mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift:676`
- `mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift:720`
- `mylifeos/mylifeos/Models/ResultClarificationAIService.swift:340`
- `mylifeos/mylifeos/Models/ResultClarificationAIService.swift:356`
- `mylifeos/mylifeos/Models/ResultClarificationAICallPipeline.swift:104`
- `mylifeos/mylifeos/Models/ResultClarificationAICallPipeline.swift:112`

### Chain E: Swift async LLM-capable path

```text
ResultClarificationAIService.clarificationTurn()
  -> nativeRCOGate()
  -> if nil: ResultClarificationAICallPipeline.orchestratedTurn()
  -> ResultClarificationFiveLayerOrchestrator.turn()
  -> optional remoteJSON() LLM calls
```

Status: **FAIL**.

Files:
- `mylifeos/mylifeos/Models/ResultClarificationAIService.swift:614`
- `mylifeos/mylifeos/Models/ResultClarificationAIService.swift:639`
- `mylifeos/mylifeos/Models/ResultClarificationAIService.swift:648`
- `mylifeos/mylifeos/Models/ResultClarificationAICallPipeline.swift:50`
- `mylifeos/mylifeos/Models/ResultClarificationAICallPipeline.swift:141`
- `mylifeos/mylifeos/Models/ResultClarificationAICallPipeline.swift:164`
- `mylifeos/mylifeos/Models/ResultClarificationAICallPipeline.swift:278`

## Direct Engine Calls Without RCO

Production runtime direct calls outside RCO:

| File | Line | Function | Reason | Suggested fix |
| --- | ---: | --- | --- | --- |
| `src/core/kernel/pipeline.ts` | 152 | `runKernelPipeline` | Calls `runIntentEngine()` directly for `rawInput` | Route Result Clarification input through `runResultClarificationOrchestrator()` first |
| `src/core/kernel/pipeline.ts` | 159 | `runKernelPipeline` | Calls `runResultRetrievalEngine()` directly | Move candidate retrieval behind RCO or make kernel consume RCO result only |
| `src/core/kernel/pipeline.ts` | 164 | `runKernelPipeline` | Calls local `runResultConfirmEngine()` directly | Replace with RCO option/result confirm route |
| `src/core/kernel/pipeline.ts` | 220 | `runResultRetrievalTurn` | Calls `runResultRetrievalEngine()` directly | Delete/retire legacy turn or delegate to RCO |

Allowed RCO internal calls:
- `src/core/result-clarification-orchestrator/result-clarification-orchestrator.ts:410` calls Intent inside `resultRetrievalHandler()`.
- `src/core/result-clarification-orchestrator/result-clarification-orchestrator.ts:412` calls ResultRetrieval inside `resultRetrievalHandler()`.
- `src/core/result-clarification-orchestrator/result-clarification-orchestrator.ts:439` calls UnknownFallback inside `unknownFallbackCandidateSet()`.

Whole-repo literal search found 98 direct matches across production, tests, scripts, and engine unit tests. Many are test-only, but they mean the literal rule "任何地方直接调用 Engine 没经过 RCO" is not satisfied.

## ConversationState Direct Mutation

RCO handlers in `result-clarification-orchestrator.ts` return patches and do not mutate `ConversationState` directly. However, non-RCO/legacy paths still merge or mutate state directly.

| File | Line | Function | Result | Reason | Suggested fix |
| --- | ---: | --- | --- | --- | --- |
| `src/core/kernel/pipeline.ts` | 373 | `markFixedCandidateQuestionAsked` | FAIL | Builds a new `ConversationState` directly and writes `status/currentStep/goals/activeCandidateSet/history` | Route through CSE/RCO apply layer |
| `src/core/kernel/pipeline.ts` | 453 | `consumeOptionChoice` | FAIL | Consumes candidate and writes result/currentStep directly | Replace with RCO `optionChoiceHandler()` |
| `src/core/kernel/pipeline.ts` | 564 | `consumeCandidateSetOnly` | FAIL | Writes active candidate set and goal fields directly | Replace with CSE merge function |
| `src/core/kernel/pipeline.ts` | 609 | `consumeFreeTextAnswer` | FAIL | Writes free text result/currentStep directly | Replace with RCO `freeTextHandler()` |
| `src/core/result-clarification-orchestrator/result-clarification-orchestrator.ts` | 80 | `applyResultClarificationOrchestratorResult` | REVIEW | This is the RCO apply layer and may be intended as CSE-equivalent, but it is not named/isolated as `ConversationStateEngine` | Extract/rename to CSE merge boundary or document it as the only merge authority |
| `mylifeos/mylifeos/Models/ResultClarificationSessionFacade.swift` | 69 | `apply(_:)` | FAIL/RISK | Facade stores and assigns `state = transition.state` outside the TS RCO | Either wire facade through Native RCO/CSE or mark retired/test-only |

## Multiple Handler / Multiple Processor Risk

| File | Line | Issue | Result | Suggested fix |
| --- | ---: | --- | --- | --- |
| `mylifeos/mylifeos/Models/ResultClarificationAICallPipeline.swift` | 59 and 176 | Same `userMessage` can be processed by `ResultClarificationFiveLayerOrchestrator.turn()` as `localOutcome`, then re-run as `reGated` after remote decision says outcome-ready | FAIL | Keep exactly one authoritative route result; remote enrichment should decorate, not re-route |
| `mylifeos/mylifeos/Models/ResultClarificationAICallPipeline.swift` | 59 and 227 | Same `userMessage` can be processed by local baseline and again by re-gating after remote navigation | FAIL | Make RCO/router produce a single consumed handler before any enrichment |

TS RCO itself passed this specific check: `blockedHandlers()` records all handlers except the one selected, and each `success()/failure()` has exactly one `handlerCalled`.

## Legacy / Alternative Entry Points

| Entry | File | Line | Status | Reason |
| --- | --- | ---: | --- | --- |
| `runKernelPipeline()` | `src/core/kernel/pipeline.ts` | 148 | FAIL | Direct Intent/Retrieval/Confirm chain |
| Next page boot path | `app/page.tsx` | 5 | FAIL | Calls `runKernelPipeline()` during render |
| `runRMP()` API | `rmp-core/app/api.ts` | 3 | FAIL | Public wrapper over `runKernelPipeline()` |
| `runRMPPipeline()` | `rmp-core/engine/pipeline.ts` | 3 | FAIL | Public wrapper over `runKernelPipeline()` |
| Swift `sendMessage()` | `mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift` | 654 | FAIL | RCO is only an early gate; fallback path bypasses it |
| Swift `fiveLayerTurn()` | `mylifeos/mylifeos/Models/ResultClarificationAIService.swift` | 340 | FAIL | Calls native gate, then legacy local orchestrated turn |
| Swift `ResultClarificationSessionFacade` | `mylifeos/mylifeos/Models/ResultClarificationSessionFacade.swift` | 18 | FAIL/RISK | Public facade can submit/select/confirm without RCO; no production call found |

## Global Search Coverage

Required terms searched:

```text
handleSend
sendMessage
processUserInput
handleUserInput
chatPipeline
ResultRetrieval
UnknownFallback
IntentEngine
ResultConfirm
GoalSwitch
FreeText
LLM
runResultClarificationOrchestrator
ResultClarificationOrchestrator
ConversationStateEngine
```

Additional targeted searches:

```text
runIntentEngine(
runResultRetrievalEngine(
runUnknownFallbackLayer(
runResultConfirmEngine(
handleUserInputForGoalSwitch(
ResultClarificationAIService.fiveLayerTurn(
ResultClarificationAICallPipeline
ResultClarificationSessionFacade
URLSession / chatCompletionsURL / remoteJSON
```

## Fix Recommendations

1. Make the Result Clarification entry contract explicit: `UI/NativeChat/InputRouter/Kernel` should expose one public `submitResultClarificationInput()` or equivalent.
2. Retire or quarantine `runKernelPipeline()` for Result Clarification input. It may continue only after the result is confirmed and handed off to verification/stage/position.
3. Make Swift `sendMessage()` call a single Native RCO facade. Remove the `immediateRCOGate()` + `fiveLayerTurn()` split.
4. Move all Result Clarification state merges into one CSE boundary. RCO handlers should return patches only.
5. Convert `ResultClarificationAICallPipeline` remote enrichment so it cannot re-run the same user input through a second router/handler.
6. Mark test-only direct engine calls as unit-test exceptions, or update the audit rule to distinguish unit tests from production runtime.

