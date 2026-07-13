//
//  ResultClarificationDomainTree.swift
//  mylifeos
//
//  领域追问树（Domain Tree）：15 棵固定树，驱动多轮收敛。
//

import Foundation

enum ResultClarificationDomainTree {

    struct TreeDefinition: Equatable {
        let id: String
        let productDomain: String
        let engineCategories: [String]
        let layer1: [String]
        let description: String
    }

    /// 15 棵领域追问树（第一层选项固定，深层由 ClarifyTree.json 驱动）
    static let trees: [TreeDefinition] = [
        TreeDefinition(
            id: "wealth",
            productDomain: "财富事业",
            engineCategories: ["财富", "事业", "产品"],
            layer1: ["增加收入", "增加存款", "增加资产", "财务自由"],
            description: "财富树"
        ),
        TreeDefinition(
            id: "career",
            productDomain: "职业发展",
            engineCategories: ["职业"],
            layer1: ["跳槽", "升职", "岗位转换", "自由职业"],
            description: "职业树"
        ),
        TreeDefinition(
            id: "exam",
            productDomain: "考试证书",
            engineCategories: ["考试", "技能"],
            layer1: ["考公", "考研", "考证", "语言考试"],
            description: "考试树"
        ),
        TreeDefinition(
            id: "learning",
            productDomain: "学习成长",
            engineCategories: ["学习"],
            layer1: ["技能学习", "读书计划", "方法论", "学历提升"],
            description: "学习树"
        ),
        TreeDefinition(
            id: "health",
            productDomain: "健康运动",
            engineCategories: ["健康", "减肥"],
            layer1: ["体检指标", "运动习惯", "作息调整", "体重管理"],
            description: "健康树"
        ),
        TreeDefinition(
            id: "love",
            productDomain: "恋爱婚姻",
            engineCategories: ["恋爱"],
            layer1: ["脱单", "恋爱", "结婚", "关系修复"],
            description: "恋爱树"
        ),
        TreeDefinition(
            id: "family",
            productDomain: "家庭关系",
            engineCategories: ["家庭"],
            layer1: ["亲子", "父母关系", "家务分工", "家庭氛围"],
            description: "家庭树"
        ),
        TreeDefinition(
            id: "social",
            productDomain: "社交人际",
            engineCategories: ["社交"],
            layer1: ["拓展人脉", "表达能力", "边界感", "冲突修复"],
            description: "社交树"
        ),
        TreeDefinition(
            id: "emotion",
            productDomain: "情绪心理",
            engineCategories: ["情绪"],
            layer1: ["边界感", "自信", "自我接纳", "情绪稳定"],
            description: "情绪树"
        ),
        TreeDefinition(
            id: "lifestyle",
            productDomain: "生活方式",
            engineCategories: ["健康", "情绪", "财富"],
            layer1: ["作息", "消费", "生活节奏", "形象提升"],
            description: "生活方式树"
        ),
        TreeDefinition(
            id: "creation",
            productDomain: "创作表达",
            engineCategories: ["内容创作"],
            layer1: ["写作", "视频", "设计", "个人品牌"],
            description: "创作树"
        ),
        TreeDefinition(
            id: "living",
            productDomain: "居住环境",
            engineCategories: ["家庭", "财富"],
            layer1: ["搬家", "装修", "租房", "买房"],
            description: "居住树"
        ),
        TreeDefinition(
            id: "travel",
            productDomain: "旅行体验",
            engineCategories: ["财富", "家庭"],
            layer1: ["国内出行", "出境旅行", "深度体验", "亲子旅行"],
            description: "旅行树"
        ),
        TreeDefinition(
            id: "influence",
            productDomain: "影响力",
            engineCategories: ["内容创作", "事业"],
            layer1: ["个人品牌", "粉丝增长", "口碑", "行业影响力"],
            description: "影响力树"
        ),
        TreeDefinition(
            id: "life_direction",
            productDomain: "人生方向",
            engineCategories: ["人生方向"],
            layer1: ["探索兴趣", "尝试方向", "缩小范围", "确定主线"],
            description: "人生方向探索树"
        ),
    ]

    static let treeCount = 15

    // MARK: - Public

    static func resolveTreeId(engineCategory: String, userInput: String = "") -> String {
        let corpus = userInput.lowercased()
        if isUnknownInput(corpus) { return "life_direction" }
        if let exact = trees.first(where: { $0.engineCategories.contains(engineCategory) }) {
            if exact.id == "lifestyle" || exact.id == "living" || exact.id == "travel" {
                return specializedTreeId(for: corpus, fallback: exact.id)
            }
            return exact.id
        }
        return "life_direction"
    }

    static func tree(for id: String) -> TreeDefinition? {
        trees.first { $0.id == id }
    }

    static func layer1Options(for treeId: String) -> [String] {
        tree(for: treeId)?.layer1 ?? trees.first { $0.id == "life_direction" }!.layer1
    }

    static func productDomain(for treeId: String) -> String {
        tree(for: treeId)?.productDomain ?? "人生方向"
    }

    static func nextStep(
        treeId: String,
        goal: String,
        afterNodeId: String? = nil
    ) -> ResultClarificationClarifyTree.ClarifyStep? {
        if let step = ResultClarificationClarifyTree.nextStep(for: goal, afterNodeId: afterNodeId) {
            return step
        }
        guard afterNodeId == nil else { return nil }
        let options = layer1Options(for: treeId)
        guard options.count >= 2 else { return nil }
        let labels = ["A", "B", "C", "D"]
        return ResultClarificationClarifyTree.ClarifyStep(
            nodeId: "\(treeId).layer1",
            primaryCategory: tree(for: treeId)?.engineCategories.first ?? "人生方向",
            question: "当你说「\(goal)」时，你更接近哪一种？",
            options: options.enumerated().map { (labels[$0.offset], $0.element) }
        )
    }

    static func buildLayer1Reply(treeId: String, goal: String) -> String {
        let options = layer1Options(for: treeId)
        let block = ["A", "B", "C", "D"].prefix(options.count).enumerated()
            .map { "\(["A", "B", "C", "D"][$0.offset]) \($0.element)" }
            .joined(separator: "\n")
        return """
        当你说「\(goal)」时，你更接近哪一种？
        \(block)
        E 以上都不是
        """
    }

    static func isUnknownInput(_ corpus: String) -> Bool {
        let markers = [
            "不知道", "不清楚", "没想好", "不确定", "随便", "帮我选",
            "不知道做什么", "不知道干什么", "没有方向", "迷茫",
        ]
        return markers.contains { corpus.contains($0) }
    }

    static func isStructuredDilemmaInput(_ corpus: String) -> Bool {
        let c = corpus.lowercased()
        if c.contains("要不要结婚") || c.contains("要不要生孩子") {
            return true
        }
        if c.contains("赚钱") && (c.contains("不知道") || c.contains("没方向") || c.contains("不知道做什么")) {
            return true
        }
        if c.contains("自由职业") && (c.contains("没有技能") || c.contains("没技能") || c.contains("无技能")) {
            return true
        }
        return false
    }

    static func shouldEnterLifeDirectionTree(_ message: String) -> Bool {
        let corpus = message.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if isStructuredDilemmaInput(corpus) { return false }
        return isUnknownInput(corpus)
    }

    // MARK: - Private

    private static func specializedTreeId(for corpus: String, fallback: String) -> String {
        if corpus.contains("变美") || corpus.contains("变好看") || corpus.contains("形象")
            || corpus.contains("外貌") || corpus.contains("穿搭") || corpus.contains("护肤") {
            return "lifestyle"
        }
        if corpus.contains("搬家") || corpus.contains("装修") || corpus.contains("租房") || corpus.contains("买房") {
            return "living"
        }
        if corpus.contains("旅行") || corpus.contains("旅游") || corpus.contains("出行") {
            return "travel"
        }
        if corpus.contains("作息") || corpus.contains("消费") || corpus.contains("生活节奏") {
            return "lifestyle"
        }
        return fallback
    }
}
