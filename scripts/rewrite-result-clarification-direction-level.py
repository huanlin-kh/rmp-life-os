#!/usr/bin/env python3
"""Rewrite execution-level requiredGroups in case corpus to direction/result level."""
from __future__ import annotations

import json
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

LEGACY_281_300 = ROOT / "result-clarification-300-cases.json"

EXECUTION_TERMS = [
    "服务定位", "客户来源", "交付流程", "学习计划", "预算安排", "时间安排",
    "话术", "清单", "打卡", "复盘", "每天做什么", "具体步骤", "行动方案",
    "选品", "上架", "出摊", "获客", "模考计划", "复习计划", "背诵计划",
    "训练计划", "饮食计划", "护肤计划", "沟通话术", "回应话术", "日计划",
    "上架商品", "出摊地点", "放弃清单", "取舍清单",
]

# Per-case direction/result level requiredGroups (aligned with engine presets after sync)
REWRITE_BY_ID: dict[int, list[list[str]]] = {
    83: [["连续方向回顾", "回顾"], ["习惯稳定", "习惯"], ["30天"], ["方向回顾"]],
    126: [["核心流程闭环", "核心流程"], ["支付闭环", "支付"], ["反馈闭环", "反馈"], ["运营闭环", "闭环"]],
    127: [["鸿蒙"], ["应用市场", "审核"], ["正式发布", "发布"]],
    136: [["可复制增长", "增长"], ["可复制交付", "交付"], ["可复制盈利", "盈利"]],
    183: [["方向回顾模块", "回顾模块"], ["模块完成", "完成"]],
    218: [["学习规划模块", "规划"], ["学习模块完成", "完成"]],
    238: [["习惯记录功能", "记录"], ["功能完成", "完成"]],
    289: [["连续方向回顾", "回顾"], ["习惯稳定", "习惯"], ["30天"], ["方向回顾"]],
    389: [["34省", "省"], ["自驾旅行", "自驾"], ["深度旅行"], ["旅居"]],
    430: [["规律作息", "作息"], ["规律饮食", "饮食"], ["固定节律", "节律"], ["固定作息"]],
    456: [["晨间仪式", "晨间"], ["睡前仪式", "睡前"], ["每日仪式"], ["节律仪式"]],
    457: [["居住环境", "居住"], ["穿搭"], ["饮食"], ["时间分配", "时间"]],
    473: [["早起习惯", "早起"], ["专注训练", "专注"], ["方向回顾", "回顾"], ["习惯坚持", "坚持"]],
    485: [["学习时长", "学习"], ["完成课程", "课程"], ["连续坚持", "坚持"], ["输出笔记", "笔记"]],
    490: [["早睡"], ["运动"], ["学习"], ["方向回顾", "回顾"]],
    493: [["学习输出", "输出"], ["任务完成", "任务"], ["技能练习", "技能"], ["方向回顾", "回顾"]],
    611: [["痛苦回顾", "回顾"], ["接纳现实", "接纳"], ["注意力回到当下", "当下"], ["新目标", "目标"]],
    618: [["作息稳定", "作息"], ["任务明确", "任务"], ["每日完成感", "完成"], ["减少逃避", "逃避"]],
    695: [["完成就诊", "就诊"], ["降低恐惧", "恐惧"], ["问题梳理", "问题"], ["复查安排", "复查"]],
    702: [["冲动", "购买"], ["购买计划", "计划"], ["延迟消费", "延迟"], ["支出", "月支出"]],
    709: [["问题拆解", "拆解"], ["自己做决定", "决定"], ["完成", "处理"], ["结果回顾", "结果"]],
    711: [["接电话", "电话"], ["沟通准备", "准备"], ["减少回避", "回避"], ["沟通", "必要"]],
    717: [["工作节奏", "工作"], ["生活节奏", "生活"], ["休息节奏", "休息"], ["学习节奏", "学习"]],
    745: [["表达前", "暂停"], ["场合判断", "场合"], ["说话回顾", "说话"], ["减少冲突", "冲突"]],
    763: [["羞耻", "触发"], ["自我接纳", "接纳"], ["停止自我攻击", "攻击"], ["重新行动", "行动"]],
    803: [["服务稳定", "服务"], ["客户满意", "满意"], ["反馈机制", "反馈"], ["标准化", "标准"]],
    805: [["陌生客户", "陌生"], ["公域引流", "公域"], ["私域转化", "私域"], ["渠道建设", "渠道"]],
    808: [["首日营业", "营业"], ["日营业额", "营业额"], ["利润"], ["稳定营业", "稳定"]],
    809: [["第一单"], ["稳定成交", "成交"], ["商品验证", "商品"], ["月销售额", "销售额"]],
    810: [["直播开播", "开播"], ["第一单成交", "成交"], ["带货收入", "收入"], ["迭代优化", "优化"]],
    814: [["财产梳理", "财产"], ["继承安排", "继承"], ["法律咨询", "法律"], ["遗嘱文件", "遗嘱"]],
    832: [["任务排序", "排序"], ["提前准备", "准备"], ["减少拖延", "拖延"], ["情绪稳定", "稳定"]],
    833: [["固定起床", "起床"], ["睡前准备", "睡前"], ["连续记录", "记录"], ["连续达标", "达标"]],
    838: [["家务分工", "分工"], ["固定时间", "时间"], ["家人分工", "家人"], ["房间整洁", "整洁"]],
    842: [["每日记账", "记账"], ["分类支出", "支出"], ["月度回顾", "月度"], ["支出下降", "下降"]],
    862: [["沟通边界", "边界"], ["情绪边界"], ["家庭沟通", "沟通"], ["减少冲突", "冲突"]],
    867: [["沟通频率", "频率"], ["沟通方式", "沟通"], ["展示计划", "计划"], ["情绪边界", "边界"]],
    872: [["发火", "减少"], ["情绪暂停", "暂停"], ["沟通训练", "沟通"], ["冲突回顾", "冲突"]],
    873: [["抱怨", "减少"], ["问题转行动", "行动"], ["感恩记录", "感恩"], ["情绪回顾", "情绪"]],
    876: [["熬夜减少", "熬夜"], ["停止自责", "自责"], ["恢复作息", "作息"], ["替代放松", "放松"]],
    877: [["降低计划", "强度"], ["停止自我攻击", "攻击"], ["最低标准", "标准"], ["情绪稳定", "稳定"]],
    883: [["目的地"], ["预算"], ["行程规划", "时间"], ["父母身体", "身体"]],
    893: [["婚礼预算", "预算"], ["场地"], ["宾客"], ["行程规划", "时间"]],
    894: [["预算上限", "预算"], ["项目优先级", "项目"], ["支出控制", "支出"], ["优先级"]],
    903: [["商品验证", "商品"], ["地点验证", "地点"], ["日营业额", "营业额"], ["利润"]],
    910: [["第一单"], ["月销售额", "销售额"], ["商品验证", "商品"], ["稳定成交", "成交"]],
    911: [["技能接单型", "接单"], ["内容创作型", "内容"], ["咨询服务型", "咨询"], ["远程工作型", "远程"]],
    915: [["服务方向", "方向"], ["第一个客户", "客户"], ["收费标准", "收费"], ["交付标准", "交付"]],
    924: [["网购时长", "减少"], ["购买计划", "计划"], ["延迟下单", "延迟"], ["支出下降", "支出"]],
    958: [["选择前评估", "评估"], ["选择后回顾", "回顾"], ["反复懊悔", "懊悔"], ["决策规则", "规则"]],
    996: [["当前主线", "主线"], ["90天", "目标"], ["长期方向", "方向"], ["明确放弃", "放弃"]],
}

FORBIDDEN_ADD_BY_ID: dict[int, list[str]] = {
    83: ["复盘"],
    126: ["复盘"],
    127: ["App Store", "上架"],
    136: ["获客"],
    183: ["复盘"],
    218: ["学习计划"],
    238: ["打卡"],
    289: ["复盘"],
    389: ["打卡"],
    430: ["复盘"],
    456: ["复盘"],
    457: ["时间安排"],
    473: ["复盘"],
    485: ["打卡"],
    490: ["复盘"],
    493: ["复盘"],
    611: ["复盘"],
    618: ["清单"],
    695: ["清单"],
    702: ["清单"],
    709: ["复盘"],
    711: ["话术"],
    717: ["日计划", "复盘"],
    745: ["复盘"],
    763: ["复盘"],
    803: ["交付流程"],
    805: ["获客"],
    808: ["出摊"],
    809: ["选品", "上架"],
    810: ["复盘"],
    814: ["清单"],
    832: ["日计划"],
    833: ["打卡"],
    838: ["清单"],
    842: ["复盘"],
    862: ["话术", "回应话术"],
    867: ["话术", "回应话术"],
    872: ["复盘"],
    873: ["复盘"],
    876: ["复盘"],
    877: ["复盘"],
    883: ["时间安排"],
    893: ["时间安排"],
    894: ["清单"],
    903: ["选品", "出摊"],
    910: ["选品", "上架"],
    911: ["服务定位", "客户来源", "交付流程"],
    915: ["服务定位", "交付流程"],
    924: ["清单"],
    958: ["复盘"],
    996: ["清单", "放弃清单"],
}


def merge_forbidden(case: dict[str, Any], extra: list[str]) -> None:
    existing = case.get("forbiddenTerms") or []
    case["forbiddenTerms"] = list(dict.fromkeys([*existing, *extra]))


def apply_rewrite(case: dict[str, Any]) -> bool:
    cid = case["id"]
    if cid not in REWRITE_BY_ID:
        return False
    groups = REWRITE_BY_ID[cid]
    if "requiredGroups" in case:
        case["requiredGroups"] = groups
    elif "requiredTerms" in case:
        case["requiredTerms"] = [g[0] for g in groups]
    else:
        case["requiredGroups"] = groups
    if cid in FORBIDDEN_ADD_BY_ID:
        inp = case.get("input", "")
        extra = [t for t in FORBIDDEN_ADD_BY_ID[cid] if t not in inp]
        merge_forbidden(case, extra)
    return True


def audit_execution(case: dict[str, Any]) -> list[str]:
    groups = case.get("requiredGroups") or [[t] for t in case.get("requiredTerms") or []]
    flat = [g for group in groups for g in group]
    return sorted({t for t in EXECUTION_TERMS if any(t in item for item in flat)})


def process_file(path: Path) -> tuple[int, int]:
    if not path.exists():
        return 0, 0
    raw = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(raw, list):
        return 0, 0
    changed = 0
    for case in raw:
        if apply_rewrite(case):
            changed += 1
    path.write_text(json.dumps(raw, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return changed, len(raw)


def main() -> None:
    total_changed = 0
    for fname in BATCH_FILES:
        n, _ = process_file(ROOT / fname)
        if n:
            print(f"  {fname}: {n} cases rewritten")
        total_changed += n

    if LEGACY_281_300.exists():
        n, _ = process_file(LEGACY_281_300)
        if n:
            print(f"  {LEGACY_281_300.name}: {n} cases rewritten")
        total_changed += n

    print(f"Total rewritten: {total_changed}")

    import subprocess

    subprocess.run(["python3", str(ROOT / "merge-result-clarification-1000-cases.py")], check=True)

    merged = json.loads((ROOT / "result-clarification-1000-cases.json").read_text(encoding="utf-8"))
    remaining = [(c["id"], c["input"], audit_execution(c)) for c in merged if audit_execution(c)]
    print(f"Remaining execution-level in merged corpus: {len(remaining)}")
    for row in remaining[:20]:
        print(" ", row)


if __name__ == "__main__":
    main()
