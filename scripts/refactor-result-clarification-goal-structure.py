#!/usr/bin/env python3
"""Batch refactor 1000 result-clarification cases to direction/target/detail structure."""
from __future__ import annotations

import json
import re
import subprocess
from pathlib import Path
from typing import Any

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
LEGACY = ROOT / "result-clarification-300-cases.json"

EXECUTION_FORBIDDEN = [
    "服务定位", "客户来源", "交付流程", "学习计划", "预算安排", "时间安排",
    "话术", "清单", "打卡", "复盘", "每天做什么", "具体步骤", "行动方案",
    "选品", "上架", "出摊", "获客", "设置闹钟", "制定计划", "沟通模板",
    "执行路径", "找资料", "准备材料", "写简历", "约时间", "回应话术",
]

DIRECTION_DO_BLOCK = ["自由职业", "副业", "电商", "提升自己", "变优秀", "找方向", "赚钱", "挣钱", "发财"]

TARGET_MARKERS = [
    "成为", "考上", "考取", "进入", "获得", "买", "出版", "创建", "结婚",
    "移民", "留学", "上岸", "录取", "脱单", "开花店", "开咖啡店", "开网店",
    "直播带货", "开店", "当律师", "当老师", "当医生", "做律师", "做老师",
]

DIRECTION_MARKERS = [
    "赚钱", "挣钱", "发财", "副业", "创业", "自由职业", "提升自己", "找方向",
    "不知道做什么", "不知道干什么", "换工作", "学技能", "变优秀", "自由",
    "选择权", "未来规划", "发展", "成长", "提高英语", "学英语", "做自由职业",
    "抽象", "成功", "优秀", "翻身", "人生方向",
]

DETAIL_SIGNALS = [
    "每天", "每周", "每月", "连续", "小时", "分钟", "点前", "点后",
    "万", "元", "kg", "斤", "分", "%", "用户", "粉丝", "留存", "付费",
]

DIRECTION_PRESETS: dict[str, list[list[str]]] = {
    "我想赚钱": [["上班收入", "上班"], ["自由职业"], ["创业收入", "创业"], ["投资收入", "投资"]],
    "我想做副业": [["技能接单", "接单"], ["内容创作", "内容"], ["电商"], ["本地服务", "服务"]],
    "我想做自由职业": [
        ["技能接单型", "接单"], ["内容创作型", "内容"], ["咨询服务型", "咨询"], ["远程工作型", "远程"],
    ],
    "我想创业": [["开线下店", "线下"], ["线上生意", "线上"], ["服务型创业", "服务"], ["内容", "IP"]],
    "我想提高自己": [["职业能力", "职业"], ["身体健康", "健康"], ["社交能力", "社交"], ["财富能力", "财富"]],
    "我想提升自己": [["职业能力", "职业"], ["身体健康", "健康"], ["社交能力", "社交"], ["财富能力", "财富"]],
    "我想提高英语": [["英语考试", "考试"], ["英语口语", "口语"], ["英语阅读", "阅读"], ["英语写作", "写作"]],
}

TARGET_COMPONENTS: dict[str, list[list[str]]] = {
    "健身教练": [["资格", "认证"], ["训练", "指导"], ["带练", "经验"], ["岗位", "客户"]],
    "考研上岸": [["初试过线", "初试"], ["专业课", "达标"], ["复试"], ["录取"]],
    "开咖啡店": [["店铺", "类型"], ["开店", "准备"], ["客流"], ["盈利"]],
    "开花店": [["店铺", "类型"], ["开店", "准备"], ["客流"], ["盈利"]],
    "开网店": [["第一单"], ["月销售", "销售额"], ["商品", "验证"], ["稳定成交", "成交"]],
    "直播带货": [["开播"], ["成交"], ["带货", "收入"], ["迭代", "优化"]],
}

DIRECTION_BRANCH_INPUTS: dict[str, list[list[str]]] = {
    "考公上岸": [["国考", "录取"], ["省考"], ["事业编"], ["选调"]],
    "考公": [["国考", "录取"], ["省考"], ["事业编"], ["选调"]],
    "考证": [["教师资格"], ["心理"], ["会计"], ["法律"]],
    "拿证": [["教资", "教师资格"], ["cpa", "会计"], ["法考", "法律"], ["其他证书"]],
    "创业": [["开店", "线下"], ["电商", "线上"], ["自媒体", "内容"], ["咨询", "服务"]],
    "上岸": [["考研上岸"], ["考公上岸"], ["考编"], ["事业编"]],
    "录取": [["研究生录取"], ["公务员录取"], ["学校录取"], ["岗位录取"]],
}

COMPONENT_NODE_INPUTS = set(TARGET_COMPONENTS.keys())

DETAIL_STANDARDS: dict[str, list[list[str]]] = {
    "专注6小时": [["连续7天", "7天"], ["连续30天", "30天"], ["工作日"], ["每周累计", "累计"]],
    "存10万": [["6个月"], ["12个月"], ["24个月"], ["自定义", "时间"]],
    "减到60kg": [["8周"], ["12周"], ["16周"], ["自定义", "周期"]],
    "连续30天复盘": [["连续7天", "7天"], ["连续30天", "30天"], ["连续90天", "90天"], ["自定义", "周期"]],
    "每天专注6小时": [["连续7天", "7天"], ["连续30天", "30天"], ["工作日"], ["每周累计", "累计"]],
}


CASE_GOAL_TYPE_OVERRIDES: dict[int, str] = {
    62: "component_node",
    159: "component_node",
    232: "component_node",
    326: "component_node",
    755: "direction",
    859: "direction",
}


def effective_input(inp: str) -> str:
    for marker in ["下一句输入", "突然说", "输入"]:
        if marker in inp:
            tail = inp.split(marker, 1)[-1].strip().strip("“”\"")
            if tail:
                inp = tail
    if "不是" in inp:
        inp = inp.split("不是", 1)[0].strip()
    return inp


def classify_goal_type(inp: str) -> str:
    raw = inp
    inp = effective_input(inp)
    corpus = inp.lower()
    if "具体是" in inp:
        tail = inp.split("具体是", 1)[-1].lower()
        if any(k in tail for k in ["开线下店", "开咖啡店", "开花店", "开网店", "健身教练", "考研"]):
            return "component_node"
    for key in COMPONENT_NODE_INPUTS:
        if key.lower() in corpus and "具体是" not in inp:
            # 仅当未收窄到具体子路线时才走组成节点
            if key == "创业":
                continue
            return "component_node"
    for key in DIRECTION_BRANCH_INPUTS:
        if key.lower() in corpus:
            return "direction_branch"
    if any(d in corpus for d in DIRECTION_DO_BLOCK) and "成为" not in corpus:
        return "direction"
    target_first = [
        "成为", "考上", "考取", "上岸", "结婚", "出版", "获得", "买", "完成", "录取",
        "脱单", "移民", "留学", "开店", "直播带货", "上线", "报告", "少吵架",
    ]
    if any(m in corpus for m in target_first):
        return "component_node"
    detail_hit = any(s in corpus for s in DETAIL_SIGNALS) or bool(re.search(r"\d", corpus))
    if detail_hit and not any(m in corpus for m in target_first):
        return "detail"
    if any(m in corpus for m in DIRECTION_MARKERS):
        return "direction"
    if any(m in corpus for m in ["分手", "烂桃花", "分辨", "判断"]):
        return "direction"
    return "direction"


def branch_groups(inp: str) -> list[list[str]]:
    corpus = inp.lower()
    for key, groups in DIRECTION_BRANCH_INPUTS.items():
        if key.lower() in corpus:
            return groups
    return direction_groups(inp, None)


def component_groups(inp: str) -> list[list[str]]:
    corpus = inp.lower()
    for key, groups in TARGET_COMPONENTS.items():
        if key.lower() in corpus:
            return [["是", "目标"], ["包含", "通常"]] + groups
    return target_groups(inp)


def normalize_case(raw: dict[str, Any]) -> dict[str, Any]:
    case = dict(raw)
    if "requiredGroups" not in case and "requiredTerms" in case:
        case["requiredGroups"] = [[t] for t in case["requiredTerms"]]
    return case


def target_groups(inp: str) -> list[list[str]]:
    corpus = inp.lower()
    for key, groups in TARGET_COMPONENTS.items():
        if key.lower() in corpus:
            return [["是", "目标"], ["包含", "通常"]] + groups
    return [
        ["是", "目标"],
        ["包含", "通常"],
        ["核心", "能力"],
        ["关键", "资源"],
        ["实际", "经验"],
    ]


def detail_groups(inp: str) -> list[list[str]]:
    for key, groups in DETAIL_STANDARDS.items():
        if key.lower() in inp.lower():
            return [["达成标准", "达成"], ["理解", "目标"]] + groups
    return [
        ["达成标准", "达成"],
        ["理解", "目标"],
        ["连续7天", "7天"],
        ["连续30天", "30天"],
        ["自定义", "标准"],
    ]


def direction_groups(inp: str, existing: list[list[str]] | None) -> list[list[str]]:
    for key, groups in DIRECTION_PRESETS.items():
        if key in inp:
            return groups
    if existing and len(existing) >= 3:
        cleaned = []
        for g in existing:
            joined = "".join(g)
            if any(ex in joined for ex in EXECUTION_FORBIDDEN):
                continue
            cleaned.append(g)
        if len(cleaned) >= 3:
            return cleaned
    # preserve legacy groups when present
    if existing:
        return existing
    return [["方向", "选择"], ["互斥"], ["A", "B"]]


def rewrite_case(case: dict[str, Any]) -> dict[str, Any]:
    inp = case["input"]
    cid = case.get("id", 0)
    gt = CASE_GOAL_TYPE_OVERRIDES.get(cid, classify_goal_type(inp))
    case["goalType"] = gt

    if gt == "component_node":
        case["requiredGroups"] = component_groups(inp)
        case["mustNotConfirm"] = True
        case.pop("mayProceedToValidation", None)
    elif gt == "direction_branch":
        case["requiredGroups"] = branch_groups(inp)
        case.pop("mustNotConfirm", None)
        case.pop("mayProceedToValidation", None)
        forbidden = case.get("forbiddenTerms") or []
        case["forbiddenTerms"] = list(dict.fromkeys([*forbidden, "✓", "通常包含", "是，这就是我的目标"]))
    elif gt == "detail":
        case["requiredGroups"] = detail_groups(inp)
    else:
        existing = case.get("requiredGroups") or []
        case["requiredGroups"] = direction_groups(inp, existing)

    forbidden = list(dict.fromkeys([*(case.get("forbiddenTerms") or []), *EXECUTION_FORBIDDEN]))
    case["forbiddenTerms"] = [t for t in forbidden if t not in inp]
    return case


def process_file(path: Path) -> int:
    if not path.exists():
        return 0
    raw = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(raw, list):
        return 0
    out = [rewrite_case(normalize_case(c)) for c in raw]
    path.write_text(json.dumps(out, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return len(out)


def main() -> None:
    total = 0
    for fname in BATCH_FILES:
        n = process_file(ROOT / fname)
        total += n
        print(f"  {fname}: {n}")
    if LEGACY.exists():
        raw = json.loads(LEGACY.read_text(encoding="utf-8"))
        out = [rewrite_case(normalize_case(c)) for c in raw if 281 <= c.get("id", 0) <= 300 or c.get("id") in range(1, 281)]
        # only rewrite ids that appear in merge - rewrite all in legacy for consistency
        out_all = [rewrite_case(normalize_case(c)) for c in raw]
        LEGACY.write_text(json.dumps(out_all, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        print(f"  {LEGACY.name}: {len(out_all)}")

    subprocess.run(["python3", str(ROOT / "merge-result-clarification-1000-cases.py")], check=True)

    merged = json.loads((ROOT / "result-clarification-1000-cases.json").read_text())
    counts = {}
    for c in merged:
        counts[c.get("goalType", "?")] = counts.get(c.get("goalType", "?"), 0) + 1
    print(f"Total cases processed in batches: {total}")
    print("goalType distribution:", counts)


if __name__ == "__main__":
    main()
