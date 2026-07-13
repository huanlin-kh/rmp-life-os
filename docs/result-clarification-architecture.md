# 结果澄清 AI 架构（六层闭环 · 页面调用版）

> **案例库 = 参考题库，不是大脑。**  
> **不确定性诊断器 = 大脑。**  
> **状态机 + 收敛器 + 输出审查器 = 硬门禁，不信任模型判停。**  
> **V1 架构提示词全文**：[`result-clarification-v1-architecture-prompt.md`](./result-clarification-v1-architecture-prompt.md)

---

## 0. 六层闭环（结果澄清页面 · 地基优先）

```
用户输入
    ↓
① 不确定性诊断   缺什么信息才能变清晰？（Definition/Purpose/Route/…）
    ↓
② 问题生成       Goal Navigation → 下一问 + A/B/C/D
    ↓
③ 状态机         记录路径/轮次，防止串线（本地硬门禁）
    ↓
④ 收敛器         是不是结果句？（本地硬门禁）
    ↓
⑤ 输出审查器     8 项质检，不合格禁止输出（本地硬门禁）
    ↓
⑥ 案例库         领域锚点 · 回归断言（参考题库，不是大脑）
```

| 层 | 职责 | Swift | AI Prompt |
|----|------|-------|-----------|
| **① 不确定性诊断** | 当前最缺什么信息 | `UncertaintyDiagnosisEngine` | `uncertaintyDiagnosisPrompt` |
| ② 问题生成 | 导航到下一跳 | `DecisionModeEngine` · `QuestionEngine` | `goalNavigationEnginePrompt` |
| ③ 状态机 | 防止聊偏 | `StateMachine` · `CoreEngine` | — |
| ④ 收敛器 | 判断何时停 | `Convergence` · `GoalClarificationStopGate` | — |
| **⑤ 输出审查器** | 最后质检 | `OutputReviewEngine` | `outputReviewPrompt` |
| ⑥ 案例库 | 见过没见过 | `SemanticAnchor` · `CaseLibrary` | — |

**页面调用链**：

```
TerritoryPlanningAIChatPage
  → ResultClarificationAIService.fiveLayerTurn
  → ResultClarificationAICallPipeline.orchestratedTurn
  → ResultClarificationFiveLayerOrchestrator.turn
  → ClarificationPipeline.plan（uncertainty → navigation → …）
  → OutputReviewEngine.review（8 项硬门禁）
```

---

## 0b. 第三代 · 八层流水线（本地引擎扩展版）

> 本地 `CoreEngine` 在六层之上扩展了案例库匹配、规则引擎、追问树等实现层；页面以六层闭环为对外契约。

## 第三代 · 八层流水线（本地引擎扩展版）

> **最重要的一句话：案例库不是大脑。**  
> **规则引擎 + 状态机 + 收敛器才是大脑。**

案例库（1000 / 2000 / 5000）是**训练数据 + 回归断言**，负责识别「这句话像什么」。  
真正决定对话质量的是：**规则引擎 → 输出模式 → 状态机 → 追问树 → 收敛器**。

---

## 0. 总览

```
用户输入
    ↓
① 输入解析层      新目标 / 继续上一轮 / 否定纠正 / 乱输入
    ↓
② 案例库匹配层    领域识别 + 目标层级识别（只输出锚点）
    ↓
③ 规则引擎层      愿景 / 方向 / 目标 / 结果 / 手段 / 情绪 / 困境
    ↓
④ 输出模式层      方向分流 / 组成确认 / 达成标准 / 手段追问 / 情绪转结果 / 困境转结果
    ↓
⑤ 状态机层        当前领域、当前节点、用户选择、路径、轮次
    ↓
⑥ 领域追问树      用户选 A/B/C/D 后问什么，不乱跳
    ↓
⑦ 收敛器          最多 3 轮，生成最终结果
    ↓
⑧ 验证目标 AI     把最终结果变成 90 天可验证目标
```

### 核心分工

| 模块 | 负责什么 | 不负责什么 |
|------|----------|------------|
| **案例库** | 识别「这句话像什么」（领域 + 层级锚点） | 下一问、停止时机、验证目标 |
| **规则引擎** | 判断「该用哪种输出模式」 | 多轮路径、具体追问选项 |
| **状态机** | 保证「不会聊着聊着跑偏」 | 语义理解、规则判定 |
| **追问树** | 决定「用户选 A/B/C/D 后问什么」 | 领域识别、收敛停止 |
| **收敛器** | 决定「什么时候停止」 | 领域识别、输出模式选择 |
| **验证目标 AI** | 把结果变成可验证目标 | 结果澄清对话本身 |

---

## 1. 第三代 vs 第二代

| | 第二代 | 第三代（当前） |
|---|--------|----------------|
| 流水线 | 语义引擎 + 规则 + 追问树 + 收敛器（层级模糊） | **八层分工明确**，输入解析与输出模式独立成层 |
| 案例库 | 锚点 + 部分 fallback 候选 | **严格只做识别**，1000 案例 = 训练数据 |
| 规则库 | 5 种 GoalType | **7 层 GoalLevel + 6 种输出模式** |
| 大脑 | 案例库 + 引擎混用 | **规则引擎 + 状态机 + 收敛器** |
| 测试 | 1000 路径回归 | + **100 规则核心案例**（≥90%） |

---

## 2. 八层详解

### ① 输入解析层

**职责**：在进入任何识别/规则之前，先判断用户这条消息在对话里扮演什么角色。

| 类型 | 含义 | 典型输入 | 实现 |
|------|------|----------|------|
| 新目标 | 换愿望，清空旧路径 | 「我要考公」→「我要恋爱」 | `StateMachine.shouldResetForNewGoal` · `LocalEngine.isNewGoalExpression` |
| 继续上一轮 | 选 A/B/C/D 或沿当前树推进 | 「A」「省考」「深圳」 | `LocalEngine.isAnswerToken` |
| 否定纠正 | 保留正向、排除否定段 | 「不是考公，是考研」 | `Classifier.normalizeCorrectedInput` · `StateMachine.detectNegation` |
| 乱输入 / 探索 | 空、极短、纯迷茫 | 「不知道」「…」 | `DomainTree.shouldEnterLifeDirectionTree` · `Fallback` |

```swift
// LocalEngine.turn 入口逻辑（简化）
if isAnswerToken(message)        → 沿状态机 + 追问树继续
if isNewGoalExpression(message)   → resetOldPath，重新走 ②→⑦
if isCorrectionInput(message)     → 重新分类，继承或清空路径
if shouldEnterLifeDirectionTree   → 人生方向探索树
else                              → 首轮分类
```

**模块**：`ResultClarificationLocalEngine` · `ResultClarificationStateMachine` · `ResultClarificationRefinement`

---

### ② 案例库匹配层

**职责**：1000 案例只负责 **领域识别 + 目标层级识别**，输出锚点后立即退出。

```
输入 → { domain, goalLevelHint, engineCategory, confidence, source }
```

**只做 4 件事**：
1. 领域识别 — 15 个产品域
2. 目标层级识别 — 供规则引擎参考（vision / direction / target / result / means / emotion / dilemma）
3. 回归测试 — 1000 案例 + 红队 400 + 规则 100
4. 防 Bug 复发 — 固化历史错误输入 → 期望映射

**不做的事（❌）**：

| 禁止 | 应由 |
|------|------|
| 决定下一问 | ⑥ 追问树 |
| 决定输出模式 | ④ 输出模式层（规则引擎驱动） |
| 决定何时停止 | ⑦ 收敛器 |
| 生成验证目标 | ⑧ 验证目标 AI |

```swift
// SemanticAnchor.swift — 案例库唯一对外 API
let anchor = ResultClarificationSemanticAnchor.resolve(userInput: "我要拿国奖")
// → domain: "学习成长", goalType: "target_goal", confidence: 95
```

**语料（训练数据，不驱动对话）**：
- `ResultClarificationAbstractInputs.json`
- `ResultClarificationStandardTemplates.json`
- `ResultClarificationSpecificResults.json`
- `scripts/result-clarification-*-cases.json`

**模块**：`ResultClarificationSemanticAnchor` · `ResultClarificationCaseLibrary` · `ResultClarificationSpecificGoalEngine`

---

### ③ 规则引擎层

**职责**：在案例库给出锚点之后，**独立判定**目标层级与后续策略。案例库说「像什么」，规则库说「该怎么处理」。

| Level | 名称 | 示例 |
|-------|------|------|
| L1 | 愿景层 | 我想改变命运 / 成功 / 自由 |
| L2 | 方向层 | 我想赚钱 / 创业 / 做副业 |
| L3 | 目标层 | 我想考公 / 买房 / 成为律师 |
| L4 | 结果层 | 我要存10万 / 减到60kg / 雅思7分 |
| L5 | 手段层 | 我想考证 / 学英语 / 做自媒体 |
| L6 | 情绪层 | 我不想委屈自己 / 害怕失败 |
| L7 | 困境层 | 我失业了 / 欠债了 / 失恋了 |

```swift
let evaluation = ResultClarificationRuleEngine.evaluate(userInput: text)
// evaluation.productDomain   → Rule 1 领域
// evaluation.goalLevel       → Rule 2 七层
// evaluation.interactionNode   → Rule 3/4 节点类型提示
// evaluation.followUpOptions   → Rule 5/6/7 转化选项
```

**文档**：`docs/result-clarification-rule-library.md`  
**数据**：`mylifeos/mylifeos/Data/ResultClarificationRuleLibrary.json`  
**回归**：`bash scripts/run-result-clarification-rule-engine-regression.sh`（100 核心案例，≥90%）

**模块**：`ResultClarificationRuleEngine` · `ResultClarificationGoalStructure`

---

### ④ 输出模式层

**职责**：根据规则引擎层级，选择**唯一**对话输出模式（禁止混用）。

| 输出模式 | 触发层级 | 用户看到什么 | 节点类型 |
|----------|----------|--------------|----------|
| **方向分流** | 愿景 / 方向 / 部分目标 | 互斥选项 A/B/C/D/E | `direction_branch` |
| **组成确认** | 目标（成为 X） | ✓ 列表 +「A 是 / B 要调整」 | `component_node` |
| **达成标准确认** | 结果（含数字/指标） | 30天 / 90天 / 1年 标准 | `detail` |
| **手段追问** | 手段层 | 「你想通过 X 实现什么结果？」 | means → result |
| **情绪转结果** | 情绪层 | 边界 / 行动 / 稳定 等可验证结果 | emotion → result |
| **困境转结果** | 困境层 | 找工作 / 还款 / 恢复 等目标 | dilemma → goal |

**Rule 9 禁止**：学习计划 · 执行步骤 · 预算 · 时间安排 · 行动方案 · 打卡 · 复盘 · 话术 · 资料准备

```swift
ResultClarificationRuleEngine.sanitizeReply(reply)  // 拦截禁止内容
ResultClarificationGoalStructure.apply(to: &classification)  // 绑定输出模式
```

---

### ⑤ 状态机层

**职责**：每轮持久化会话状态，保证多轮对话**不跳域、不丢路径、不乱回溯**。

```json
{
  "domain": "考试证书",
  "goalType": "direction_branch",
  "currentTree": "exam",
  "currentNode": "省考",
  "path": ["考试", "考公", "省考"],
  "round": 2,
  "lastUserChoice": "省考"
}
```

| 能力 | 说明 | 模块 |
|------|------|------|
| 新目标检测 | 换领域 → 清空 `path` / `pendingOptions` | `StateMachine.shouldResetForNewGoal` |
| 否定纠正 | 「不是 A 是 B」→ 重分类 + 排除词 | `StateMachine.detectNegation` |
| 路径继承 | 选 A 后 `selectedPath` 追加，禁止回根节点 | `Refinement.pathInheritanceRule` |
| 轮次计数 | `roundCount` 供收敛器使用 | `LocalEngine.State` |

**模块**：`ResultClarificationStateMachine` · `ResultClarificationLocalEngine` · `ResultClarificationRefinement`

---

### ⑥ 领域追问树

**职责**：根据**当前领域 + 当前节点 + 用户选择**，决定下一层选项。选项来自树，不是案例库。

| 模块 | 职责 |
|------|------|
| `ResultClarificationDomainTree` | 15 棵领域树，layer1 入口 |
| `ResultClarificationClarifyTree` | JSON 深层歧义树 |
| `ResultClarificationNextStepMap` | 选 A/B/C/D 后的下一层映射 |
| `ResultClarificationRefinement` | 多轮精炼编排 |

**铁律**：
- 用户选「省考」→ 下一问必须是省考子节点（如城市），不能跳回「你想考什么试」
- `focusedCandidates`（案例库）仅作 **NextStepMap 无映射时的 fallback**

---

### ⑦ 收敛器

**职责**：决定**何时停止追问**，输出 `FinalResult`，交给验证目标 AI。

**Rule 8**：最多 **3 轮**。满足任一即停：
1. 结果已经具体  
2. 结果可验证（可进验证目标 AI）  
3. 继续问会进入执行细节（Rule 9 内容）

```json
{
  "finalResult": "参加深圳市公务员考试并成功录取",
  "domain": "考试证书",
  "goalType": "direction_branch",
  "confirmedPath": ["考试", "考公", "省考", "深圳"],
  "canProceedToValidation": true
}
```

**模块**：`ResultClarificationConvergence` · `ResultClarificationFallback`

---

### ⑧ 验证目标 AI（下游）

**职责**：接收 `FinalResult`，产出 **90 天可验证目标**。  
结果澄清 AI **到此为止**，不生成蓝图、不排学习计划。

| 输入 | 输出 |
|------|------|
| `FinalResult.finalResult` | 90 天可验证目标 |
| `FinalResult.domain` | 领域上下文 |
| `FinalResult.confirmedPath` | 用户确认路径 |

更下游（不在结果澄清链路内）：蓝图 AI · 行动/SOP · 烦恼转念 AI

---

## 3. 编排入口

本地确定性流水线由 `ResultClarificationCoreEngine` 编排：

```swift
let turn = ResultClarificationCoreEngine.turn(
    userMessage: "省考",
    initialWish: "我要考公",
    priorLocal: state
)
// turn.session      → ⑤ 状态机
// turn.finalResult  → ⑦ 收敛器输出
// turn.canProceedToValidation → 可否进入 ⑧
```

**单轮分类入口**（② + ③）：

```swift
let anchor = ResultClarificationSemanticAnchor.resolve(userInput: text)  // ②
let rules  = ResultClarificationRuleEngine.evaluate(userInput: text)     // ③
```

---

## 4. 完整链路示例

### 例 A：考公 → 省考 → 深圳（方向分流 + 收敛）

```
用户：我要考公
  ① 新目标，无 prior
  ② 锚点：{ domain: 考试证书, goalLevel: 目标层 }
  ③ 规则：目标层 → direction_branch
  ④ 输出模式：方向分流（国考/省考/事业编/选调）
  ⑤ 状态：path=["考试"], round=0
  ⑥ 追问树：exam 树 layer1

用户：省考
  ① 继续上一轮（A/B 选项）
  ⑤ path=["考试","考公","省考"], round=1
  ⑥ 追问树：省考 → 城市节点

用户：深圳
  ① 继续上一轮
  ⑦ 收敛器：3 轮内、结果可验证 → 停止
  → FinalResult: "参加深圳市公务员考试并成功录取"
  ⑧ 验证目标 AI
```

### 例 B：手段层（考证）

```
用户：我想考证
  ② 锚点：考试证书
  ③ 规则：手段层
  ④ 输出模式：手段追问 → 求职/升职/转行/持证上岗
  （禁止直接输出「报名流程」「复习计划」— Rule 9）
```

### 例 C：新目标重置

```
用户：我要考公 → … → 进行中
用户：我要恋爱
  ① 新目标检测
  ⑤ 清空 path / pendingOptions，resetOldPath=true
  ② 重新锚点：恋爱婚姻
  ③ 规则：目标层/方向层
  （禁止残留「考试」领域选项）
```

---

## 5. 产品域（15 类）

| 产品域 | 引擎 category | 示例 |
|--------|---------------|------|
| 财富事业 | 财富 / 事业 | 我想赚钱 |
| 职业发展 | 职业 | 我想做自由职业 |
| 考试证书 | 考试 / 技能 | 我要考公 |
| 学习成长 | 学习 | 我要拿国奖 |
| 健康运动 | 健康 / 减肥 | 我要减到60kg |
| 恋爱婚姻 | 恋爱 | 我想脱单 |
| 家庭关系 | 家庭 | 改善亲子关系 |
| 社交人际 | 社交 | 克服社恐 |
| 情绪心理 | 情绪 | 我很焦虑 |
| 生活方式 | 健康 | 生活更规律 |
| 创作表达 | 内容创作 | 做自媒体 |
| 居住环境 | 财富* | 我想买房 |
| 旅行体验 | 财富* | 环游世界 |
| 影响力 | 内容创作 | 百万粉博主 |
| 人生方向 | 人生方向 | 我想改变命运 |

\*引擎 category 与产品域映射见 `Convergence.productDomain(for:)`

---

## 6. 测试体系

### V1.0 架构验收（四引擎，不测案例库命中）

完整提示词见 [`docs/result-clarification-v1-acceptance-test-prompt.md`](result-clarification-v1-acceptance-test-prompt.md)。

```bash
bash scripts/run-result-clarification-v1-acceptance.sh   # 一键聚合 → artifacts/.../latest-report.json
```

| 套件 | 数量 | 测什么 | 命令 |
|------|------|--------|------|
| **V1.0 聚合验收** | 1000+ | 规则25 + 追问30 + 状态机20 + 收敛15 + 泛化10 | `run-result-clarification-v1-acceptance.sh` |
| **规则库回归** | 100 | ③④ 层级 + 输出模式 + Rule 9/10 | `run-result-clarification-rule-engine-regression.sh` |
| **多轮路径回归** | 1000×路径 | 追问 + 状态机 + 收敛 | `run-result-clarification-1000-multipath-regression.sh` |
| **泛化回归** | 126→1000 | 未见表达 / 串线 / 不知道 | `run-result-clarification-generalization-regression.sh` |
| **红队回归** | 400 | 边界/对抗/污染 | `run-result-clarification-redteam-regression.sh` |

> `run-result-clarification-1000-regression.sh` 测单轮领域锚点，**不属于** V1.0 架构验收范围。

案例库在测试中的角色：

```
{ "input": "我要考研上岸", "expectedDomain": "考试证书", "expectedGoalLevel": "目标层" }
↑ 训练断言，不是对话脚本
```

路径测试 10 分制通过线：≥8 分，套件通过率 ≥90%。

---

## 7. 文件索引

```
mylifeos/mylifeos/Models/
├── ResultClarificationUncertaintyDiagnosisEngine.swift # ① 不确定性诊断（地基）
├── ResultClarificationFiveLayerOrchestrator.swift  # 六层闭环编排（页面契约）
├── ResultClarificationCurrentNodeSynthesizer.swift  # currentNode 合成（多轮递进）
├── ResultClarificationGapProgressionEngine.swift    # 选择后二次诊断 + 下一问
├── ResultClarificationOutputReviewEngine.swift    # ⑤ 输出审查器（8 项硬门禁）
├── ResultClarificationAICallPipeline.swift        # 页面 AI 调用（层1–3 远程 · 层4–6 本地）
├── ResultClarificationClarificationPipeline.swift # 三引擎本地编排
├── ResultClarificationCoreEngine.swift       # 八层编排入口（①→⑦）
├── ResultClarificationLocalEngine.swift      # ① 输入解析 + 运行时
├── ResultClarificationStateMachine.swift     # ⑤ 状态机
├── ResultClarificationSemanticAnchor.swift   # ② 案例库锚点 API
├── ResultClarificationCaseLibrary.swift      # ② 语料 + fallback 候选
├── ResultClarificationSpecificGoalEngine.swift
├── ResultClarificationRuleEngine.swift       # ③ 规则引擎
├── ResultClarificationGoalStructure.swift    # ④ 输出模式
├── ResultClarificationDomainTree.swift       # ⑥ 领域树
├── ResultClarificationClarifyTree.swift       # ⑥ 歧义树
├── ResultClarificationNextStepMap.swift      # ⑥ 多轮映射
├── ResultClarificationConvergence.swift      # ⑦ 收敛器
├── ResultClarificationFallback.swift         # ⑦ 兜底
├── ResultClarificationClassifier.swift       # ②③ 流水线辅助
├── ResultClarificationSemanticEngine.swift   # 语义兜底（案例未命中）
└── ResultClarificationRefinement.swift       # ⑤ 精炼规则

mylifeos/mylifeos/Data/
├── ResultClarificationRuleLibrary.json       # ③ 规则定义
└── …                                         # ② 锚点语料

docs/
├── result-clarification-architecture.md      # 本文档
└── result-clarification-rule-library.md      # ③ Rule 1–10 全文

scripts/
├── result-clarification-rule-engine-cases.json
├── run-result-clarification-rule-engine-regression.sh
├── run-result-clarification-1000-regression.sh
└── run-result-clarification-redteam-regression.sh
```

---

## 8. 设计原则（备忘）

1. **案例库不是大脑** — 只回答「像什么」，不回答「接下来怎么办」  
2. **规则引擎 + 状态机 + 收敛器是大脑** — 输出模式、路径、停止时机  
3. **1000 案例是训练数据** — 可以扩到 5000，架构不变  
4. **结果澄清只产出 FinalResult** — 验证目标、蓝图、执行是下游  
5. **最多 3 轮** — 宁可早停进验证目标，不在澄清阶段排计划  

---

*文档版本：2026-06-18 · 第三代八层架构*
