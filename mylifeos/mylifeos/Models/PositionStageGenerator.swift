//
//  PositionStageGenerator.swift
//  mylifeos
//
//  RMP 当前位置引擎 V1 · 动态阶段生成器
//

import Foundation

enum PositionStageGenerator {
    static let remoteStageMapBudgetNanoseconds: UInt64 = 2_000_000_000

    struct Input: Equatable {
        let verificationGoal: String
        let completionProof: String
        let northStar: String
        let mainLine: String
        let territoryName: String
    }

    private struct ChatPayload: Encodable {
        struct Message: Encodable {
            let role: String
            let content: String
        }

        let model: String
        let temperature: Double
        let messages: [Message]
        let response_format: [String: String]
        let max_tokens: Int
    }

    private struct ChatResponse: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable {
                let content: String?
            }

            let message: Message
        }

        let choices: [Choice]
    }

    private struct RawCriterion: Decodable {
        let id: String?
        let description: String?
        let required: Bool?
    }

    private struct RawEvidenceRequirement: Decodable {
        let id: String?
        let description: String?
        let acceptedEvidenceKinds: [String]?
        let accepted_evidence_kinds: [String]?
        let satisfiesCriterionIDs: [String]?
        let satisfies_criterion_ids: [String]?
    }

    private struct RawStage: Decodable {
        let id: String?
        let order: Int?
        let name: String?
        let objective: String?
        let entryConditions: [RawCriterion]?
        let entry_conditions: [RawCriterion]?
        let exitConditions: [RawCriterion]?
        let exit_conditions: [RawCriterion]?
        let evidenceRequirements: [RawEvidenceRequirement]?
        let evidence_requirements: [RawEvidenceRequirement]?
    }

    private struct GenerationPayload: Decodable {
        let stages: [RawStage]?
    }

    private static let systemPrompt = """
    你是 RMP Life OS 的 Position Engine 阶段生成器。

    根据验证目标生成 3-5 个强绑定阶段，每个阶段必须包含：
    - 稳定 id（英文 snake_case）
    - order（从 1 连续递增）
    - name（结果型阶段名：用户一眼能懂自己将获得什么，禁止「调研准备/产品验证」等抽象过程词）
    - objective
    - entryConditions（至少 1 个 required=true）
    - exitConditions（至少 1 个 required=true）
    - evidenceRequirements（绑定具体 criterion id）

    禁止输出：
    - 澄清现状 / 最小验证 / 稳定推进 / 验证验收 等通用四阶段
    - 具体每日任务或行动步骤

    最后阶段 exitConditions 必须等价于验证目标完成标准。

    只返回 JSON：
    {
      "stages": [
        {
          "id": "clarify_income_target",
          "order": 1,
          "name": "明确收入目标",
          "objective": "...",
          "entry_conditions": [{"id":"e1","description":"...","required":true}],
          "exit_conditions": [{"id":"x1","description":"...","required":true}],
          "evidence_requirements": [
            {"id":"ev1","description":"...","accepted_evidence_kinds":["measurement"],"satisfies_criterion_ids":["x1"]}
          ]
        }
      ]
    }
    """

    static func generate(
        input: Input,
        version: Int = 1,
        allowRetry: Bool = true,
        timeoutNanoseconds: UInt64 = remoteStageMapBudgetNanoseconds
    ) async -> PositionStageMap? {
        let goal = input.verificationGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !goal.isEmpty else { return nil }

        let local = localStageMap(input: input, version: version)
        let validLocal = PositionStageMapValidator.validate(local).isEmpty ? local : nil

        guard let apiKey = APIConfig.resolvedAPIKey(for: .blueprint),
              !apiKey.isEmpty,
              let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint))
        else {
            return validLocal
        }

        return await withTaskGroup(of: PositionStageMap?.self) { group in
            group.addTask {
                await remoteStageMap(
                    url: url,
                    apiKey: apiKey,
                    input: input,
                    version: version,
                    allowRetry: allowRetry
                )
            }
            group.addTask {
                try? await Task.sleep(nanoseconds: timeoutNanoseconds)
                return nil
            }

            while let result = await group.next() {
                group.cancelAll()
                return result ?? validLocal
            }

            return validLocal
        }
    }

    private static func remoteStageMap(
        url: URL,
        apiKey: String,
        input: Input,
        version: Int,
        allowRetry: Bool
    ) async -> PositionStageMap? {
        if let payload = await requestGeneration(url: url, apiKey: apiKey, input: input),
           let map = normalize(payload: payload, input: input, version: version) {
            let failures = PositionStageMapValidator.validate(map)
            if failures.isEmpty {
                return map
            }
            if allowRetry,
               let retryPayload = await requestGeneration(
                   url: url,
                   apiKey: apiKey,
                   input: input,
                   retryReasons: failures
               ),
               let retryMap = normalize(payload: retryPayload, input: input, version: version),
               PositionStageMapValidator.validate(retryMap).isEmpty {
                return retryMap
            }
        }

        return nil
    }

    static func localStageMap(input: Input, version: Int = 1) -> PositionStageMap {
        let goal = input.verificationGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        let proof = input.completionProof.trimmingCharacters(in: .whitespacesAndNewlines)
        let corpus = "\(goal) \(proof) \(input.mainLine) \(input.territoryName)".lowercased()
        let stages: [PositionStage]

        if containsAny(corpus, ["被动收入", "覆盖生活费", "财务自由", "覆盖支出", "生活费"]) {
            stages = passiveIncomeStages(goal: goal, proof: proof)
        } else if containsAny(corpus, ["offer", "程序员", "开发", "工程师", "入职"]) {
            stages = programmerOfferStages(goal: goal, proof: proof)
        } else if containsAny(corpus, ["减", "体重", "公斤", "kg", "健身", "减脂"]) {
            stages = weightLossStages(goal: goal, proof: proof)
        } else if containsAny(corpus, ["产品", "mvp", "用户", "app", "rmp"]) {
            stages = productValidationStages(goal: goal, proof: proof)
        } else if containsAny(corpus, ["订单", "笔订单", "真实订单", "付费用户"]) {
            stages = orderValidationStages(goal: goal, proof: proof)
        } else if containsAny(corpus, ["财富", "收入", "赚钱", "副业", "资产"]) {
            stages = incomeGrowthStages(goal: goal, proof: proof)
        } else if containsAny(corpus, ["英语", "口语", "考试", "425", "雅思", "托福"]) {
            stages = languageStages(goal: goal, proof: proof)
        } else {
            stages = bespokeGenericStages(goal: goal, proof: proof)
        }

        return PositionStageMap(
            verificationGoal: goal,
            goalFingerprint: PositionEngineFingerprint.make(for: goal, completionProof: proof),
            version: version,
            stages: stages
        )
    }

    // MARK: - Local templates

    private static func passiveIncomeStages(goal: String, proof: String) -> [PositionStage] {
        [
            makeStage(
                id: "clarify_income_target",
                order: 1,
                name: "明确收入目标",
                objective: "把「\(goal)」拆成可核对的生活费与被动收入缺口",
                entry: [("e1", "已确认验证目标", true)],
                exit: [("x1", "已明确月度生活开支与被动收入缺口", true)],
                evidence: [
                    ("ev1", "已有收支或生活费记录", ["measurement", "systemRecord"], ["x1"]),
                ]
            ),
            makeStage(
                id: "build_income_source",
                order: 2,
                name: "建立收入来源",
                objective: "建立首个可产生被动或可持续收入的来源",
                entry: [("e2", "已明确收入方向与缺口", true)],
                exit: [("x2", "已产生第一笔被动或可持续收入", true)],
                evidence: [
                    ("ev2", "已有可交付产品、内容、服务或客户", ["artifact", "behavior"], ["e2"]),
                    ("ev3", "已有第一笔真实付款或入账", ["externalValidation", "measurement"], ["x2"]),
                ]
            ),
            makeStage(
                id: "cover_half_living_cost",
                order: 3,
                name: "收入覆盖50%生活费",
                objective: "让被动或可持续收入稳定覆盖一半生活开支",
                entry: [("e3", "已产生第一笔收入并完成定价验证", true)],
                exit: [("x3", "被动或可持续收入稳定覆盖50%生活费", true)],
                evidence: [
                    ("ev4", "已有连续收入记录且覆盖比例可核对", ["measurement", "externalValidation"], ["x3"]),
                ]
            ),
            makeStage(
                id: "cover_full_living_cost",
                order: 4,
                name: "收入覆盖100%生活费",
                objective: proof.isEmpty ? goal : proof,
                entry: [("e4", "收入已稳定覆盖50%生活费", true)],
                exit: [("x4", proof.isEmpty ? "被动或可持续收入稳定覆盖100%生活费" : proof, true)],
                evidence: [
                    ("ev5", "已有连续多期收入覆盖全部生活开支的记录", ["measurement", "externalValidation"], ["x4"]),
                ]
            ),
        ]
    }

    private static func programmerOfferStages(goal: String, proof: String) -> [PositionStage] {
        [
            makeStage(
                id: "learn_core_skills",
                order: 1,
                name: "学习基础技能",
                objective: "补齐目标岗位所需的基础编程技能",
                entry: [("e1", "已确认目标岗位方向", true)],
                exit: [("x1", "已完成核心语法与基础项目练习", true)],
                evidence: [
                    ("ev1", "已有学习记录或基础练习成果", ["behavior", "artifact"], ["x1"]),
                ]
            ),
            makeStage(
                id: "build_portfolio",
                order: 2,
                name: "完成项目作品",
                objective: "完成可展示的项目作品",
                entry: [("e2", "已掌握基础技能", true)],
                exit: [("x2", "已有可展示的项目作品", true)],
                evidence: [
                    ("ev2", "已有完整项目或作品集链接", ["artifact"], ["x2"]),
                ]
            ),
            makeStage(
                id: "apply_and_interview",
                order: 3,
                name: "投递与面试",
                objective: "通过投递和面试验证市场竞争力",
                entry: [("e3", "已有可展示作品", true)],
                exit: [("x3", "已完成有效投递并进入正式面试", true)],
                evidence: [
                    ("ev3", "已有投递记录或面试邀约", ["behavior", "externalValidation"], ["x3"]),
                ]
            ),
            makeStage(
                id: "receive_offer",
                order: 4,
                name: "获得Offer",
                objective: proof.isEmpty ? goal : proof,
                entry: [("e4", "已进入正式面试流程", true)],
                exit: [("x4", proof.isEmpty ? "已获得第一份程序员 Offer" : proof, true)],
                evidence: [
                    ("ev4", "已收到正式 Offer 或录用通知", ["externalValidation"], ["x4"]),
                ]
            ),
        ]
    }

    private static func weightLossStages(goal: String, proof: String) -> [PositionStage] {
        [
            makeStage(
                id: "start_execution",
                order: 1,
                name: "开始执行",
                objective: "启动第一个可执行的减重动作",
                entry: [("e1", "已确认目标体重或减重量", true)],
                exit: [("x1", "已开始记录体重并完成首次训练或饮食调整", true)],
                evidence: [
                    ("ev1", "已有体重记录或首次训练/饮食调整记录", ["measurement", "behavior"], ["x1"]),
                ]
            ),
            makeStage(
                id: "stable_habit",
                order: 2,
                name: "形成稳定习惯",
                objective: "把训练或饮食调整变成稳定习惯",
                entry: [("e2", "已开始执行减重动作", true)],
                exit: [("x2", "已连续多周保持训练或饮食节奏", true)],
                evidence: [
                    ("ev2", "已有连续训练或饮食打卡记录", ["behavior", "measurement"], ["x2"]),
                ]
            ),
            makeStage(
                id: "sustained_loss",
                order: 3,
                name: "体重持续下降",
                objective: "体重出现持续且可测量的下降",
                entry: [("e3", "已形成稳定执行习惯", true)],
                exit: [("x3", "体重已连续多周下降", true)],
                evidence: [
                    ("ev3", "已有连续体重下降记录", ["measurement"], ["x3"]),
                ]
            ),
            makeStage(
                id: "reach_target_weight",
                order: 4,
                name: "达到目标体重",
                objective: proof.isEmpty ? goal : proof,
                entry: [("e4", "体重已持续下降", true)],
                exit: [("x4", proof.isEmpty ? goal : proof, true)],
                evidence: [
                    ("ev4", "已有达到目标体重的测量记录", ["measurement"], ["x4"]),
                ]
            ),
        ]
    }

    private static func productValidationStages(goal: String, proof: String) -> [PositionStage] {
        [
            makeStage(
                id: "core_loop",
                order: 1,
                name: "跑通核心闭环",
                objective: "让最小核心流程可用",
                entry: [("e1", "已确认验证目标", true)],
                exit: [("x1", "核心流程可完整跑通一次", true)],
                evidence: [("ev1", "已有可跑通的核心流程或演示", ["artifact", "behavior"], ["x1"])]
            ),
            makeStage(
                id: "usable_beta",
                order: 2,
                name: "完成可试用版本",
                objective: "形成可给真实用户试用的版本",
                entry: [("e2", "核心流程已跑通", true)],
                exit: [("x2", "已有可交付给目标用户的试用版本", true)],
                evidence: [("ev2", "已有完整 UI 或可试用版本", ["artifact"], ["x2"])]
            ),
            makeStage(
                id: "user_validation",
                order: 3,
                name: "获得真实用户验证",
                objective: "收集真实用户使用与反馈",
                entry: [("e3", "已有可试用版本", true)],
                exit: [("x3", "已有真实用户完成体验并反馈", true)],
                evidence: [("ev3", "已有真实用户试用或反馈记录", ["externalValidation", "behavior"], ["x3"])]
            ),
            makeStage(
                id: "goal_proof",
                order: 4,
                name: "达成验证目标",
                objective: proof.isEmpty ? goal : proof,
                entry: [("e4", "已获得真实用户验证", true)],
                exit: [("x4", proof.isEmpty ? goal : proof, true)],
                evidence: [("ev4", "已有达到验证目标的验收记录", ["externalValidation", "measurement"], ["x4"])]
            ),
        ]
    }

    private static func orderValidationStages(goal: String, proof: String) -> [PositionStage] {
        [
            makeStage(
                id: "identify_target_users",
                order: 1,
                name: "明确目标用户",
                objective: "明确谁最可能购买「\(goal)」对应的产品或服务",
                entry: [("e1", "已确认验证目标", true)],
                exit: [("x1", "已明确目标用户与可交付产品", true)],
                evidence: [
                    ("ev1", "已有目标用户描述", ["systemRecord", "artifact"], ["x1"]),
                    ("ev2", "已有可交付产品", ["artifact"], ["x1"]),
                ]
            ),
            makeStage(
                id: "trial_users",
                order: 2,
                name: "获得体验用户",
                objective: "让真实目标用户完成体验，证明有人愿意试用",
                entry: [("e2", "已明确目标用户与可交付产品", true)],
                exit: [("x2", "已获得3位体验用户", true)],
                evidence: [
                    ("ev3", "已有可交付产品", ["artifact"], ["e2"]),
                    ("ev4", "已有3位体验用户", ["externalValidation"], ["x2"]),
                ]
            ),
            makeStage(
                id: "paying_user",
                order: 3,
                name: "获得第一位付费用户",
                objective: "验证有人愿意为此付费",
                entry: [("e3", "已获得3位体验用户", true)],
                exit: [("x3", "已获得第一位付费用户", true)],
                evidence: [("ev5", "已获得付费用户或付款记录", ["externalValidation", "measurement"], ["x3"])]
            ),
            makeStage(
                id: "reach_orders",
                order: 4,
                name: proof.isEmpty ? "获得3笔订单" : proof,
                objective: proof.isEmpty ? goal : proof,
                entry: [("e4", "已获得付费用户", true)],
                exit: [("x4", proof.isEmpty ? goal : proof, true)],
                evidence: [("ev6", "已产生3笔真实订单", ["externalValidation", "measurement"], ["x4"])]
            ),
        ]
    }

    private static func incomeGrowthStages(goal: String, proof: String) -> [PositionStage] {
        [
            makeStage(
                id: "clarify_gap",
                order: 1,
                name: "明确增收缺口",
                objective: "明确离「\(goal)」还差多少",
                entry: [("e1", "已确认验证目标", true)],
                exit: [("x1", "已明确当前收入与目标差距", true)],
                evidence: [("ev1", "已有收支或收入盘点记录", ["measurement", "systemRecord"], ["x1"])]
            ),
            makeStage(
                id: "first_revenue",
                order: 2,
                name: "获得第一笔收入",
                objective: "验证增收路径可以产生真实收入",
                entry: [("e2", "已明确增收方向", true)],
                exit: [("x2", "已获得第一笔真实收入", true)],
                evidence: [
                    ("ev2", "已有产品、服务或客户线索", ["artifact", "behavior"], ["e2"]),
                    ("ev3", "已有第一笔付款或入账", ["externalValidation", "measurement"], ["x2"]),
                ]
            ),
            makeStage(
                id: "repeatable_revenue",
                order: 3,
                name: "形成可重复收入",
                objective: "让有效增收动作可重复",
                entry: [("e3", "已获得第一笔收入", true)],
                exit: [("x3", "已形成可重复的收入动作", true)],
                evidence: [("ev4", "已有连续多笔收入记录", ["measurement", "externalValidation"], ["x3"])]
            ),
            makeStage(
                id: "reach_goal",
                order: 4,
                name: "达成验证目标",
                objective: proof.isEmpty ? goal : proof,
                entry: [("e4", "收入动作已可重复", true)],
                exit: [("x4", proof.isEmpty ? goal : proof, true)],
                evidence: [("ev5", "已有达到验证目标的收入记录", ["measurement", "externalValidation"], ["x4"])]
            ),
        ]
    }

    private static func languageStages(goal: String, proof: String) -> [PositionStage] {
        [
            makeStage(
                id: "restore_basics",
                order: 1,
                name: "恢复基础表达",
                objective: "恢复可开口的基础能力",
                entry: [("e1", "已确认语言验证目标", true)],
                exit: [("x1", "已完成核心句型或基础练习", true)],
                evidence: [("ev1", "已有基础练习或录音记录", ["behavior", "artifact"], ["x1"])]
            ),
            makeStage(
                id: "coherent_speech",
                order: 2,
                name: "提升连贯表达",
                objective: "能连续表达并被人听懂",
                entry: [("e2", "已恢复基础表达", true)],
                exit: [("x2", "已完成连贯表达练习", true)],
                evidence: [("ev2", "已有连续表达录音或练习记录", ["behavior", "artifact"], ["x2"])]
            ),
            makeStage(
                id: "real_scene_validation",
                order: 3,
                name: "真实场景验证",
                objective: proof.isEmpty ? goal : proof,
                entry: [("e3", "已能连贯表达", true)],
                exit: [("x3", proof.isEmpty ? goal : proof, true)],
                evidence: [("ev3", "已有真实场景验证记录", ["externalValidation", "behavior"], ["x3"])]
            ),
        ]
    }

    private static func bespokeGenericStages(goal: String, proof: String) -> [PositionStage] {
        [
            makeStage(
                id: "define_target",
                order: 1,
                name: "明确目标标准",
                objective: "把「\(goal)」变成可核对标准",
                entry: [("e1", "已确认验证目标", true)],
                exit: [("x1", "已写下当前状态与目标差距", true)],
                evidence: [("ev1", "已有目标差距或现状记录", ["systemRecord", "artifact"], ["x1"])]
            ),
            makeStage(
                id: "first_validation",
                order: 2,
                name: "完成首次验证",
                objective: "完成第一次可核对的小验证",
                entry: [("e2", "已明确目标差距", true)],
                exit: [("x2", "已完成第一次可核对验证", true)],
                evidence: [("ev2", "已有首次验证结果记录", ["behavior", "externalValidation"], ["x2"])]
            ),
            makeStage(
                id: "reach_goal",
                order: 3,
                name: "达成验证目标",
                objective: proof.isEmpty ? goal : proof,
                entry: [("e3", "已完成首次验证", true)],
                exit: [("x3", proof.isEmpty ? goal : proof, true)],
                evidence: [("ev3", "已有达到验证目标的验收记录", ["externalValidation", "measurement"], ["x3"])]
            ),
        ]
    }

    // MARK: - Helpers

    private static func makeStage(
        id: String,
        order: Int,
        name: String,
        objective: String,
        entry: [(String, String, Bool)],
        exit: [(String, String, Bool)],
        evidence: [(String, String, [String], [String])]
    ) -> PositionStage {
        PositionStage(
            id: id,
            order: order,
            name: name,
            objective: objective,
            entryConditions: entry.map {
                PositionCriterion(id: $0.0, description: $0.1, required: $0.2)
            },
            exitConditions: exit.map {
                PositionCriterion(id: $0.0, description: $0.1, required: $0.2)
            },
            evidenceRequirements: evidence.map { item in
                PositionEvidenceRequirement(
                    id: item.0,
                    description: item.1,
                    acceptedEvidenceKinds: item.2.compactMap(PositionEvidenceKind.init(rawValue:)),
                    satisfiesCriterionIDs: item.3
                )
            }
        )
    }

    private static func normalize(
        payload: GenerationPayload,
        input: Input,
        version: Int
    ) -> PositionStageMap? {
        let goal = input.verificationGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        let proof = input.completionProof.trimmingCharacters(in: .whitespacesAndNewlines)
        let rawStages = payload.stages ?? []
        guard !rawStages.isEmpty else { return nil }

        let stages: [PositionStage] = rawStages.compactMap { raw in
            let order = raw.order ?? 0
            let name = clean(raw.name)
            let objective = clean(raw.objective)
            let id = clean(raw.id).ifEmpty("stage_\(order)")
            guard order > 0, !name.isEmpty else { return nil }

            let entry = (raw.entry_conditions ?? raw.entryConditions ?? []).compactMap(parseCriterion)
            let exit = (raw.exit_conditions ?? raw.exitConditions ?? []).compactMap(parseCriterion)
            let evidence = (raw.evidence_requirements ?? raw.evidenceRequirements ?? []).compactMap(parseEvidenceRequirement)
            guard !entry.isEmpty, !exit.isEmpty, !evidence.isEmpty else { return nil }

            return PositionStage(
                id: id,
                order: order,
                name: name,
                objective: objective.ifEmpty(name),
                entryConditions: entry,
                exitConditions: exit,
                evidenceRequirements: evidence
            )
        }

        guard stages.count >= 3 else { return nil }
        return PositionStageMap(
            verificationGoal: goal,
            goalFingerprint: PositionEngineFingerprint.make(for: goal, completionProof: proof),
            version: version,
            stages: Array(stages.prefix(5))
        )
    }

    private static func parseCriterion(_ raw: RawCriterion) -> PositionCriterion? {
        let description = clean(raw.description)
        let id = clean(raw.id).ifEmpty(UUID().uuidString)
        guard !description.isEmpty else { return nil }
        return PositionCriterion(id: id, description: description, required: raw.required ?? true)
    }

    private static func parseEvidenceRequirement(_ raw: RawEvidenceRequirement) -> PositionEvidenceRequirement? {
        let description = clean(raw.description)
        let id = clean(raw.id).ifEmpty(UUID().uuidString)
        let kinds = (raw.accepted_evidence_kinds ?? raw.acceptedEvidenceKinds ?? [])
            .compactMap(PositionEvidenceKind.init(rawValue:))
        let criterionIDs = raw.satisfies_criterion_ids ?? raw.satisfiesCriterionIDs ?? []
        guard !description.isEmpty, !kinds.isEmpty, !criterionIDs.isEmpty else { return nil }
        return PositionEvidenceRequirement(
            id: id,
            description: description,
            acceptedEvidenceKinds: kinds,
            satisfiesCriterionIDs: criterionIDs
        )
    }

    private static func requestGeneration(
        url: URL,
        apiKey: String,
        input: Input,
        retryReasons: [String] = []
    ) async -> GenerationPayload? {
        var user = """
        【验证目标】
        \(input.verificationGoal)
        【完成证明】
        \(input.completionProof.ifEmpty("（未提供）"))
        【北极星结果】
        \(input.northStar.ifEmpty("（未提供）"))
        【当前主线】
        \(input.mainLine.ifEmpty("（未提供）"))
        【领地】
        \(input.territoryName.ifEmpty("（未提供）"))
        """
        if !retryReasons.isEmpty {
            user += "\n\n上次输出未通过校验：\n" + retryReasons.joined(separator: "\n")
        }

        let payload = ChatPayload(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.30,
            messages: [
                .init(role: "system", content: systemPrompt),
                .init(role: "user", content: user),
            ],
            response_format: ["type": "json_object"],
            max_tokens: 1400
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONEncoder().encode(payload)
        request.timeoutInterval = 3

        guard let (data, response) = try? await APIConfig.aiURLSession.data(for: request),
              let http = response as? HTTPURLResponse,
              (200 ..< 300).contains(http.statusCode),
              let content = try? JSONDecoder().decode(ChatResponse.self, from: data).choices.first?.message.content,
              let jsonData = normalizedJSONText(content).data(using: .utf8),
              let decoded = try? JSONDecoder().decode(GenerationPayload.self, from: jsonData)
        else {
            return nil
        }
        return decoded
    }

    private static func normalizedJSONText(_ raw: String) -> String {
        var text = raw
            .replacingOccurrences(of: "```json", with: "", options: .caseInsensitive)
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if let start = text.firstIndex(of: "{"), let end = text.lastIndex(of: "}") {
            text = String(text[start ... end])
        }
        return text
    }

    private static func clean(_ text: String?) -> String {
        text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    private static func containsAny(_ text: String, _ needles: [String]) -> Bool {
        needles.contains { text.localizedCaseInsensitiveContains($0) }
    }
}

private extension String {
    func ifEmpty(_ fallback: String) -> String {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? fallback : self
    }
}
