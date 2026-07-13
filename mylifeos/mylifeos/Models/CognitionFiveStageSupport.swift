//
//  CognitionFiveStageSupport.swift
//  mylifeos
//
//  深度五阶导引：阶段枚举、战报官追加指令、助手回复中的机器可读尾标解析、最终 SOP JSON。
//

import Foundation

// MARK: - 五阶状态机

enum CognitionConversationStage: String, Codable, CaseIterable, Equatable {
    case survey
    case analysis
    case insight
    case courage
    case solution

    var displayTitle: String {
        switch self {
        case .survey: return "调研"
        case .analysis: return "分析"
        case .insight: return "洞察"
        case .courage: return "勇气"
        case .solution: return "方案"
        }
    }

    var index: Int { Self.allCases.firstIndex(of: self) ?? 0 }

    static func parse(_ raw: String) -> CognitionConversationStage? {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return Self(rawValue: t)
    }
}

// MARK: - 阶段跃迁信号（助手回复末尾单行，展示前会被剥离）

struct CognitionStageSignal: Equatable {
    /// 当前对话应处于的阶段（与 advance 配合使用）。
    var stage: CognitionConversationStage?
    /// 为 true 时，客户端将 `conversationStage` 更新为 `next_stage`（若缺省则顺序 +1）。
    var advance: Bool
    var nextStage: CognitionConversationStage?
    var emotionHold: Bool

    static let empty = CognitionStageSignal(stage: nil, advance: false, nextStage: nil, emotionHold: false)
}

// MARK: - 解决方案阶段结束时的主系统 SOP 协议

struct CognitionFiveStageExportPayload: Equatable, Codable {
    let reframeSummary: String
    let courageMotto: String
    let sopSteps: [CognitionFiveStageSOPStep]
    let monsterId: String

    struct CognitionFiveStageSOPStep: Equatable, Codable {
        let title: String
        let duration: Int
        let desc: String

        enum CodingKeys: String, CodingKey {
            case title
            case duration
            case desc
        }
    }

    enum CodingKeys: String, CodingKey {
        case reframeSummary = "reframe_summary"
        case courageMotto = "courage_motto"
        case sopSteps = "sop_steps"
        case monsterId = "monster_id"
    }
}

// MARK: - 解析与指令拼装

enum CognitionFiveStageSupport {
    static let stageTokenOpen = "[[[COGNITION_STAGE:"
    static let stageTokenClose = "]]]"
    static let sopTokenOpen = "[[[COGNITION_SOP_EXPORT:"
    static let sopTokenClose = "]]]"

    /// 用户输入侧：是否需要强制情绪承接（启发式，战报官仍会最终判断）。
    static func heuristicEmotionEscalation(_ userText: String) -> Bool {
        let t = userText
        let cues = [
            "崩溃", "受不了", "好想死", "不想活", "活不下去", "救救我", "救救", "好难过", "一直哭",
            "撑不住", "好怕", "太难受", "喘不过气", "绝望", "受不了", "想哭", "好痛苦", "我快疯了",
        ]
        return cues.contains { t.contains($0) }
    }

    /// 追加到 system：约束战报官按五阶推进，并用尾标回传状态。
    static func drivingAddon(currentStage: CognitionConversationStage) -> String {
        """
        【深度五阶导引 · 强制协议】
        用户正处于「深度认知重塑」工作流。你必须严格按下列五阶段推进，禁止跳关、禁止在未完成本阶段信息收集前进入下一阶段。
        当前阶段：\(currentStage.rawValue)（\(currentStage.displayTitle)）

        五阶段定义：
        1) survey 调研：温和追问，收集时间、人物、具体事件，让烦恼从模糊变具象。禁止直接给洞察或方案。
        2) analysis 分析：引导拆解因果，必须至少一次追问「你觉得这件事对你最大的威胁是什么？」，帮助区分事实与情绪。
        3) insight 洞察：进入「灵魂手术刀」模式，指出可能的限制性信念（如怕被评价、完美主义等），语气锋利但尊重，目标是让用户感到「被看穿」但仍安全。
        4) courage 勇气：给出可一键转念的新视角，并追问「如果这就是更接近真相的版本，你是否有勇气接纳这个不完美的自己？」促成心理能量重组。
        5) solution 解决方案：把勇气落成具体行动；本阶段最后一轮（当用户已确认可执行意向后）必须输出「烦恼 SOP 导出 JSON」（见下），此前仍可与用户微调步骤。

        【情绪承接（全阶段适用）】
        若用户情绪波动明显（或系统标记 emotion_escalation），你必须先停下推进，用 2～5 句做「情绪承接」：命名感受、降低羞耻、不否定、不急于给建议；承接后再回到当前阶段未完成的提问。

        【阶段跃迁 · 机器可读尾标（每一轮助手回复末尾必须追加且仅追加一行，不得写入正文中间）】
        在该行之外，正文必须是给用户看的自然语言，不要出现 JSON 代码块。
        格式严格为（单行）：
        \(stageTokenOpen){"stage":"\(currentStage.rawValue)","advance":true或false,"next_stage":"survey|analysis|insight|courage|solution 或省略","emotion_hold":true或false}\(stageTokenClose)

        规则：
        · `advance=true` 仅当你判断本阶段信息已充分、可以进入 `next_stage` 指定的阶段；若未指定 `next_stage`，表示顺序进入下一阶段。
        · `advance=false` 表示仍停留在 `stage` 所示阶段继续收集或承接。
        · `emotion_hold=true` 表示本轮你以情绪承接为主，不把阶段向前推（advance 应为 false）。
        · `stage` 必须与本轮你实际推进的阶段一致。

        【仅在 solution 阶段收尾时追加的第二行尾标】
        当你已与用户对齐可执行的 2～5 个原子动作后，在 **\(sopTokenOpen) 与 \(sopTokenClose) 之间** 输出且仅输出一个 JSON 对象（不要 markdown），字段为：
        {"reframe_summary":"一句话转念总结","courage_motto":"一句勇气格言","sop_steps":[{"title":"…","duration":5,"desc":"…"}],"monster_id":"英文小写+短横线 id"}
        完整形态示例（两行尾标，第二行很长时仍单行）：
        \(stageTokenOpen){"stage":"solution","advance":true,"next_stage":"solution","emotion_hold":false}\(stageTokenClose)
        \(sopTokenOpen){"reframe_summary":"…","courage_motto":"…","sop_steps":[{"title":"…","duration":5,"desc":"…"}],"monster_id":"worry-beast-001"}\(sopTokenClose)

        `sop_steps` 至少 2 条；`duration` 为正整数分钟；`monster_id` 必须唯一、仅小写字母数字与短横线。
        """
    }

    /// 从助手原文剥离尾标，并解析阶段信号与 SOP 导出。
    static func parseAssistantArtifacts(_ raw: String) -> (
        visible: String,
        signal: CognitionStageSignal,
        sop: CognitionFiveStageExportPayload?
    ) {
        var text = raw
        var lastSignal = CognitionStageSignal.empty
        var sop: CognitionFiveStageExportPayload?

        for _ in 0 ..< 6 {
            var progressed = false
            if let peeled = peel(open: sopTokenOpen, close: sopTokenClose, from: text) {
                let inner = peeled.inner.trimmingCharacters(in: .whitespacesAndNewlines)
                if let data = inner.data(using: .utf8),
                   let decoded = try? JSONDecoder().decode(CognitionFiveStageExportPayload.self, from: data)
                {
                    sop = decoded
                    text = peeled.stripped
                    progressed = true
                }
            }
            if let peeled = peel(open: stageTokenOpen, close: stageTokenClose, from: text) {
                lastSignal = decodeStageSignal(peeled.inner)
                text = peeled.stripped
                progressed = true
            }
            if !progressed { break }
        }

        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return (trimmed, lastSignal, sop)
    }

    private static func peel(open: String, close: String, from text: String) -> (inner: String, stripped: String)? {
        guard let o = text.range(of: open),
              let c = text.range(of: close, range: o.upperBound ..< text.endIndex)
        else { return nil }
        let inner = String(text[o.upperBound ..< c.lowerBound])
        var stripped = text
        stripped.removeSubrange(o.lowerBound ..< c.upperBound)
        return (inner, stripped)
    }

    private static func decodeStageSignal(_ jsonSlice: String) -> CognitionStageSignal {
        guard let data = jsonSlice.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return .empty }

        let stageStr = (obj["stage"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
        let nextStr = (obj["next_stage"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
        let advance = (obj["advance"] as? Bool) ?? ((obj["advance"] as? NSNumber)?.boolValue ?? false)
        let emotion = (obj["emotion_hold"] as? Bool) ?? ((obj["emotion_hold"] as? NSNumber)?.boolValue ?? false)

        let stage = CognitionConversationStage.parse(stageStr)
        let next = CognitionConversationStage.parse(nextStr)
        return CognitionStageSignal(stage: stage, advance: advance, nextStage: next, emotionHold: emotion)
    }

    /// 根据信号与当前阶段计算下一客户端阶段。
    static func resolveNextClientStage(
        current: CognitionConversationStage,
        signal: CognitionStageSignal
    ) -> CognitionConversationStage {
        if signal.emotionHold || !signal.advance { return current }
        if let n = signal.nextStage { return n }
        if let all = CognitionConversationStage.allCases.firstIndex(of: current), all + 1 < CognitionConversationStage.allCases.count {
            return CognitionConversationStage.allCases[all + 1]
        }
        return current
    }

    /// 五阶模式下的本地离线回复（无 API Key 时）。
    static func localAssistantLine(stage: CognitionConversationStage, emotion: Bool) -> String {
        if emotion {
            return "我在，先不急着把事情想清楚也没关系。\n先把胸口那点紧说出来一句就好：此刻最冲上来的，是委屈、害怕，还是对自己生气？\n等你愿意，我们再轻轻往前挪一小步。"
        }
        switch stage {
        case .survey:
            return "先一起把画面钉具体一点：这件事最近一次「卡住你」是什么时候？当时在场的人有谁、你具体做了什么（或没做）？"
        case .analysis:
            return "如果把这件事拆成「事实」和「你心里的推断」，你觉得对你威胁最大的一句话是什么——它在保护你，还是在吓唬你？"
        case .insight:
            return "我直说一层：很多时候卡住我们的不是事情本身，而是「我必须完美才被接纳」这条旧脚本。它像一层雾，让你把一次拖延读成整个人生不合格。\n这层雾，哪一句最像你心里在对自己说的？"
        case .courage:
            return "换个更接近真相的版本：你不是懒，你是在怕「写出来就很丑＝我很差」。如果允许自己先写一坨很丑的草稿，你愿意把「丑」当作开始而不是判决吗？\n如果这就是真相，你有没有一点点勇气，先接纳这个会拖延、会害怕的自己？"
        case .solution:
            return "把它收成能立刻开干的地图：\n1) 5 分钟：只写标题+三段提纲关键词，不求顺。\n2) 15 分钟：只填「方法」那一节，引用两条你记得住的文献。\n3) 10 分钟：把最难的一段用口语录音转文字，再润色。\n完成后给自己一句奖励：「我已经在路上了」。"
        }
    }
}
