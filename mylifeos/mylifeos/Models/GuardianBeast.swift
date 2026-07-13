import Foundation

enum BeastStatus: String, Codable, Equatable {
    case locked
    case taming
    case tamed
}

enum TamingEventType: String, Codable, Equatable {
    case filed
    case insight
    case breakthrough
    case tamed
}

struct TamingEvent: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var date: Date
    var type: TamingEventType
    var description: String
}

struct GuardianBeast: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var category: String
    var imageAsset: String
    var status: BeastStatus
    var tamingProgress: Double
    var tamedDate: Date?
    var sourceTrouble: String?
    var weakness: String
    var droppedCardName: String?
    var droppedCardInsight: String?
    var associatedSOP: [String]
    var tamingHistory: [TamingEvent]
    var matchKeywords: [String]
}

extension GuardianBeast {
    static let requiredFocusSecondsForTamed = 60 * 60
    private static let imagePool = ["cbe4", "17ec", "8832", "8183", "3039", "225e", "7443", "f5ec", "d93", "797"]

    static func fullCatalog() -> [GuardianBeast] {
        let entries: [(String, String, String)] = [
            // 行动力与拖延类
            ("拖延兽", "行动力与拖延类", "害怕产出被评价"),
            ("完美主义兽", "行动力与拖延类", "要么完美要么零"),
            ("启动困难兽", "行动力与拖延类", "任务太模糊导致无法开始"),
            ("半途而废兽", "行动力与拖延类", "缺乏持续反馈"),
            ("优先级混乱兽", "行动力与拖延类", "无法区分重要与紧急"),
            ("注意力涣散兽", "行动力与拖延类", "环境干扰太多"),
            ("过度规划兽", "行动力与拖延类", "用计划替代行动"),
            ("任务堆积兽", "行动力与拖延类", "不会拒绝导致超载"),

            // 社交与人际类
            ("社交恐惧兽", "社交与人际类", "害怕被他人评价"),
            ("讨好型人格兽", "社交与人际类", "通过迎合换取认可"),
            ("拒绝困难兽", "社交与人际类", "怕伤害关系"),
            ("公开表达恐惧兽", "社交与人际类", "怕当众出丑"),
            ("冲突回避兽", "社交与人际类", "把冲突等同于关系破裂"),
            ("被讨厌恐惧兽", "社交与人际类", "需要被所有人喜欢"),
            ("比较嫉妒兽", "社交与人际类", "用他人标准衡量自己"),
            ("社交尴尬兽", "社交与人际类", "过度自我监控"),

            // 自我认知与价值类
            ("自我否定兽", "自我认知与价值类", "习惯性贬低自己"),
            ("冒名顶替兽", "自我认知与价值类", "认为成功都是运气"),
            ("过度自责兽", "自我认知与价值类", "把所有问题归咎自己"),
            ("自我标签兽", "自我认知与价值类", "用标签限制可能性"),
            ("年龄焦虑兽", "自我认知与价值类", "认为错过了最佳时机"),
            ("能力怀疑兽", "自我认知与价值类", "不信任自己能力"),
            ("价值虚无兽", "自我认知与价值类", "找不到人生意义"),
            ("身份迷茫兽", "自我认知与价值类", "不知道自己想要什么"),

            // 情绪与心理类
            ("焦虑泛化兽", "情绪与心理类", "把模糊的威胁当成真实的危险"),
            ("灾难化思维兽", "情绪与心理类", "总是想象最坏结果"),
            ("情绪失控兽", "情绪与心理类", "被情绪淹没无法理性"),
            ("过度共情兽", "情绪与心理类", "把别人的情绪当成自己的责任"),
            ("情感麻木兽", "情绪与心理类", "压抑太久失去感知能力"),
            ("愤怒压抑兽", "情绪与心理类", "不敢表达愤怒"),
            ("患得患失兽", "情绪与心理类", "对得失过度敏感"),
            ("后悔反复兽", "情绪与心理类", "反复咀嚼过去的错误"),

            // 工作与学习类
            ("信息过载兽", "工作与学习类", "输入过多输出过少"),
            ("技能瓶颈兽", "工作与学习类", "不知道下一步学什么"),
            ("知识焦虑兽", "工作与学习类", "怕被时代淘汰"),
            ("加班成瘾兽", "工作与学习类", "用忙碌逃避思考"),
            ("会议恐惧兽", "工作与学习类", "怕在众人面前发言"),
            ("公开汇报恐惧兽", "工作与学习类", "怕被质疑"),
            ("考试恐惧兽", "工作与学习类", "过度紧张导致失常"),
            ("论文拖延兽", "工作与学习类", "完美主义导致无法动笔"),

            // 生活与习惯类
            ("熬夜成瘾兽", "生活与习惯类", "舍不得结束今天"),
            ("手机成瘾兽", "生活与习惯类", "用碎片信息逃避"),
            ("冲动消费兽", "生活与习惯类", "用购物填补空虚"),
            ("饮食失控兽", "生活与习惯类", "用食物安抚情绪"),
            ("运动逃避兽", "生活与习惯类", "觉得运动太痛苦"),
            ("家务堆积兽", "生活与习惯类", "找不到开始的动力"),
            ("作息混乱兽", "生活与习惯类", "缺乏规律生活的习惯"),
            ("健康忽视兽", "生活与习惯类", "总觉得身体不会出问题"),
        ]

        return entries.enumerated().map { idx, e in
            GuardianBeast(
                id: UUID(),
                name: e.0,
                category: e.1,
                imageAsset: imagePool[idx % imagePool.count],
                status: .locked,
                tamingProgress: 0,
                tamedDate: nil,
                sourceTrouble: nil,
                weakness: e.2,
                droppedCardName: nil,
                droppedCardInsight: nil,
                associatedSOP: [],
                tamingHistory: [],
                matchKeywords: defaultKeywords(for: e.0)
            )
        }
    }

    static func resolvedBeasts(from tamingMonsters: [InsightTamingMonster], tasks: [TaskItem]) -> [GuardianBeast] {
        var catalog = fullCatalog()

        for trouble in tamingMonsters {
            guard let beastName = matchedBeastName(for: trouble.name),
                  let idx = catalog.firstIndex(where: { $0.name == beastName }) else { continue }
            var beast = catalog[idx]

            let relatedFocusSeconds = focusSeconds(for: trouble, tasks: tasks)
            let progressFromFocus = min(1.0, Double(relatedFocusSeconds) / Double(requiredFocusSecondsForTamed))
            let solvedByModel = trouble.progress >= 0.999 || trouble.statusLine.contains("已完成") || trouble.statusLine.contains("已驯服")
            let solvedByFocus = relatedFocusSeconds >= requiredFocusSecondsForTamed
            let solved = solvedByModel || solvedByFocus

            beast.sourceTrouble = trouble.name
            beast.associatedSOP = trouble.sopSteps.map(\.content)
            beast.tamingProgress = max(beast.tamingProgress, max(trouble.progress, progressFromFocus))
            beast.status = solved ? .tamed : .taming
            beast.droppedCardName = solved ? trouble.currentStageLabel : nil
            beast.droppedCardInsight = solved ? trouble.statusLine : nil
            if solved {
                let ts = trouble.versionHistory.revisions.last?.createdAt ?? Date().timeIntervalSince1970
                beast.tamedDate = Date(timeIntervalSince1970: ts)
            } else {
                beast.tamedDate = nil
            }

            let revisions = trouble.versionHistory.revisions.sorted { $0.createdAt < $1.createdAt }
            beast.tamingHistory = revisions.map { rev in
                TamingEvent(
                    date: Date(timeIntervalSince1970: rev.createdAt),
                    type: solved && rev.id == revisions.last?.id ? .tamed : .insight,
                    description: "\(rev.trigger)：\(rev.reason)"
                )
            }
            if beast.tamingHistory.isEmpty {
                beast.tamingHistory = [TamingEvent(date: Date(), type: .filed, description: "立案：\(trouble.name)")]
            }

            catalog[idx] = beast
        }

        return catalog
    }

    static func matchedBeastName(for trouble: String) -> String? {
        let lower = trouble.lowercased()
        for beast in fullCatalog() {
            if beast.matchKeywords.contains(where: { lower.contains($0.lowercased()) }) {
                return beast.name
            }
            let core = beast.name.replacingOccurrences(of: "兽", with: "")
            if lower.contains(core.lowercased()) { return beast.name }
        }
        return nil
    }

    private static func focusSeconds(for trouble: InsightTamingMonster, tasks: [TaskItem]) -> Int {
        let direct = tasks
            .filter { $0.status == .completed && $0.attachedMonsterId == trouble.id }
            .reduce(0) { $0 + ($1.actualSeconds ?? max(60, $1.estimatedMinutes * 60)) }
        if direct > 0 { return direct }
        return tasks
            .filter { $0.status == .completed && ($0.name.contains(trouble.name) || (trouble.name.contains($0.name) && $0.name.count >= 2)) }
            .reduce(0) { $0 + ($1.actualSeconds ?? max(60, $1.estimatedMinutes * 60)) }
    }

    private static func defaultKeywords(for beast: String) -> [String] {
        switch beast {
        case "拖延兽": return ["拖延", "拖着", "晚点再做"]
        case "完美主义兽": return ["完美", "不够好", "先不交"]
        case "启动困难兽": return ["无法开始", "开头难", "启动困难"]
        case "半途而废兽": return ["半途", "坚持不下", "中途放弃"]
        case "优先级混乱兽": return ["优先级", "重要紧急", "先做什么"]
        case "注意力涣散兽": return ["分心", "注意力", "专注不了"]
        case "过度规划兽": return ["过度规划", "规划太多", "计划替代行动"]
        case "任务堆积兽": return ["任务堆积", "任务太多", "超载"]
        case "社交恐惧兽": return ["社交恐惧", "社恐", "见人紧张"]
        case "讨好型人格兽": return ["讨好", "迎合", "怕别人不开心"]
        case "拒绝困难兽": return ["拒绝困难", "不会拒绝", "怕拒绝"]
        case "公开表达恐惧兽": return ["公开表达", "当众发言", "怕出丑"]
        case "冲突回避兽": return ["冲突回避", "不敢冲突", "回避冲突"]
        case "被讨厌恐惧兽": return ["被讨厌", "需要被喜欢", "怕别人讨厌"]
        case "比较嫉妒兽": return ["比较", "嫉妒", "和别人比"]
        case "社交尴尬兽": return ["社交尴尬", "尴尬", "自我监控"]
        case "自我否定兽": return ["自我否定", "我不行", "贬低自己"]
        case "冒名顶替兽": return ["冒名顶替", "德不配位", "成功是运气"]
        case "过度自责兽": return ["自责", "都怪我", "我害了"]
        case "自我标签兽": return ["标签", "我就是", "定型"]
        case "年龄焦虑兽": return ["年龄焦虑", "太晚了", "错过时机"]
        case "能力怀疑兽": return ["能力怀疑", "不信自己", "做不到"]
        case "价值虚无兽": return ["价值虚无", "没意义", "没有价值"]
        case "身份迷茫兽": return ["身份迷茫", "不知道要什么", "迷失"]
        case "焦虑泛化兽": return ["焦虑", "泛化", "总担心"]
        case "灾难化思维兽": return ["灾难化", "最坏结果", "完蛋了"]
        case "情绪失控兽": return ["情绪失控", "情绪上头", "控制不住"]
        case "过度共情兽": return ["过度共情", "替别人承担", "别人情绪是我的责任"]
        case "情感麻木兽": return ["情感麻木", "没有感觉", "压抑太久"]
        case "愤怒压抑兽": return ["愤怒压抑", "不敢生气", "不敢表达怒气"]
        case "患得患失兽": return ["患得患失", "害怕失去", "得失敏感"]
        case "后悔反复兽": return ["后悔", "反刍", "反复想过去"]
        case "信息过载兽": return ["信息过载", "输入太多", "看太多"]
        case "技能瓶颈兽": return ["技能瓶颈", "不会提升", "下一步学什么"]
        case "知识焦虑兽": return ["知识焦虑", "怕落后", "怕淘汰"]
        case "加班成瘾兽": return ["加班", "忙碌", "停不下来"]
        case "会议恐惧兽": return ["会议恐惧", "开会发言", "会议紧张"]
        case "公开汇报恐惧兽": return ["公开汇报", "怕被质疑", "汇报恐惧"]
        case "考试恐惧兽": return ["考试恐惧", "考试紧张", "失常"]
        case "论文拖延兽": return ["论文", "写不动", "论文拖延"]
        case "熬夜成瘾兽": return ["熬夜", "晚睡", "舍不得结束"]
        case "手机成瘾兽": return ["手机成瘾", "刷手机", "刷短视频"]
        case "冲动消费兽": return ["冲动消费", "买买买", "购物填补"]
        case "饮食失控兽": return ["饮食失控", "暴食", "情绪进食"]
        case "运动逃避兽": return ["运动逃避", "不想运动", "运动太苦"]
        case "家务堆积兽": return ["家务堆积", "家务拖延", "不想收拾"]
        case "作息混乱兽": return ["作息混乱", "昼夜颠倒", "不规律"]
        case "健康忽视兽": return ["健康忽视", "不在意身体", "拖着不看"]
        default: return [beast.replacingOccurrences(of: "兽", with: "")]
        }
    }
}
