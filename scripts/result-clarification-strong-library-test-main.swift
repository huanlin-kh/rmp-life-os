import Foundation

@main
enum ResultClarificationStrongLibraryTests {
    static func main() {
        for domain in ResultDomain.allCases {
            let list = ResultClarificationStrongResultLibrary.candidates(for: domain)
            precondition(list.count >= 4, domain.rawValue)
            precondition(list.allSatisfy { $0.domain == domain }, domain.rawValue)
        }

        let beauty = ResultClarificationStrongResultLibrary.candidates(for: .appearance)
        precondition(beauty.map(\.text).contains("改善皮肤至无需治疗的稳定状态"))
        precondition(beauty.allSatisfy { $0.domain == .appearance })
        precondition(!beauty.map(\.text).contains("获得副业收入"))

        let wealth = ResultClarificationStrongResultLibrary.candidates(for: .wealthIncome)
        precondition(wealth.map(\.text).contains("获得第一笔副业收入"))
        precondition(!wealth.map(\.text).contains("找到赚钱方向"))
        precondition(!wealth.map(\.text).contains("获得收入"))

        let health = ResultClarificationStrongResultLibrary.candidates(for: .healthManagement)
        precondition(health.map(\.text).contains("减重10斤"))
        precondition(!health.map(\.text).contains("达到目标体重"))

        for forbidden in ["创业", "考研", "做自媒体", "健身", "成功", "改变命运", "提升能力", "改善状态"] {
            precondition(!ResultClarificationStrongResultLibrary.containsCandidateText(forbidden))
        }

        print("PASS result clarification strong library")
    }
}
