#!/usr/bin/env python3
"""Validate the random reality 1000-case result clarification corpus."""

from __future__ import annotations

import json
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CORPUS = ROOT / "scripts" / "result-clarification-random-reality-1000-cases.json"

REQUIRED_FIELDS = {
    "id",
    "input",
    "expectedCategories",
    "requiredGroups",
    "forbiddenTerms",
    "mode",
    "priorTurns",
    "mustClarify",
    "mustNotConfirm",
    "mayProceedToValidation",
    "goalType",
    "realityDomain",
    "scenarioPattern",
    "attributionHints",
}

REQUIRED_DOMAINS = {
    "考试",
    "财富",
    "健康",
    "恋爱",
    "家庭",
    "职业",
    "事业",
    "学习",
    "技能",
    "内容创作",
    "情绪",
    "人生方向",
    "产品",
}

MIN_GOAL_TYPES = {
    "direction": 350,
    "target": 100,
    "detail": 100,
    "component_node": 80,
    "direction_branch": 80,
}

MIN_MODES = {
    "singleTurn": 700,
    "convergence": 80,
    "newGoalReset": 40,
}

MIN_SCENARIOS = {
    "plain_goal": 100,
    "negative_correction": 60,
    "mixed_goal": 60,
    "emotion_fuzzy": 60,
    "metric_detail": 80,
    "role_target": 60,
    "new_goal_reset": 40,
    "multi_turn_convergence": 80,
}


def fail(message: str) -> None:
    print(f"FAIL random reality corpus: {message}", file=sys.stderr)
    sys.exit(1)


def main() -> int:
    if not CORPUS.is_file():
        fail(f"missing {CORPUS.relative_to(ROOT)}")

    cases = json.loads(CORPUS.read_text(encoding="utf-8"))
    if not isinstance(cases, list):
        fail("corpus root must be a JSON array")
    if len(cases) != 1000:
        fail(f"expected 1000 cases, got {len(cases)}")

    ids = [case.get("id") for case in cases]
    if ids != list(range(1, 1001)):
        fail("ids must be exactly 1...1000 in order")

    missing_fields: list[str] = []
    goal_counts: Counter[str] = Counter()
    mode_counts: Counter[str] = Counter()
    scenario_counts: Counter[str] = Counter()
    domain_counts: Counter[str] = Counter()

    for case in cases:
        absent = sorted(REQUIRED_FIELDS - set(case))
        if absent:
            missing_fields.append(f"#{case.get('id')}: {','.join(absent)}")
            continue
        if not case["input"].strip():
            fail(f"case #{case['id']} input is empty")
        if not case["expectedCategories"]:
            fail(f"case #{case['id']} expectedCategories is empty")
        if not isinstance(case["requiredGroups"], list):
            fail(f"case #{case['id']} requiredGroups must be an array")
        if not isinstance(case["forbiddenTerms"], list):
            fail(f"case #{case['id']} forbiddenTerms must be an array")
        if not isinstance(case["priorTurns"], list):
            fail(f"case #{case['id']} priorTurns must be an array")
        if not isinstance(case["attributionHints"], dict):
            fail(f"case #{case['id']} attributionHints must be an object")
        for key in ["expectedFailureType", "expectedModule", "assertionFocus"]:
            if not case["attributionHints"].get(key):
                fail(f"case #{case['id']} attributionHints.{key} is required")

        goal_counts[case["goalType"]] += 1
        mode_counts[case["mode"]] += 1
        scenario_counts[case["scenarioPattern"]] += 1
        for category in case["expectedCategories"]:
            domain_counts[category] += 1

        if case["mode"] == "newGoalReset" and not case["priorTurns"]:
            fail(f"case #{case['id']} newGoalReset requires priorTurns")
        if case["mode"] == "convergence" and len(case["priorTurns"]) < 1:
            fail(f"case #{case['id']} convergence requires at least one prior turn")

    if missing_fields:
        fail("missing fields: " + "; ".join(missing_fields[:10]))

    missing_domains = sorted(REQUIRED_DOMAINS - set(domain_counts))
    if missing_domains:
        fail(f"missing domain coverage: {', '.join(missing_domains)}")

    for goal_type, minimum in MIN_GOAL_TYPES.items():
        if goal_counts[goal_type] < minimum:
            fail(f"goalType {goal_type} has {goal_counts[goal_type]}, expected >= {minimum}")

    for mode, minimum in MIN_MODES.items():
        if mode_counts[mode] < minimum:
            fail(f"mode {mode} has {mode_counts[mode]}, expected >= {minimum}")

    for scenario, minimum in MIN_SCENARIOS.items():
        if scenario_counts[scenario] < minimum:
            fail(f"scenarioPattern {scenario} has {scenario_counts[scenario]}, expected >= {minimum}")

    print(
        "PASS random reality corpus: "
        f"1000 cases, {len(domain_counts)} domains, "
        f"goalTypes={dict(sorted(goal_counts.items()))}, "
        f"modes={dict(sorted(mode_counts.items()))}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
