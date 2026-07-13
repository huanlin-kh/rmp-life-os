//
//  RMPCorePositionEngine.swift
//  mylifeos
//
//  与 rmp-core/position-engine 对齐 — 默认阶段1预判，无证据可继续
//

import Foundation

enum RMPCorePositionEngine {
    struct Output: Equatable {
        let stageIndex: Int
        let label: String
        let reason: String
        let nextGap: String
        let nextActionHint: String
        let canProceed: Bool
    }

    static func assess(verificationGoal: String, result: String = "") -> Output? {
        let goal = verificationGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !goal.isEmpty else { return nil }

        let corpus = "\(goal) \(result)".lowercased()
        let domain = EvidenceBlueprintEngine.resolveDomain(corpus: corpus)
        let stages = stageLabels(for: domain, goal: goal)
        let first = stages[0]

        return Output(
            stageIndex: 1,
            label: first.name,
            reason: "尚未获得后续阶段所需证据，默认位于第一阶段起点",
            nextGap: stages.count > 1 ? stages[1].name : "下一阶段证据",
            nextActionHint: first.firstActionTitle,
            canProceed: true
        )
    }

    private struct StageLabel {
        let name: String
        let evidenceGained: String
        let firstActionTitle: String
    }

  private static func stageLabels(for domain: EvidenceBlueprintDomain, goal: String) -> [StageLabel] {
        switch domain {
        case .revenue:
            return [
                StageLabel(name: "明确变现方向", evidenceGained: "知道向谁、用什么方式收钱", firstActionTitle: "列出3个可能付费对象并写出各自痛点"),
                StageLabel(name: "获得第一笔收入", evidenceGained: "出现第一笔真实付款", firstActionTitle: "向1位目标对象发出报价或收款请求"),
                StageLabel(name: "验证稳定收入", evidenceGained: "收入可重复出现", firstActionTitle: "对照验证目标核对当前收入进度"),
            ]
        case .jobOffer:
            return [
                StageLabel(name: "明确目标岗位", evidenceGained: "目标岗位与要求被写清", firstActionTitle: "写出目标岗位JD与自身差距清单"),
                StageLabel(name: "获得面试机会", evidenceGained: "出现有效面试邀请", firstActionTitle: "投递或联系3个目标岗位并记录回复"),
                StageLabel(name: "获得Offer", evidenceGained: "达成录用结果", firstActionTitle: "准备并参加1次面试或跟进Offer进度"),
            ]
        case .weightLoss:
            return [
                StageLabel(name: "建立可追踪基线", evidenceGained: "体重/围度基线被记录", firstActionTitle: "测量并记录今日体重与关键围度"),
                StageLabel(name: "出现可观察变化", evidenceGained: "身体指标出现变化", firstActionTitle: "执行1次计划运动并记录饮食"),
                StageLabel(name: "达成减重目标", evidenceGained: "达成验证目标", firstActionTitle: "对照验证目标测量并记录"),
            ]
        case .productUsers:
            return [
                StageLabel(name: "验证需求假设", evidenceGained: "核心假设被初步验证", firstActionTitle: "与3位目标用户完成15分钟访谈"),
                StageLabel(name: "获得真实用户", evidenceGained: "出现真实使用者", firstActionTitle: "邀请1位用户完成体验并收集反馈"),
                StageLabel(name: "达成用户目标", evidenceGained: "达成验证目标", firstActionTitle: "对照验证目标统计用户进度"),
            ]
        default:
            return [
                StageLabel(name: "假设验证", evidenceGained: "核心假设被初步验证", firstActionTitle: "完成一次最小验证实验"),
                StageLabel(name: "重复验证", evidenceGained: "结果可重复出现", firstActionTitle: "用相同方法再完成一次验证"),
                StageLabel(name: "目标验证", evidenceGained: "达成验证目标", firstActionTitle: "对照验证目标完成最终验收"),
            ]
        }
    }
}
