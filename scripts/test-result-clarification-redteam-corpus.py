#!/usr/bin/env python3
"""Integrity check for 400-case red-team corpus."""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
CASES = ROOT / "result-clarification-redteam-cases.json"

payload = json.loads(CASES.read_text(encoding="utf-8"))
cases = payload["cases"]
meta = payload["meta"]

errors = []
if len(cases) != 400:
    errors.append(f"expected 400 cases, got {len(cases)}")
if len(meta.get("errorTypes", [])) != 20:
    errors.append(f"expected 20 error types, got {len(meta.get('errorTypes', []))}")
ids = [c["id"] for c in cases]
if sorted(ids) != list(range(1, 401)):
    errors.append("case ids must be 1..400")
for c in cases:
    if not c.get("input"):
        errors.append(f"case {c['id']} missing input")
    if not c.get("expectedCategories"):
        errors.append(f"case {c['id']} missing expectedCategories")
    if not c.get("errorType"):
        errors.append(f"case {c['id']} missing errorType")

from collections import Counter
by_type = Counter(c["errorType"] for c in cases)
for et, count in by_type.items():
    if count != 20:
        errors.append(f"{et} has {count} cases, expected 20")

if errors:
    for e in errors:
        print(f"FAIL: {e}", file=sys.stderr)
    sys.exit(1)

print(f"OK: {len(cases)} red-team cases, {len(by_type)} error types")
