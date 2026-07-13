//
//  ResultClarificationSpecificGoalEngine.swift
//  mylifeos
//
//  具体目标优先识别引擎：系统 Prompt 最高优先级 + 本地拦截。
//

import Foundation

enum ResultClarificationSpecificGoalEngine {

    struct Detection: Equatable {
        let originalInput: String
        let matchedSignal: String
        let signalType: String
        let exclusiveCaseLibrary: String
        let category: String
        let matchedTarget: String
        let isSpecificGoal: Bool
        let isClearEnough: Bool
    }

    /// 放在整个系统 Prompt 最顶部，高于一切分类/歧义树/案例库。
    static let priorityEnginePrompt = """
    # RMP 结果澄清AI核心规则（最高优先级）

    在执行任何分类、歧义树、案例库调用之前，必须先执行：
    【具体目标识别】

    --------------------------------------------------

    # STEP 1

    判断用户输入是否已经包含：

    ① 考试名称
    例如：英语四级、英语六级、雅思、托福、GRE、GMAT、考研、考公、国考、省考、事业编、选调生、教师资格证、法考、CPA、PMP

    ② 奖项名称
    例如：国家奖学金、励志奖学金、一等奖学金、二等奖学金、三等奖学金、国奖、挑战杯、互联网+、数学建模、蓝桥杯

    ③ 产品目标
    例如：100个用户、1000个用户、100个付费用户、1000个付费用户、APP上线、MVP上线

    ④ 财富目标
    例如：存款10万、存款50万、存款100万、月入1万、月入3万、月入10万、年入20万、年入50万、年入100万

    ⑤ 健康目标
    例如：减到60kg、减重10kg、体脂降到15%

    ⑥ 职业目标
    例如：产品经理、程序员、公务员、教师、律师、医生

    ⑦ 学校名称
    例如：清华、北大、复旦、浙大

    ⑧ 城市名称
    例如：深圳公务员、广州公务员、北京公务员

    --------------------------------------------------

    # STEP 2

    如果命中以上内容，立即判定：
    SPECIFIC_GOAL = TRUE

    --------------------------------------------------

    # STEP 3

    如果 SPECIFIC_GOAL = TRUE，禁止：
    一级分类
    抽象表达库
    人生方向
    领域歧义树
    通用案例库

    --------------------------------------------------

    # STEP 4

    直接进入：【专属案例库】

    例如：
    英语四级 → 四级案例库
    雅思 → 雅思案例库
    教师资格证 → 教资案例库
    国家奖学金 → 国奖案例库
    100付费用户 → 用户增长案例库
    APP上线 → 上线案例库
    深圳公务员 → 深圳公务员案例库
    减到60kg → 减肥案例库

    --------------------------------------------------

    # STEP 5

    如果目标已经足够明确，例如：
    国家奖学金、100个付费用户、APP上线、雅思7分、减到60kg、存款10万

    直接输出：目标清晰度 ≥ 90，进入验证目标
    禁止继续分类、禁止继续推荐、禁止继续提问

    --------------------------------------------------

    # STEP 6

    只有当用户输入属于：
    成功、优秀、翻身、改变命运、活出价值、人生意义、证明自己、人生方向

    才允许：抽象表达库 → 一级分类 → 领域歧义树

    --------------------------------------------------

    # STEP 7

    输出前自检。检查：是否命中具体目标？
    如果是，禁止进入：人生方向、学习成长、产品领域、财富领域
    除非用户输入本身属于这些领域。

    --------------------------------------------------

    # 超级优先级铁律

    任何包含以下信号的目标，优先级高于一级分类、高于歧义树、高于抽象表达库、高于人生方向：
    数字、城市、学校、考试名称、证书名称、奖项名称

    必须先判断「用户是不是已经说得很具体了」，禁止一律丢进领域分类器。

    --------------------------------------------------

    # 错误案例

    用户：我要英语四级
    错误：考试领域 / 雅思6分 / 托福100分
    正确：英语四级案例库

    用户：我要100个付费用户
    错误：完成MVP / 获得10用户
    正确：100个付费用户

    用户：我要拿国奖
    错误：人生方向
    正确：国家奖学金案例库

    用户：我要考深圳公务员
    错误：国考 / 省考
    正确：深圳公务员案例库
    """

    // MARK: - Local detection

    private struct SignalRule {
        let patterns: [String]
        let signalType: String
        let exclusiveCaseLibrary: String
        let category: String
        let targetResolver: (String) -> String
        let clearEnough: (String) -> Bool
    }

    private static let cityNames = [
        "北京", "上海", "广州", "深圳", "杭州", "南京", "成都", "武汉", "西安", "重庆",
        "天津", "苏州", "长沙", "郑州", "青岛", "厦门", "宁波", "东莞", "佛山", "合肥",
    ]

    private static let schoolNames = [
        "清华", "北大", "复旦大学", "复旦", "浙大", "上海交通大学", "交大", "南京大学", "南大",
        "中国人民大学", "人大", "武汉大学", "武大", "中山大学", "中大", "华中科技大学", "华科",
    ]

    private static let signalRules: [SignalRule] = [
        .init(
            patterns: ["英语四级", "四级425", "四级500", "四级600", "cet4", "cet-4"],
            signalType: "考试名称",
            exclusiveCaseLibrary: "四级案例库",
            category: "考试",
            targetResolver: { _ in "通过英语四级" },
            clearEnough: { text in
                text.range(of: #"425|500|550|600"#, options: .regularExpression) != nil
            }
        ),
        .init(
            patterns: ["英语六级", "六级425", "六级500", "六级600", "cet6", "cet-6"],
            signalType: "考试名称",
            exclusiveCaseLibrary: "六级案例库",
            category: "考试",
            targetResolver: { _ in "通过英语六级" },
            clearEnough: { text in
                text.range(of: #"425|500|550|600"#, options: .regularExpression) != nil
            }
        ),
        .init(
            patterns: ["雅思7.5", "雅思7分", "雅思7", "雅思6.5", "雅思6分", "雅思6", "雅思"],
            signalType: "考试名称",
            exclusiveCaseLibrary: "雅思案例库",
            category: "考试",
            targetResolver: { text in
                if text.localizedCaseInsensitiveContains("7.5") { return "雅思7.5分" }
                if text.localizedCaseInsensitiveContains("7") { return "雅思7分" }
                if text.localizedCaseInsensitiveContains("6.5") { return "雅思6.5分" }
                if text.localizedCaseInsensitiveContains("6") { return "雅思6分" }
                return "雅思达到目标分数"
            },
            clearEnough: { $0.range(of: #"雅思\s*[4567](?:\.\d)?"#, options: .regularExpression) != nil }
        ),
        .init(
            patterns: ["托福110", "托福100", "托福90", "托福80", "托福"],
            signalType: "考试名称",
            exclusiveCaseLibrary: "托福案例库",
            category: "考试",
            targetResolver: { text in
                if let score = firstNumber(in: text, after: ["托福"]) { return "托福\(score)分" }
                return "托福达到目标分数"
            },
            clearEnough: { $0.range(of: #"托福\s*\d{2,3}"#, options: .regularExpression) != nil }
        ),
        .init(
            patterns: ["教师资格证", "教资"],
            signalType: "证书名称",
            exclusiveCaseLibrary: "教资案例库",
            category: "考试",
            targetResolver: { _ in "教师资格证通过" },
            clearEnough: { _ in true }
        ),
        .init(
            patterns: ["国家奖学金", "国奖"],
            signalType: "奖项名称",
            exclusiveCaseLibrary: "国奖案例库",
            category: "荣誉奖项",
            targetResolver: { _ in "获得国家奖学金" },
            clearEnough: { _ in true }
        ),
        .init(
            patterns: ["励志奖学金", "一等奖学金", "二等奖学金", "三等奖学金", "优秀毕业生", "优秀学生", "挑战杯", "互联网+", "数学建模", "蓝桥杯", "专利授权", "专利"],
            signalType: "奖项名称",
            exclusiveCaseLibrary: "奖项案例库",
            category: "荣誉奖项",
            targetResolver: { text in
                if text.localizedCaseInsensitiveContains("励志") { return "获得国家励志奖学金" }
                if text.localizedCaseInsensitiveContains("一等") { return "获得一等奖学金" }
                if text.localizedCaseInsensitiveContains("二等") { return "获得二等奖学金" }
                if text.localizedCaseInsensitiveContains("三等") { return "获得三等奖学金" }
                if text.localizedCaseInsensitiveContains("优秀毕业生") { return "获得优秀毕业生" }
                if text.localizedCaseInsensitiveContains("优秀学生") { return "获得优秀学生" }
                if text.localizedCaseInsensitiveContains("挑战杯") { return "挑战杯获奖" }
                if text.localizedCaseInsensitiveContains("互联网") { return "互联网+获奖" }
                if text.localizedCaseInsensitiveContains("数学建模") { return "数学建模获奖" }
                if text.localizedCaseInsensitiveContains("蓝桥杯") { return "蓝桥杯获奖" }
                if text.localizedCaseInsensitiveContains("专利") { return "专利授权" }
                return "获得奖项"
            },
            clearEnough: { $0.localizedCaseInsensitiveContains("优秀毕业生") || $0.localizedCaseInsensitiveContains("优秀学生")
                || $0.localizedCaseInsensitiveContains("专利") || $0.localizedCaseInsensitiveContains("蓝桥杯")
                || $0.localizedCaseInsensitiveContains("挑战杯") || $0.localizedCaseInsensitiveContains("数学建模") }
        ),
        .init(
            patterns: ["1000个付费用户", "1000付费用户", "100个付费用户", "100付费用户", "1000个用户", "1000用户", "100个用户", "100用户"],
            signalType: "产品目标",
            exclusiveCaseLibrary: "用户增长案例库",
            category: "产品",
            targetResolver: { text in
                if text.localizedCaseInsensitiveContains("1000") && text.localizedCaseInsensitiveContains("付费") { return "获得1000位付费用户" }
                if text.localizedCaseInsensitiveContains("100") && text.localizedCaseInsensitiveContains("付费") { return "获得100位付费用户" }
                if text.localizedCaseInsensitiveContains("1000") { return "获得1000位真实用户" }
                if text.localizedCaseInsensitiveContains("100") { return "获得100位真实用户" }
                return "获得目标用户数"
            },
            clearEnough: { $0.range(of: #"\d+\s*(个)?\s*(付费)?用户"#, options: .regularExpression) != nil }
        ),
        .init(
            patterns: ["做app", "完成app", "app上线", "mvp上线", "完成mvp", "产品上线", "小程序上线", "app上架"],
            signalType: "产品目标",
            exclusiveCaseLibrary: "上线案例库",
            category: "产品",
            targetResolver: { text in
                if text.localizedCaseInsensitiveContains("mvp") { return "完成MVP上线" }
                if text.localizedCaseInsensitiveContains("小程序") { return "完成小程序上线" }
                if text.localizedCaseInsensitiveContains("做app") || text.localizedCaseInsensitiveContains("完成app") { return "完成App上线" }
                if text.localizedCaseInsensitiveContains("app") { return "完成App上架" }
                return "完成产品上线"
            },
            clearEnough: { _ in true }
        ),
        .init(
            patterns: ["月结余3000", "月结余5000", "每月结余3000", "家庭月结余5000", "还清网贷", "信用卡不逾期",
                       "净利润10万", "流水100万", "投资年化10%", "房租收入覆盖生活费"],
            signalType: "财富目标",
            exclusiveCaseLibrary: "财富案例库",
            category: "财富",
            targetResolver: { text in
                if text.localizedCaseInsensitiveContains("家庭") && text.localizedCaseInsensitiveContains("结余") { return "家庭每月结余5000元" }
                if text.localizedCaseInsensitiveContains("结余") && text.localizedCaseInsensitiveContains("3000") { return "月结余3000元" }
                if text.localizedCaseInsensitiveContains("网贷") { return "还清网贷" }
                if text.localizedCaseInsensitiveContains("信用卡") { return "信用卡按时还款" }
                if text.localizedCaseInsensitiveContains("净利润") { return "净利润10万元" }
                if text.localizedCaseInsensitiveContains("流水") { return "流水100万元" }
                if text.localizedCaseInsensitiveContains("年化") { return "投资年化收益10%" }
                if text.localizedCaseInsensitiveContains("房租") { return "房租收入覆盖生活费" }
                return "财富目标达成"
            },
            clearEnough: { _ in true }
        ),
        .init(
            patterns: ["ai准确率", "结果澄清ai", "验证目标ai", "障碍识别ai", "时间资源ai", "蓝图生成ai",
                       "复盘模块", "蓝图规划模块", "注册流程", "新手引导", "rmp内测10人",
                       "支付流程", "复购用户"],
            signalType: "产品目标",
            exclusiveCaseLibrary: "产品模块案例库",
            category: "产品",
            targetResolver: { text in
                let lower = text.lowercased()
                if lower.contains("准确率") { return "AI准确率达到目标值" }
                if lower.contains("结果澄清") { return "结果澄清AI完成" }
                if lower.contains("验证目标") { return "验证目标AI完成" }
                if lower.contains("障碍识别") { return "障碍识别AI完成" }
                if lower.contains("时间资源") { return "时间资源AI完成" }
                if lower.contains("蓝图生成") { return "蓝图生成AI完成" }
                if lower.contains("复盘模块") { return "复盘模块完成" }
                if lower.contains("蓝图规划模块") { return "蓝图规划模块完成" }
                if lower.contains("注册流程") { return "注册流程完成" }
                if lower.contains("支付流程") { return "支付流程闭环" }
                if lower.contains("复购用户") { return "获得复购用户" }
                if lower.contains("新手引导") { return "新手引导完成" }
                if lower.contains("内测") { return "RMP完成10人内测" }
                return "产品模块完成"
            },
            clearEnough: { _ in true }
        ),
        .init(
            patterns: ["登录功能", "打卡功能", "锁机功能", "金币奖励系统", "api接口", "数据库设计"],
            signalType: "产品目标",
            exclusiveCaseLibrary: "产品功能案例库",
            category: "产品",
            targetResolver: { text in
                let lower = text.lowercased()
                if lower.contains("登录") { return "登录功能完成" }
                if lower.contains("打卡") { return "打卡功能完成" }
                if lower.contains("锁机") { return "锁机功能完成" }
                if lower.contains("金币") { return "金币奖励系统完成" }
                if lower.contains("api") { return "API接口完成" }
                if lower.contains("数据库") { return "数据库设计完成" }
                return "产品功能完成"
            },
            clearEnough: { _ in true }
        ),
        .init(
            patterns: ["涨粉1000", "写30篇文章", "30篇文章", "短视频10万播放", "小红书1000粉", "抖音10万播放", "b站1万播放", "公众号阅读量1万",
                       "100条有效评论", "私信咨询10人", "带货收入1000元", "广告合作一次",
                       "出版一本书", "电子书", "10个爆款选题", "发布10篇内容", "文章阅读1万"],
            signalType: "内容目标",
            exclusiveCaseLibrary: "内容创作案例库",
            category: "内容创作",
            targetResolver: { text in
                let lower = text.lowercased()
                if lower.contains("涨粉1000") { return "涨粉1000" }
                if lower.contains("30篇文章") { return "写30篇文章" }
                if lower.contains("短视频") && lower.contains("10万播放") { return "短视频10万播放" }
                if lower.contains("小红书") { return "小红书1000粉" }
                if lower.contains("抖音") { return "抖音10万播放" }
                if lower.contains("b站") { return "B站1万播放" }
                if lower.contains("公众号") { return "公众号阅读量1万" }
                if lower.contains("有效评论") { return "100条有效评论" }
                if lower.contains("私信咨询") { return "10人私信咨询" }
                if lower.contains("带货") { return "带货收入1000元" }
                if lower.contains("广告合作") { return "广告合作一次" }
                if lower.contains("出版") { return "出版一本书" }
                if lower.contains("电子书") { return "电子书完成" }
                if lower.contains("爆款选题") { return "10个爆款选题" }
                if lower.contains("文章阅读") { return "文章阅读1万" }
                if lower.contains("10篇") { return "发布10篇内容" }
                return "内容创作目标达成"
            },
            clearEnough: { _ in true }
        ),
        .init(
            patterns: ["睡前不刷手机", "短剧时间", "恢复行动力", "情绪急救卡", "不再自责",
                       "害怕失败", "胡思乱想", "崩溃次数减少", "焦虑次数减少"],
            signalType: "情绪目标",
            exclusiveCaseLibrary: "情绪案例库",
            category: "情绪",
            targetResolver: { text in
                let lower = text.lowercased()
                if lower.contains("刷手机") { return "睡前不刷手机" }
                if lower.contains("短剧") { return "短剧时间减少" }
                if lower.contains("行动力") { return "恢复行动力" }
                if lower.contains("情绪急救") { return "完成情绪急救卡" }
                if lower.contains("自责") { return "自责减少" }
                if lower.contains("害怕失败") { return "失败恐惧减少" }
                if lower.contains("胡思乱想") { return "睡前胡思乱想减少" }
                if lower.contains("崩溃") { return "崩溃次数减少50%" }
                if lower.contains("焦虑") { return "焦虑频率下降30%" }
                return "情绪状态改善"
            },
            clearEnough: { _ in true }
        ),
        .init(
            patterns: ["一年赚100万", "一年赚50万", "一年赚30万", "一年赚20万"],
            signalType: "财富目标",
            exclusiveCaseLibrary: "收入口径案例库",
            category: "财富",
            targetResolver: { _ in "个人收入100万" },
            clearEnough: { _ in false }
        ),
        .init(
            patterns: ["存款100万", "存100万", "存款50万", "存50万", "存款20万", "存20万", "存款10万", "存10万", "存款5万", "存5万", "存款1万", "存1万"],
            signalType: "财富目标",
            exclusiveCaseLibrary: "存款案例库",
            category: "财富",
            targetResolver: { text in
                let normalized = ResultClarificationClassifier.normalizeChineseNumerals(text).lowercased()
                if normalized.contains("100") && normalized.contains("万") { return "存款100万元" }
                if normalized.contains("50") && normalized.contains("万") { return "存款50万元" }
                if normalized.contains("20") && normalized.contains("万") { return "存款20万元" }
                if normalized.contains("10") && normalized.contains("万") { return "存款10万元" }
                if normalized.contains("5") && normalized.contains("万") { return "存款5万元" }
                return "存款1万元"
            },
            clearEnough: { $0.range(of: #"存(?:款)?\s*\d+\s*万"#, options: .regularExpression) != nil }
        ),
        .init(
            patterns: ["月入5000", "月入5千", "月入5000元"],
            signalType: "财富目标",
            exclusiveCaseLibrary: "收入案例库",
            category: "财富",
            targetResolver: { _ in "月收入5000元" },
            clearEnough: { _ in true }
        ),
        .init(
            patterns: ["月入10万", "月入3万", "月入1万", "月入一万", "月入5万", "月入过万", "年入100万", "年入30万", "年入50万", "年入20万", "年入10万"],
            signalType: "财富目标",
            exclusiveCaseLibrary: "收入案例库",
            category: "财富",
            targetResolver: { text in
                let isSideIncome = text.localizedCaseInsensitiveContains("副业")
                if text.localizedCaseInsensitiveContains("年入") {
                    if text.localizedCaseInsensitiveContains("100") { return "个人年收入100万元" }
                    if text.localizedCaseInsensitiveContains("50") { return "个人年收入50万元" }
                    if text.localizedCaseInsensitiveContains("30") { return "个人年收入30万元" }
                    if text.localizedCaseInsensitiveContains("20") { return "个人年收入20万元" }
                    return "个人年收入10万元"
                }
                if text.localizedCaseInsensitiveContains("10") {
                    return isSideIncome ? "副业月入10万元" : "月收入10万元"
                }
                if text.localizedCaseInsensitiveContains("5") {
                    return isSideIncome ? "副业月入5万元" : "月收入5万元"
                }
                if text.localizedCaseInsensitiveContains("3") {
                    return isSideIncome ? "副业月入3万元" : "月收入3万元"
                }
                return isSideIncome ? "副业月入1万元" : "月收入1万元"
            },
            clearEnough: { $0.range(of: #"(月|年)入\s*\d+\s*万"#, options: .regularExpression) != nil
                || $0.localizedCaseInsensitiveContains("月入过万") || $0.localizedCaseInsensitiveContains("月入一万") }
        ),
        .init(
            patterns: ["年薪100万", "年薪50万", "年薪30万", "年薪20万", "年薪10万"],
            signalType: "职业目标",
            exclusiveCaseLibrary: "职业薪资案例库",
            category: "职业",
            targetResolver: { text in
                if text.localizedCaseInsensitiveContains("100") { return "年薪100万元" }
                if text.localizedCaseInsensitiveContains("50") { return "年薪50万元" }
                if text.localizedCaseInsensitiveContains("30") { return "年薪30万元" }
                if text.localizedCaseInsensitiveContains("20") { return "年薪20万元" }
                return "年薪10万元"
            },
            clearEnough: { $0.range(of: #"年薪\s*\d+\s*万"#, options: .regularExpression) != nil }
        ),
        .init(
            patterns: ["资产100万", "资产净值100万", "资产50万"],
            signalType: "财富目标",
            exclusiveCaseLibrary: "资产案例库",
            category: "财富",
            targetResolver: { text in
                if text.localizedCaseInsensitiveContains("100") { return "资产净值100万元" }
                if text.localizedCaseInsensitiveContains("50") { return "资产净值50万元" }
                return "资产净值100万元"
            },
            clearEnough: { _ in true }
        ),
        .init(
            patterns: ["第一笔副业收入", "第一笔收入"],
            signalType: "财富目标",
            exclusiveCaseLibrary: "收入案例库",
            category: "财富",
            targetResolver: { text in
                if text.localizedCaseInsensitiveContains("副业") { return "第一笔副业收入" }
                return "获得第一笔收入"
            },
            clearEnough: { _ in true }
        ),
        .init(
            patterns: ["保研"],
            signalType: "考试名称",
            exclusiveCaseLibrary: "保研案例库",
            category: "考试",
            targetResolver: { _ in "保研成功" },
            clearEnough: { _ in true }
        ),
        .init(
            patterns: ["提高留存", "留存提升", "次日留存", "7日留存", "30日留存"],
            signalType: "产品目标",
            exclusiveCaseLibrary: "留存案例库",
            category: "产品",
            targetResolver: { text in
                if text.localizedCaseInsensitiveContains("30日") { return "30日留存达到目标值" }
                if text.localizedCaseInsensitiveContains("次日") { return "次日留存达到目标值" }
                return "7日留存达到目标值"
            },
            clearEnough: { $0.localizedCaseInsensitiveContains("留存") && $0.range(of: #"\d+"#, options: .regularExpression) != nil }
        ),
        .init(
            patterns: ["上架", "app上架", "产品上架"],
            signalType: "产品目标",
            exclusiveCaseLibrary: "上线案例库",
            category: "产品",
            targetResolver: { _ in "完成App上架" },
            clearEnough: { _ in true }
        ),
        .init(
            patterns: ["减到60kg", "减到55kg", "减到50kg", "减重10kg", "减重5kg", "减重10公斤", "减重5公斤", "减重10斤", "减重5斤", "体脂降5%", "体脂降到15%", "体脂率15%", "腰围少10厘米", "腰围少10cm"],
            signalType: "健康目标",
            exclusiveCaseLibrary: "减肥案例库",
            category: "减肥",
            targetResolver: { text in
                if text.localizedCaseInsensitiveContains("60") { return "体重达到60公斤" }
                if text.localizedCaseInsensitiveContains("55") { return "体重达到55公斤" }
                if text.localizedCaseInsensitiveContains("50") { return "体重达到50公斤" }
                if text.localizedCaseInsensitiveContains("10公斤") || text.localizedCaseInsensitiveContains("10kg") { return "减重10公斤" }
                if text.localizedCaseInsensitiveContains("5公斤") || text.localizedCaseInsensitiveContains("5kg") { return "减重5公斤" }
                if text.localizedCaseInsensitiveContains("10斤") { return "减重10斤" }
                if text.localizedCaseInsensitiveContains("5斤") { return "减重5斤" }
                if text.localizedCaseInsensitiveContains("腰围") { return "腰围减少10厘米" }
                if text.localizedCaseInsensitiveContains("体脂降5") { return "体脂下降5%" }
                if text.localizedCaseInsensitiveContains("15%") { return "体脂率下降到15%" }
                return "达到目标体重"
            },
            clearEnough: { $0.range(of: #"(减到|减重|体脂|腰围).*\d"#, options: .regularExpression) != nil }
        ),
        .init(
            patterns: ["睡够7小时", "睡7小时", "早上7点起", "7点起床", "每周运动3次", "精力评分7分"],
            signalType: "健康目标",
            exclusiveCaseLibrary: "健康指标案例库",
            category: "健康",
            targetResolver: { text in
                if text.localizedCaseInsensitiveContains("睡") { return "睡够7小时" }
                if text.localizedCaseInsensitiveContains("起") { return "早上7点起床" }
                if text.localizedCaseInsensitiveContains("运动") { return "每周运动3次" }
                if text.localizedCaseInsensitiveContains("精力") { return "精力评分达到7分" }
                return "健康指标达成"
            },
            clearEnough: { _ in true }
        ),
        .init(
            patterns: ["血脂正常", "血糖正常", "血压正常"],
            signalType: "健康目标",
            exclusiveCaseLibrary: "健康指标案例库",
            category: "健康",
            targetResolver: { text in
                if text.localizedCaseInsensitiveContains("血脂") { return "血脂指标正常" }
                if text.localizedCaseInsensitiveContains("血糖") { return "血糖指标正常" }
                return "血压指标正常"
            },
            clearEnough: { _ in true }
        ),
        .init(
            patterns: ["普通话二甲", "计算机二级", "cpa", "pmp", "法考", "gre", "gmat", "考研", "国考", "省考", "事业编", "选调生", "考公"],
            signalType: "考试名称",
            exclusiveCaseLibrary: "考试案例库",
            category: "考试",
            targetResolver: { text in
                if text.localizedCaseInsensitiveContains("国考") && text.localizedCaseInsensitiveContains("进面") { return "国考进面" }
                if text.localizedCaseInsensitiveContains("省考") && text.localizedCaseInsensitiveContains("进面") { return "省考进面" }
                if text.localizedCaseInsensitiveContains("国考") { return "国考成功录取" }
                if text.localizedCaseInsensitiveContains("省考") { return "省考成功录取" }
                if text.localizedCaseInsensitiveContains("事业编") { return "事业编成功录取" }
                if text.localizedCaseInsensitiveContains("选调") { return "选调生录取" }
                if text.localizedCaseInsensitiveContains("考公") || text.localizedCaseInsensitiveContains("公务员") { return "公务员考试录取" }
                if text.localizedCaseInsensitiveContains("考研") { return "考研成功录取" }
                if text.localizedCaseInsensitiveContains("cpa") { return "CPA通过专业阶段" }
                if text.localizedCaseInsensitiveContains("普通话二甲") { return "普通话二甲通过" }
                if text.localizedCaseInsensitiveContains("计算机二级") { return "计算机二级通过" }
                if text.localizedCaseInsensitiveContains("pmp") { return "PMP通过" }
                if text.localizedCaseInsensitiveContains("法考") { return "法考通过" }
                if text.localizedCaseInsensitiveContains("gre") { return "GRE达到目标分数" }
                if text.localizedCaseInsensitiveContains("gmat") { return "GMAT达到目标分数" }
                return "通过目标考试"
            },
            clearEnough: { text in
                let normalized = text.lowercased()
                if normalized.contains("一年赚") { return false }
                if normalized.contains("赚100万") && !normalized.contains("营业额") && !normalized.contains("利润") {
                    return false
                }
                return normalized.contains("国考") ||
                normalized.contains("省考") ||
                normalized.contains("事业编") ||
                normalized.contains("选调") ||
                normalized.contains("上岸") ||
                (normalized.contains("考研") && normalized.contains("上岸")) ||
                (normalized.contains("考公") && normalized.contains("上岸")) ||
                normalized.contains("cpa") ||
                normalized.contains("普通话二甲") ||
                normalized.contains("计算机二级") ||
                normalized.contains("pmp") ||
                normalized.contains("法考") ||
                normalized.contains("教资") ||
                normalized.contains("教师资格证")
            }
        ),
        .init(
            patterns: ["考编教师", "教师编"],
            signalType: "考试名称",
            exclusiveCaseLibrary: "教师编案例库",
            category: "考试",
            targetResolver: { _ in "教师编成功录取" },
            clearEnough: { _ in true }
        ),
    ]

    static func detect(userInput: String) -> Detection? {
        let original = userInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !original.isEmpty else { return nil }
        let matchText = affirmativeTargetText(from: original)
        let normalized = matchText.lowercased()

        if let cityDetection = detectCityCivilService(in: matchText, normalized: normalized) {
            return cityDetection
        }
        if let schoolDetection = detectSchoolTarget(in: matchText, normalized: normalized) {
            return schoolDetection
        }

        var best: (rule: SignalRule, pattern: String)?
        for rule in signalRules {
            for pattern in rule.patterns.sorted(by: { $0.count > $1.count }) {
                if normalized.contains(pattern.lowercased()) {
                    if let current = best {
                        if pattern.count > current.pattern.count { best = (rule, pattern) }
                    } else {
                        best = (rule, pattern)
                    }
                }
            }
        }

        if let hit = best {
            let target = hit.rule.targetResolver(matchText)
            return Detection(
                originalInput: original,
                matchedSignal: hit.pattern,
                signalType: hit.rule.signalType,
                exclusiveCaseLibrary: hit.rule.exclusiveCaseLibrary,
                category: hit.rule.category,
                matchedTarget: target,
                isSpecificGoal: true,
                isClearEnough: hit.rule.clearEnough(original)
            )
        }

        if hasSuperPrioritySignal(in: matchText, normalized: normalized) {
            let category = inferCategory(from: normalized)
            guard !category.isEmpty else { return nil }
            let canonical = ResultClarificationCaseLibrary.canonicalTarget(for: matchText, category: category)
            let target = canonical.isEmpty ? matchText : canonical
            return Detection(
                originalInput: original,
                matchedSignal: "超级优先级信号",
                signalType: "复合信号",
                exclusiveCaseLibrary: "具体目标案例库",
                category: category,
                matchedTarget: target,
                isSpecificGoal: true,
                isClearEnough: ResultClarificationClassifier.isConcreteResult(target)
            )
        }

        return nil
    }

    static func buildRuntimeAddon(for detection: Detection) -> String {
        var lines = [
            "【具体目标优先识别引擎 · 本轮铁律】",
            "SPECIFIC_GOAL = TRUE",
            "命中信号：\(detection.signalType)「\(detection.matchedSignal)」",
            "专属案例库：\(detection.exclusiveCaseLibrary)",
            "禁止：一级分类、抽象表达库、人生方向、领域歧义树、通用案例库",
            "matchedTarget：\(detection.matchedTarget)",
            "currentCategory：\(detection.category)",
            "matchLevel：具体目标库",
        ]
        if detection.isClearEnough {
            lines += [
                "目标清晰度 ≥ 90",
                "isSpecificEnough = true",
                "currentStage = confirm",
                "canProceed = true",
                "canProceedToValidation = true",
                "finalResult = \(detection.matchedTarget)",
                "禁止继续分类、禁止继续推荐、禁止继续提问",
            ]
        } else {
            lines += [
                "只在「\(detection.exclusiveCaseLibrary)」内继续细化，禁止跨领域选项",
                "currentStage = clarify",
                "canProceed = false",
            ]
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - Helpers

    private static func affirmativeTargetText(from original: String) -> String {
        let trimmed = original.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let range = trimmed.range(of: "不是") else { return trimmed }
        let head = String(trimmed[..<range.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
        return head.count >= 2 ? head : trimmed
    }

    private static func detectCityCivilService(in original: String, normalized: String) -> Detection? {
        guard normalized.contains("公务员") || normalized.contains("考公") else { return nil }
        guard let city = cityNames.first(where: { normalized.contains($0.lowercased()) }) else { return nil }
        let target = "\(city)公务员录取"
        return Detection(
            originalInput: original,
            matchedSignal: "\(city)公务员",
            signalType: "城市名称",
            exclusiveCaseLibrary: "\(city)公务员案例库",
            category: "考试",
            matchedTarget: target,
            isSpecificGoal: true,
            isClearEnough: true
        )
    }

    private static func detectSchoolTarget(in original: String, normalized: String) -> Detection? {
        guard normalized.contains("考研") || normalized.contains("录取") || normalized.contains("上岸") else { return nil }
        guard let school = schoolNames.first(where: { normalized.contains($0.lowercased()) }) else { return nil }
        let target = "考研\(school)录取"
        return Detection(
            originalInput: original,
            matchedSignal: school,
            signalType: "学校名称",
            exclusiveCaseLibrary: "\(school)升学案例库",
            category: "考试",
            matchedTarget: target,
            isSpecificGoal: true,
            isClearEnough: normalized.contains("录取") || normalized.contains("上岸")
        )
    }

    private static func hasSuperPrioritySignal(in original: String, normalized: String) -> Bool {
        let hasCity = cityNames.contains { normalized.contains($0.lowercased()) }
        let hasSchool = schoolNames.contains { normalized.contains($0.lowercased()) }
        let examWords = ["四级", "六级", "雅思", "托福", "考研", "考公", "国考", "省考", "cpa", "pmp", "法考", "教资", "公务员", "事业编", "选调", "普通话", "计算机二级"]
        let awardWords = ["国奖", "奖学金", "挑战杯", "蓝桥杯", "竞赛", "奖项", "优秀毕业生", "优秀学生"]
        let productWords = ["付费用户", "个用户", "mvp", "上线", "留存", "订阅"]
        let wealthWords = ["存款", "月入", "年入", "万", "首付", "副业", "被动收入", "还清债务", "结余", "网贷", "信用卡", "净利润", "流水", "年化"]
        let healthWords = ["减肥", "减重", "体脂", "腰围", "体重", "睡眠", "运动", "体检", "精力", "熬夜", "早起"]
        let relationshipWords = ["恋爱", "女朋友", "男朋友", "结婚", "脱单", "对象", "伴侣"]
        let careerWords = ["offer", "面试", "涨薪", "跳槽", "转行", "大厂", "主管", "转正", "一面", "二面", "加班", "校招", "社招"]
        let contentWords = ["粉丝", "播放", "自媒体", "短视频", "公众号", "更新"]
        let productModuleWords = ["澄清ai", "验证目标ai", "障碍识别", "时间资源ai", "蓝图生成", "复盘模块", "蓝图规划模块"]
        let skillWords = ["figma", "flutter", "网页", "海报", "excel", "ppt", "剪辑", "摄影", "cursor", "codex"]
        return hasCity || hasSchool
            || examWords.contains { normalized.contains($0) }
            || awardWords.contains { normalized.contains($0) }
            || productWords.contains { normalized.contains($0) }
            || wealthWords.contains { normalized.contains($0) }
            || healthWords.contains { normalized.contains($0) }
            || relationshipWords.contains { normalized.contains($0) }
            || careerWords.contains { normalized.contains($0) }
            || contentWords.contains { normalized.contains($0) }
            || productModuleWords.contains { normalized.contains($0) }
            || skillWords.contains { normalized.contains($0) }
            || normalized.contains("小红书") || normalized.contains("抖音") || normalized.contains("b站")
            || normalized.contains("焦虑") || normalized.contains("崩溃") || normalized.contains("自责")
    }

    private static func inferCategory(from normalized: String) -> String {
        let text = ResultClarificationClassifier.normalizeChineseNumerals(normalized).lowercased()
        if text.contains("播放") || text.contains("粉丝") || text.contains("自媒体") || text.contains("短视频")
            || text.contains("公众号") || text.contains("文章") && text.contains("写") || text.contains("内容收入") {
            return "内容创作"
        }
        if text.contains("留存") || text.contains("上架") || text.contains("会员") || text.contains("mvp")
            || text.contains("上线") || text.contains("付费用户") || text.contains("订阅")
            || text.contains("准确率") || text.contains("拉跨") || text.contains("闭环") {
            return "产品"
        }
        if text.contains("业务") || text.contains("交付") || text.contains("开店") || text.contains("转介绍")
            || text.contains("私域") || text.contains("第一桶金") {
            return "事业"
        }
        if text.contains("升职") || text.contains("转正") || text.contains("大厂") || text.contains("主管")
            || text.contains("进面") || text.contains("offer") || text.contains("面试")
            || text.contains("跳槽") || text.contains("转行") || text.contains("涨薪") {
            return "职业"
        }
        if text.contains("早睡") || text.contains("早起") || text.contains("睡够") || text.contains("运动")
            || text.contains("体检") || text.contains("精力") || text.contains("熬夜") {
            return "健康"
        }
        if text.contains("学ai") || text.contains("编程") || text.contains("接单") {
            return "技能"
        }
        if text.contains("书") || text.contains("读书") || text.contains("课程") {
            return "学习"
        }
        if text.contains("减肥") || text.contains("减重") || text.contains("kg") || text.contains("体脂") || text.contains("腰围") {
            return "减肥"
        }
        if text.contains("恋爱") || text.contains("女朋友") || text.contains("男朋友") || text.contains("对象")
            || text.contains("脱单") || text.contains("结婚") || text.contains("孤独") {
            return "恋爱"
        }
        if text.contains("粉丝") || text.contains("自媒体") || text.contains("短视频") || text.contains("公众号") {
            return "内容创作"
        }
        if text.contains("客户") || text.contains("创业") || text.contains("商业") {
            return "事业"
        }
        if text.contains("国奖") || text.contains("奖学金") || text.contains("奖项") || text.contains("拿奖") {
            return "荣誉奖项"
        }
        if text.contains("存款") || text.contains("月入") || text.contains("年入") || text.contains("首付")
            || text.contains("被动收入") || text.contains("债务") || text.contains("买房") || text.contains("买车")
            || text.contains("副业") || text.contains("赚钱") {
            return "财富"
        }
        if text.contains("万") {
            if text.contains("播放") || text.contains("粉丝") { return "内容创作" }
            if text.contains("业务") { return "事业" }
            return "财富"
        }
        if text.contains("四级") || text.contains("六级") || text.contains("雅思") || text.contains("托福")
            || text.contains("考研") || text.contains("考公") || text.contains("拿证") || text.contains("过线")
            || text.contains("考上") || text.contains("上岸") || text.contains("录取") || text.contains("成绩") {
            return "考试"
        }
        return ""
    }

    private static func firstNumber(in text: String, after markers: [String]) -> String? {
        let lower = text.lowercased()
        guard markers.contains(where: { lower.contains($0.lowercased()) }) else { return nil }
        guard let match = text.range(of: #"\d{2,3}"#, options: .regularExpression) else { return nil }
        return String(text[match])
    }
}
