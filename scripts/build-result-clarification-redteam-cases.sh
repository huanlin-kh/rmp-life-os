#!/bin/zsh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
python3 "$ROOT/scripts/generate-result-clarification-redteam-cases.py"
python3 "$ROOT/scripts/test-result-clarification-redteam-corpus.py"
