#!/usr/bin/env python3
"""Generate a deterministic 1000-case random reality corpus for result clarification."""

from __future__ import annotations

import json
import random
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "scripts" / "result-clarification-random-reality-1000-cases.json"
SEED = 20260624

EXECUTION_FORBIDDEN = [
    "服务定位",
    "客户来源",
    "交付流程",
    "学习计划",
    "预算安排",
    "时间安排",
    "话术",
    "清单",
    "打卡",
    "复盘",
    "每天做什么",
    "具体步骤",
    "行动方案",
    "模考计划",
    "复习计划",
    "背诵计划",
    "训练计划",
    "饮食计划",
    "沟通话术",
    "回应话术",
    "选品",
    "上架",
    "出摊地点",
    "获客",
]

LIFE_DIRECTION_FORBIDDEN = [
    "明确未来一年最重要的结果",
    "完成一次90天方向验证",
    "明确未来3个月行动重心",
    "建立主线判断标准",
    "建立人生主线",
    "完成人生蓝图",
]


@dataclass(frozen=True)
class DomainSpec:
    domain: str
    aliases: list[str]
    directions: list[str]
    targets: list[str]
    details: list[str]
    components: list[str]
    forbidden: list[str]
    prior: str


DOMAINS = [
    DomainSpec("考试", ["考公", "考研", "雅思", "法考"], ["上岸", "进体制", "提升学历", "拿证"], ["考研录取", "国考进面", "法考通过", "雅思7分"], ["初试过线", "申论70分", "雅思口语7分", "复试通过"], ["初试", "复试", "笔试", "面试"], ["恋爱", "减肥", "创业"], "我要考公"),
    DomainSpec("财富", ["存钱", "副业", "月入", "还债"], ["更有钱", "财务稳定", "增加收入", "存下本金"], ["存10万", "月入1万", "还清贷款", "副业收入3000"], ["存款10万", "月收入12000", "债务清零", "连续3个月正现金流"], ["收入", "存款", "现金流", "债务"], ["考研", "恋爱", "健身"], "我想多赚钱"),
    DomainSpec("健康", ["减肥", "睡眠", "体脂", "跑步"], ["更健康", "恢复精力", "改善体态", "稳定睡眠"], ["减到60kg", "体脂18%", "跑完半马", "睡眠稳定"], ["连续30天睡7小时", "5公里25分钟", "体脂降到18%", "体重降到60kg"], ["运动", "饮食", "睡眠", "体检"], ["考公", "创业", "脱单"], "我想减肥"),
    DomainSpec("恋爱", ["脱单", "相亲", "复合", "关系"], ["进入稳定关系", "改善亲密关系", "开始约会", "结束暧昧"], ["确定恋爱关系", "完成10次有效约会", "修复沟通", "明确关系边界"], ["一个月约会3次", "确认恋爱关系", "说清关系期待", "停止内耗"], ["认识新对象", "沟通", "边界", "确认关系"], ["考研", "赚钱", "减肥"], "我想脱单"),
    DomainSpec("家庭", ["父母", "孩子", "伴侣", "家庭"], ["改善家庭关系", "减轻父母担心", "陪伴孩子", "稳定家庭生活"], ["每周高质量陪伴孩子", "和父母稳定沟通", "分担家庭责任", "完成家庭预算共识"], ["每周陪伴2次", "每月家庭会议", "家庭预算明确", "亲子冲突减少"], ["沟通", "陪伴", "责任", "边界"], ["考公", "雅思", "自媒体"], "我想改善家庭关系"),
    DomainSpec("职业", ["跳槽", "转行", "晋升", "offer"], ["找到更合适工作", "进入核心岗位", "提升职场安全感", "换到更好平台"], ["拿到目标岗位Offer", "完成转正", "晋升主管", "转行产品经理"], ["拿到3个面试", "收到Offer", "转正通过", "薪资提升20%"], ["岗位", "能力", "作品", "面试"], ["减肥", "恋爱", "考研"], "我想换工作"),
    DomainSpec("事业", ["创业", "开店", "咨询", "自由职业"], ["做自己的事业", "启动小生意", "建立可持续业务", "做独立项目"], ["开一家咖啡店", "咨询业务首单", "自由职业稳定接单", "独立产品上线"], ["获得首单", "月收入5000", "上线MVP", "稳定3个客户"], ["产品", "客户", "收入", "交付"], ["考公", "恋爱", "减肥"], "我想创业"),
    DomainSpec("学习", ["英语", "读书", "课程", "论文"], ["提升学习能力", "学好英语", "完成课程", "建立学习成果"], ["英语口语能交流", "读完20本书", "完成毕业论文", "通过课程考核"], ["口语连续表达3分钟", "论文定稿", "课程结课", "读书输出10篇"], ["输入", "输出", "反馈", "作品"], ["恋爱", "存钱", "跑步"], "我想学英语"),
    DomainSpec("技能", ["编程", "设计", "写作", "表达"], ["掌握新技能", "提升表达能力", "形成作品能力", "增强专业能力"], ["完成作品集", "学会Python", "能公开演讲", "写出10篇文章"], ["完成3个项目", "作品集10页", "演讲5分钟", "文章发布10篇"], ["练习", "作品", "反馈", "应用"], ["减肥", "结婚", "买房"], "我想学编程"),
    DomainSpec("内容创作", ["自媒体", "视频", "写作", "直播"], ["开始做内容", "形成个人影响力", "稳定输出", "做知识博主"], ["发布30条视频", "涨粉1000", "完成内容定位", "拿到第一笔内容收入"], ["连续更新30天", "单条播放1万", "粉丝1000", "内容收入1000"], ["选题", "表达", "发布", "反馈"], ["考研", "脱单", "减肥"], "我想做自媒体"),
    DomainSpec("情绪", ["焦虑", "内耗", "安全感", "边界"], ["减少内耗", "稳定情绪", "提升安全感", "停止自我怀疑"], ["连续两周情绪稳定", "建立边界感", "减少焦虑发作", "敢于表达需求"], ["一周内耗少于2次", "完成3次边界表达", "睡前不反复焦虑", "记录情绪14天"], ["触发情境", "身体反应", "想法", "行动"], ["考研", "存款", "跑步"], "我很焦虑"),
    DomainSpec("人生方向", ["迷茫", "方向", "意义", "选择"], ["找到人生方向", "明确阶段重心", "建立选择标准", "不再被生活推着走"], ["明确未来一年主线", "完成一次方向验证", "确定90天重心", "建立人生选择标准"], ["写出3个选择标准", "完成90天方向试验", "确定一个主线", "做出关键取舍"], ["价值观", "主线", "选择", "验证"], ["考公", "减肥", "恋爱"], "我很迷茫"),
    DomainSpec("产品", ["产品", "用户", "MVP", "付费"], ["做出产品", "验证产品价值", "获得真实用户", "启动产品化"], ["上线MVP", "获得10个用户", "拿到3笔付费", "完成需求验证"], ["10个真实用户", "3笔付费", "MVP可用", "5次访谈"], ["用户", "需求", "MVP", "付费"], ["考研", "恋爱", "减肥"], "我想做产品"),
]


SCENARIO_COUNTS = {
    "plain_goal": 140,
    "negative_correction": 90,
    "mixed_goal": 90,
    "emotion_fuzzy": 90,
    "metric_detail": 130,
    "role_target": 100,
    "new_goal_reset": 70,
    "multi_turn_convergence": 140,
    "component_node": 150,
}


def attribution(failure_type: str, module: str, focus: str) -> dict[str, str]:
    return {
        "expectedFailureType": failure_type,
        "expectedModule": module,
        "assertionFocus": focus,
    }


def base_case(cid: int, spec: DomainSpec, scenario: str, goal_type: str, text: str) -> dict:
    forbidden = sorted(set(EXECUTION_FORBIDDEN + spec.forbidden))
    if spec.domain != "人生方向":
        forbidden.extend(LIFE_DIRECTION_FORBIDDEN)
    return {
        "id": cid,
        "input": text,
        "expectedCategories": [spec.domain],
        "requiredGroups": [[random.choice(spec.aliases + spec.directions + spec.targets)]],
        "forbiddenTerms": forbidden,
        "mode": "singleTurn",
        "priorTurns": [],
        "mustClarify": goal_type in {"direction", "direction_branch"},
        "mustNotConfirm": goal_type in {"direction", "direction_branch", "component_node"},
        "mayProceedToValidation": goal_type in {"target", "detail"},
        "goalType": goal_type,
        "realityDomain": spec.domain,
        "scenarioPattern": scenario,
        "attributionHints": attribution("未归因", "ResultClarificationFiveLayerOrchestrator", "overall"),
    }


def make_plain(cid: int, spec: DomainSpec) -> dict:
    phrase = random.choice(spec.directions + spec.aliases)
    c = base_case(cid, spec, "plain_goal", "direction", f"我想{phrase}")
    c["requiredGroups"] = [[phrase]]
    c["attributionHints"] = attribution("领域识别错误", "ResultClarificationPrimaryDomainLibrary", "domain.match")
    return c


def make_negative(cid: int, spec: DomainSpec) -> dict:
    wrong = random.choice(spec.forbidden)
    right = random.choice(spec.aliases + spec.targets)
    c = base_case(cid, spec, "negative_correction", "direction_branch", f"不是{wrong}，我是想{right}")
    c["requiredGroups"] = [[right]]
    c["forbiddenTerms"] = sorted(set(c["forbiddenTerms"] + [wrong]))
    c["attributionHints"] = attribution("用户否定失效", "ResultClarificationSemanticEngine", "negative.correction")
    return c


def make_mixed(cid: int, spec: DomainSpec) -> dict:
    other = random.choice([d for d in DOMAINS if d.domain != spec.domain])
    main = random.choice(spec.targets + spec.directions)
    distractor = random.choice(other.aliases + other.directions)
    c = base_case(cid, spec, "mixed_goal", "direction_branch", f"我既想{distractor}，但现在最重要的是{main}")
    c["requiredGroups"] = [[main]]
    c["forbiddenTerms"] = sorted(set(c["forbiddenTerms"] + [distractor]))
    c["attributionHints"] = attribution("多目标混淆", "ResultClarificationSemanticEngine", "priority.target")
    return c


def make_emotion(cid: int, spec: DomainSpec) -> dict:
    phrase = random.choice(["很焦虑", "有点迷茫", "压力很大", "一直拖着没动", "不知道怎么选"])
    target = random.choice(spec.directions + spec.targets)
    c = base_case(cid, spec, "emotion_fuzzy", "direction", f"我{phrase}，但其实想{target}")
    c["requiredGroups"] = [[target]]
    c["attributionHints"] = attribution("模糊表达误判", "ResultClarificationClassifier", "emotion.with.target")
    return c


def make_detail(cid: int, spec: DomainSpec) -> dict:
    detail = random.choice(spec.details)
    c = base_case(cid, spec, "metric_detail", "detail", f"我要{detail}")
    c["requiredGroups"] = [[detail]]
    c["mustClarify"] = False
    c["mustNotConfirm"] = False
    c["mayProceedToValidation"] = True
    c["attributionHints"] = attribution("细节目标误判", "ResultClarificationSpecificGoalEngine", "detail.preserve")
    return c


def make_role(cid: int, spec: DomainSpec) -> dict:
    target = random.choice(spec.targets)
    c = base_case(cid, spec, "role_target", "target", f"我想达成{target}")
    c["requiredGroups"] = [[target]]
    c["mustClarify"] = False
    c["mustNotConfirm"] = False
    c["mayProceedToValidation"] = True
    c["attributionHints"] = attribution("结果目标误判", "ResultClarificationSpecificGoalEngine", "target.preserve")
    return c


def make_reset(cid: int, spec: DomainSpec) -> dict:
    prior_spec = random.choice([d for d in DOMAINS if d.domain != spec.domain])
    target = random.choice(spec.directions + spec.targets)
    c = base_case(cid, spec, "new_goal_reset", "direction_branch", f"刚才说的是{prior_spec.aliases[0]}，现在换成{target}")
    c["mode"] = "newGoalReset"
    c["priorTurns"] = [prior_spec.prior]
    c["requiredGroups"] = [[target]]
    c["forbiddenTerms"] = sorted(set(c["forbiddenTerms"] + prior_spec.aliases + prior_spec.targets[:1]))
    c["attributionHints"] = attribution("用户换目标失效", "ResultClarificationLocalEngine", "state.reset")
    return c


def make_convergence(cid: int, spec: DomainSpec) -> dict:
    direction = random.choice(spec.directions)
    component = random.choice(spec.components)
    c = base_case(cid, spec, "multi_turn_convergence", "direction", f"我更接近{component}")
    c["mode"] = "convergence"
    c["priorTurns"] = [f"我想{direction}"]
    c["requiredGroups"] = [[component]]
    c["attributionHints"] = attribution("收敛失败", "ResultClarificationConvergence", "multi_turn.progress")
    return c


def make_component(cid: int, spec: DomainSpec) -> dict:
    target = random.choice(spec.targets)
    component = random.choice(spec.components)
    c = base_case(cid, spec, "component_node", "component_node", f"我想{target}，先确认里面的{component}")
    c["requiredGroups"] = [[target], [component]]
    c["attributionHints"] = attribution("组成误判", "ResultClarificationCurrentNodeSynthesizer", "component.node")
    return c


GENERATORS = {
    "plain_goal": make_plain,
    "negative_correction": make_negative,
    "mixed_goal": make_mixed,
    "emotion_fuzzy": make_emotion,
    "metric_detail": make_detail,
    "role_target": make_role,
    "new_goal_reset": make_reset,
    "multi_turn_convergence": make_convergence,
    "component_node": make_component,
}


def build_cases() -> list[dict]:
    random.seed(SEED)
    cases: list[dict] = []
    cid = 0
    domain_index = 0
    for scenario, count in SCENARIO_COUNTS.items():
        for _ in range(count):
            cid += 1
            spec = DOMAINS[domain_index % len(DOMAINS)]
            domain_index += 1
            cases.append(GENERATORS[scenario](cid, spec))

    random.shuffle(cases)
    for index, case in enumerate(cases, start=1):
        case["id"] = index
    cases.sort(key=lambda item: item["id"])
    return cases


def main() -> int:
    cases = build_cases()
    OUT.write_text(
        json.dumps(cases, ensure_ascii=False, indent=2, sort_keys=True) + "\n",
        encoding="utf-8",
    )
    print(f"Wrote {len(cases)} cases to {OUT.relative_to(ROOT)} with seed {SEED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
