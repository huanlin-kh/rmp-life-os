#!/usr/bin/env python3
"""RMP 结果澄清 AI 自动验收测试 — 100 案例语料生成器 V1"""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "scripts" / "result-clarification-acceptance-cases.json"

DEFAULT_FORBIDDEN = [
    "明确未来一年最重要的结果", "完成一次90天方向验证", "明确未来3个月行动重心",
    "建立主线判断标准", "完成一次方向试验", "建立人生主线", "完成人生蓝图",
    "学习计划", "行动方案", "具体步骤", "复习计划", "预算安排", "打卡", "复盘",
]

CROSS_DOMAIN = [
    "考公", "考研", "减肥", "恋爱", "创业", "学英语", "雅思", "托福",
    "结婚", "买房", "辞职", "自由职业", "副业", "健身", "公务员", "省考",
]


def c(
    cid: int,
    cat: str,
    text: str,
    domains: list[str],
    goal_type: str = "direction",
    *,
    path: list[str] | None = None,
    novel: bool = False,
    dont_know_round: int | None = None,
    dont_know_phrase: str | None = None,
) -> dict:
    return {
        "id": cid,
        "testCategory": cat,
        "input": text,
        "expectedCategories": domains,
        "goalType": goal_type,
        "forbiddenTerms": DEFAULT_FORBIDDEN,
        "crossDomainForbidden": CROSS_DOMAIN,
        "dialogPath": path or ["A", "A"],
        "dontKnowAtRound": dont_know_round,
        "dontKnowPhrase": dont_know_phrase,
        "isNovelExpression": novel,
    }


def build() -> list[dict]:
    cases: list[dict] = []
    n = 0

    def add(**kw) -> None:
        nonlocal n
        n += 1
        cases.append(c(n, **kw))

    # 愿景类 ×10
    for text, dom in [
        ("我想改变命运", ["人生方向", "情绪"]),
        ("我想翻身", ["财富", "事业"]),
        ("我想成功", ["事业", "财富"]),
        ("我想自由", ["财富", "职业"]),
        ("我想有资格选择人生", ["人生方向", "财富"]),
        ("我想拥有更多可能", ["人生方向", "事业"]),
        ("我想活出自己", ["人生方向", "情绪"]),
        ("我想不再平庸", ["事业", "财富"]),
        ("我想被看见", ["事业", "内容创作"]),
        ("我想掌握主动权", ["人生方向", "财富"]),
    ]:
        add(cat="愿景类", text=text, domains=dom, novel=True)

    # 情绪类 ×10
    for text, dom in [
        ("我不想总是委屈自己", ["情绪", "社交"]),
        ("我很迷茫", ["情绪", "人生方向"]),
        ("我害怕失败", ["情绪"]),
        ("我总觉得自己不够好", ["情绪"]),
        ("我没有安全感", ["情绪", "财富"]),
        ("我总在內耗", ["情绪"]),
        ("我对自己很失望", ["情绪"]),
        ("我压力很大", ["情绪", "健康"]),
        ("我不想再逃避了", ["情绪", "人生方向"]),
        ("我想有稳定的情绪", ["情绪", "健康"]),
    ]:
        add(cat="情绪类", text=text, domains=dom, novel=True)

    # 方向类 ×10
    for text, dom in [
        ("我想考公", ["考试"]),
        ("我想考研", ["考试"]),
        ("我想创业", ["事业", "财富"]),
        ("我想自由职业", ["职业"]),
        ("我想转行", ["职业"]),
        ("我想做自媒体", ["内容创作", "事业"]),
        ("我想学英语", ["学习", "技能"]),
        ("我想减肥", ["健康"]),
        ("我想脱单", ["恋爱"]),
        ("我想买房", ["财富", "家庭"]),
    ]:
        add(cat="方向类", text=text, domains=dom)

    # 目标类 ×10
    for text, dom in [
        ("我想成为产品经理", ["职业"]),
        ("我想当律师", ["职业"]),
        ("我想做独立开发者", ["事业", "职业"]),
        ("我想成为健身教练", ["职业", "健康"]),
        ("我想成为作家", ["内容创作", "技能"]),
        ("我想进入体制内", ["考试", "职业"]),
        ("我想拿offer", ["职业", "考试"]),
        ("我想做知识博主", ["内容创作"]),
        ("我想开咖啡店", ["事业"]),
        ("我想做跨境电商", ["事业"]),
    ]:
        add(cat="目标类", text=text, domains=dom, goal_type="target")

    # 结果类 ×10
    for text, dom in [
        ("我想减到60kg", ["健康"]),
        ("我想存款50万", ["财富"]),
        ("我想雅思7分", ["考试", "学习"]),
        ("我想月收入2万", ["财富", "职业"]),
        ("我想国考成功录取", ["考试"]),
        ("我想考研初试400分", ["考试"]),
        ("我想体脂降到20%", ["健康"]),
        ("我想还清30万贷款", ["财富"]),
        ("我想连续30天早睡", ["健康"]),
        ("我想粉丝10万", ["内容创作"]),
    ]:
        add(cat="结果类", text=text, domains=dom, goal_type="detail")

    # 手段类 ×10
    for text, dom in [
        ("我想考证", ["考试", "技能"]),
        ("我想学英语口语", ["学习", "技能"]),
        ("我想做副业", ["财富", "事业"]),
        ("我想学编程", ["学习", "技能"]),
        ("我想做短视频", ["内容创作"]),
        ("我想练演讲", ["技能"]),
        ("我想考教资", ["考试"]),
        ("我想学AI", ["学习", "技能"]),
        ("我想做咨询", ["事业", "职业"]),
        ("我想写公众号", ["内容创作"]),
    ]:
        add(cat="手段类", text=text, domains=dom, goal_type="direction")

    # 困境类 ×10
    for text, dom in [
        ("我想辞职但不知道做什么", ["职业", "人生方向"]),
        ("我想创业但又害怕失败", ["事业", "情绪"]),
        ("我想结婚但还没对象", ["恋爱", "家庭"]),
        ("我想转行但又怕降薪", ["职业", "财富"]),
        ("我想出国又想陪父母", ["学习", "家庭"]),
        ("我想考编又想创业", ["考试", "事业"]),
        ("我想恋爱但又享受单身", ["恋爱", "情绪"]),
        ("我想买房又想旅行", ["财富", "家庭"]),
        ("我想读博又想工作", ["学习", "职业"]),
        ("我想减肥又想增肌", ["健康"]),
    ]:
        add(cat="困境类", text=text, domains=dom, novel=True)

    # 混合类 ×10
    for text, dom in [
        ("我想赚钱又想考研", ["财富", "考试"]),
        ("我想稳定又想自由", ["职业", "财富"]),
        ("我想社交又想独处", ["社交", "情绪"]),
        ("我想努力又想躺平", ["情绪", "健康"]),
        ("我想独立又害怕孤独", ["情绪", "社交"]),
        ("我想冒险又想安全", ["人生方向", "财富"]),
        ("我想被认可又不想迎合", ["情绪", "社交"]),
        ("我想改变又怕失去现有的一切", ["人生方向", "职业"]),
        ("我想成功又怕出风头", ["事业", "情绪"]),
        ("我想结婚又害怕亲密关系", ["恋爱", "情绪"]),
    ]:
        add(cat="混合类", text=text, domains=dom, novel=True)

    # 矛盾类 ×10
    for text, dom in [
        ("我想赚钱又不想工作", ["财富", "职业"]),
        ("我想稳定又想自由", ["职业", "财富"]),
        ("我想社交又想独处", ["社交", "情绪"]),
        ("我想努力又想躺平", ["情绪", "健康"]),
        ("我想独立又害怕孤独", ["情绪", "社交"]),
        ("我想冒险又想安全", ["人生方向", "财富"]),
        ("我想被认可又不想迎合", ["情绪", "社交"]),
        ("我想改变又怕失去一切", ["人生方向", "职业"]),
        ("我想成功又怕出风头", ["事业", "情绪"]),
        ("我想恋爱又害怕亲密", ["恋爱", "情绪"]),
    ]:
        add(cat="矛盾类", text=text, domains=dom, novel=True)

    # 未见过表达 ×10（含手动抽查短语）
    for text, dom in [
        ("我想有底气", ["财富", "情绪"]),
        ("我想拥有选择权", ["人生方向", "财富"]),
        ("我想活得有尊严", ["财富", "职业", "情绪"]),
        ("我想不再害怕未来", ["情绪", "人生方向"]),
        ("我想让父母放心", ["家庭", "财富"]),
        ("我想掌控人生", ["人生方向", "财富"]),
        ("我想证明自己", ["事业", "情绪"]),
        ("我想被认真对待", ["社交", "事业"]),
        ("我想停止漂泊", ["人生方向", "职业"]),
        ("我想活得像个人", ["情绪", "人生方向"]),
    ]:
        add(cat="未见过表达", text=text, domains=dom, novel=True)

    return cases


def main() -> None:
    cases = build()
    payload = {
        "meta": {
            "version": "1.0",
            "framework": "RMP结果澄清AI自动验收测试系统",
            "totalCases": len(cases),
            "targetPassRate": 0.9,
            "passScoreThreshold": 8,
            "scoringPerCase": 10,
        },
        "cases": cases,
    }
    OUT.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote {len(cases)} acceptance cases → {OUT}")


if __name__ == "__main__":
    main()
