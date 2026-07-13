//
//  ResultClarificationGoalSchema.swift
//  mylifeos
//
//  Goal Schema：结果澄清阶段的统一目标结构体。
//  Ontology 决定合法 slot；Gap Detector 决定补哪个 slot。
//

import Foundation

enum ResultClarificationGoalSchema {

    /// 验证层 slot（数量 / 时间 / 口径）
    struct VerificationSlot: Equatable, Codable {
        var quantity: String?
        var timeRange: String?
        var scope: String?

        var isComplete: Bool {
            quantity != nil && timeRange != nil && scope != nil
        }

        static let empty = VerificationSlot()
    }

    /// 系统对当前目标的理解（随用户选择逐步填充）
    struct Goal: Equatable, Codable {
        var rawInput: String
        var ontology: ResultClarificationGoalOntology.Kind?
        var domain: String?
        var definition: String?
        var purpose: String?
        var direction: String?
        var target: String?
        var result: String?
        var repairGoal: String?
        var components: [String]?
        var componentsConfirmed: Bool
        var verification: VerificationSlot
        var confirmedPath: [String]

        init(
            rawInput: String,
            ontology: ResultClarificationGoalOntology.Kind? = nil,
            domain: String? = nil,
            definition: String? = nil,
            purpose: String? = nil,
            direction: String? = nil,
            target: String? = nil,
            result: String? = nil,
            repairGoal: String? = nil,
            components: [String]? = nil,
            componentsConfirmed: Bool = false,
            verification: VerificationSlot = .empty,
            confirmedPath: [String] = []
        ) {
            self.rawInput = rawInput
            self.ontology = ontology
            self.domain = domain
            self.definition = definition
            self.purpose = purpose
            self.direction = direction
            self.target = target
            self.result = result
            self.repairGoal = repairGoal
            self.components = components
            self.componentsConfirmed = componentsConfirmed
            self.verification = verification
            self.confirmedPath = confirmedPath
        }

        /// 从用户首轮输入初始化 schema（仅填已知 slot）
        static func bootstrap(from rawInput: String, ontology: ResultClarificationGoalOntology.Kind) -> Goal {
            let stripped = stripIntentPrefix(rawInput)
            var goal = Goal(rawInput: rawInput, ontology: ontology)

            switch ontology {
            case .identity:
                goal.target = stripped
            case .result:
                goal.result = stripped
            case .method:
                goal.target = stripped
            case .relationship:
                goal.target = stripped
            default:
                break
            }
            return goal
        }

        private static func stripIntentPrefix(_ text: String) -> String {
            var s = text.trimmingCharacters(in: .whitespacesAndNewlines)
            for prefix in ["我要", "我想", "想要", "希望", "目标是", "计划"] {
                if s.hasPrefix(prefix) {
                    s = String(s.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                    break
                }
            }
            return s
        }
    }

    /// 身份组成确认锚点（与 ProgressRuleEngine.componentTargets 对齐）
    static let componentTargetKeys = ["健身教练", "律师", "心理咨询师"]

    static func isComponentTarget(_ text: String) -> Bool {
        let corpus = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return componentTargetKeys.contains { corpus.contains($0) }
    }

    /// 信息缺口类型
    enum InformationGap: String, Equatable, CaseIterable, Codable {
        case definition
        case purpose
        case direction
        case components
        case repairGoal
        case result
        case verification
        case recovery
    }

    /// 缺口检测结果
    struct GapDetection: Equatable {
        let goal: Goal
        let primaryGap: InformationGap?
        let allGaps: [InformationGap]
        let canConverge: Bool
        let reason: String
    }
}
