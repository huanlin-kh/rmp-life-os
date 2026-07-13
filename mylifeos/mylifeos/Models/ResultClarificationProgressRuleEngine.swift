//
//  ResultClarificationProgressRuleEngine.swift
//  mylifeos
//
//  V3 推进规则库（Progress Rule Engine）：当前节点 → 下一步去哪 → 何时停。
//  不是分类器，不是案例匹配器。推进规则占规则库主体（~60%）。
//

import Foundation

enum ResultClarificationProgressRuleEngine {

    // MARK: - Types

    enum NodeType: String, Codable, Equatable {
        case vision = "Vision"
        case direction = "Direction"
        case result = "Result"
        case verification = "Verification"
        case emotion = "Emotion"
        case desiredState = "DesiredState"
        case problem = "Problem"
        case repairGoal = "RepairGoal"
        case method = "Method"
        case desiredResult = "DesiredResult"
        case target = "Target"
        case component = "Component"
    }

    enum OutputMode: String, Equatable {
        case visionInterpretation = "vision_interpretation"       // Rule01
        case directionBranch = "direction_branch"                 // Rule02
        case methodToResult = "method_to_result"                // Rule03
        case emotionToState = "emotion_to_state"                // Rule04
        case problemToRepair = "problem_to_repair"              // Rule05
        case targetDirection = "target_direction"               // Rule06
        case componentConfirm = "component_confirm"             // Rule07
        case identityConvergence = "identity_convergence"     // DT7
        case resultStandard = "result_standard"                 // Rule08
    }

    struct ChildEdge: Equatable {
        let label: String
        let childType: NodeType
    }

    struct StepPlan: Equatable {
        let nodeKey: String
        let nodeType: NodeType
        let outputMode: OutputMode
        let options: [String]
        let questionLead: String
        let allowsConvergence: Bool
    }

    /// 合成 currentNode 后的子缺口计划（二次诊断）
    struct SynthesizedGapPlan: Equatable {
        let gapLabel: String
        let questionLead: String
        let options: [String]
        let nextAction: String
    }

    /// Rule08：收敛必须四要素齐备
    struct ConvergenceCheck: Equatable {
        let hasObject: Bool
        let hasDirection: Bool
        let hasResult: Bool
        let isVerifiable: Bool

        var canStop: Bool { hasObject && hasDirection && hasResult && isVerifiable }
    }

    // MARK: - Rule01 Vision 锚点

    private static let successVisionChildren: [ChildEdge] = [
        ChildEdge(label: "获得副业收入", childType: .result),
        ChildEdge(label: "获得理想工作", childType: .result),
        ChildEdge(label: "获得10条真实认可反馈", childType: .result),
        ChildEdge(label: "完成代表作品", childType: .result),
    ]

    private static let excellentPersonChildren: [ChildEdge] = [
        ChildEdge(label: "收入更高", childType: .desiredResult),
        ChildEdge(label: "专业能力更强", childType: .desiredResult),
        ChildEdge(label: "被他人认可", childType: .desiredResult),
        ChildEdge(label: "能独立完成重要事情", childType: .desiredResult),
    ]

    private static let proveSelfChildren: [ChildEdge] = [
        ChildEdge(label: "收入结果", childType: .desiredResult),
        ChildEdge(label: "事业结果", childType: .desiredResult),
        ChildEdge(label: "作品结果", childType: .desiredResult),
        ChildEdge(label: "能力结果", childType: .desiredResult),
    ]

    private static let beautyVisionChildren: [ChildEdge] = [
        ChildEdge(label: "减重", childType: .desiredResult),
        ChildEdge(label: "改善皮肤", childType: .desiredResult),
        ChildEdge(label: "提升穿搭", childType: .desiredResult),
        ChildEdge(label: "改善气质", childType: .desiredResult),
    ]

    private static let visionAnchors: [String: [ChildEdge]] = [
        "成功": successVisionChildren,
        "优秀的人": excellentPersonChildren,
        "很优秀的人": excellentPersonChildren,
        "更优秀的人": excellentPersonChildren,
        "变优秀": excellentPersonChildren,
        "证明自己": proveSelfChildren,
        "掌控人生": [
            ChildEdge(label: "财务掌控", childType: .direction),
            ChildEdge(label: "职业掌控", childType: .direction),
            ChildEdge(label: "时间掌控", childType: .direction),
            ChildEdge(label: "情绪掌控", childType: .direction),
        ],
        "停止漂泊": [
            ChildEdge(label: "工作漂泊", childType: .direction),
            ChildEdge(label: "城市漂泊", childType: .direction),
            ChildEdge(label: "关系漂泊", childType: .direction),
            ChildEdge(label: "生活不稳定", childType: .direction),
        ],
        "有底气": [
            ChildEdge(label: "经济上的底气", childType: .direction),
            ChildEdge(label: "能力上的底气", childType: .direction),
            ChildEdge(label: "社交上的底气", childType: .direction),
            ChildEdge(label: "情感上的底气", childType: .direction),
        ],
        "改变命运": successVisionChildren,
        "翻身": successVisionChildren,
        "逆袭": successVisionChildren,
        "拥有选择权": [
            ChildEdge(label: "经济选择权", childType: .direction),
            ChildEdge(label: "职业选择权", childType: .direction),
            ChildEdge(label: "生活地点选择权", childType: .direction),
            ChildEdge(label: "时间自主权", childType: .direction),
        ],
        "变美": beautyVisionChildren,
        "变好看": beautyVisionChildren,
    ]

    // MARK: - Rule02 Direction 推进

    private static let directionChildren: [String: [ChildEdge]] = [
        "创业": [
            ChildEdge(label: "电商", childType: .direction),
            ChildEdge(label: "自媒体", childType: .direction),
            ChildEdge(label: "咨询服务", childType: .direction),
            ChildEdge(label: "实体店", childType: .direction),
        ],
        "自由职业": [
            ChildEdge(label: "设计接单", childType: .direction),
            ChildEdge(label: "编程接单", childType: .direction),
            ChildEdge(label: "写作接单", childType: .direction),
            ChildEdge(label: "咨询接单", childType: .direction),
        ],
        "做成事业": [
            ChildEdge(label: "创业获得稳定收入", childType: .result),
            ChildEdge(label: "产品上线并有人使用", childType: .result),
            ChildEdge(label: "个人品牌产生影响力", childType: .result),
            ChildEdge(label: "获得稳定客户", childType: .result),
        ],
        "赚到钱": [
            ChildEdge(label: "获得稳定副业收入", childType: .result),
            ChildEdge(label: "月收入达到目标", childType: .result),
            ChildEdge(label: "存款达到目标", childType: .result),
            ChildEdge(label: "资产规模达到目标", childType: .result),
        ],
        "获得认可": [
            ChildEdge(label: "获得行业认可", childType: .result),
            ChildEdge(label: "获得客户认可", childType: .result),
            ChildEdge(label: "获得公开认可", childType: .result),
            ChildEdge(label: "完成代表作品", childType: .result),
        ],
        "财富成功": [
            ChildEdge(label: "收入增长", childType: .direction),
            ChildEdge(label: "资产增长", childType: .direction),
            ChildEdge(label: "现金流增长", childType: .direction),
            ChildEdge(label: "事业收入", childType: .direction),
        ],
        "事业成功": [
            ChildEdge(label: "创业成功", childType: .direction),
            ChildEdge(label: "职场成功", childType: .direction),
            ChildEdge(label: "专业成就", childType: .direction),
            ChildEdge(label: "个人品牌", childType: .direction),
        ],
        "家庭成功": [
            ChildEdge(label: "拥有稳定家庭", childType: .result),
            ChildEdge(label: "改善亲子关系", childType: .result),
            ChildEdge(label: "家庭财务安全", childType: .result),
            ChildEdge(label: "减少家庭冲突", childType: .result),
        ],
        "健康成功": [
            ChildEdge(label: "体重达到目标", childType: .result),
            ChildEdge(label: "体能达标", childType: .result),
            ChildEdge(label: "睡眠规律稳定", childType: .result),
            ChildEdge(label: "慢性病指标改善", childType: .result),
        ],
        "影响力成功": [
            ChildEdge(label: "建立个人IP", childType: .result),
            ChildEdge(label: "获得1万粉丝", childType: .result),
            ChildEdge(label: "出版代表作品集", childType: .result),
            ChildEdge(label: "行业知名度提升", childType: .result),
        ],
        "创业成功": [
            ChildEdge(label: "获得稳定收入", childType: .result),
            ChildEdge(label: "获得第一批客户", childType: .result),
            ChildEdge(label: "产品上线", childType: .result),
            ChildEdge(label: "团队建立", childType: .result),
        ],
        "职场成功": [
            ChildEdge(label: "获得晋升", childType: .result),
            ChildEdge(label: "跳槽到目标公司", childType: .result),
            ChildEdge(label: "职级提升", childType: .result),
            ChildEdge(label: "薪资达到目标", childType: .result),
        ],
        "专业成就": [
            ChildEdge(label: "获得行业认证", childType: .result),
            ChildEdge(label: "完成代表作品", childType: .result),
            ChildEdge(label: "获得专业奖项", childType: .result),
            ChildEdge(label: "成为领域专家", childType: .result),
        ],
        "个人品牌": [
            ChildEdge(label: "建立个人品牌", childType: .result),
            ChildEdge(label: "获得行业认可", childType: .result),
            ChildEdge(label: "完成代表作", childType: .result),
            ChildEdge(label: "获得稳定关注", childType: .result),
        ],
        "考公": [
            ChildEdge(label: "国考", childType: .direction),
            ChildEdge(label: "省考", childType: .direction),
            ChildEdge(label: "事业编", childType: .direction),
            ChildEdge(label: "选调生", childType: .direction),
        ],
        "移民": [
            ChildEdge(label: "工作移民", childType: .direction),
            ChildEdge(label: "留学移民", childType: .direction),
            ChildEdge(label: "投资移民", childType: .direction),
            ChildEdge(label: "家庭团聚", childType: .direction),
        ],
        "留学": [
            ChildEdge(label: "本科留学", childType: .direction),
            ChildEdge(label: "硕士留学", childType: .direction),
            ChildEdge(label: "博士留学", childType: .direction),
            ChildEdge(label: "语言+升学路径", childType: .direction),
        ],
    ]

    // MARK: - Rule03 Method 推进

    private static let mediaMethodChildren: [ChildEdge] = [
        ChildEdge(label: "赚钱", childType: .desiredResult),
        ChildEdge(label: "打造品牌", childType: .desiredResult),
        ChildEdge(label: "获得影响力", childType: .desiredResult),
        ChildEdge(label: "兴趣分享", childType: .desiredResult),
    ]

    private static let contentMethodChildren: [ChildEdge] = [
        ChildEdge(label: "赚钱", childType: .desiredResult),
        ChildEdge(label: "获得影响力", childType: .desiredResult),
        ChildEdge(label: "打造品牌", childType: .desiredResult),
        ChildEdge(label: "积累粉丝", childType: .desiredResult),
    ]

    private static let methodChildren: [String: [ChildEdge]] = [
        "学英语": [
            ChildEdge(label: "考试", childType: .desiredResult),
            ChildEdge(label: "工作", childType: .desiredResult),
            ChildEdge(label: "出国", childType: .desiredResult),
            ChildEdge(label: "交流", childType: .desiredResult),
        ],
        "做自媒体": mediaMethodChildren,
        "自媒体": mediaMethodChildren,
        "写内容": contentMethodChildren,
        "写东西": contentMethodChildren,
        "考证": [
            ChildEdge(label: "用于求职", childType: .desiredResult),
            ChildEdge(label: "升职加薪", childType: .desiredResult),
            ChildEdge(label: "转行", childType: .desiredResult),
            ChildEdge(label: "持证上岗", childType: .desiredResult),
        ],
        "做咨询": [
            ChildEdge(label: "获得收入", childType: .desiredResult),
            ChildEdge(label: "第一个客户", childType: .desiredResult),
            ChildEdge(label: "专业口碑", childType: .desiredResult),
            ChildEdge(label: "建立口碑", childType: .desiredResult),
        ],
        "健身": [
            ChildEdge(label: "减脂", childType: .desiredResult),
            ChildEdge(label: "增肌", childType: .desiredResult),
            ChildEdge(label: "健康", childType: .desiredResult),
            ChildEdge(label: "体型改善", childType: .desiredResult),
        ],
        "学编程": [
            ChildEdge(label: "转行", childType: .desiredResult),
            ChildEdge(label: "副业", childType: .desiredResult),
            ChildEdge(label: "工作", childType: .desiredResult),
            ChildEdge(label: "做产品", childType: .desiredResult),
        ],
        "读书": [
            ChildEdge(label: "提升认知", childType: .desiredResult),
            ChildEdge(label: "考试备考", childType: .desiredResult),
            ChildEdge(label: "写作输出", childType: .desiredResult),
            ChildEdge(label: "习惯养成", childType: .desiredResult),
        ],
        "做直播": [
            ChildEdge(label: "获得收入", childType: .desiredResult),
            ChildEdge(label: "打造品牌", childType: .desiredResult),
            ChildEdge(label: "获得影响力", childType: .desiredResult),
            ChildEdge(label: "业务引流", childType: .desiredResult),
        ],
        "短视频": [
            ChildEdge(label: "获得收入", childType: .desiredResult),
            ChildEdge(label: "打造品牌", childType: .desiredResult),
            ChildEdge(label: "获得影响力", childType: .desiredResult),
            ChildEdge(label: "表达观点", childType: .desiredResult),
        ],
    ]

    // MARK: - Rule04 Emotion 推进

    private static let emotionChildren: [String: [ChildEdge]] = [
        "害怕失败": [
            ChildEdge(label: "敢尝试", childType: .desiredState),
            ChildEdge(label: "建立自信", childType: .desiredState),
            ChildEdge(label: "减少恐惧", childType: .desiredState),
            ChildEdge(label: "增加行动", childType: .desiredState),
        ],
        "委屈自己": [
            ChildEdge(label: "表达需求", childType: .desiredState),
            ChildEdge(label: "建立边界", childType: .desiredState),
            ChildEdge(label: "学会拒绝", childType: .desiredState),
            ChildEdge(label: "减少讨好", childType: .desiredState),
        ],
        "没安全感": [
            ChildEdge(label: "经济安全感", childType: .desiredState),
            ChildEdge(label: "关系安全感", childType: .desiredState),
            ChildEdge(label: "健康安全感", childType: .desiredState),
            ChildEdge(label: "情绪安全感", childType: .desiredState),
        ],
        "迷茫": [
            ChildEdge(label: "缩小选择范围", childType: .desiredState),
            ChildEdge(label: "明确一个主目标", childType: .desiredState),
            ChildEdge(label: "完成一次小验证", childType: .desiredState),
            ChildEdge(label: "重新描述目标", childType: .desiredState),
        ],
        "内耗": [
            ChildEdge(label: "减少反刍", childType: .desiredState),
            ChildEdge(label: "情绪稳定", childType: .desiredState),
            ChildEdge(label: "建立边界", childType: .desiredState),
            ChildEdge(label: "回到行动", childType: .desiredState),
        ],
        "焦虑": [
            ChildEdge(label: "情绪更稳定", childType: .desiredState),
            ChildEdge(label: "减少担忧", childType: .desiredState),
            ChildEdge(label: "恢复行动力", childType: .desiredState),
            ChildEdge(label: "睡眠改善", childType: .desiredState),
        ],
        "自卑": [
            ChildEdge(label: "建立自信", childType: .desiredState),
            ChildEdge(label: "敢表达", childType: .desiredState),
            ChildEdge(label: "敢尝试", childType: .desiredState),
            ChildEdge(label: "减少自我否定", childType: .desiredState),
        ],
        "怕让人失望": [
            ChildEdge(label: "减少讨好", childType: .desiredState),
            ChildEdge(label: "建立边界", childType: .desiredState),
            ChildEdge(label: "敢做选择", childType: .desiredState),
            ChildEdge(label: "接受不完美", childType: .desiredState),
        ],
    ]

    // MARK: - Rule05 Problem 推进

    private static let problemChildren: [String: [ChildEdge]] = [
        "失业": [
            ChildEdge(label: "找到工作", childType: .repairGoal),
            ChildEdge(label: "获得收入", childType: .repairGoal),
            ChildEdge(label: "转行", childType: .repairGoal),
            ChildEdge(label: "提升能力", childType: .repairGoal),
        ],
        "欠债": [
            ChildEdge(label: "还清债务", childType: .repairGoal),
            ChildEdge(label: "增加收入", childType: .repairGoal),
            ChildEdge(label: "减少支出", childType: .repairGoal),
            ChildEdge(label: "协商还款", childType: .repairGoal),
        ],
        "辞职没方向": [
            ChildEdge(label: "找到下一份工作", childType: .repairGoal),
            ChildEdge(label: "先确定转行方向", childType: .repairGoal),
            ChildEdge(label: "过渡收入方案", childType: .repairGoal),
            ChildEdge(label: "休息调整后再找", childType: .repairGoal),
        ],
        "赚钱但不知道做什么": [
            ChildEdge(label: "主业提收方向", childType: .direction),
            ChildEdge(label: "低风险副业方向", childType: .direction),
            ChildEdge(label: "技能变现方向", childType: .direction),
            ChildEdge(label: "小生意/产品方向", childType: .direction),
        ],
        "自由职业但没有技能": [
            ChildEdge(label: "获得第一笔自由职业收入", childType: .repairGoal),
            ChildEdge(label: "获得稳定副业收入", childType: .repairGoal),
            ChildEdge(label: "获得第一份接单客户", childType: .repairGoal),
            ChildEdge(label: "获得可验证的自由职业成果", childType: .repairGoal),
        ],
        "没方向": [
            ChildEdge(label: "获得稳定收入", childType: .repairGoal),
            ChildEdge(label: "获得工作机会", childType: .repairGoal),
            ChildEdge(label: "获得可验证的学习成果", childType: .repairGoal),
            ChildEdge(label: "获得第一份可验证收入", childType: .repairGoal),
        ],
        "不知道做什么": [
            ChildEdge(label: "主业提收方向", childType: .direction),
            ChildEdge(label: "低风险副业方向", childType: .direction),
            ChildEdge(label: "技能变现方向", childType: .direction),
            ChildEdge(label: "小生意/产品方向", childType: .direction),
        ],
        "没有技能": [
            ChildEdge(label: "掌握一项可变现技能", childType: .repairGoal),
            ChildEdge(label: "获得工作机会", childType: .repairGoal),
            ChildEdge(label: "获得第一份相关实习/项目", childType: .repairGoal),
            ChildEdge(label: "获得第一份可验证收入", childType: .repairGoal),
        ],
    ]

    // MARK: - DT7 Identity 收敛

    private static let identityChildren: [String: [ChildEdge]] = [
        "成为作家": [
            ChildEdge(label: "出版作品", childType: .desiredResult),
            ChildEdge(label: "持续写作收入", childType: .desiredResult),
            ChildEdge(label: "建立个人品牌", childType: .desiredResult),
        ],
        "成为企业家": [
            ChildEdge(label: "公司持续盈利", childType: .desiredResult),
            ChildEdge(label: "产品获得用户", childType: .desiredResult),
            ChildEdge(label: "建立可扩展业务", childType: .desiredResult),
        ],
        "成为设计师": [
            ChildEdge(label: "获得设计岗位", childType: .desiredResult),
            ChildEdge(label: "设计接单收入", childType: .desiredResult),
            ChildEdge(label: "完成代表作品", childType: .desiredResult),
        ],
        "成为自由职业者": [
            ChildEdge(label: "获得第一笔自由职业收入", childType: .desiredResult),
            ChildEdge(label: "稳定接单客户", childType: .desiredResult),
            ChildEdge(label: "建立个人品牌", childType: .desiredResult),
        ],
    ]

    // MARK: - Rule07 Component（全部确认，禁止选一个）

    private static let componentTargets: [String: [String]] = [
        "健身教练": ["证书", "训练能力", "带课经验", "客户案例"],
        "律师": ["法律职业资格", "执业经验", "专业领域", "客户案例"],
        "心理咨询师": ["咨询师证书", "督导经验", "个案经验", "执业渠道"],
        "开咖啡店": ["选址与证照", "产品与定价", "运营现金流", "稳定客源"],
        "开公司": ["注册与合规", "产品或服务", "获客与收入", "团队与运营"],
    ]

    /// DT3 Split：互斥路线分流锚点（顶层 keys）
    private static let splitAnchorKeys: Set<String> = [
        "考公", "创业", "自由职业", "移民", "留学",
    ]

    // MARK: - Rule08 结果 → 验证标准

    private static let resultToVerification: [String: [String]] = [
        "获得稳定收入": ["90天月收入达到5000元", "6个月内月收入达到1万元", "1年内稳定副业收入", "自定义收入标准"],
        "获得第一批客户": ["90天获得10位付费客户", "6个月内获得30位客户", "1年内获得100位客户", "自定义客户标准"],
        "产品上线": ["90天内产品上线", "6个月内获得首批用户", "1年内产品稳定运营", "自定义上线标准"],
        "团队建立": ["90天内组建核心团队", "6个月内团队达到5人", "1年内团队稳定运转", "自定义团队标准"],
        "创业成功": ["90天获得10位付费客户", "6个月内盈亏平衡", "1年内公司连续盈利", "获得首轮融资"],
        "获得收入": ["90天月收入达到5000元", "6个月内月收入达到1万元", "1年内稳定收入", "自定义收入标准"],
        "打造品牌": ["90天完成品牌定位", "6个月内获得1000关注", "1年内完成代表作", "自定义品牌里程碑"],
        "获得影响力": ["90天获得1000关注", "6个月内获得5000关注", "1年内获得1万粉丝", "自定义影响力标准"],
    ]

    /// 仍在 Direction 层、禁止收敛的节点
    private static let directionOnlyNodes: Set<String> = [
        "成功", "财富成功", "事业成功", "家庭成功", "健康成功", "影响力成功",
        "创业成功", "职场成功", "专业成就", "个人品牌",
        "创业", "自由职业", "考公", "电商", "自媒体", "咨询服务", "实体店",
        "财务掌控", "职业掌控", "时间掌控", "情绪掌控",
        "工作漂泊", "城市漂泊", "关系漂泊", "生活不稳定",
        "收入增长", "资产增长", "现金流增长", "事业收入",
        "国考", "省考", "事业编", "选调生",
        "赚到钱", "做成事业", "获得认可", "实现某个具体目标",
        "优秀的人", "很优秀的人", "更优秀的人", "变优秀", "证明自己",
        "收入更高", "专业能力更强", "被他人认可", "生活更稳定",
        "存款增加", "月收入提高", "技能接单", "内容创作", "内容定位",
    ]

    /// Rule10 FAIL：禁止的推进边
    private static let forbiddenEdges: [(parent: String, child: String)] = [
        ("成功", "补充时间"), ("成功", "1个月"), ("成功", "90天"),
        ("做自媒体", "内容定位"), ("做自媒体", "稳定更新"), ("做自媒体", "粉丝增长"),
        ("自媒体", "内容定位"), ("学英语", "背单词"), ("学英语", "刷题"),
        ("有底气", "少刷手机"), ("有底气", "少熬夜"),
        ("掌控人生", "确定主线"), ("停止漂泊", "人生方向"),
    ]

    static let executionForbiddenInProgress: [String] = [
        "内容定位", "稳定更新", "粉丝增长", "背单词", "刷题", "选品", "上架",
        "获客方法", "交付流程", "训练计划", "学习计划", "行动步骤",
    ]

    // MARK: - Public API

    /// 推进规则主入口：根据当前节点生成下一步
    static func planStep(
        context: ResultClarificationNextStepMap.FollowUpContext
    ) -> StepPlan? {
        let lookup = resolveLookupKey(context)
        if let component = componentAnchor(from: context.initialWish) {
            return componentPlan(for: component, context: context)
        }
        if let plan = planForNodeKey(lookup, context: context) {
            return plan
        }
        if let anchor = visionAnchor(from: context.initialWish) {
            return planForNodeKey(anchor, context: context)
        }
        if let method = methodAnchor(from: context.initialWish) {
            return planForNodeKey(method, context: context)
        }
        if let emotion = emotionAnchor(from: context.initialWish) {
            return planForNodeKey(emotion, context: context)
        }
        if let problem = problemAnchor(from: context.initialWish) {
            return planForNodeKey(problem, context: context)
        }
        return nil
    }

    static func nextOptions(
        context: ResultClarificationNextStepMap.FollowUpContext
    ) -> [String]? {
        guard let plan = planStep(context: context) else { return nil }
        let safe = sanitize(plan.options, initialWish: context.initialWish)
        guard safe.count >= 2 else { return nil }
        return safe
    }

    static func planFirstRound(userInput: String) -> StepPlan? {
        let ctx = ResultClarificationNextStepMap.FollowUpContext(initialWish: userInput)
        return planStep(context: ctx)
    }

    /// 合成 currentNode 后二次诊断：子缺口 → 下一问（委托结果候选生成器，不查案例库）
    static func planForSynthesizedNode(
        currentNode: String,
        context: ResultClarificationNextStepMap.FollowUpContext
    ) -> SynthesizedGapPlan? {
        guard let candidate = ResultClarificationResultCandidateGenerator.generate(
            currentNode: currentNode,
            context: context
        ) else { return nil }
        return SynthesizedGapPlan(
            gapLabel: candidate.gapLabel,
            questionLead: candidate.questionLead,
            options: candidate.options,
            nextAction: candidate.nextAction
        )
    }

    private static func incomeMethodLabel(
        from node: String,
        context: ResultClarificationNextStepMap.FollowUpContext
    ) -> String {
        if node.contains("自媒体") { return "自媒体" }
        if node.contains("英语") { return "英语" }
        if node.contains("编程") { return "编程" }
        if let method = methodAnchor(from: context.initialWish) {
            return method.replacingOccurrences(of: "做", with: "").replacingOccurrences(of: "学", with: "")
        }
        return "它"
    }

    /// Decision Type Engine：按决策模式生成下一步（核心路由）
    static func planForDecisionType(
        _ decisionType: ResultClarificationDecisionTypeEngine.DecisionType,
        anchorKey: String?,
        context: ResultClarificationNextStepMap.FollowUpContext
    ) -> StepPlan? {
        switch decisionType {
        case .outcome:
            return nil
        case .component:
            guard let key = anchorKey else { return nil }
            return componentPlan(for: key, context: context)
        case .clarify:
            guard let key = anchorKey, let edges = visionAnchors[key] else {
                return genericPlan(for: .clarify, anchorKey: anchorKey, context: context)
            }
            return buildPlan(nodeKey: key, nodeType: .vision, outputMode: .visionInterpretation, edges: edges, context: context)
        case .purpose:
            if isMoneyDirectionConfusion(context.initialWish) {
                return buildPlan(
                    nodeKey: "赚钱但不知道做什么",
                    nodeType: .problem,
                    outputMode: .problemToRepair,
                    edges: problemChildren["赚钱但不知道做什么"] ?? [],
                    context: context
                )
            }
            guard let key = anchorKey, let edges = methodChildren[key] else {
                return genericPlan(for: .purpose, anchorKey: anchorKey, context: context)
            }
            return buildPlan(nodeKey: key, nodeType: .method, outputMode: .methodToResult, edges: edges, context: context)
        case .split:
            guard let key = anchorKey, let edges = directionChildren[key] else {
                return genericPlan(for: .split, anchorKey: anchorKey, context: context)
            }
            return buildPlan(nodeKey: key, nodeType: .direction, outputMode: .directionBranch, edges: edges, context: context)
        case .repair:
            if isMoneyDirectionConfusion(anchorKey ?? context.initialWish) {
                return buildPlan(
                    nodeKey: "赚钱但不知道做什么",
                    nodeType: .problem,
                    outputMode: .problemToRepair,
                    edges: problemChildren["赚钱但不知道做什么"] ?? [],
                    context: context
                )
            }
            guard let key = anchorKey, let edges = problemChildren[key] else {
                return genericPlan(for: .repair, anchorKey: anchorKey, context: context)
            }
            return buildPlan(nodeKey: key, nodeType: .problem, outputMode: .problemToRepair, edges: edges, context: context)
        case .state:
            guard let key = anchorKey, let edges = emotionChildren[key] else {
                return genericPlan(for: .state, anchorKey: anchorKey, context: context)
            }
            return buildPlan(nodeKey: key, nodeType: .emotion, outputMode: .emotionToState, edges: edges, context: context)
        case .identity:
            guard let key = anchorKey, let edges = identityChildren[key] else {
                return genericPlan(for: .identity, anchorKey: anchorKey, context: context)
            }
            return buildPlan(nodeKey: key, nodeType: .target, outputMode: .identityConvergence, edges: edges, context: context)
        }
    }

    /// 结构决策兜底选项（无锚点匹配时仍按 Decision Type 生成，不查案例库）
    static func genericPlan(
        for decisionType: ResultClarificationDecisionTypeEngine.DecisionType,
        anchorKey: String?,
        context: ResultClarificationNextStepMap.FollowUpContext
    ) -> StepPlan? {
        let key = normalizeKey(anchorKey ?? context.initialWish)
        guard !key.isEmpty else { return nil }
        let options = genericOptions(for: decisionType)
        guard options.count >= 2 else { return nil }
        let mode = ResultClarificationDecisionTypeEngine.mapToOutputMode(decisionType)
        let nodeType: NodeType = {
            switch decisionType {
            case .clarify: return .vision
            case .purpose: return .method
            case .split: return .direction
            case .component: return .component
            case .repair: return .problem
            case .state: return .emotion
            case .identity: return .target
            case .outcome: return .result
            }
        }()
        return buildPlan(
            nodeKey: key,
            nodeType: nodeType,
            outputMode: mode,
            edges: options.map { ChildEdge(label: $0, childType: .desiredResult) },
            context: context
        )
    }

    static func genericOptions(
        for decisionType: ResultClarificationDecisionTypeEngine.DecisionType
    ) -> [String] {
        switch decisionType {
        case .clarify:
            return ["赚到钱", "做成事业", "获得认可", "实现某个具体目标"]
        case .purpose:
            return ["获得收入", "获得能力", "获得认可", "获得机会"]
        case .split:
            return ["获得稳定收入", "获得第一批客户", "产品上线", "建立个人品牌"]
        case .component:
            return ["获得可验证资格", "完成代表作品", "获得第一位客户", "获得入职或稳定经营结果"]
        case .repair:
            return ["获得副业收入", "获得稳定收入", "获得第一笔收入", "增加月收入"]
        case .state:
            return ["能表达需求", "建立边界", "减少讨好", "增加行动"]
        case .identity:
            return ["获得第一份工作", "获得第一份客户", "完成代表作品", "获得行业认可"]
        case .outcome:
            return []
        }
    }

    // MARK: - Decision Type 锚点（公开给 DecisionTypeEngine）

    static func visionAnchorKey(from text: String) -> String? { visionAnchor(from: text) }
    static func methodAnchorKey(from text: String) -> String? { methodAnchor(from: text) }
    static func splitAnchorKey(from text: String) -> String? { splitAnchor(from: text) }
    static func problemAnchorKey(from text: String) -> String? { problemAnchor(from: text) }
    static func emotionAnchorKey(from text: String) -> String? { emotionAnchor(from: text) }
    static func identityAnchorKey(from text: String) -> String? { identityAnchor(from: text) }
    static func componentAnchorKey(from text: String) -> String? { componentAnchor(from: text) }

    static func lookupKey(from context: ResultClarificationNextStepMap.FollowUpContext) -> String {
        resolveLookupKey(context)
    }

    static func questionLead(for plan: StepPlan) -> String {
        plan.questionLead
    }

    /// 映射到 GoalLadder.Level（兼容收敛器）
    static func ladderLevel(
        initialWish: String,
        selectedPath: [String],
        draftGoal: String,
        lastChoice: String = ""
    ) -> ResultClarificationGoalLadder.Level {
        let corpus = (selectedPath + [draftGoal, lastChoice, initialWish])
            .joined(separator: " ")
            .lowercased()

        if isVerificationReady(draftGoal) || isVerificationReady(lastChoice) {
            return .verification
        }

        let nodeKey = normalizeKey(lastChoice.isEmpty ? draftGoal : lastChoice)
        if directionOnlyNodes.contains(nodeKey) { return .direction }
        if isPureVisionExpression(initialWish) && !pathContainsDirection(corpus) {
            return .vision
        }
        if pathContainsResultLayer(corpus) || isResultNode(nodeKey) {
            return .result
        }
        if pathContainsDirection(corpus) || isDirectionNode(nodeKey) {
            return .direction
        }
        if isPureVisionExpression(initialWish) { return .vision }
        if GoalClarificationStopGate.mustBlockVerificationQuantification(currentNode: draftGoal) {
            return .vision
        }
        return .direction
    }

    static func mustBlockConvergence(
        initialWish: String,
        selectedPath: [String],
        draftGoal: String,
        lastChoice: String = ""
    ) -> Bool {
        let level = ladderLevel(
            initialWish: initialWish,
            selectedPath: selectedPath,
            draftGoal: draftGoal,
            lastChoice: lastChoice
        )
        return level == .vision || level == .direction
    }

    static func mustBlockSupplementPrompt(
        initialWish: String,
        selectedPath: [String],
        draftGoal: String,
        lastChoice: String = ""
    ) -> Bool {
        mustBlockConvergence(
            initialWish: initialWish,
            selectedPath: selectedPath,
            draftGoal: draftGoal,
            lastChoice: lastChoice
        )
    }

    static func convergenceCheck(
        draftGoal: String,
        selectedPath: [String],
        initialWish: String
    ) -> ConvergenceCheck {
        let corpus = (selectedPath + [draftGoal, initialWish]).joined(separator: " ").lowercased()
        let verifiable = isVerificationReady(draftGoal)
        return ConvergenceCheck(
            hasObject: !draftGoal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            hasDirection: pathContainsDirection(corpus),
            hasResult: pathContainsResultLayer(corpus) || isResultNode(normalizeKey(draftGoal)),
            isVerifiable: verifiable || ResultClarificationRefinement.isVerifiableResult(draftGoal)
        )
    }

    static func canProceedToVerification(
        initialWish: String,
        selectedPath: [String],
        draftGoal: String
    ) -> Bool {
        let node = draftGoal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? initialWish
            : draftGoal
        return GoalClarificationStopGate.canHandOffToVerificationModule(currentNode: node)
    }

    /// Rule09 Recovery：停留当前节点，重新生成候选
    static func recoveryOptions(
        context: ResultClarificationNextStepMap.FollowUpContext
    ) -> [String]? {
        if let plan = planStep(context: context) {
            return sanitize(plan.options, initialWish: context.initialWish)
        }
        return ResultClarificationNextStepMap.uncertaintyMenu(
            for: context.currentNode,
            confirmedPath: context.confirmedPath,
            initialWish: context.initialWish
        )
    }

    static func isForbiddenProgress(parent: String, child: String) -> Bool {
        let p = normalizeKey(parent)
        let c = child.lowercased()
        if forbiddenEdges.contains(where: { normalizeKey($0.parent) == p && c.contains($0.child.lowercased()) }) {
            return true
        }
        return executionForbiddenInProgress.contains { c.contains($0.lowercased()) }
    }

    static func componentConfirmReply(for target: String) -> String? {
        guard let items = componentTargets[target] else { return nil }
        let lines = items.map { "✓ \($0)" }.joined(separator: "\n")
        let goalPhrase = target.hasPrefix("开") ? target : "成为\(target)"
        return """
        我理解你的目标是\(goalPhrase)。
        这个目标通常包含：
        \(lines)
        请确认：
        A 是
        B 调整
        """
    }

    static func isComponentTarget(_ text: String) -> Bool {
        let corpus = stripped(text).lowercased()
        return componentTargets.keys.contains { corpus.contains($0) }
    }

    // MARK: - Node planning

    private static func planForNodeKey(
        _ key: String,
        context: ResultClarificationNextStepMap.FollowUpContext
    ) -> StepPlan? {
        let node = normalizeKey(key)
        guard !node.isEmpty else { return nil }

        if let component = componentTargets.keys.first(where: { node.contains($0) }) {
            return componentPlan(for: component, context: context)
        }

        if let edges = visionAnchors[node] {
            return buildPlan(nodeKey: node, nodeType: .vision, outputMode: .visionInterpretation, edges: edges, context: context)
        }
        if let edges = directionChildren[node] {
            return buildPlan(nodeKey: node, nodeType: .direction, outputMode: .directionBranch, edges: edges, context: context)
        }
        if let edges = methodChildren[node] {
            return buildPlan(nodeKey: node, nodeType: .method, outputMode: .methodToResult, edges: edges, context: context)
        }
        if let edges = emotionChildren[node] {
            return buildPlan(nodeKey: node, nodeType: .emotion, outputMode: .emotionToState, edges: edges, context: context)
        }
        if let edges = problemChildren[node] {
            return buildPlan(nodeKey: node, nodeType: .problem, outputMode: .problemToRepair, edges: edges, context: context)
        }
        if let edges = identityChildren[node] {
            return buildPlan(nodeKey: node, nodeType: .target, outputMode: .identityConvergence, edges: edges, context: context)
        }
        // Constitution V1：结果澄清阶段禁止生成验证目标选项（90天/补充时间等）
        return fuzzyMatchPlan(node: node, context: context)
    }

    private static func buildPlan(
        nodeKey: String,
        nodeType: NodeType,
        outputMode: OutputMode,
        edges: [ChildEdge],
        context: ResultClarificationNextStepMap.FollowUpContext
    ) -> StepPlan {
        let options = edges.map(\.label)
        let lead = questionLead(for: outputMode, anchor: nodeKey, nodeType: nodeType)
        let allows = nodeType == .result && edges.allSatisfy { $0.childType == .result || $0.childType == .desiredResult }
        let handOffReady = GoalClarificationStopGate.canHandOffToVerificationModule(currentNode: nodeKey)
        return StepPlan(
            nodeKey: nodeKey,
            nodeType: nodeType,
            outputMode: outputMode,
            options: options,
            questionLead: lead,
            allowsConvergence: allows && handOffReady && !directionOnlyNodes.contains(nodeKey)
        )
    }

    private static func componentPlan(
        for target: String,
        context: ResultClarificationNextStepMap.FollowUpContext
    ) -> StepPlan? {
        guard let items = componentTargets[target] else { return nil }
        let options = componentResultOptions(for: target, fallback: items)
        return StepPlan(
            nodeKey: target,
            nodeType: .target,
            outputMode: .identityConvergence,
            options: options,
            questionLead: "你想先聚焦哪一部分可验证结果？",
            allowsConvergence: false
        )
    }

    private static func componentResultOptions(for target: String, fallback: [String]) -> [String] {
        switch target {
        case "开咖啡店":
            return ["完成选址", "筹备资金", "获得稳定客流", "实现门店盈利"]
        case "开公司":
            return ["完成注册合规", "产品或服务上线", "获得第一批客户", "实现稳定收入"]
        case "健身教练":
            return ["获得相关资格或认证", "具备训练指导能力", "获得实际带练经验", "获得稳定客户"]
        case "律师":
            return ["通过法考", "完成实习", "获得执业资格", "稳定执业或入职"]
        case "心理咨询师":
            return ["获得咨询师证书", "完成督导训练", "获得个案经验", "建立执业渠道"]
        default:
            return fallback.map { item in
                if item.contains("客户") || item.contains("收入") || item.contains("资格") || item.contains("证书") {
                    return item.hasPrefix("获得") || item.hasPrefix("完成") ? item : "获得\(item)"
                }
                return item.hasPrefix("完成") ? item : "完成\(item)"
            }
        }
    }

    private static func fuzzyMatchPlan(
        node: String,
        context: ResultClarificationNextStepMap.FollowUpContext
    ) -> StepPlan? {
        for (key, edges) in visionAnchors where node.contains(key) || key.contains(node) {
            return buildPlan(nodeKey: key, nodeType: .vision, outputMode: .visionInterpretation, edges: edges, context: context)
        }
        for (key, edges) in directionChildren where node.contains(key) || key.contains(node) {
            return buildPlan(nodeKey: key, nodeType: .direction, outputMode: .directionBranch, edges: edges, context: context)
        }
        for (key, edges) in methodChildren where node.contains(key) || key.contains(node) {
            return buildPlan(nodeKey: key, nodeType: .method, outputMode: .methodToResult, edges: edges, context: context)
        }
        return nil
    }

    private static func questionLead(
        for mode: OutputMode,
        anchor: String,
        nodeType: NodeType
    ) -> String {
        switch mode {
        case .visionInterpretation:
            if anchor.contains("证明自己") {
                return "你更想通过哪种结果证明自己？"
            }
            return "当你说「\(anchor)」时，你更接近："
        case .directionBranch:
            return "从「\(anchor)」继续，你更接近哪一种方向？"
        case .methodToResult:
            return "你希望通过「\(anchor)」获得什么结果？"
        case .emotionToState:
            return "当你说「\(anchor)」时，你更接近哪一种期望状态？"
        case .problemToRepair:
            if isMoneyDirectionConfusion(anchor) {
                return "你现在不是缺一个收入结果，而是缺赚钱方向。先选更接近你的路径："
            }
            if anchor.contains("自由职业") {
                return "你现在真正想先解决的是："
            }
            return "你现在更缺的是："
        case .targetDirection:
            return "你更接近哪一种方向？"
        case .componentConfirm:
            return "请确认你的目标组成："
        case .identityConvergence:
            return "成为\(anchor)之后，你更想先达成哪一种结果？"
        case .resultStandard:
            return "从「\(anchor)」继续，请确认可量化的验证目标："
        }
    }

    // MARK: - Anchors

    private static func visionAnchor(from text: String) -> String? {
        let c = stripped(text).lowercased()
        if c.contains("优秀") && (c.contains("人") || c.contains("成为") || c.contains("变")) {
            return "优秀的人"
        }
        if c.contains("证明自己") { return "证明自己" }
        if c == "成功" || (c.contains("成功") && c.count <= 8 && !c.contains("事业") && !c.contains("财富")) {
            return "成功"
        }
        for key in visionAnchors.keys where c.contains(key.lowercased()) { return key }
        if c.contains("掌控人生") || c.contains("掌控") && c.contains("人生") { return "掌控人生" }
        if c.contains("停止漂泊") || c.contains("漂泊") { return "停止漂泊" }
        if c.contains("有底气") || c.contains("底气") { return "有底气" }
        if c.contains("改变命运") { return "改变命运" }
        if c.contains("翻身") || c.contains("逆袭") { return "翻身" }
        if c.contains("拥有选择权") || c.contains("选择权") { return "拥有选择权" }
        if c.contains("变美") || c.contains("变好看") || (c.contains("形象") && !c.contains("提升形象")) {
            return "变美"
        }
        return nil
    }

    private static func methodAnchor(from text: String) -> String? {
        let c = stripped(text).lowercased()
        for key in methodChildren.keys where c.contains(key.lowercased()) {
            if key == "健身" && c.contains("教练") { continue }
            return key
        }
        if c.contains("学英语") || c.contains("英语") && c.contains("学") { return "学英语" }
        if c.contains("做自媒体") || c.contains("自媒体") { return "做自媒体" }
        if c.contains("写内容") || c.contains("写东西") { return "写内容" }
        if c.contains("考证") { return "考证" }
        if c.contains("做咨询") || (c.contains("咨询") && !c.contains("顾问")) { return "做咨询" }
        if c.contains("健身教练") || (c.contains("教练") && c.contains("成为")) { return nil }
        if c.contains("健身") && !c.contains("教练") { return "健身" }
        if c.contains("学编程") || c.contains("编程") && c.contains("学") { return "学编程" }
        return nil
    }

    private static func emotionAnchor(from text: String) -> String? {
        let c = stripped(text).lowercased()
        for key in emotionChildren.keys where c.contains(key.lowercased()) { return key }
        if c.contains("害怕失败") || c.contains("怕失败") { return "害怕失败" }
        if c.contains("委屈") { return "委屈自己" }
        if c.contains("没安全感") || c.contains("没有安全感") { return "没安全感" }
        if c.contains("迷茫") { return "迷茫" }
        if c.contains("焦虑") { return "焦虑" }
        if c.contains("自卑") { return "自卑" }
        if c.contains("怕让人失望") || c.contains("怕别人失望") { return "怕让人失望" }
        if c.contains("内耗") { return "内耗" }
        return nil
    }

    private static func splitAnchor(from text: String) -> String? {
        let c = stripped(text).lowercased()
        for key in splitAnchorKeys where c.contains(key.lowercased()) { return key }
        if c.contains("考研") && c.contains("上岸") { return nil }
        if c.contains("考公") || c.contains("公务员") { return "考公" }
        if c.contains("上岸") && c.contains("考") && !c.contains("考研") { return "考公" }
        if c.contains("创业") && !c.contains("创业成功") { return "创业" }
        if c.contains("自由职业") { return "自由职业" }
        if c.contains("移民") { return "移民" }
        if c.contains("留学") { return "留学" }
        return nil
    }

    private static func identityAnchor(from text: String) -> String? {
        let c = stripped(text).lowercased()
        for key in identityChildren.keys where c.contains(key.lowercased()) { return key }
        if c.contains("成为作家") || (c.contains("作家") && c.contains("成为")) { return "成为作家" }
        if c.contains("成为企业家") || c.contains("企业家") && c.contains("成为") { return "成为企业家" }
        if c.contains("成为设计师") || c.contains("设计师") && c.contains("成为") { return "成为设计师" }
        if c.contains("成为自由职业者") { return "成为自由职业者" }
        return nil
    }

    private static func problemAnchor(from text: String) -> String? {
        let c = stripped(text).lowercased()
        if c.contains("自由职业") && (c.contains("没有技能") || c.contains("没技能") || c.contains("无技能")) {
            return "自由职业但没有技能"
        }
        if isMoneyDirectionConfusion(c) {
            return "赚钱但不知道做什么"
        }
        for key in problemChildren.keys where c.contains(key.lowercased()) { return key }
        if c.contains("失业") { return "失业" }
        if c.contains("欠债") || c.contains("负债") { return "欠债" }
        if c.contains("辞职") && (c.contains("没方向") || c.contains("不知道")) { return "辞职没方向" }
        if c.contains("没方向") || c.contains("没有方向") { return "没方向" }
        if c.contains("不知道做什么") || c.contains("不知道干什么") { return "不知道做什么" }
        if c.contains("没有技能") || c.contains("没技能") { return "没有技能" }
        return nil
    }

    private static func isMoneyDirectionConfusion(_ text: String) -> Bool {
        let c = stripped(text).lowercased()
        let hasMoneyIntent = c.contains("赚钱") || c.contains("搞钱") || c.contains("挣钱") || c.contains("赚到钱")
            || c.contains("副业") || c.contains("收入") || c.contains("提收") || c.contains("涨薪")
            || c.contains("月入") || c.contains("月薪") || c.contains("变现")
        let hasDirectionGap = c.contains("不知道") || c.contains("没方向") || c.contains("没有方向")
            || c.contains("不知道做什么") || c.contains("不知道干什么") || c.contains("不知道做啥")
            || c.contains("不知做什么") || c.contains("不知做啥") || c.contains("没思路")
            || c.contains("不知道选") || c.contains("选什么方向") || c.contains("不会选")
        return hasMoneyIntent && hasDirectionGap
    }

    private static func componentAnchor(from text: String) -> String? {
        let c = stripped(text).lowercased()
        return componentTargets.keys.first { c.contains($0) }
    }

    // MARK: - Detection helpers

    static func isPureVisionExpression(_ text: String) -> Bool {
        ResultClarificationGoalLadder.isPureVisionExpression(text)
    }

    static func isVerificationReady(_ text: String) -> Bool {
        ResultClarificationGoalLadder.isVerificationReady(text)
    }

    private static func isResultNode(_ key: String) -> Bool {
        resultToVerification.keys.contains(key)
            || ["获得稳定收入", "获得第一批客户", "产品上线", "团队建立",
                "获得晋升", "获得收入", "打造品牌", "获得影响力"].contains(key)
    }

    private static func isDirectionNode(_ key: String) -> Bool {
        directionOnlyNodes.contains(key)
    }

    private static func pathContainsDirection(_ corpus: String) -> Bool {
        directionOnlyNodes.contains { corpus.contains($0.lowercased()) }
            || ["财富成功", "事业成功", "创业成功", "职场成功"].contains(where: { corpus.contains($0) })
    }

    private static func pathContainsResultLayer(_ corpus: String) -> Bool {
        isResultNode(normalizeKey(corpus))
            || ["获得稳定收入", "获得第一批客户", "产品上线", "团队建立",
                "获得晋升", "获得收入", "月收入", "付费客户"].contains(where: { corpus.contains($0) })
    }

    private static func resolveLookupKey(
        _ context: ResultClarificationNextStepMap.FollowUpContext
    ) -> String {
        let selection = normalizeKey(context.lastSelection)
        if !selection.isEmpty { return selection }
        let node = normalizeKey(context.currentNode)
        if !node.isEmpty { return node }
        return normalizeKey(ResultClarificationNextStepMap.lastMeaningfulNode(in: context.confirmedPath))
    }

    private static func sanitize(_ options: [String], initialWish: String) -> [String] {
        options.filter { option in
            !ResultClarificationNextStepMap.isPolluted(option, initialWish: initialWish)
                && !ResultClarificationGoalStructure.containsExecutionTerm(option)
                && !executionForbiddenInProgress.contains { option.localizedCaseInsensitiveContains($0) }
        }
    }

    private static func normalizeKey(_ raw: String) -> String {
        var s = stripped(raw)
        if s.hasSuffix("总类") { s = String(s.dropLast(2)) }
        return s
    }

    private static func stripped(_ text: String) -> String {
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
