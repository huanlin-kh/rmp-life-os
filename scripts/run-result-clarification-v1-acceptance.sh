#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "== RMP 结果澄清 AI V1.0 架构验收 =="
echo "不测 UI / 案例库数量 / 提示词文案"
echo ""

echo "[1/5] 四引擎冒烟..."
bash scripts/run-result-clarification-four-engine-test.sh

echo "[2/5] 规则引擎 100 核心案例..."
bash scripts/run-result-clarification-rule-engine-regression.sh

echo "[3/5] 多轮路径 1000×路径（追问+状态机+收敛）..."
bash scripts/run-result-clarification-1000-multipath-regression.sh

echo "[4/5] 泛化回归（未见表达/串线/不知道）..."
bash scripts/run-result-clarification-generalization-regression.sh

echo "[5/5] 红队 400 边界对抗..."
bash scripts/run-result-clarification-redteam-regression.sh

echo ""
echo "== 聚合 V1.0 验收报告 =="
python3 scripts/aggregate-v1-acceptance-report.py
