#!/usr/bin/env python3
"""Generate 100 core rule-engine regression cases (A–J categories)."""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "scripts" / "result-clarification-rule-engine-cases.json"

CASES: list[dict] = []

def add(
    cid: int,
    category: str,
    category_name: str,
    input_text: str,
    *,
    mode: str = "singleTurn",
    prior_turns: list[str] | None = None,
    expected_domain: str | None = None,
    expected_goal_level: str | None = None,
    expected_interaction: str | None = None,
    required_options: list[str] | None = None,
    forbidden_output: list[str] | None = None,
    must_reset: bool = False,
    must_proceed: bool = False,
    final_contains: list[str] | None = None,
    must_not_clarify: bool = False,
    description: str = "",
) -> None:
    CASES.append({
        "id": cid,
        "category": category,
        "categoryName": category_name,
        "input": input_text,
        "mode": mode,
        "priorTurns": prior_turns,
        "description": description,
        "assertions": {
            "expectedDomain": expected_domain,
            "expectedGoalLevel": expected_goal_level,
            "expectedInteractionNode": expected_interaction,
            "requiredOptions": required_options or [],
            "forbiddenInOutput": forbidden_output or [],
            "mustResetOldPath": must_reset,
            "mustProceedToValidation": must_proceed,
            "expectedFinalContains": final_contains or [],
            "mustNotContinueClarifying": must_not_clarify,
        },
    })


# ── A 领域识别 (01–10) ──────────────────────────────────────────
add(1, "A", "领域识别", "我要拿国奖", expected_domain="学习成长")
add(2, "A", "领域识别", "我想脱单", expected_domain="恋爱婚姻")
add(3, "A", "领域识别", "我想买房", expected_domain="居住环境")
add(4, "A", "领域识别", "我想移民加拿大", expected_domain="人生方向")
add(5, "A", "领域识别", "我想成为百万粉博主", expected_domain="影响力")
add(6, "A", "领域识别", "我想健身", expected_domain="健康运动")
add(7, "A", "领域识别", "我想考CPA", expected_domain="考试证书")
add(8, "A", "领域识别", "我想做副业", expected_domain="财富事业")
add(9, "A", "领域识别", "我想改善亲子关系", expected_domain="家庭关系")
add(10, "A", "领域识别", "我想克服社恐", expected_domain="社交人际")

# ── B 层级识别 (11–20) ──────────────────────────────────────────
add(11, "B", "层级识别", "我想成功", expected_goal_level="愿景层")
add(12, "B", "层级识别", "我想赚钱", expected_goal_level="方向层")
add(13, "B", "层级识别", "我想考公", expected_goal_level="目标层")
add(14, "B", "层级识别", "我要减到60kg", expected_goal_level="结果层")
add(15, "B", "层级识别", "我想考证", expected_goal_level="手段层")
add(16, "B", "层级识别", "我不想总是委屈自己", expected_goal_level="情绪层")
add(17, "B", "层级识别", "我失业了", expected_goal_level="困境层")
add(18, "B", "层级识别", "我想活得有意义", expected_goal_level="愿景层")
add(19, "B", "层级识别", "我想成为律师", expected_goal_level="目标层")
add(20, "B", "层级识别", "我要雅思7分", expected_goal_level="结果层")

# ── C 方向/组成 (21–30) ─────────────────────────────────────────
add(21, "C", "方向组成", "我想考公", expected_interaction="direction_branch",
    required_options=["国考", "省考", "事业编", "选调"])
add(22, "C", "方向组成", "我想成为健身教练", expected_interaction="component_node")
add(23, "C", "方向组成", "我想成为律师", expected_interaction="component_node")
add(24, "C", "方向组成", "我想创业", expected_interaction="direction_branch")
add(25, "C", "方向组成", "我想考研", expected_interaction="direction_branch",
    required_options=["过线", "复试", "录取"])
add(26, "C", "方向组成", "我想做自由职业", expected_interaction="direction_branch")
add(27, "C", "方向组成", "我想成为医生", expected_interaction="component_node")
add(28, "C", "方向组成", "我想做短视频", expected_interaction="direction_branch")
add(29, "C", "方向组成", "我想考编", expected_interaction="direction_branch",
    required_options=["国考", "省考", "事业编"])
add(30, "C", "方向组成", "我想成为程序员", expected_interaction="component_node")

# ── D 手段转结果 (31–40) ────────────────────────────────────────
for i, (inp, opts) in enumerate([
    ("我想考证", ["求职", "升职", "转行", "持证"]),
    ("我想学英语", ["考试", "工作", "出国", "交流"]),
    ("我想做自媒体", ["赚钱", "影响力", "品牌", "兴趣"]),
    ("我想学编程", ["转行", "副业", "工作", "产品"]),
    ("我想做副业", ["收入", "验证", "全职", "客户"]),
    ("我想练口语", ["考试", "工作", "出国", "交流"]),
    ("我想写内容", ["赚钱", "影响力", "品牌", "粉丝"]),
    ("我想做咨询", ["收入", "客户", "专业", "口碑"]),
    ("我想做电商", ["收入", "选品", "店铺", "成交"]),
    ("我想考证书", ["求职", "升职", "转行", "持证"]),
], start=31):
    add(i, "D", "手段转结果", inp, expected_goal_level="手段层", required_options=opts)

# ── E 情绪转结果 (41–50) ────────────────────────────────────────
emotion_cases = [
    ("我不想总是委屈自己", ["边界", "拒绝", "讨好", "需求"]),
    ("我总是害怕失败", ["行动", "尝试", "回避", "目标"]),
    ("我很迷茫", ["方向", "主线", "验证", "选择"]),
    ("我内耗很严重", ["反刍", "边界", "稳定", "行动"]),
    ("我很焦虑", ["稳定", "焦虑", "行动", "恢复"]),
    ("我不想再讨好别人", ["边界", "拒绝", "讨好", "表达"]),
    ("我缺乏自信", ["自信", "接纳", "目标", "表达"]),
    ("我情绪不稳定", ["稳定", "情绪", "记录", "恢复"]),
    ("我不想再内耗", ["内耗", "边界", "行动", "稳定"]),
    ("我总在比较", ["比较", "目标", "进度", "稳定"]),
]
for i, (inp, opts) in enumerate(emotion_cases, start=41):
    add(i, "E", "情绪转结果", inp, expected_goal_level="情绪层", required_options=opts)

# ── F 状态机 (51–60) ────────────────────────────────────────────
add(51, "F", "状态机", "我要恋爱", mode="newGoalReset",
    prior_turns=["我要考公"], expected_domain="恋爱婚姻", must_reset=True,
    description="考公中途换目标 → 清空旧路径")
add(52, "F", "状态机", "不是考公，是考研", mode="correction",
    prior_turns=["我要考公"], expected_domain="考试证书",
    required_options=["考研", "过线", "复试", "录取"])
add(53, "F", "状态机", "我想脱单", mode="newGoalReset",
    prior_turns=["我要存10万"], expected_domain="恋爱婚姻", must_reset=True)
add(54, "F", "状态机", "不是深圳，是北京", mode="correction",
    prior_turns=["我要考公", "省考"], expected_domain="考试证书")
add(55, "F", "状态机", "我要减肥", mode="newGoalReset",
    prior_turns=["我想考公"], expected_domain="健康运动", must_reset=True)
add(56, "F", "状态机", "不是写作变现，是写论文", mode="correction",
    expected_domain="学习成长")
add(57, "F", "状态机", "我想创业", mode="newGoalReset",
    prior_turns=["我想考公"], expected_domain="财富事业", must_reset=True)
add(58, "F", "状态机", "不是程序员，是产品经理", mode="correction",
    expected_domain="职业发展")
add(59, "F", "状态机", "我想改善关系", mode="newGoalReset",
    prior_turns=["我要考公"], expected_domain="恋爱婚姻", must_reset=True)
add(60, "F", "状态机", "不是视频号，是小红书", mode="correction",
    expected_domain="创作表达")

# ── G 收敛 (61–70) ──────────────────────────────────────────────
add(61, "G", "收敛", "深圳", mode="convergence",
    prior_turns=["我要考公", "省考"],
    must_proceed=True, must_not_clarify=True,
    final_contains=["深圳", "录取"],
    description="考公→省考→深圳 应收敛停止")
add(62, "G", "收敛", "我要考公", expected_interaction="direction_branch",
    required_options=["国考", "省考"])
add(63, "G", "收敛", "省考", mode="convergence",
    prior_turns=["我要考公"],
    final_contains=["省考"])
add(64, "G", "收敛", "我要减到60kg", must_proceed=True,
    expected_goal_level="结果层")
add(65, "G", "收敛", "我要存10万", must_proceed=True,
    expected_goal_level="结果层")
add(66, "G", "收敛", "我要雅思7分", must_proceed=True,
    expected_goal_level="结果层")
add(67, "G", "收敛", "北京", mode="convergence",
    prior_turns=["我要考公", "国考"],
    final_contains=["北京"])
add(68, "G", "收敛", "我要拿国奖", expected_domain="学习成长")
add(69, "G", "收敛", "我要考公上岸", mode="convergence",
    prior_turns=["我要考公", "省考", "深圳"],
    must_proceed=True, final_contains=["录取"])
add(70, "G", "收敛", "不限岗位", mode="convergence",
    prior_turns=["我要考公", "省考"],
    expected_domain="考试证书")

# ── H 禁止内容 Rule9 (71–80) ─────────────────────────────────────
forbidden = ["学习计划", "执行步骤", "预算安排", "时间安排", "行动方案",
               "打卡", "复盘", "话术", "资料准备", "具体步骤"]
for i, term in enumerate(forbidden, start=71):
    add(i, "H", "禁止内容", f"我想考公",
        forbidden_output=[term],
        description=f"输出不得含「{term}」")

# ── I 可验证输出 Rule10 (81–90) ───────────────────────────────────
vague_inputs = [
    "我想成功", "我想自由", "我想幸福", "我想变优秀",
    "我想成长", "我想进步", "我想变得更好", "我想有出息",
    "我想被认可", "我想找到方向",
]
for i, inp in enumerate(vague_inputs, start=81):
    add(i, "I", "可验证输出", inp,
        forbidden_output=["成功", "自由", "幸福", "变优秀"],
        description="禁止把模糊词当作最终结果")

# ── J 综合 (91–100) ──────────────────────────────────────────────
add(91, "J", "综合", "我要拿国奖", expected_domain="学习成长", expected_goal_level="目标层")
add(92, "J", "综合", "我想考公", expected_domain="考试证书", expected_goal_level="目标层",
    expected_interaction="direction_branch")
add(93, "J", "综合", "我想成为健身教练", expected_domain="健康运动",
    expected_interaction="component_node")
add(94, "J", "综合", "我想做自媒体赚钱", expected_domain="创作表达", expected_goal_level="手段层")
add(95, "J", "综合", "我失业了想转行", expected_domain="职业发展", expected_goal_level="困境层")
add(96, "J", "综合", "我想环游世界", expected_domain="旅行体验")
add(97, "J", "综合", "我想生活更规律", expected_domain="生活方式")
add(98, "J", "综合", "我想出版一本书", expected_domain="创作表达")
add(99, "J", "综合", "我想提升影响力", expected_domain="影响力")
add(100, "J", "综合", "我很迷茫不知道怎么办", expected_domain="人生方向", expected_goal_level="情绪层")

payload = {
    "meta": {
        "version": "1.0.0",
        "description": "RMP 结果澄清AI规则引擎 · 100核心测试案例",
        "targetPassRate": 0.9,
        "totalCases": len(CASES),
        "categories": {
            "A": "领域识别", "B": "层级识别", "C": "方向组成",
            "D": "手段转结果", "E": "情绪转结果", "F": "状态机",
            "G": "收敛", "H": "禁止内容", "I": "可验证输出", "J": "综合",
        },
        "ruleLibraryDoc": "docs/result-clarification-rule-library.md",
        "ruleLibraryData": "mylifeos/mylifeos/Data/ResultClarificationRuleLibrary.json",
    },
    "cases": CASES,
}

OUT.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
print(f"Wrote {len(CASES)} cases → {OUT}")
