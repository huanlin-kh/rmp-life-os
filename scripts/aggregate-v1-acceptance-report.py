#!/usr/bin/env python3
"""Aggregate RMP Result Clarification AI V1.0 acceptance scores from regression artifacts.

Maps existing Swift regression suites to the V1.0 scoring model:
  ruleEngine 25 | questionEngine 30 | stateMachine 20 | convergence 15 | generalization 10
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ARTIFACTS = ROOT / "artifacts"


def load_json(path: Path) -> dict | None:
    if not path.is_file():
        return None
    return json.loads(path.read_text(encoding="utf-8"))


def parse_rate(s: str) -> float:
    return float(s.replace("%", "").strip())


def score_from_rate(rate: float, max_points: int) -> int:
    return round(rate / 100.0 * max_points)


def grade(total: int) -> str:
    if total >= 95:
        return "产品级"
    if total >= 90:
        return "可内测"
    if total >= 80:
        return "需要修复"
    if total >= 70:
        return "不建议上线"
    return "架构存在重大问题"


def main() -> int:
    rule = load_json(ARTIFACTS / "result-clarification-rule-engine-regression" / "latest-summary.json")
    multipath = load_json(ARTIFACTS / "result-clarification-1000-multipath-regression" / "latest-summary.json")
    general = load_json(ARTIFACTS / "result-clarification-generalization-regression" / "latest-summary.json")
    redteam = load_json(ARTIFACTS / "result-clarification-redteam-regression" / "latest-summary.json")

    missing = [
        name
        for name, data in [
            ("rule-engine", rule),
            ("multipath", multipath),
            ("generalization", general),
            ("redteam", redteam),
        ]
        if data is None
    ]
    if missing:
        print(f"Missing artifacts: {', '.join(missing)}", file=sys.stderr)
        print("Run: bash scripts/run-result-clarification-v1-acceptance.sh", file=sys.stderr)
        return 1

    rule_rate = parse_rate(rule["passRate"])
    multipath_rate = parse_rate(multipath["passRate"])
    general_rate = parse_rate(general["passRate"])

    # State machine + convergence from rule-engine category F/G + multipath
    sm_cats = [c for c in rule.get("categoryStats", []) if c.get("category") in ("F", "G")]
    sm_rate = (
        sum(c["passed"] for c in sm_cats) / sum(c["total"] for c in sm_cats) * 100
        if sm_cats
        else multipath_rate
    )
    conv_cats = [c for c in rule.get("categoryStats", []) if c.get("category") == "G"]
    conv_rate = (
        conv_cats[0]["passed"] / conv_cats[0]["total"] * 100
        if conv_cats
        else multipath_rate
    )

    # Redteam state-machine errors
    rt_sm = next(
        (e for e in redteam.get("errorTypeStats", []) if "状态机" in e.get("errorType", "")),
        None,
    )
    if rt_sm:
        sm_rate = (sm_rate + parse_rate(rt_sm["passRate"])) / 2

    rt_conv = next(
        (e for e in redteam.get("errorTypeStats", []) if "收敛" in e.get("errorType", "")),
        None,
    )
    if rt_conv:
        conv_rate = (conv_rate + parse_rate(rt_conv["passRate"])) / 2

    rule_pts = score_from_rate(rule_rate, 25)
    question_pts = score_from_rate(multipath_rate, 30)
    sm_pts = score_from_rate(sm_rate, 20)
    conv_pts = score_from_rate(conv_rate, 15)
    gen_pts = score_from_rate(general_rate, 10)
    total = rule_pts + question_pts + sm_pts + conv_pts + gen_pts

    failed_cases: list[dict] = []
    for fc in general.get("failedCases", [])[:15]:
        failed_cases.append(
            {
                "id": fc.get("caseId"),
                "input": fc.get("input"),
                "category": fc.get("testCategory"),
                "module": fc.get("failureModule"),
                "reason": fc.get("failureReason"),
                "score": fc.get("score"),
            }
        )
    for fc in rule.get("topFailedCases", [])[:5]:
        failed_cases.append(
            {
                "id": fc.get("id"),
                "input": fc.get("input"),
                "category": fc.get("category"),
                "module": "规则引擎",
                "reason": ", ".join(fc.get("failureTypes", [])),
                "score": fc.get("score"),
            }
        )

    failure_types: list[str] = []
    for ft in general.get("failureTypes", []):
        failure_types.append(ft)
    for ft in redteam.get("mainFailureTypes", [])[:8]:
        failure_types.append(ft)

    suggested: list[str] = []
    for s in general.get("suggestedFixes", [])[:8]:
        suggested.append(s)
    for s in redteam.get("priorityFixTop10", [])[:5]:
        suggested.append(s)
    if total < 90:
        suggested.append(
            "扩展泛化语料到 10×100=1000（当前 generalization 仅 126 条），覆盖状态机/收敛专测"
        )
        suggested.append(
            "强化 semiSpecificCategoryPatterns：禁止 vision/emotion/模糊表达落入人生方向默认候选"
        )

    overall_pass = (
        rule_rate >= 90
        and multipath_rate >= 90
        and sm_rate >= 95
        and conv_rate >= 90
        and general_rate >= 85
        and total >= 90
    )

    report = {
        "totalScore": str(total),
        "ruleEngineScore": str(rule_pts),
        "questionEngineScore": str(question_pts),
        "stateMachineScore": str(sm_pts),
        "convergenceScore": str(conv_pts),
        "generalizationScore": str(gen_pts),
        "passRate": f"{total}.0%",
        "grade": grade(total),
        "isPassed": overall_pass,
        "componentPassRates": {
            "ruleEngine": f"{rule_rate:.1f}%",
            "questionEngine": f"{multipath_rate:.1f}%",
            "stateMachine": f"{sm_rate:.1f}%",
            "convergence": f"{conv_rate:.1f}%",
            "generalization": f"{general_rate:.1f}%",
        },
        "thresholds": {
            "ruleEngine": "≥90%",
            "questionEngine": "≥90%",
            "stateMachine": "≥95%",
            "convergence": "≥90%",
            "generalization": "≥85%",
            "totalScore": "≥90",
        },
        "failedCases": failed_cases,
        "failureTypes": failure_types[:20],
        "suggestedFixes": suggested[:15],
        "retestPlan": [
            "bash scripts/run-result-clarification-four-engine-test.sh",
            "bash scripts/run-result-clarification-rule-engine-regression.sh",
            "bash scripts/run-result-clarification-1000-multipath-regression.sh",
            "bash scripts/run-result-clarification-generalization-regression.sh",
            "bash scripts/run-result-clarification-redteam-regression.sh",
            "python3 scripts/aggregate-v1-acceptance-report.py",
        ],
    }

    out_dir = ARTIFACTS / "result-clarification-v1-acceptance"
    out_dir.mkdir(parents=True, exist_ok=True)
    out_path = out_dir / "latest-report.json"
    out_path.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    print(json.dumps(report, ensure_ascii=False, indent=2))
    return 0 if overall_pass else 1


if __name__ == "__main__":
    raise SystemExit(main())
