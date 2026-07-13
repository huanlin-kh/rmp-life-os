# Architecture.md

## 1. 文件定位

Architecture.md 是 RMP Kernel 的总架构说明。

它规定：

* RMP 的整体分层
* Conversation State Engine 的核心地位
* 各业务 Engine 的边界
* 数据流方向
* 禁止跨模块调用
* 旧 Engine 的迁移原则

本文件不是业务逻辑说明，不定义具体候选库，不写 Prompt。

## 2. 核心结论

RMP 不是普通 AI Chat。

RMP 是一个状态机驱动的行动系统。

核心架构：

Conversation State Engine
↓
Intent Engine
↓
Result Retrieval Engine
↓
Result Confirm Engine
↓
Verification Engine
↓
Stage Retrieval Engine
↓
Position Evaluation Engine
↓
Blueprint Retrieval Engine
↓
Action Retrieval Engine
↓
Feedback Engine

其中：

Conversation State Engine 是 Kernel。

其他 Engine 只是计算器。

## 3. Single Source of Truth

整个系统只有一个状态真相：

ConversationState

禁止任何业务 Engine 自己保存状态。

允许：

Engine 读取 ConversationState
Engine 返回 Patch
Conversation State Engine 合并 Patch

禁止：

Intent Engine 保存 domain
Result Engine 保存 result
Verification Engine 保存 verificationGoal
Blueprint Retrieval Engine 保存 blueprint
Action Retrieval Engine 保存 action

## 4. Engine 职责边界

### 4.1 Conversation State Engine

负责：

* Session
* Goal 生命周期
* Goal Identity
* Goal Switch
* Step Transition
* Version
* History
* Patch 合并
* Error Recovery
* Rollback

禁止：

* 理解用户语义
* 生成候选
* 生成验证目标
* 生成蓝图
* 生成行动任务

### 4.2 Intent Engine

负责：

用户输入 → domain

只输出：

{ domain }

禁止输出 result、verificationGoal、stages、blueprint。

### 4.3 Result Retrieval Engine

负责：

domain → resultCandidates

只从固定 Result Library 检索。

禁止自由生成候选。

### 4.4 Result Confirm Engine

负责：

用户选择 → result

禁止拼接旧 result。

新 result 必须覆盖旧 result。

### 4.5 Verification Engine

负责：

result → verificationGoal

禁止修改 result。

### 4.6 Stage Retrieval Engine

负责：

verificationGoal / resultCandidateId / verificationTemplateId → stages

禁止判断当前位置。

### 4.7 Position Evaluation Engine

负责：

stages + evidence → currentPosition

禁止生成 stages。

### 4.8 Blueprint Retrieval Engine

负责：

currentPosition → blueprint

禁止生成 action。

### 4.9 Action Retrieval Engine

负责：

blueprint.keySteps → currentAction

禁止修改 blueprint。

### 4.10 Feedback Engine

负责：

action result → feedback

禁止修改 step。

## 5. 数据流规则

主流程：

userInput
→ Conversation State Engine
→ Intent Engine
→ patch(domain)
→ CSE merge
→ transition(result_selecting)
→ Result Retrieval Engine
→ patch(resultCandidates)
→ CSE merge
→ waiting_user
→ Result Confirm Engine
→ patch(result)
→ CSE merge
→ transition(result_confirming)
→ user confirm
→ CSE status confirmed
→ transition(verification)
→ Verification Engine
→ patch(verificationGoal)
→ CSE merge
→ transition(stage_generation)

所有流转必须由 CSE 控制。

## 6. 禁止跨模块调用

禁止：

Intent Engine 调 Result Engine
Result Engine 调 Verification Engine
Verification Engine 调 Stage Retrieval Engine
Blueprint Retrieval Engine 调 Action Retrieval Engine

正确方式：

CSE 调 Intent
CSE 收 Patch
CSE 合并
CSE 判断是否进入下一步
CSE 再调下一个 Engine

## 7. Patch 合并规则

所有 Engine 只能返回 Patch。

所有 Patch 必须先通过：

validateEnginePatch(engine, patch)

通过后由 CSE 合并到 activeGoal。

非法 Patch：

* 不合并
* status = error 或 blocked
* lastError 写入
* history 写入
* 可 rollback

## 8. Step Transition 规则

所有 Step 转移必须经过：

transitionStep(state, nextStep, reason)

禁止任何 Engine 修改 currentStep。

非法跳转必须 blocked。

## 9. Goal Switch 规则

Goal Switch 属于 CSE，不属于业务 Engine。

规则：

* same_goal：继续当前 goal
* goal_update：更新 activeGoal
* new_goal：进入 switchPending
* switch_to_new：旧 goal abandoned，新 goal active
* create_new：旧 goal paused，新 goal active
* continue_old：取消 switchPending

禁止 switchPending 无限循环。

## 10. 旧 Engine 迁移策略

如果项目已经存在旧 Engine：

不要删除。
不要继续扩展。
标记为 legacy。
不要直接接入新 Kernel。

迁移顺序：

Intent Engine
→ Result Retrieval Engine
→ Result Confirm Engine
→ Verification Engine
→ Stage Retrieval Engine
→ Position Evaluation Engine
→ Blueprint Retrieval Engine
→ Action Retrieval Engine

每迁移一个 Engine，必须：

* 遵守 EngineContract
* 返回固定 Patch
* 不保存状态
* 不修改 currentStep
* 通过 AcceptanceTest

## 11. 开发顺序

必须按顺序开发：

1. ConversationState
2. StateTransition
3. EngineContract
4. AcceptanceTest
5. Conversation State Engine implementation
6. Intent Engine
7. Result Retrieval Engine
8. Result Confirm Engine
9. Verification Engine
10. Stage Retrieval Engine
11. Position Evaluation Engine
12. Blueprint Retrieval Engine
13. Action Retrieval Engine
14. Feedback Engine

禁止越级开发。

## 12. Kernel 验收标准

Kernel 完成必须满足：

* ConversationState 类型完整
* StateTransition 合法
* EngineContract 权限完整
* AcceptanceTest 100% 通过
* Goal 不污染
* Step 不乱跳
* Patch 不越权
* switchPending 不死循环
* result 不拼接
* history 可追踪
* version 可追踪

## 13. 最终原则

RMP 的核心不是一个聪明 AI。

RMP 的核心是：

稳定 Kernel
+
可控 Engine
+
单向数据流
+
自动测试

先保证系统不乱，再追求 AI 聪明。
