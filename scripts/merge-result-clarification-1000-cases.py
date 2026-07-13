#!/usr/bin/env python3
"""Merge all batch case files into a unified corpus for 1000-case regression."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent

BATCH_FILES = [
    "result-clarification-100-cases.json",
    "result-clarification-60-cases-group6-8.json",
    "result-clarification-60-cases-group9-10.json",
    "result-clarification-60-cases-group11-12.json",
    "result-clarification-40-cases-301-340.json",
    "result-clarification-85-cases-realworld.json",
    "result-clarification-75-cases-lifestyle.json",
    "result-clarification-30-cases-direction.json",
    "result-clarification-35-cases-reallife.json",
    "result-clarification-60-cases-566-625.json",
    "result-clarification-35-cases-626-660.json",
    "result-clarification-40-cases-661-700.json",
    "result-clarification-60-cases-701-760.json",
    "result-clarification-60-cases-761-820.json",
    "result-clarification-60-cases-821-880.json",
    "result-clarification-60-cases-881-940.json",
    "result-clarification-60-cases-941-1000.json",
]

LEGACY_281_300 = ROOT / "result-clarification-300-cases.json"

EXECUTION_TERMS = [
    "服务定位", "客户来源", "交付流程", "学习计划", "预算安排", "时间安排",
    "话术", "清单", "打卡", "复盘", "每天做什么", "具体步骤", "行动方案",
    "选品", "上架", "出摊", "获客", "模考计划", "复习计划", "背诵计划",
    "训练计划", "饮食计划", "护肤计划", "沟通话术", "回应话术",
]

DIRECTION_REWRITES = {
    "我想做自由职业": ["技能接单型自由职业", "内容创作型自由职业", "咨询服务型自由职业", "远程工作型自由职业"],
    "我要创业": ["开线下店", "做线上生意", "做服务型创业", "做内容/个人IP创业"],
    "我想提高英语": ["英语考试", "英语口语", "英语阅读", "英语写作"],
}


def normalize_case(raw: dict) -> dict:
    case = {
        "id": raw["id"],
        "input": raw["input"],
        "expectedCategories": raw.get("expectedCategories", []),
        "forbiddenTerms": raw.get("forbiddenTerms", []),
        "mode": raw.get("mode", "singleTurn"),
        "priorTurns": raw.get("priorTurns", []),
    }
    if "requiredGroups" in raw:
        case["requiredGroups"] = raw["requiredGroups"]
    elif "requiredTerms" in raw:
        case["requiredGroups"] = [[t] for t in raw["requiredTerms"]]
    else:
        case["requiredGroups"] = []
    if "mustClarify" in raw:
        case["mustClarify"] = raw["mustClarify"]
    if "mustNotConfirm" in raw:
        case["mustNotConfirm"] = raw["mustNotConfirm"]
    if "mayProceedToValidation" in raw:
        case["mayProceedToValidation"] = raw["mayProceedToValidation"]
    if "goalType" in raw:
        case["goalType"] = raw["goalType"]
    if "firstOptions" in raw:
        case["firstOptions"] = raw["firstOptions"]
    if "nextStepMap" in raw:
        case["nextStepMap"] = raw["nextStepMap"]
    if "finalConvergenceRule" in raw:
        case["finalConvergenceRule"] = raw["finalConvergenceRule"]
    return case


from typing import Optional


def audit_execution_level(case: dict) -> Optional[dict]:
    groups = case.get("requiredGroups", [])
    flat = [g for group in groups for g in group]
    hits = [t for t in EXECUTION_TERMS if any(t in item for item in flat)]
    if not hits:
        return None
    return {"id": case["id"], "input": case["input"], "executionTerms": hits, "requiredGroups": groups}


def main():
    merged: dict[int, dict] = {}
    sources: dict[int, str] = {}

    for fname in BATCH_FILES:
        path = ROOT / fname
        if not path.exists():
            print(f"WARN missing {fname}")
            continue
        for raw in json.loads(path.read_text(encoding="utf-8")):
            case = normalize_case(raw)
            cid = case["id"]
            if cid in merged:
                print(f"WARN duplicate id {cid}: {sources[cid]} vs {fname}")
            merged[cid] = case
            sources[cid] = fname

    if LEGACY_281_300.exists():
        for raw in json.loads(LEGACY_281_300.read_text(encoding="utf-8")):
            cid = raw["id"]
            if 281 <= cid <= 300 and cid not in merged:
                merged[cid] = normalize_case(raw)
                sources[cid] = str(LEGACY_281_300.name)

    ordered = [merged[i] for i in sorted(merged)]
    missing = [i for i in range(1, 1001) if i not in merged]

    out_path = ROOT / "result-clarification-1000-cases.json"
    out_path.write_text(json.dumps(ordered, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    audit = [a for c in ordered if (a := audit_execution_level(c))]
    audit_path = ROOT.parent / "artifacts" / "result-clarification-1000-audit" / "execution-level-cases.json"
    audit_path.parent.mkdir(parents=True, exist_ok=True)
    audit_path.write_text(json.dumps(audit, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    meta = {
        "totalMerged": len(ordered),
        "missingIds": missing,
        "missingCount": len(missing),
        "executionLevelCaseCount": len(audit),
        "idRange": [ordered[0]["id"], ordered[-1]["id"]] if ordered else [],
    }
    meta_path = ROOT.parent / "artifacts" / "result-clarification-1000-audit" / "merge-meta.json"
    meta_path.write_text(json.dumps(meta, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(meta, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
