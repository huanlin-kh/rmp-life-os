//
//  ResultClarificationStrongResultLibrary.swift
//  mylifeos
//
//  21 域强结果候选白名单（禁止愿景/手段/弱结果进入候选与收敛）。
//

import Foundation

enum ResultClarificationStrongResultLibrary {

    private static let forbiddenExact: Set<String> = [
        "创业", "考研", "做自媒体", "健身", "成功", "改变命运", "提升能力", "改善状态",
        "找到赚钱方向", "获得收入", "达到目标体重", "赚钱方向", "找到方向",
        "做副业", "学英语", "考证", "读书", "学编程", "内容定位", "稳定更新",
    ]

    private static let weakDenyFragments: [String] = []

    static let candidatesByDomain: [ResultDomain: [ResultCandidate]] = buildCandidates()

    static func candidates(for domain: ResultDomain) -> [ResultCandidate] {
        candidatesByDomain[domain] ?? []
    }

    static func candidate(id: ResultCandidateID, in domain: ResultDomain) -> ResultCandidate? {
        candidates(for: domain).first { $0.id == id }
    }

    static func containsCandidateText(_ text: String) -> Bool {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return candidatesByDomain.values.flatMap(\.self).contains { $0.text == normalized }
    }

    static func isStrongResult(_ text: String, domain: ResultDomain) -> Bool {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return false }
        if forbiddenExact.contains(normalized) { return false }
        return candidates(for: domain).contains { $0.text == normalized }
    }

    static func gap(for weakText: String, domain: ResultDomain) -> ClarificationGap? {
        let pool = candidates(for: domain)
        guard pool.count >= 2 else { return nil }
        return ClarificationGap(
            weakText: weakText,
            question: "「\(weakText)」还不够具体。你更希望获得哪种可验证结果？",
            candidates: Array(pool.prefix(4))
        )
    }

    // MARK: - Build

    private static func buildCandidates() -> [ResultDomain: [ResultCandidate]] {
        let table: [ResultDomain: [(String, ResultCompletionKind)]] = [
            .wealthIncome: [
                ("获得第一笔副业收入", .amount),
                ("月收入达到1万元", .amount),
                ("获得第一桶金", .amount),
                ("获得稳定现金流", .amount),
                ("还清负债", .amount),
            ],
            .startupCareer: [
                ("获得第一位付费用户", .count),
                ("获得第一笔收入", .amount),
                ("获得10位客户", .count),
                ("月营收达到1万元", .amount),
                ("产品上线发布", .milestone),
            ],
            .examCertification: [
                ("通过英语六级", .qualification),
                ("获得六级证书", .qualification),
                ("通过教师资格证考试", .qualification),
                ("考试成绩达到目标分", .qualification),
                ("通过目标考试", .qualification),
            ],
            .learningGrowth: [
                ("完成课程结业", .milestone),
                ("获得证书", .qualification),
                ("考试成绩提高20分", .qualification),
                ("完成作品集", .milestone),
                ("掌握一项可变现技能", .status),
            ],
            .jobHunting: [
                ("获得Offer", .status),
                ("进入理想公司", .status),
                ("找到满意工作", .status),
                ("薪资提高20%", .amount),
                ("获得面试机会", .status),
            ],
            .healthManagement: [
                ("减重10斤", .amount),
                ("增肌3公斤", .amount),
                ("体脂率下降5%", .amount),
                ("睡眠达到7小时", .status),
                ("腰围减少5厘米", .amount),
            ],
            .appearance: [
                ("改善皮肤至无需治疗的稳定状态", .status),
                ("减脂塑形", .status),
                ("改善皮肤", .status),
                ("完成穿搭改造", .status),
                ("改善体态", .status),
            ],
            .dating: [
                ("脱单", .relationship),
                ("找到伴侣", .relationship),
                ("建立稳定关系", .relationship),
                ("获得第一次约会", .relationship),
                ("确认恋爱关系", .relationship),
            ],
            .marriageFamily: [
                ("建立和睦家庭关系", .relationship),
                ("减少家庭冲突", .relationship),
                ("改善亲子关系", .relationship),
                ("完成家庭沟通约定", .relationship),
                ("领取结婚证", .milestone),
            ],
            .social: [
                ("结识5位新朋友", .count),
                ("建立高质量人脉", .status),
                ("修复关系", .relationship),
                ("加入稳定圈子", .status),
                ("减少社交冲突", .status),
            ],
            .emotionPsychology: [
                ("焦虑频率下降", .status),
                ("减少内耗", .status),
                ("情绪稳定7天", .status),
                ("安全感稳定", .status),
                ("恢复日常作息", .status),
            ],
            .discipline: [
                ("连续早起14天", .count),
                ("任务完成率达到80%", .amount),
                ("连续打卡21天", .count),
                ("减少拖延", .status),
                ("连续专注7天", .count),
            ],
            .timeManagement: [
                ("时间利用率达到70%", .amount),
                ("日程履约率达到80%", .amount),
                ("减少时间浪费", .status),
                ("完成每周复盘", .milestone),
                ("每天空出2小时", .status),
            ],
            .contentCreation: [
                ("发布10个作品", .count),
                ("获得100粉丝", .count),
                ("获得第一笔内容收入", .amount),
                ("获得1条爆款内容", .milestone),
                ("获得1000次播放", .count),
            ],
            .selfMedia: [
                ("获得首批粉丝", .count),
                ("获得第一笔账号收入", .amount),
                ("账号粉丝达到1000", .count),
                ("获得10个付费订单", .count),
                ("获得1000次播放", .count),
            ],
            .hobby: [
                ("完成兴趣作品", .milestone),
                ("获得比赛成绩", .qualification),
                ("完成一次公开展示", .milestone),
                ("加入兴趣圈层", .status),
                ("完成作品发布", .milestone),
            ],
            .lifeDirection: [
                ("确定职业结果主线", .status),
                ("确定收入结果主线", .status),
                ("确定健康结果主线", .status),
                ("确定关系结果主线", .status),
                ("确定家庭结果主线", .status),
            ],
            .wealthFreedom: [
                ("月被动收入达到1万元", .amount),
                ("存款覆盖12个月开销", .amount),
                ("资产达到100万元", .amount),
                ("投资收益覆盖房租", .amount),
                ("现金流覆盖生活费", .amount),
            ],
            .spirituality: [
                ("获得内心平静", .status),
                ("完成冥想30天", .count),
                ("情绪反应减少", .status),
                ("日常觉察更稳定", .status),
                ("睡前平静感稳定", .status),
            ],
            .livingEnvironment: [
                ("改善居住环境", .status),
                ("房间整洁达标", .status),
                ("搬到理想城市", .status),
                ("完成舒适空间布置", .milestone),
                ("完成搬家", .milestone),
            ],
            .dreamAchievement: [
                ("完成代表作品", .milestone),
                ("完成一次高难度挑战", .milestone),
                ("获得媒体报道", .status),
                ("获得同行认可", .status),
                ("完成作品发布", .milestone),
            ],
        ]

        var built: [ResultDomain: [ResultCandidate]] = [:]
        for (domain, rows) in table {
            let candidates = rows.enumerated().map { index, row in
                ResultCandidate(
                    id: ResultCandidateID(rawValue: "\(domain.rawValue).\(index + 1)"),
                    domain: domain,
                    text: row.0,
                    completionKind: row.1
                )
            }
            built[domain] = candidates
        }

        validateBuilt(built)
        return built
    }

    private static func validateBuilt(_ built: [ResultDomain: [ResultCandidate]]) {
        let allCandidates = built.values.flatMap(\.self)
        for domain in ResultDomain.allCases {
            let list = built[domain] ?? []
            precondition(list.count >= 4, "domain \(domain.rawValue) needs >= 4 candidates")
            for candidate in list {
                precondition(candidate.domain == domain, "domain mismatch \(candidate.text)")
                precondition(!forbiddenExact.contains(candidate.text), "forbidden exact: \(candidate.text)")
            }
        }
        for forbidden in forbiddenExact {
            precondition(
                !allCandidates.contains { $0.text == forbidden },
                "forbidden in corpus: \(forbidden)"
            )
        }
    }
}
