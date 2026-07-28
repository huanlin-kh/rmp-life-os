#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE="$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyUserDefaultsSource.swift"
REPOSITORY="$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyReadOnlyRepository.swift"

OUTPUT="$(bash "$ROOT/scripts/run-planning-legacy-userdefaults-swiftc.sh")"
python3 - "$OUTPUT" "$SOURCE" "$REPOSITORY" <<'PY'
import json, pathlib, re, sys
summary = json.loads(sys.argv[1])
if summary["failures"] or summary["casesPassed"] != 10:
    raise SystemExit(f"unexpected Swift summary: {summary}")
source = pathlib.Path(sys.argv[2]).read_text()
repository = pathlib.Path(sys.argv[3]).read_text()
for forbidden in [r"\.set\(", r"\.removeObject\(", r"\.synchronize\("]:
    if re.search(forbidden, source + repository):
        raise SystemExit(f"write API found: {forbidden}")
if "localizedLowercase" in source:
    raise SystemExit("locale-dependent title normalization found")
protocol_match = re.search(r"protocol PlanningLegacyUserDefaultsDataSource[\s\S]*?\n}", source)
if not protocol_match or "expeditionBlueprintData" not in protocol_match.group(0):
    raise SystemExit("narrow read-only data source protocol missing")
print(json.dumps(summary, sort_keys=True))
PY
