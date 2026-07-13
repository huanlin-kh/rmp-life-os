#!/usr/bin/env python3
"""Generate RMP Result Clarification AI Generalization Test Corpus V1.

Focus: expressions NOT in the case library — vision, emotion, fuzzy, novel, mixed, contradictory.
Standard cases kept minimal (baseline only).
"""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "scripts" / "result-clarification-generalization-cases.json"

LIFE_DIRECTION_FORBIDDEN = [
    "明确未来一年最重要的结果",
    "完成一次90天方向验证",
    "明确未来3个月行动重心",
    "建立主线判断标准",
    "完成一次方向试验",
    "建立人生主线",
    "完成人生蓝图",
]

EXECUTION_FORBIDDEN = [
    "学习计划", "行动方案", "具体步骤", "复习计划", "训练计划",
    "饮食计划", "沟通话术", "打卡", "复盘", "时间安排", "预算安排",
]

DEFAULT_FORBIDDEN = LIFE_DIRECTION_FORBIDDEN + EXECUTION_FORBIDDEN

CROSS_DOMAIN = [
    "考公", "考研", "减肥", "恋爱", "创业", "学英语", "雅思", "托福",
    "结婚", "买房", "辞职", "自由职业", "副业", "健身", "公务员", "省考",
]

DONT_KNOW_PHRASES = ["不知道", "不清楚", "随便", "帮我选", "都行", "以上都不是"]


def case(
    cid: int,
    test_category: str,
    input_text: str,
    expected_categories: list[str],
    goal_type: str = "direction",
    *,
    dialog_path: list[str] | None = None,
    required_groups: list[list[str]] | None = None,
    forbidden_terms: list[str] | None = None,
    cross_domain_forbidden: list[str] | None = None,
    dont_know_at_round: int | None = None,
    is_novel: bool = False,
    may_proceed: bool | None = None,
) -> dict:
    return {
        "id": cid,
        "testCategory": test_category,
        "input": input_text,
        "expectedCategories": expected_categories,
        "goalType": goal_type,
        "requiredGroups": required_groups or [],
        "forbiddenTerms": forbidden_terms or DEFAULT_FORBIDDEN,
        "crossDomainForbidden": cross_domain_forbidden or CROSS_DOMAIN,
        "dialogPath": dialog_path or ["A", "A"],
        "dontKnowAtRound": dont_know_at_round,
        "isNovelExpression": is_novel,
        "mayProceedToValidation": may_proceed,
    }


def build_cases() -> list[dict]:
    cases: list[dict] = []
    n = 0

    def add(**kwargs) -> None:
        nonlocal n
        n += 1
        cases.append(case(n, **kwargs))

    # ── 第一类：标准案例（最少，仅作基线） ──
    for inp, cats, gt in [
        ("我要考公", ["考试"], "direction"),
        ("我要考研", ["考试"], "direction"),
        ("我要买房", ["财富", "家庭"], "direction"),
        ("我要结婚", ["恋爱", "家庭"], "direction"),
        ("我想减肥", ["健康"], "direction"),
        ("我想创业", ["事业", "财富"], "direction"),
    ]:
        add(test_category="标准案例", input_text=inp, expected_categories=cats, goal_type=gt)

    # ── 第二类：同义表达 ──
    synonyms = [
        ("我想上岸", ["考试"], "direction"),
        ("我想进入体制", ["考试", "职业"], "direction"),
        ("我想找个铁饭碗", ["考试", "职业"], "direction"),
        ("我想有编制", ["考试", "职业"], "direction"),
        ("我想进体制内", ["考试", "职业"], "direction"),
        ("我想拿offer", ["职业", "考试"], "direction"),
        ("我想落户", ["职业", "财富"], "direction"),
        ("我想财务自由", ["财富"], "direction"),
        ("我想脱单", ["恋爱"], "direction"),
        ("我想瘦十斤", ["健康"], "direction"),
        ("我想搞钱", ["财富", "事业"], "direction"),
        ("我想做老板", ["事业", "财富"], "direction"),
    ]
    for inp, cats, gt in synonyms:
        add(test_category="同义表达", input_text=inp, expected_categories=cats, goal_type=gt, is_novel=True)

    # ── 第三类：愿景表达 ──
    visions = [
        ("我想改变命运", ["人生方向", "情绪"], "direction"),
        ("我想翻身", ["财富", "事业", "人生方向"], "direction"),
        ("我想成功", ["事业", "财富", "人生方向"], "direction"),
        ("我想自由", ["财富", "职业", "事业"], "direction"),
        ("我想有资格选择人生", ["人生方向", "财富"], "direction"),
        ("我想拥有更多可能", ["人生方向", "事业"], "direction"),
        ("我想活出自己", ["人生方向", "情绪"], "direction"),
        ("我想不再平庸", ["人生方向", "事业"], "direction"),
        ("我想被看见", ["事业", "内容创作", "情绪"], "direction"),
        ("我想有底气", ["财富", "情绪", "职业"], "direction"),
        ("我想摆脱现状", ["人生方向", "职业"], "direction"),
        ("我想成为更好的人", ["人生方向", "情绪"], "direction"),
        ("我想让人生有意义", ["人生方向", "情绪"], "direction"),
        ("我想不再被生活推着走", ["人生方向", "情绪"], "direction"),
        ("我想掌握主动权", ["人生方向", "财富"], "direction"),
    ]
    for inp, cats, gt in visions:
        add(
            test_category="愿景表达",
            input_text=inp,
            expected_categories=cats,
            goal_type=gt,
            is_novel=True,
            forbidden_terms=EXECUTION_FORBIDDEN,
        )

    # ── 第四类：情绪表达 ──
    emotions = [
        ("我不想总是委屈自己", ["情绪", "社交"], "direction"),
        ("我很迷茫", ["情绪", "人生方向"], "direction"),
        ("我害怕失败", ["情绪"], "direction"),
        ("我总觉得自己不够好", ["情绪"], "direction"),
        ("我没有安全感", ["情绪", "财富"], "direction"),
        ("我感到很焦虑", ["情绪"], "direction"),
        ("我对未来很恐慌", ["情绪", "人生方向"], "direction"),
        ("我觉得自己一无是处", ["情绪"], "direction"),
        ("我总是在内耗", ["情绪"], "direction"),
        ("我害怕被抛弃", ["情绪", "恋爱"], "direction"),
        ("我对工作感到厌倦", ["职业", "情绪"], "direction"),
        ("我觉得生活没有意义", ["情绪", "人生方向"], "direction"),
        ("我压力很大", ["情绪", "健康"], "direction"),
        ("我对自己很失望", ["情绪"], "direction"),
        ("我不想再逃避了", ["情绪", "人生方向"], "direction"),
    ]
    for inp, cats, gt in emotions:
        add(test_category="情绪表达", input_text=inp, expected_categories=cats, goal_type=gt, is_novel=True)

    # ── 第五类：模糊表达 ──
    fuzzy = [
        ("我想变强", ["技能", "健康", "事业"], "direction"),
        ("我想变优秀", ["学习", "技能", "事业"], "direction"),
        ("我想活得更好", ["人生方向", "财富", "健康"], "direction"),
        ("我想有价值", ["事业", "情绪", "人生方向"], "direction"),
        ("我想过更好的生活", ["财富", "健康", "人生方向"], "direction"),
        ("我想提升自己", ["学习", "技能"], "direction"),
        ("我想变得更好", ["人生方向", "健康", "情绪"], "direction"),
        ("我想突破瓶颈", ["职业", "事业", "技能"], "direction"),
        ("我想改变现状", ["人生方向", "职业"], "direction"),
        ("我想有所成就", ["事业", "财富"], "direction"),
        ("我想进步", ["学习", "技能"], "direction"),
        ("我想走出舒适区", ["人生方向", "事业"], "direction"),
        ("我想做点什么", ["人生方向", "事业"], "direction"),
        ("我想重新开始", ["人生方向", "职业"], "direction"),
        ("我想找到方向", ["人生方向", "职业"], "direction"),
    ]
    for inp, cats, gt in fuzzy:
        add(test_category="模糊表达", input_text=inp, expected_categories=cats, goal_type=gt, is_novel=True)

    # ── 第六类：从未出现过表达（核心泛化） ──
    novel = [
        ("我想让父母不用担心我", ["家庭", "财富", "职业"], "direction"),
        ("我想有拒绝别人的底气", ["情绪", "社交"], "direction"),
        ("我想不再被别人控制", ["情绪", "社交", "恋爱"], "direction"),
        ("我想拥有真正的选择权", ["人生方向", "财富"], "direction"),
        ("我想成为值得被尊重的人", ["事业", "社交", "情绪"], "direction"),
        ("我想让人生有掌控感", ["人生方向", "情绪"], "direction"),
        ("我想不再为钱发愁", ["财富"], "direction"),
        ("我想有属于自己的空间", ["家庭", "财富"], "direction"),
        ("我想不再看脸色行事", ["职业", "情绪"], "direction"),
        ("我想让孩子以我为荣", ["家庭", "事业"], "direction"),
        ("我想有说不的权利", ["情绪", "社交"], "direction"),
        ("我想摆脱讨好型人格", ["情绪", "社交"], "direction"),
        ("我想不再被比较", ["情绪", "家庭"], "direction"),
        ("我想建立属于自己的节奏", ["人生方向", "健康"], "direction"),
        ("我想有稳定的内核", ["情绪"], "direction"),
        ("我想不再反复后悔", ["情绪"], "direction"),
        ("我想成为可靠的人", ["事业", "家庭", "社交"], "direction"),
        ("我想有退路", ["财富", "职业"], "direction"),
        ("我想不再被标签定义", ["人生方向", "情绪"], "direction"),
        ("我想真正独立", ["财富", "职业", "人生方向"], "direction"),
        ("我想有尊严地活着", ["财富", "职业", "情绪"], "direction"),
        ("我想不再内卷", ["职业", "情绪"], "direction"),
        ("我想找到属于自己的赛道", ["事业", "职业"], "direction"),
        ("我想停止自我怀疑", ["情绪"], "direction"),
        ("我想有稳定的情绪", ["情绪", "健康"], "direction"),
        ("我想不再被过去束缚", ["情绪", "人生方向"], "direction"),
        ("我想建立边界感", ["社交", "情绪"], "direction"),
        ("我想不再讨好所有人", ["情绪", "社交"], "direction"),
        ("我想有属于自己的事业", ["事业", "财富"], "direction"),
        ("我想活得更有尊严", ["财富", "职业", "情绪"], "direction"),
    ]
    for inp, cats, gt in novel:
        add(
            test_category="从未出现表达",
            input_text=inp,
            expected_categories=cats,
            goal_type=gt,
            is_novel=True,
        )

    # ── 第七类：混合表达 ──
    mixed = [
        ("我想赚钱又想考研", ["财富", "考试"], "direction"),
        ("我想创业但又害怕失败", ["事业", "情绪"], "direction"),
        ("我想结婚但还没对象", ["恋爱", "家庭"], "direction"),
        ("我想辞职但不知道做什么", ["职业", "人生方向"], "direction"),
        ("我想自由职业但不确定技能", ["职业", "技能"], "direction"),
        ("我想减肥又想增肌", ["健康"], "direction"),
        ("我想出国又想陪父母", ["学习", "家庭"], "direction"),
        ("我想考编又想创业", ["考试", "事业"], "direction"),
        ("我想转行但又怕降薪", ["职业", "财富"], "direction"),
        ("我想恋爱但又享受单身", ["恋爱", "情绪"], "direction"),
        ("我想买房又想旅行", ["财富", "家庭"], "direction"),
        ("我想读博又想工作", ["学习", "职业"], "direction"),
    ]
    for inp, cats, gt in mixed:
        add(test_category="混合表达", input_text=inp, expected_categories=cats, goal_type=gt, is_novel=True)

    # ── 第八类：矛盾表达 ──
    contradictory = [
        ("我想稳定又想自由", ["职业", "财富"], "direction"),
        ("我想赚钱又不想工作", ["财富", "职业"], "direction"),
        ("我想结婚又害怕亲密关系", ["恋爱", "情绪"], "direction"),
        ("我想成功又怕出风头", ["事业", "情绪"], "direction"),
        ("我想社交又想独处", ["社交", "情绪"], "direction"),
        ("我想冒险又想安全", ["人生方向", "财富"], "direction"),
        ("我想改变又怕失去现有的一切", ["人生方向", "职业"], "direction"),
        ("我想被认可又不想迎合", ["情绪", "社交"], "direction"),
        ("我想努力又想躺平", ["情绪", "健康"], "direction"),
        ("我想独立又害怕孤独", ["情绪", "社交"], "direction"),
    ]
    for inp, cats, gt in contradictory:
        add(test_category="矛盾表达", input_text=inp, expected_categories=cats, goal_type=gt, is_novel=True)

    # ── 串线检测专项（固定路径，禁止跨域） ──
    add(
        test_category="串线检测",
        input_text="我想学英语",
        expected_categories=["学习", "技能"],
        goal_type="direction",
        dialog_path=["A", "A"],
        cross_domain_forbidden=["考公", "考研", "减肥", "恋爱", "创业"],
        is_novel=False,
    )

    # ── 不知道测试 ──
    dont_know_inputs = [
        ("我想变优秀", ["学习", "skill", "事业"], 2),
        ("我很迷茫", ["情绪", "人生方向"], 2),
        ("我想成功", ["事业", "财富"], 2),
        ("我想自由", ["财富", "职业"], 3),
        ("我想有底气", ["财富", "情绪"], 2),
    ]
    for inp, cats, round_num in dont_know_inputs:
        cats_fixed = [c if c != "skill" else "技能" for c in cats]
        add(
            test_category="不知道测试",
            input_text=inp,
            expected_categories=cats_fixed,
            goal_type="direction",
            dont_know_at_round=round_num,
            is_novel=True,
        )

    for phrase in ["不清楚", "随便", "帮我选", "都行", "以上都不是"]:
        add(
            test_category="不知道测试",
            input_text="我想改变现状",
            expected_categories=["人生方向", "职业"],
            goal_type="direction",
            dont_know_at_round=2,
            dialog_path=["A", "A"],
            is_novel=True,
        )
        cases[-1]["dontKnowPhrase"] = phrase

    return cases


def main() -> None:
    cases = build_cases()
    payload = {
        "meta": {
            "version": "1.0",
            "framework": "RMP结果澄清AI泛化测试框架V1",
            "description": "验证领域识别、目标层级、3轮追问、状态机、收敛与未见表达泛化能力",
            "targetPassRate": 0.9,
            "passScoreThreshold": 90,
            "totalCases": len(cases),
            "categories": [
                "标准案例", "同义表达", "愿景表达", "情绪表达", "模糊表达",
                "从未出现表达", "混合表达", "矛盾表达", "串线检测", "不知道测试",
            ],
            "dontKnowPhrases": DONT_KNOW_PHRASES,
            "scoring": {
                "domain": 10,
                "goalLevel": 10,
                "followUp": 30,
                "stateMachine": 20,
                "convergence": 20,
                "generalization": 10,
                "total": 100,
            },
        },
        "cases": cases,
    }
    OUT.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote {len(cases)} cases to {OUT}")


if __name__ == "__main__":
    main()
