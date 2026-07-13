#!/bin/zsh
# RMP 结果澄清 AI 自动验收循环：测试 → 分析 → 修复提示 → 重测，直到 passRate ≥ 90%
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MAX_ITER="${MAX_ITER:-10}"
TARGET="${TARGET:-90}"
SUMMARY="$ROOT/artifacts/result-clarification-acceptance-regression/latest-summary.json"
FIX_LOG="$ROOT/artifacts/result-clarification-acceptance-regression/fixes-applied.json"

mkdir -p "$(dirname "$SUMMARY")"
echo "[]" > "$FIX_LOG"

for iter in $(seq 1 "$MAX_ITER"); do
  echo ""
  echo "══════════════════════════════════════════"
  echo "  验收循环 第 ${iter}/${MAX_ITER} 轮"
  echo "══════════════════════════════════════════"

  if bash "$ROOT/scripts/run-result-clarification-acceptance-regression.sh"; then
    echo "✅ 验收通过 (≥${TARGET}%)"
    exit 0
  fi

  if [[ ! -f "$SUMMARY" ]]; then
    echo "❌ 无测试报告，终止"
    exit 1
  fi

  PASS_RATE=$(python3 -c "
import json
d=json.load(open('$SUMMARY'))
print(float(d['passRate'].rstrip('%')))
")

  echo "当前通过率: ${PASS_RATE}% (目标 ${TARGET}%)"

  python3 - "$SUMMARY" "$FIX_LOG" "$iter" <<'PY'
import json, sys
summary_path, fix_log_path, iteration = sys.argv[1:4]
summary = json.load(open(summary_path))
fixes = json.load(open(fix_log_path))

modules = summary.get("rootCauses", [])
failed = summary.get("failedCases", [])
entry = {
    "iteration": int(iteration),
    "passRate": summary.get("passRate"),
    "failedCount": len(failed),
    "rootCauses": modules,
    "suggestedFixes": summary.get("finalVersionChanges", [])[:5],
    "topFailures": [{"input": f["input"], "module": f["failureModule"], "reason": f["failureReason"]} for f in failed[:8]],
}
fixes.append(entry)
json.dump(fixes, open(fix_log_path, "w"), ensure_ascii=False, indent=2)

print("\n── 失败模块 ──")
for m in modules:
    print(f"  • {m}")
print("\n── 建议修复 (请由工程师/Agent 修改对应模块后自动进入下一轮) ──")
for s in entry["suggestedFixes"]:
    print(f"  → {s}")
PY

  if (( $(echo "$PASS_RATE >= $TARGET" | bc -l) )); then
    echo "✅ 达标"
    exit 0
  fi

  echo ""
  echo "⚠ 第 ${iter} 轮未达标。引擎规则需在 mylifeos/Models/ 中修复后，循环将自动重测。"
  echo "  (本脚本不自动改源码 — 由 Cursor Agent 读取 fixes-applied.json 并修改规则引擎/追问引擎/状态机/收敛器)"
done

echo "❌ 已达最大循环次数 ${MAX_ITER}，仍未通过"
exit 1
