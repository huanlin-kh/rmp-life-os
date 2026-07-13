#!/usr/bin/env python3
"""Validate rule-engine case corpus integrity."""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CASES_PATH = ROOT / "scripts" / "result-clarification-rule-engine-cases.json"

data = json.loads(CASES_PATH.read_text(encoding="utf-8"))
cases = data["cases"]
meta = data["meta"]

errors: list[str] = []

if len(cases) != 100:
    errors.append(f"expected 100 cases, got {len(cases)}")

ids = [c["id"] for c in cases]
if sorted(ids) != list(range(1, 101)):
    errors.append(f"case ids not 1..100: {sorted(ids)}")

cats = {c["category"] for c in cases}
expected_cats = set(meta["categories"].keys())
if cats != expected_cats:
    errors.append(f"categories mismatch: {cats} vs {expected_cats}")

for cat, name in meta["categories"].items():
    count = sum(1 for c in cases if c["category"] == cat)
    if count != 10:
        errors.append(f"category {cat}({name}): expected 10, got {count}")

for c in cases:
    if not c.get("input"):
        errors.append(f"case {c['id']}: missing input")
    a = c.get("assertions", {})
    has_assertion = any(
        a.get(k) for k in [
            "expectedDomain", "expectedGoalLevel", "expectedInteractionNode",
            "requiredOptions", "forbiddenInOutput", "mustResetOldPath",
            "mustProceedToValidation", "expectedFinalContains", "mustNotContinueClarifying",
        ]
    )
    if not has_assertion:
        errors.append(f"case {c['id']}: no assertions")

if errors:
    print("FAIL")
    for e in errors:
        print(" -", e)
    sys.exit(1)

print(f"OK: {len(cases)} rule-engine cases, 10 categories × 10")
