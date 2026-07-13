#!/usr/bin/env python3
"""Build an attribution summary for a result clarification regression run."""

from __future__ import annotations

import json
import sys
from collections import Counter, defaultdict
from pathlib import Path


def fail(message: str) -> None:
    print(f"FAIL attribution summary: {message}", file=sys.stderr)
    sys.exit(1)


def load_json(path: Path):
    if not path.is_file():
        fail(f"missing {path}")
    return json.loads(path.read_text(encoding="utf-8"))


def main() -> int:
    if len(sys.argv) != 4:
        fail(
            "usage: summarize-result-clarification-attribution.py "
            "<cases.json> <details.json> <output-dir>"
        )

    cases_path = Path(sys.argv[1])
    details_path = Path(sys.argv[2])
    output_dir = Path(sys.argv[3])

    cases = load_json(cases_path)
    details = load_json(details_path)
    by_case_id = {item["id"]: item for item in cases}

    failure_type_counts: Counter[str] = Counter()
    module_counts: Counter[str] = Counter()
    assertion_counts: Counter[str] = Counter()
    scenario_counts: Counter[str] = Counter()
    failed_cases: list[dict] = []
    coverage: dict[str, Counter[str]] = {
        "expectedFailureType": Counter(),
        "expectedModule": Counter(),
        "assertionFocus": Counter(),
        "scenarioPattern": Counter(),
        "goalType": Counter(),
        "mode": Counter(),
    }

    for case in cases:
        hints = case.get("attributionHints", {})
        coverage["expectedFailureType"][hints.get("expectedFailureType", "未标注")] += 1
        coverage["expectedModule"][hints.get("expectedModule", "未标注")] += 1
        coverage["assertionFocus"][hints.get("assertionFocus", "未标注")] += 1
        coverage["scenarioPattern"][case.get("scenarioPattern", "未标注")] += 1
        coverage["goalType"][case.get("goalType", "未标注")] += 1
        coverage["mode"][case.get("mode", "未标注")] += 1

    for result in details:
        if result.get("passed"):
            continue
        case = by_case_id.get(result["id"], {})
        hints = case.get("attributionHints", {})
        failure_types = result.get("failureTypes", []) or ["未归类失败"]
        for failure_type in failure_types:
            failure_type_counts[failure_type] += 1
        module = hints.get("expectedModule", "ResultClarificationFiveLayerOrchestrator")
        assertion = hints.get("assertionFocus", "overall")
        scenario = case.get("scenarioPattern", "unknown")
        module_counts[module] += 1
        assertion_counts[assertion] += 1
        scenario_counts[scenario] += 1
        failed_cases.append(
            {
                "caseId": result["id"],
                "input": result.get("input", case.get("input", "")),
                "scenarioPattern": scenario,
                "goalType": case.get("goalType", ""),
                "mode": case.get("mode", ""),
                "actualCategory": result.get("actualCategory", ""),
                "score": result.get("score"),
                "failureTypes": failure_types,
                "expectedFailureType": hints.get("expectedFailureType", ""),
                "expectedModule": module,
                "assertionFocus": assertion,
                "suggestedFix": attribution_fix(module, assertion, failure_types),
            }
        )

    report = {
        "totalCases": len(cases),
        "passed": len(details) - len(failed_cases),
        "failed": len(failed_cases),
        "failureTypes": counter_list(failure_type_counts),
        "failureModules": counter_list(module_counts),
        "assertionFocus": counter_list(assertion_counts),
        "scenarioFailures": counter_list(scenario_counts),
        "coverage": {
            key: counter_list(counter)
            for key, counter in coverage.items()
        },
        "topFailedCases": failed_cases[:30],
    }

    output_dir.mkdir(parents=True, exist_ok=True)
    output_path = output_dir / "latest-attribution.json"
    output_path.write_text(
        json.dumps(report, ensure_ascii=False, indent=2, sort_keys=True) + "\n",
        encoding="utf-8",
    )
    print(json.dumps(report, ensure_ascii=False, indent=2, sort_keys=True))
    return 0


def counter_list(counter: Counter[str]) -> list[dict[str, int | str]]:
    return [
        {"name": name, "count": count}
        for name, count in sorted(counter.items(), key=lambda item: (-item[1], item[0]))
    ]


def attribution_fix(module: str, assertion: str, failure_types: list[str]) -> str:
    if "领域识别错误" in failure_types or assertion == "domain.match":
        return f"检查 {module} 的领域关键词、别名和优先级路由"
    if "状态机" in "".join(failure_types) or assertion == "state.reset":
        return f"检查 {module} 的新目标检测和旧路径清空"
    if "收敛" in "".join(failure_types) or assertion == "multi_turn.progress":
        return f"检查 {module} 的多轮节点推进和结束条件"
    if "细节" in "".join(failure_types) or assertion == "detail.preserve":
        return f"检查 {module} 的数字、单位、指标保留"
    if "组成" in "".join(failure_types) or assertion == "component.node":
        return f"检查 {module} 的组成节点合成与候选结构"
    return f"检查 {module} / {assertion} 对应规则"


if __name__ == "__main__":
    raise SystemExit(main())
