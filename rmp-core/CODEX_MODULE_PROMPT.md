# Codex 模块提示词模板

复制以下模板，**每次只实现一个模块**。禁止跨模块理解。

---

## 标准模块提示词模板

```
你现在只实现【{{MODULE_NAME}}】模块。

输入：
{{INPUT_FIELDS}}

输出：
{{OUTPUT_FIELDS}}

禁止：
- 调用其他模块逻辑
- 推测用户目标
- 生成完整流程
- 处理状态机（除非本模块就是 state-machine）
- 做跨领域判断（除非本模块就是 domain-classifier）

只做一件事：
{{SINGLE_RESPONSIBILITY}}

强制规则：
1. 只允许 JSON 输入
2. 必须返回固定 schema（见 schema.input.json / schema.output.json）
3. 信息不足 → 返回 NEED_MORE_INPUT，禁止脑补
4. 必须更新 test_cases.json 并通过 vitest

代码位置：rmp-core/{{MODULE_DIR}}/
测试：npm run test:rmp-core
```

---

## Phase 1 · result-clarification（已实现）

```
你现在只实现【result-clarification】模块。

输入：
- userInput: string（必填）
- candidates?: string[]（A/B/C/D 选择时）
- lockedDomain?: RMPDomain

输出：
- result_confirmed → 20 库之一
- candidate_selection → 4 个标准结果候选

禁止：状态机、蓝图、验证目标、跨模块调用

只做一件事：userInput → 20 标准结果之一 或 候选选择
```

---

## Phase 2 · goal-identity

```
你现在只实现【goal-identity】模块。

输入：rawInput, existingGoalKeys?
输出：normalizedGoal, goalId, isDuplicate

禁止：领域分类、结果选择、状态机
只做一件事：rawInput → normalizedGoal + goalId（去重）
```

---

## Phase 3 · domain-classifier

```
你现在只实现【domain-classifier】模块。

输入：userInput
输出：domain（8 领域之一）

禁止：结果选择、候选生成
只做一件事：仅分类，不推理结果
```

---

## Phase 4 · state-machine

```
你现在只实现【state-machine】模块。

输入：currentStage, event
输出：previousStage, currentStage

禁止：业务推理、候选生成
只做一件事：根据 event 推进 currentStage
```

---

## Phase 5–6 · verification-goal / blueprint-engine / action-engine ✅

已实现本地确定性层。扩展时仍须单模块提示词，禁止一次性改多个模块。

---

## 开发顺序（严格）

1. Result Library + Result Selection ✅
2. Goal Normalizer ✅
3. Domain Classifier ✅
4. State Machine（仅状态）✅
5. Blueprint Engine
6. Action Engine

---

## 隔离规则

❌ result-clarification 直接调用 blueprint  
❌ position 直接改 goal  
✅ 所有模块只通过 RMPState + patch 交互
