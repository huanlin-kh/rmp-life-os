#!/usr/bin/env python3
"""Merge abstract-input batch JSON files into ResultClarificationAbstractInputs.json."""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BATCH_DIR = ROOT / "scripts" / "abstract-input-batches"
OUT = ROOT / "mylifeos" / "mylifeos" / "Data" / "ResultClarificationAbstractInputs.json"

CATEGORY_TO_ID = {
    "财富": "wealth",
    "事业": "career",
    "产品": "product",
    "职业": "career_development",
    "学习": "learning",
    "考试": "exam",
    "技能": "skill",
    "健康": "health",
    "减肥": "weight_loss",
    "恋爱": "dating",
    "社交": "social",
    "家庭": "family",
    "情绪": "emotion",
    "内容创作": "content_creation",
    "人生方向": "life_direction",
}


def main() -> None:
    merged: dict[str, str] = {}
    for path in sorted(BATCH_DIR.glob("batch*.json")):
        items = json.loads(path.read_text(encoding="utf-8"))
        for item in items:
            expr = str(item["abstractInput"]).strip()
            cat = str(item["category"]).strip()
            if not expr or not cat:
                continue
            cat_id = CATEGORY_TO_ID.get(cat)
            if not cat_id:
                raise ValueError(f"Unknown category {cat!r} in {path.name} for {expr!r}")
            merged[expr] = cat_id

    records = [
        {"abstractInput": expr, "categoryId": cat_id}
        for expr, cat_id in sorted(merged.items(), key=lambda x: (-len(x[0]), x[0]))
    ]

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(records, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Wrote {len(records)} entries -> {OUT}")


if __name__ == "__main__":
    main()
