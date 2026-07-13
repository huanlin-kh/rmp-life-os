#!/usr/bin/env python3
"""Source-level checks for the random reality 1000 regression runner."""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MAIN = ROOT / "scripts" / "result-clarification-1000-regression-main.swift"
RUNNER = ROOT / "scripts" / "run-result-clarification-random-reality-1000-regression.sh"
ATTRIBUTION = ROOT / "scripts" / "summarize-result-clarification-attribution.py"


def fail(message: str) -> None:
    print(f"FAIL random reality runner: {message}", file=sys.stderr)
    sys.exit(1)


def main() -> int:
    main_source = MAIN.read_text(encoding="utf-8")
    if "casePathArgument" not in main_source:
        fail("Swift 1000 runner must accept a casePathArgument")
    if "reportPathArgument" not in main_source:
        fail("Swift 1000 runner must accept a reportPathArgument")
    if "cases.count" not in main_source:
        fail("Swift 1000 runner must report the decoded case count")
    if "let score = min(10, breakdown.values.reduce(0, +))" not in main_source:
        fail("Swift 1000 runner must cap scores at 10")
    for expected in [
        "return requiredHit && !turn.canProceedToValidation",
        "return requiredHit && validationReady",
        "let structureText = output + turn.state.draftGoal + turn.state.currentNode + turn.state.pendingOptions.joined()",
    ]:
        if expected not in main_source:
            fail(f"Swift 1000 runner must score goal structure from preserved required groups: {expected}")

    if not RUNNER.is_file():
        fail("missing random reality run script")
    runner_source = RUNNER.read_text(encoding="utf-8")
    for expected in [
        "generate-result-clarification-random-reality-1000-cases.py",
        "test-result-clarification-random-reality-1000-corpus.py",
        "result-clarification-random-reality-1000-cases.json",
        "artifacts/result-clarification-random-reality-1000-regression",
        "summarize-result-clarification-attribution.py",
    ]:
        if expected not in runner_source:
            fail(f"run script must reference {expected}")

    if not ATTRIBUTION.is_file():
        fail("missing attribution summarizer")
    attribution_source = ATTRIBUTION.read_text(encoding="utf-8")
    for expected in [
        "expectedFailureType",
        "expectedModule",
        "assertionFocus",
        "latest-attribution.json",
    ]:
        if expected not in attribution_source:
            fail(f"attribution summarizer must reference {expected}")

    print("PASS random reality runner source checks")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
