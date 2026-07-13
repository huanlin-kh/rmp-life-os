# Conversation Flow Audit

Module: Conversation Flow Audit

Status: GREEN

Scope: Closed Beta Preparation audit for the real conversation UI chain. This is not a Core-only test. The e2e audit exercises the page-level `sendMessage()` entry, persists the returned `ConversationState`, and feeds that exact state into the next request.

## Required Flow Graph

```text
UI
↓
sendMessage()
↓
ConversationService
↓
RCO
↓
Input Router
↓
Unique Handler
↓
Patch
↓
CSE
↓
Response
↓
Next Request
```

Only one flow is allowed. A second flow fails the audit.

## Coverage

- Test 1: `我想赚钱` enters `sendMessage()` and reaches RCO, Input Router, result retrieval handler, Patch, CSE, Response.
- Test 2: selecting `A` is consumed by `option_choice_handler`; Intent, UnknownFallback, and Result Retrieval are blocked.
- Test 3: selecting `E` then free text is consumed by `free_text_handler`; UnknownFallback is blocked.
- Test 4: every Response increments `ConversationState.version`; the next Request uses the latest returned state.
- Test 5: `买别墅` candidate `A` binds to `买到一套目标房产`, not side income.
- Test 6: `成功` candidate `A` resolves through the abstract candidate set, not life direction fallback.
- Test 7: free text completion does not repeat `请直接用一句话描述`.
- Test 8: Goal Switch closes the old goal and runs the new goal in the same session.
- Test 9: every Request increases `ConversationState.version` and appends History.
- Test 10: completed Result continues through Verification, Stage, Position, Blueprint, and Action.

## Automatic Statistics

```json
{
  "Bypass": 0,
  "Legacy": 0,
  "Direct Engine Call": 0,
  "Multiple Handler": 0,
  "ConversationState Lost": 0,
  "Old State Request": 0
}
```

## Output

```json
{"module":"Conversation Flow Audit","status":"GREEN","flow":"PASS","state":"PASS","legacy":0,"bypass":0,"multipleHandler":0,"lostState":0,"oldRequest":0,"nextStep":"Known Bug Regression"}
```

```json
{
  "module": "Conversation Flow Audit",
  "status": "GREEN",
  "flow": "PASS",
  "state": "PASS",
  "legacy": 0,
  "bypass": 0,
  "multipleHandler": 0,
  "lostState": 0,
  "oldRequest": 0,
  "nextStep": "Known Bug Regression"
}
```

## Failure Report Rule

If this audit fails, report:

- File.
- Function.
- Calling chain.
- Failed statistic.
- Suggested fix.

Architecture rule: SwiftUI, Web, and Android surfaces must not handle Conversation directly. All user conversation input must enter through RCO and return a persisted `ConversationState` before the next request.
