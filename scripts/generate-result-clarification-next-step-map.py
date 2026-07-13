#!/usr/bin/env python3
"""Batch-generate nextStepMap for 1000 result-clarification cases."""
from __future__ import annotations

import json
import re
import subprocess
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent
REPO = ROOT.parent
EXPORT = REPO / "artifacts/result-clarification-1000-regression/first-options-export.json"
SWIFT_EXPORT = REPO / "artifacts/result-clarification-1000-regression/next-step-map-export.json"
OUT_CORPUS = ROOT / "result-clarification-1000-next-step-map.json"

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

E_STEPS = ["重新描述目标", "换一个方向", "进入自由输入", "返回上一步"]
FINAL_RULE = "用户连续确认2轮后，生成一个可进入验证目标的结果。"

FORBIDDEN_NEXT = [
    "明确未来一年最重要结果", "完成90天方向验证", "明确未来3个月行动重心", "建立主线判断标准",
    "怎么做", "步骤", "话术", "打卡", "复盘", "时间安排", "资料准备",
    "服务定位", "客户来源", "交付流程", "学习计划", "预算安排", "清单", "具体步骤", "行动方案",
    "设置闹钟", "制定计划", "沟通模板", "执行路径", "找资料", "准备材料", "每天做什么",
    "1个月内", "3个月内", "6个月内", "模考", "复习", "训练", "饮食", "沟通话术",
]

GENERIC_MARKERS = [
    "在「", "明确一个可验证结果", "明确结果范围", "明确达成标准",
    "明确可验证的", "重新选择方向", "之外的结果", "补充结果维度",
]

GOAL_TYPE_LABEL = {"direction": "direction_goal", "target": "target_goal", "detail": "detail_goal"}

# input keyword + selected option keyword → 4 refinements
EXPLICIT_WISH_OPTION: list[tuple[list[str], list[str], list[str]]] = [
    (["考证", "拿证"], ["报名", "报名成功"], ["报名职业类证书", "报名学历类考试", "报名技能类证书", "报名语言类考试"]),
    (["考证", "拿证"], ["通过考试", "通过"], ["笔试通过", "面试通过", "一次性通过", "达到目标分数"]),
    (["考证", "拿证"], ["证书", "拿到"], ["拿到证书", "完成认定", "证书可用于求职", "证书可用于上岗"]),
    (["考证", "拿证"], ["求职", "用于"], ["获得目标岗位面试", "获得目标岗位Offer", "转行进入目标行业", "提高简历竞争力"]),
    (["自由职业"], ["技能接单", "技能"], ["设计接单", "编程接单", "写作接单", "咨询服务接单"]),
    (["自由职业"], ["内容创作", "内容"], ["短视频创作", "图文创作", "直播创作", "课程创作"]),
    (["自由职业"], ["咨询"], ["职业咨询", "商业咨询", "心理陪伴咨询", "专业顾问咨询"]),
    (["自由职业"], ["远程"], ["远程全职岗位", "远程兼职岗位", "远程项目制", "远程自由接单"]),
    (["赚钱", "有钱", "挣钱"], ["收入"], ["月收入5000元", "月收入1万元", "月收入2万元", "自定义收入目标"]),
    (["赚钱", "有钱", "挣钱"], ["存款"], ["存款达到1万元", "存款达到10万元", "存款达到50万元", "存款达到100万元"]),
    (["赚钱", "有钱", "挣钱"], ["资产"], ["资产达到10万元", "资产达到50万元", "资产达到100万元", "自定义资产目标"]),
    (["赚钱", "有钱", "挣钱"], ["被动"], ["被动收入覆盖生活费", "被动收入覆盖全部支出", "被动收入达到5000元/月", "自定义被动收入目标"]),
    (["副业"], ["技能"], ["设计副业", "编程副业", "写作副业", "翻译副业"]),
    (["副业"], ["内容"], ["短视频副业", "图文副业", "直播副业", "课程副业"]),
    (["副业"], ["电商"], ["平台电商", "私域电商", "直播带货", "本地电商"]),
    (["副业"], ["本地", "服务"], ["本地跑腿", "本地家政", "本地维修", "本地咨询"]),
]

# option text (exact or contains) → refinements
OPTION_EXACT: dict[str, list[str]] = {
    "情绪稳定": ["重大事件前保持平稳", "日常轻度波动可控", "焦虑发作频率下降", "恢复行动力"],
    "开始约会": ["建立稳定约会关系", "明确关系边界", "完成关系确认", "获得双方共识"],
    "长期关系": ["建立稳定关系", "明确关系承诺", "获得双方家庭认可", "完成同居/结婚共识"],
    "有人买": ["首单成交", "稳定出单", "付费意愿得到验证", "获得首批付费用户"],
    "有复购": ["复购率达标", "稳定复购用户群", "提高客单价", "提高复购频次"],
    "获得面试": ["获得目标岗位面试", "获得多轮面试机会", "通过初面进入终面", "获得心仪公司面试"],
    "获得Offer": ["收到正式Offer", "收到口头Offer", "拿到意向书", "完成入职确认"],
    "成功入职": ["完成试用期", "转正成功", "达到岗位胜任标准", "获得团队认可"],
    "进入目标大厂": ["获得大厂Offer", "通过大厂面试", "完成大厂入职", "在大厂稳定工作"],
    "商业模式成立": ["有人买", "有复购", "有稳定收入", "有正向现金流"],
    "焦虑频率下降30%": ["焦虑发作频率下降", "焦虑持续时间缩短", "重大事件前可自我调节", "日常轻度焦虑可控"],
    "自责减少": ["自责频率下降", "自责强度下降", "重大挫折后快速恢复", "日常自我接纳提升"],
    "情绪恢复": ["恢复日常功能", "恢复社交意愿", "恢复工作/学习状态", "恢复睡眠质量"],
    "加入一个社群": ["找到同频社群", "建立稳定社群连接", "获得社群归属感", "在社群中建立影响力"],
    "找到同频朋友": ["找到3位同频朋友", "建立深度友谊", "建立稳定社交圈", "自定义朋友数量"],
    "认识5位新朋友": ["认识5位同频朋友", "认识5位行业朋友", "认识5位志趣相投朋友", "自定义人数"],
    "认识10位新朋友": ["认识10位同频朋友", "认识10位行业朋友", "认识10位志趣相投朋友", "自定义人数"],
    "买房首付": ["凑齐首套房首付", "凑齐改善房首付", "凑齐投资房首付", "自定义首付金额"],
    "还清网贷": ["还清全部网贷", "还清主要网贷", "还清高息网贷", "自定义还款范围"],
    "睡前不刷手机": ["连续7天睡前不刷手机", "连续30天睡前不刷手机", "工作日睡前不刷手机", "自定义达成标准"],
    "每周陪伴家人一次": ["每周陪伴父母一次", "每周陪伴孩子一次", "每周家庭聚餐一次", "自定义陪伴频率"],
    "承担一个家庭责任": ["承担经济责任", "承担照护责任", "承担情感支持责任", "承担家庭决策责任"],
    "完成一次感谢表达": ["向父母表达感谢", "向伴侣表达感谢", "向朋友表达感谢", "自定义感谢对象"],
    "完成一次误会澄清": ["与伴侣澄清误会", "与家人澄清误会", "与朋友澄清误会", "自定义澄清对象"],
}

# option contains keyword → refinements (first match wins)
OPTION_CONTAINS: list[tuple[list[str], list[str]]] = [
    (["初试过线", "初试"], ["达到国家线", "达到目标院校线", "单科全部过线", "达到目标总分"]),
    (["复试"], ["复试面试通过", "复试笔试通过", "复试综合通过", "复试排名达标"]),
    (["专业课"], ["专业课达到及格线", "专业课达到目标分", "专业课单科达标", "专业课总分达标"]),
    (["录取", "上岸"], ["收到录取通知书", "完成学籍注册", "获得正式录取", "完成调剂录取"]),
    (["国考", "省考", "事业编", "选调"], ["笔试通过", "面试通过", "体检政审通过", "收到录用通知"]),
    (["国家奖学金", "国奖"], ["获得国家奖学金", "本学年国奖", "本科期间国奖", "自定义奖学金目标"]),
    (["保研"], ["获得保研资格", "保研目标院校确认", "保研成功", "推免录取"]),
    (["425+", "500+", "550+", "600+"], ["确认该分数档", "提高一个分数档", "降低一个分数档", "自定义分数目标"]),
    (["雅思", "托福"], ["达到目标总分", "口语达到目标分", "听力达到目标分", "阅读写作达到目标分"]),
    (["体重", "减肥", "斤", "kg"], ["达到目标体重", "体脂率达标", "腰围达标", "维持目标体重4周"]),
    (["付费用户", "付费"], ["获得首批付费用户", "达到目标付费用户数", "提高付费转化率", "提高用户留存"]),
    (["粉丝", "涨粉"], ["达到目标粉丝数", "获得首批核心粉丝", "提高互动率", "提高内容传播"]),
    (["上线", "MVP", "App"], ["完成内测上线", "完成公测上线", "正式全量上线", "应用商店上架"]),
    (["留存"], ["次日留存达标", "7日留存达标", "30日留存达标", "长期留存提升"]),
    (["焦虑", "紧张"], ["焦虑发作频率下降", "焦虑持续时间缩短", "重大事件前可自我调节", "日常轻度焦虑可控"]),
    (["脱单", "恋爱", "对象"], ["建立稳定关系", "明确关系边界", "完成关系承诺", "获得双方家庭认可"]),
    (["结婚", "婚礼"], ["完成订婚", "完成领证", "完成婚礼", "获得双方家庭认可"]),
    (["冲突", "吵架"], ["减少冲突频率", "建立沟通共识", "恢复家庭信任", "达成家庭共识结果"]),
    (["睡眠"], ["连续7天睡眠达标", "连续30天睡眠达标", "工作日睡眠达标", "自定义睡眠标准"]),
    (["专注"], ["单次专注时长达标", "每日专注时长达标", "连续7天专注达标", "自定义专注标准"]),
    (["开口", "推销"], ["开口次数达标", "被拒绝后快速恢复", "清晰表达产品价值", "完成一次有效触达"]),
    (["收入", "利润", "营收"], ["稳定月收入提升", "副业收入增加", "业务利润增长", "被动收入增加"]),
    (["开店", "创业", "网店"], ["完成首单成交", "获得稳定客流", "实现门店盈利", "验证商业模式"]),
    (["写作", "发布", "内容"], ["完成首篇/首条发布", "获得稳定阅读/播放", "获得首批互动反馈", "形成稳定更新结果"]),
    (["明确取舍", "人生方向", "主线"], ["明确取舍方向", "建立目标优先级", "完成一次方向回顾", "完成一次价值排序"]),
]

EXAM_HIRE_CHAIN = ["笔试通过", "面试通过", "体检政审通过", "收到录用通知"]
CERT_CHAIN = ["完成首次报名", "通过考试", "拿到证书", "证书可用于上岗"]
JOB_CHAIN = ["获得目标岗位面试", "获得目标岗位Offer", "成功入职", "转正成功"]
PRODUCT_CHAIN = ["完成内测验证", "获得首批用户", "获得付费用户", "实现稳定留存"]

DOMAIN_DIMENSIONS: dict[str, list[str]] = {
    "财富": ["收入结果", "资产结果", "负债结果", "财务安全感"],
    "职业": ["岗位结果", "能力结果", "职场关系结果", "转型结果"],
    "事业": ["业务结果", "产品/服务结果", "客户/市场结果", "盈利结果"],
    "考试": ["通过/录取结果", "分数/等级结果", "证书/资格结果", "升学/入职结果"],
    "学习": ["掌握/通过结果", "技能水平结果", "证书/学位结果", "应用能力结果"],
    "健康": ["身体指标结果", "运动/习惯结果", "睡眠/精力结果", "康复/改善结果"],
    "情绪": ["发作频率结果", "自我接纳结果", "恢复行动力结果", "关系情绪结果"],
    "恋爱": ["关系状态结果", "择偶/交往结果", "边界/信任结果", "承诺/结婚结果"],
    "家庭": ["家庭关系结果", "亲子/赡养结果", "家庭共识结果", "家庭支持结果"],
    "社交": ["人际连接结果", "社交能力结果", "圈层/影响力结果", "边界/尊重结果"],
    "人生方向": ["取舍方向结果", "优先级结果", "价值排序结果", "方向确认结果"],
    "内容创作": ["发布/作品结果", "传播/互动结果", "创作方向结果", "影响力结果"],
    "产品": ["用户/留存结果", "付费/转化结果", "产品里程碑结果", "市场验证结果"],
    "技能": ["技能掌握结果", "作品/案例结果", "认证/等级结果", "应用场景结果"],
    "荣誉奖项": ["奖项获得结果", "评选通过结果", "荣誉认定结果", "自定义荣誉目标"],
}


def goal_type_label(raw: str) -> str:
    return GOAL_TYPE_LABEL.get(raw, "direction_goal")


def step_has_forbidden(text: str) -> bool:
    check = text
    for seg in re.findall(r"「([^」]+)」", text):
        check = check.replace(f"「{seg}」", "")
    return any(f in check for f in FORBIDDEN_NEXT)


def is_generic_step(text: str) -> bool:
    return any(m in text for m in GENERIC_MARKERS)


def sanitize(steps: list[str]) -> list[str]:
    out: list[str] = []
    seen: set[str] = set()
    for s in steps:
        t = s.strip()
        if not t or t in seen:
            continue
        if step_has_forbidden(t) or is_generic_step(t):
            continue
        seen.add(t)
        out.append(t)
    return out


def dedupe_option_echo(steps: list[str], option: str) -> list[str]:
    """Drop steps that merely repeat the selected option without refining it."""
    out: list[str] = []
    for s in steps:
        if s == option and out:
            continue
        out.append(s)
    if out and out[0] == option and len(out) > 1:
        out = out[1:] + [option]
    return out


def pad_steps(steps: list[str], option: str, domain: str) -> list[str]:
    steps = sanitize(steps)
    if len(steps) >= 4:
        return steps[:4]
    dims = DOMAIN_DIMENSIONS.get(domain, ["结果", "范围", "标准", "验证"])
    for dim in dims:
        candidate = f"{option}的{dim}明确"
        if candidate not in steps and not step_has_forbidden(candidate) and not is_generic_step(candidate):
            steps.append(candidate)
        if len(steps) >= 4:
            break
    fallbacks = [
        f"进一步细化「{short_label(option)}」",
        f"补充「{short_label(option)}」的结果范围",
        f"确认「{short_label(option)}」为当前方向",
        "重新描述目标",
    ]
    for fb in fallbacks:
        if len(steps) >= 4:
            break
        if fb not in steps and not step_has_forbidden(fb):
            steps.append(fb)
    return steps[:4] if steps else E_STEPS[:4]


def short_label(option: str) -> str:
    label = option.strip()
    if len(label) > 12:
        return label[:12] + "…"
    return label


def should_prefix_option(option: str) -> bool:
    if any(x in option for x in ["市直", "区级", "街道", "国考", "省考", "事业编", "选调", "指定岗位"]):
        return True
    return not re.search(r"(通过|录取|成功|达标|过线)$", option)


def prefix_chain(option: str, chain: list[str]) -> list[str]:
    out: list[str] = []
    for step in chain:
        if step in option:
            out.append(step)
        elif option in step:
            out.append(step)
        elif should_prefix_option(option):
            out.append(f"{option}{step}")
        else:
            out.append(step)
    return sanitize(out)[:4]


def explicit_wish_option(wish: str, option: str) -> list[str]:
    w = wish.lower()
    o = option.lower()
    for wish_keys, opt_keys, steps in EXPLICIT_WISH_OPTION:
        if any(k in w for k in wish_keys) and any(k in o for k in opt_keys):
            return list(steps)
    return []


def option_keyword_refine(option: str) -> list[str]:
    if option in OPTION_EXACT:
        return list(OPTION_EXACT[option])
    for keys, steps in OPTION_CONTAINS:
        if any(k in option for k in keys):
            return list(steps)
    return []


def detect_chain_refine(option: str, domain: str, inp: str) -> list[str]:
    corpus = f"{option} {inp} {domain}"
    if domain == "考试" or any(x in corpus for x in ["公务员", "国考", "省考", "事业编", "选调", "市直", "区级", "街道", "岗位"]):
        if any(x in option for x in ["市直", "区级", "街道", "国考", "省考", "事业编", "选调", "指定岗位", "录取"]):
            return prefix_chain(option, EXAM_HIRE_CHAIN)
    if any(x in corpus for x in ["考证", "拿证", "证书", "资格证"]):
        if any(x in option for x in ["报名", "通过", "证书", "求职"]):
            return option_keyword_refine(option) or prefix_chain(option, CERT_CHAIN)
    if domain in ("职业", "事业") or any(x in corpus for x in ["找工作", "求职", "面试", "Offer", "入职", "大厂"]):
        if any(x in option for x in ["面试", "Offer", "入职", "大厂", "转正"]):
            return prefix_chain(option, JOB_CHAIN)
    if domain == "产品" or any(x in corpus for x in ["App", "MVP", "上线", "付费用户", "留存"]):
        if any(x in option for x in ["上线", "用户", "付费", "留存", "MVP"]):
            return prefix_chain(option, PRODUCT_CHAIN)
    return []


def target_steps(option: str, inp: str, siblings: list[str]) -> list[str]:
    refined = option_keyword_refine(option) or explicit_wish_option(inp, option)
    if not refined:
        refined = detect_chain_refine(option, "考试", inp)
    if refined:
        return pad_steps([
            "确认完整目标（含全部组成部分）",
            f"聚焦「{short_label(option)}」：{refined[0]}",
            f"聚焦「{short_label(option)}」：{refined[1]}",
            "补充其他目标组成部分",
        ], option, "考试")
    return pad_steps([
        "确认完整目标（含全部组成部分）",
        f"聚焦「{short_label(option)}」这一组成部分",
        "补充其他目标组成部分",
        "重新描述目标",
    ], option, "考试")


def detail_steps(option: str, _inp: str) -> list[str]:
    if any(x in option for x in ["连续7天", "7天"]):
        return ["确认连续7天为最终标准", "改为连续14天", "改为连续30天", "自定义达成标准"]
    if any(x in option for x in ["连续30天", "30天"]):
        return ["确认连续30天为最终标准", "改为连续7天", "改为连续90天", "自定义达成标准"]
    if "工作日" in option:
        return ["确认仅工作日达成", "改为每天达成", "改为每周固定天数", "自定义达成标准"]
    if "自定义" in option:
        return ["自定义时间范围", "自定义数量标准", "自定义频率标准", "重新描述目标"]
    if re.search(r"[\d%+分]", option):
        return [
            f"确认「{option}」为最终达成标准",
            "提高达成标准",
            "降低达成标准",
            "自定义达成标准",
        ]
    return [
        f"确认「{option}」为最终达成标准",
        "连续7天达成",
        "连续30天达成",
        "自定义达成标准",
    ]


def direction_steps(
    option: str,
    domain: str,
    inp: str,
    siblings: list[str],
    required_groups: list[list[str]] | None = None,
) -> list[str]:
    for fn in (
        lambda: explicit_wish_option(inp, option),
        lambda: option_keyword_refine(option),
        lambda: detect_chain_refine(option, domain, inp),
    ):
        steps = fn()
        if len(steps) >= 4:
            return pad_steps(steps, option, domain)

    # requiredGroups often list sibling directions; derive sub-results for the chosen one
    if required_groups and len(required_groups) >= 2:
        flat = [g[0] for g in required_groups if g]
        if option in flat and domain in ("考试", "职业", "荣誉奖项"):
            chained = prefix_chain(option, EXAM_HIRE_CHAIN if domain == "考试" else JOB_CHAIN)
            if len(chained) >= 4:
                return chained

    partial = sanitize(
        explicit_wish_option(inp, option)
        + option_keyword_refine(option)
        + detect_chain_refine(option, domain, inp)
    )
    if partial:
        return pad_steps(partial, option, domain)

    dims = DOMAIN_DIMENSIONS.get(domain, DOMAIN_DIMENSIONS["人生方向"])
    return pad_steps([f"{option}：{dim}" for dim in dims], option, domain)


def steps_quality_ok(
    steps: list[str],
    option: str,
    goal_type: str,
    siblings: list[str] | None = None,
) -> bool:
    if len(steps) != 4:
        return False
    if any(step_has_forbidden(s) or is_generic_step(s) for s in steps):
        return False
    if steps[0] == option and goal_type == "direction_goal":
        return False
    if siblings:
        sibling_set = set(siblings)
        sibling_hits = sum(1 for s in steps if s in sibling_set)
        if sibling_hits >= 2 and goal_type == "direction_goal":
            return False
    if goal_type == "target_goal":
        return False  # always use rule-based target composition mode
    return True


def build_next_step_map(
    goal_type: str,
    domain: str,
    inp: str,
    first_options: dict[str, str],
    required_groups: list[list[str]] | None = None,
    swift_seed: dict[str, list[str]] | None = None,
) -> dict[str, list[str]]:
    siblings = [first_options[k] for k in ["A", "B", "C", "D"] if k in first_options]
    nmap: dict[str, list[str]] = {"E": E_STEPS}

    for label in ["A", "B", "C", "D"]:
        opt = first_options.get(label, label)
        seeded = (swift_seed or {}).get(label)
        if seeded and steps_quality_ok(seeded, opt, goal_type, siblings):
            nmap[label] = sanitize(seeded)[:4]
            while len(nmap[label]) < 4:
                nmap[label].append(E_STEPS[len(nmap[label]) - 1])
            continue

        if goal_type == "target_goal":
            steps = target_steps(opt, inp, siblings)
        elif goal_type == "detail_goal":
            steps = detail_steps(opt, inp)
        else:
            steps = direction_steps(opt, domain, inp, siblings, required_groups)

        nmap[label] = pad_steps(dedupe_option_echo(steps, opt), opt, domain)

    nmap["E"] = E_STEPS
    return nmap


def normalize_first_options(first: dict[str, str]) -> dict[str, str]:
    out = dict(first)
    labels = ["A", "B", "C", "D"]
    present = [k for k in labels if k in out and out[k].strip()]
    if len(present) < 4:
        fillers = [
            "补充一个更具体的结果",
            "换一个结果方向",
            "自定义结果描述",
            "重新描述目标",
        ]
        fi = 0
        for k in labels:
            if k not in out or not out[k].strip():
                out[k] = fillers[fi % len(fillers)]
                fi += 1
    out["E"] = out.get("E") or "以上都不是"
    return out


def load_case_meta() -> dict[int, dict[str, Any]]:
    merged_path = ROOT / "result-clarification-1000-cases.json"
    if not merged_path.exists():
        return {}
    cases = json.loads(merged_path.read_text(encoding="utf-8"))
    return {
        c["id"]: {
            "forbiddenTerms": c.get("forbiddenTerms", []),
            "requiredGroups": c.get("requiredGroups", []),
            "firstOptions": c.get("firstOptions"),
            "goalType": c.get("goalType"),
        }
        for c in cases
    }


def load_swift_seeds() -> dict[int, dict[str, list[str]]]:
    if not SWIFT_EXPORT.exists():
        return {}
    data = json.loads(SWIFT_EXPORT.read_text(encoding="utf-8"))
    return {r["caseId"]: r.get("nextStepMap", {}) for r in data}


def build_record(
    exp: dict[str, Any],
    meta: dict[str, Any],
    swift_seed: dict[str, list[str]] | None,
) -> dict[str, Any]:
    gt_raw = exp.get("goalType") or meta.get("goalType") or "direction"
    gt = goal_type_label(gt_raw)
    first_src = meta.get("firstOptions") or exp.get("firstOptions") or {}
    first = normalize_first_options(dict(first_src))
    domain = exp.get("domain") or ""
    inp = exp.get("input") or ""
    return {
        "caseId": exp["caseId"],
        "input": inp,
        "domain": domain,
        "goalType": gt,
        "firstOptions": first,
        "nextStepMap": build_next_step_map(
            gt, domain, inp, first,
            required_groups=meta.get("requiredGroups"),
            swift_seed=swift_seed,
        ),
        "finalConvergenceRule": FINAL_RULE,
        "forbidden": meta.get("forbiddenTerms", []),
    }


def inject_into_case(case: dict[str, Any], record: dict[str, Any]) -> dict[str, Any]:
    out = dict(case)
    out["firstOptions"] = record["firstOptions"]
    out["nextStepMap"] = record["nextStepMap"]
    out["finalConvergenceRule"] = record["finalConvergenceRule"]
    if record.get("forbidden"):
        merged = list(dict.fromkeys([*(out.get("forbiddenTerms") or []), *record["forbidden"]]))
        out["forbiddenTerms"] = merged
    return out


def process_batch_files(records: dict[int, dict[str, Any]]) -> int:
    touched = 0
    for fname in BATCH_FILES:
        path = ROOT / fname
        if not path.exists():
            continue
        raw = json.loads(path.read_text(encoding="utf-8"))
        changed = False
        for i, case in enumerate(raw):
            cid = case.get("id")
            if cid in records:
                raw[i] = inject_into_case(case, records[cid])
                changed = True
                touched += 1
        if changed:
            path.write_text(json.dumps(raw, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    if LEGACY.exists():
        raw = json.loads(LEGACY.read_text(encoding="utf-8"))
        changed = False
        for i, case in enumerate(raw):
            cid = case.get("id")
            if cid in records:
                raw[i] = inject_into_case(case, records[cid])
                changed = True
        if changed:
            LEGACY.write_text(json.dumps(raw, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return touched


def validate(records: list[dict[str, Any]]) -> dict[str, Any]:
    issues: list[str] = []
    generic_count = 0
    for r in records:
        cid = r["caseId"]
        fo = r["firstOptions"]
        nm = r["nextStepMap"]
        for k in ["A", "B", "C", "D", "E"]:
            if k not in fo:
                issues.append(f"#{cid} missing firstOptions.{k}")
            if k not in nm or len(nm[k]) != 4:
                issues.append(f"#{cid} bad nextStepMap.{k}")
            else:
                for step in nm[k]:
                    check = step
                    for seg in re.findall(r"「([^」]+)」", step):
                        check = check.replace(f"「{seg}」", "")
                    if any(f in check for f in FORBIDDEN_NEXT):
                        issues.append(f"#{cid} forbidden in {k}: {step}")
                    if k != "E" and is_generic_step(step):
                        generic_count += 1
                        issues.append(f"#{cid} generic in {k}: {step}")
    return {
        "valid": len(issues) == 0,
        "issueCount": len(issues),
        "genericCount": generic_count,
        "issues": issues[:30],
    }


def main() -> None:
    if not EXPORT.exists():
        raise SystemExit(f"Missing export: {EXPORT}. Run export-first-options first.")

    exports = json.loads(EXPORT.read_text(encoding="utf-8"))
    meta_by_id = load_case_meta()
    swift_seeds = load_swift_seeds()

    records_list = [
        build_record(
            exp,
            meta_by_id.get(exp["caseId"], {}),
            swift_seeds.get(exp["caseId"]),
        )
        for exp in exports
    ]
    records = {r["caseId"]: r for r in records_list}

    OUT_CORPUS.write_text(
        json.dumps(records_list, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )

    validation = validate(records_list)
    touched = process_batch_files(records)

    subprocess.run(["python3", str(ROOT / "merge-result-clarification-1000-cases.py")], check=True)

    merged = json.loads((ROOT / "result-clarification-1000-cases.json").read_text(encoding="utf-8"))
    with_map = sum(1 for c in merged if c.get("nextStepMap"))
    print(f"generated {len(records_list)} nextStepMap records")
    print(f"corpus -> {OUT_CORPUS}")
    print(f"injected into {touched} batch cases")
    print(f"merged cases with nextStepMap: {with_map}/1000")
    print(f"validation: {validation}")


if __name__ == "__main__":
    main()
