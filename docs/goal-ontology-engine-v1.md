# RMP Life OS · Goal Ontology Engine V1

> **你不是分类器。你不是案例匹配器。你不是追问机器人。**
>
> 第一职责：识别用户当前表达属于哪一种**人生目标本体**，再决定进哪个引擎、补哪个缺口。

---

## 1. 架构总览

结果澄清的决策轴从「类型 → 问问题」改为三层：

```text
用户输入
    ↓
① Goal Ontology Engine      这句话本质上是什么表达？
    ↓
② Ontology Engine           愿景解释 / 身份拆解 / 目的澄清 / …
    ↓
③ Information Gap Detector  当前 Goal Schema 还缺什么 slot？
    ↓
④ Question Generator        只补一个缺口（候选来自规则库/NextStepMap）
    ↓
Goal Schema 更新 → Convergence Checker → 停止或继续
```

| 层 | 职责 | 禁止 |
|---|---|---|
| Ontology | 判定 8 种人生表达本体 | 提问、收敛、生成验证目标 |
| Ontology Engine | 初始化合法 slot 集合 | 替用户选含义 |
| Gap Detector | 找最优先缺失 slot | 一次补多个缺口 |
| Question Generator | 针对缺口生成候选 | 由 nodeType 路由 |
| Convergence | schema 齐备才停 | 按轮数强制结束 |

**规则库新角色**：各 Ontology Engine 的**候选生成器**，不再是路由器。

---

## 2. Goal Ontology（8 本体）

| Ontology | 定义 | 示例 | 专属引擎 | 第一缺口 |
|---|---|---|---|---|
| **Vision** | 人生愿景，非目标/结果/计划 | 成功、翻身、逆袭、掌控人生、停止漂泊 | 愿景解释引擎 | definition |
| **Identity** | 想成为某种人/角色 | 成为律师、健身教练、企业家 | 身份拆解引擎 | components |
| **State** | 期望心理状态 | 有底气、不焦虑、更自信 | 状态来源引擎 | definition |
| **Result** | 已有明确完成标准 | 100个付费用户、月入2万、减到60kg | 验证补全引擎 | verification |
| **Method** | 实现目标的手段 | 做自媒体、学英语、考证、健身 | 目的澄清引擎 | purpose |
| **Problem** | 描述问题，非目标 | 失业、迷茫、负债、没方向 | 修复目标引擎 | repairGoal |
| **Relationship** | 改善某段关系 | 和父母关系变好、找到伴侣 | 关系目标引擎 | result |
| **Value** | 价值/意义追求 | 活得真实、忠于自己、有意义 | 价值表达引擎 | definition |

**Direction 不是独立本体**。创业 / 考公 / 移民 是 Vision 或 Identity 解释后 schema 里的 `direction` slot。

---

## 3. Ontology 判定规则（禁止先提问）

判定顺序（越具体越优先）：

```text
1. Result      — 有数量/指标/可验证完成标准
2. Identity    — 「成为/当上/做成」+ 角色，或已知身份目标锚点
3. Relationship — 关系对象（父母/伴侣/婚姻/社交/…）
4. Problem     — 当前异常处境（失业/负债/迷茫/没方向/…）
5. Method      — 手段动词（做/学/练/考/读/写/拍/…）
6. State       — 心理/感受状态词（底气/安全感/焦虑/内耗/…）
7. Value       — 价值/意义词（真实/忠于自己/有意义/帮助别人/…）
8. Vision      — 其余抽象宏观人生词（成功/翻身/逆袭/掌控/尊严/漂泊/…）
```

### 边界约定

| 交界 | 规则 |
|---|---|
| Identity vs Direction | 「成为/当上 X」→ Identity；「考公/创业/移民」无身份词 → Method，direction 为后续 gap |
| State vs Value | 指向内在感受 → State；指向人生原则/意义 → Value |
| Problem vs Vision | 描述当前异常 → Problem；描述期望未来 → Vision |
| Relationship vs Result | 改善/修复/找到 + 关系对象 → Relationship；已有量化标准 → Result |
| Method vs Result | 动作/process → Method；可验证终点 → Result |

---

## 4. Goal Schema

任何目标在系统内部表示为：

```json
{
  "rawInput": "用户原话",
  "ontology": "Vision",
  "domain": null,
  "definition": null,
  "purpose": null,
  "direction": null,
  "target": null,
  "result": null,
  "repairGoal": null,
  "components": null,
  "componentsConfirmed": false,
  "verification": {
    "quantity": null,
    "timeRange": null,
    "scope": null
  },
  "confirmedPath": []
}
```

| Slot | 含义 |
|---|---|
| definition | 抽象词/状态/价值被用户确认后的含义 |
| purpose | 手段背后的目的 |
| direction | 路线/形式（国考/省考、电商/自媒体） |
| target | 身份或终点标签 |
| result | 可描述的结果 |
| repairGoal | 困境转化后的修复目标 |
| components | 身份组成项 |
| verification | 数量、时间、统计口径 |

---

## 5. Information Gap（7 + Recovery）

| Gap | 触发条件 | 禁止 |
|---|---|---|
| definition | Vision/State/Value 且 definition 空 | 时间、数量、验证目标 |
| purpose | Method 且 purpose 空 | 执行方案、内容定位 |
| direction | target/direction 路径且 direction 空 | 直接收敛 |
| components | Identity 且未 componentsConfirmed | 四选一互斥 |
| repairGoal | Problem 且 repairGoal 空 | 人生方向模板 |
| result | 有 direction/definition 但 result 空 | 执行细节 |
| verification | Result 层但 verification 不齐 | 跳层 |
| recovery | 不知道/都不是/帮我选/不对 | 重新开始、回人生方向 |

**一次只补一个缺口**。`primaryGap = gaps.first`。

---

## 6. 各 Ontology 的缺口优先级

| Ontology | 缺口链（按序，跳过已填 slot） |
|---|---|
| Vision | definition → direction → result → verification |
| Identity | components → result → verification |
| State | definition → result → verification |
| Method | purpose → result → verification |
| Problem | repairGoal → result → verification |
| Result | verification |
| Relationship | result → verification |
| Value | definition → result → verification |

---

## 7. Fail 示例（Ontology 层拦截）

| 输入路径 | 为何 FAIL |
|---|---|
| 成功 → 100个付费用户 | 跳 Vision 直接到 Result |
| 做自媒体 → 内容定位 | Method 进执行层 |
| 有底气 → 少刷手机 | State 被替用户解释 |
| 健身教练 → 资格证四选一 | Identity 被当 Direction 互斥 |
| 迷茫 → 人生方向模板 | Problem 跳过修复目标 |

---

## 8. 收敛条件

```text
definition ✓（若 ontology 需要）
purpose ✓（若 Method）
direction ✓（若路径需要）
components ✓（若 Identity）
repairGoal ✓（若 Problem）
result ✓
verification ✓
→ 允许停止，进入验证目标 AI
```

---

## 9. 代码映射

| 模块 | Swift 文件 |
|---|---|
| Goal Schema | `ResultClarificationGoalSchema.swift` |
| Goal Ontology | `ResultClarificationGoalOntology.swift` |
| Gap Detector | `ResultClarificationGapDetector.swift` |
| 统一入口 | `ResultClarificationGoalUnderstandingEngine.swift` |
| 候选生成（保留） | `ProgressRuleEngine` · `NextStepMap` · `RuleEngine` |
| 回归测试 | `scripts/result-clarification-goal-ontology-main.swift` |

---

## 10. 与旧架构关系

| 旧模块 | V1 角色 |
|---|---|
| `RuleEngine.GoalLevel` | 拆为 Ontology + Schema 抽象度 |
| `ProgressRuleEngine` | 候选库，不再路由 |
| `DecisionEngine.NodeNature` | 由 Gap + Ontology 推导 |
| `SemanticAnchor` / 案例库 | 训练 + 回归标注 |

---

## 11. 输出前自检

1. 当前 Ontology 是什么？
2. 当前 primaryGap 是什么？
3. 本轮是否只补一个缺口？
4. 是否跳层（Vision → verification）？
5. 是否把执行当结果？
6. schema 是否齐备可收敛？

任意 FAIL → 重新生成。
