# AI 结果澄清状态机系统

## 目标

把用户模糊输入稳定收敛成一个可验证的强结果。系统不依赖提示词判停，核心决策由本地状态机、语义覆盖层、语义锁、结果入口库和收敛检查完成。

语义覆盖层不是结果库，也不是分类器。它的职责是把“无限人生表达”压缩成“有限结果入口”。

## 处理链路

```text
用户输入
→ Goal Normalizer
→ Goal Deduplication
→ Semantic Normalizer（20 类）
→ Semantic Lock
→ Result Entrance Library（20 类结果入口）
→ 用户选择 A/B/C/D
→ Convergence Checker
→ 输出确认结果
→ 进入下一步验证目标
```

## 文件

- 状态机逻辑：`lib/result-clarification/state-machine.ts`
- 20 类语义覆盖层：`SEMANTIC_CLASSES`
- 语义归一函数：`normalizeToSemanticClass`
- 20 类结果入口库：`SEMANTIC_RESULT_ENTRIES`
- 兼容旧域名的结果候选库：`RESULT_CANDIDATE_LIBRARY`
- 单元测试：`lib/result-clarification/state-machine.test.ts`
- 100 条测试用例：`docs/testing/ai-result-clarification-100-cases.json`
- 自动测试脚本：`scripts/run-ai-result-clarification-tests.mjs`
- 错误归因报告：`docs/testing/ai-result-clarification-error-report.json`

## 状态机阶段

- `idle`：未开始。
- `choosing_result`：已锁定语义类，正在展示 A/B/C/D 结果入口。
- `goal_switch_pending`：检测到不同目标，等待用户确认继续当前、切换或新建。
- `confirming_result`：用户选择 A/B/C/D 后，进入结果确认。
- `converged`：预留给后续验证目标完成后的终态。

## 硬约束

1. 同一目标重复输入只返回 `duplicate_goal`，不触发切换。
2. 已有目标时检测到不同目标，返回 `goal_switch_confirmation`。
3. 语义锁定后，候选全部来自同一语义类。
4. 愿景层输入返回 `clarification_needed / vision_is_not_result`。
5. 手段层输入返回 `clarification_needed / means_is_not_result`。
6. 禁止原始输入直接跳结果确认，必须先走 `语义 → 结果入口 → 选择`。
7. 用户选择 `A/B/C/D` 后进入 `result_confirmation`，不会重复同一候选问题。
8. 自动测试脚本输出总数、通过数、通过率和错误归因。

## 20 类语义入口

固定入口如下：

```ts
SEMANTIC_CLASSES = [
  "wealth",
  "career",
  "startup",
  "health",
  "appearance",
  "relationship",
  "discipline",
  "life_direction",
  "emotion",
  "skill_learning",
  "lifestyle",
  "family",
  "social",
  "time",
  "content",
  "education_exam",
  "finance_debt",
  "environment",
  "spirituality",
  "dream_achievement",
]
```

例子：

- `我想赚钱但不知道做什么` → `wealth`
- `我想拿大厂Offer` → `career`
- `我想做项目变现` → `startup`
- `我想提升穿搭和气质` → `appearance`

## 语义到结果入口

示例：

- `wealth` → `获得副业收入` / `增加月收入` / `获得第一桶金` / `获得稳定现金流`
- `career` → `获得Offer` / `获得面试机会` / `完成转行` / `进入理想公司`
- `startup` → `获得第一位用户` / `获得第一位付费用户` / `获得100用户` / `产品上线`
- `health` → `减重5kg` / `减重10kg` / `形成运动习惯` / `恢复稳定睡眠`
- `appearance` → `减脂成功` / `改善皮肤` / `提升穿搭水平` / `提升整体气质`
- `relationship` → `脱单` / `建立稳定关系` / `完成第一次约会` / `修复关键关系`
- `discipline` → `连续执行30天` / `形成执行习惯` / `减少拖延次数` / `完成关键任务闭环`
- `life_direction` → `找到人生方向` / `明确长期目标` / `完成关键选择` / `明确下一阶段主线`

结果入口只是压缩点，不是表达终点。用户选择入口后，再进入验证目标生成，例如 `获得副业收入` → `30天副业收入1000元`。

## 接入示例

```ts
import { ClarificationStateMachine } from "@/lib/result-clarification/state-machine";

const machine = new ClarificationStateMachine();

const first = machine.submit("我想赚钱");
// first.type === "candidate_selection"
// first.domain === "wealth_income"
// first.semanticClass === "wealth"
// first.candidates === 财富语义结果入口 A/B/C/D

const selected = machine.submit("A");
// selected.type === "result_confirmation"
// selected.confirmedResult 可进入下一步验证目标
```

## 切换确认

```ts
const machine = new ClarificationStateMachine();
machine.submit("我想赚钱");

const output = machine.submit("我想变美");
// output.type === "goal_switch_confirmation"
// A 继续当前目标
// B 切换到新目标
// C 保存当前并新建目标
```

## 验收命令

```bash
npm run test:ai-result-clarification
npx vitest run lib/result-clarification/state-machine.test.ts
```

当前 100 条案例通过率：`100.00%`。
