//
//  EvidenceBlueprintModels.swift
//  mylifeos
//
//  RMP 证据驱动蓝图引擎 V3 · 领域模型
//

import Foundation

/// 蓝图生成输入：以验证目标为起点，而非任务拆解。
struct EvidenceBlueprintInput: Equatable {
    var verificationGoal: String
    var territory: String
    var currentPosition: String
    var mainObstacle: String
    var dailyTime: String
    var dailyMinutes: Int
}

/// 完整证据蓝图：验证目标 → 证据阶段 → 证据关卡 → 最小验证动作
struct EvidenceBlueprint: Equatable, Codable {
    var verificationGoal: String
    var stages: [EvidenceStage]
}

/// 证据阶段 = 当前最缺失的证据类型（不是时间顺序阶段）
struct EvidenceStage: Equatable, Codable, Identifiable {
    var id: String
    var order: Int
    /// 例如：需求验证、付费验证
    var name: String
    /// 完成后获得什么新证据
    var evidenceGained: String
    /// 本阶段最大失败风险（必须来自当前阶段，禁止模板套话）
    var stageRisk: String
    /// 进入下一阶段的条件
    var nextStageCondition: String
    var gates: [EvidenceGate]
}

/// 关键缺口：当前距离验证目标最缺的一份证据（只能有一个）
struct EvidenceCriticalGap: Equatable {
    var name: String
    var reason: String
    var priorityLevelName: String
}

/// 证据关卡 = 完成后用户状态发生变化（不是待办任务）
struct EvidenceGate: Equatable, Codable, Identifiable {
    var id: String
    var name: String
    /// 状态变化描述，例如：从 0 用户变成 1 用户
    var stateChange: String
    var actions: [MinimalVerificationAction]
}

/// 最小验证动作 = 获得关卡证据的最小动作（15 分钟可开始）
struct MinimalVerificationAction: Equatable, Codable, Identifiable {
    var id: String
    var title: String
    var completionStandard: String
    var evidenceGained: String
    var estimatedMinutes: Int
}

enum EvidenceBlueprintDomain: Equatable {
    case orders
    case revenue
    case productUsers
    case jobOffer
    case weightLoss
    case examScore
    case passiveIncome
    case generic
}

struct EvidenceBlueprintMetrics: Equatable {
    var targetCount: Int?
    var targetUnit: String?
    var timeframeDays: Int?
}

struct EvidenceBlueprintAuditScore: Equatable {
    var score: Int
    var passed: Bool
    var decision: String
    var breakdown: [String: Int]
    var failures: [String]
}
