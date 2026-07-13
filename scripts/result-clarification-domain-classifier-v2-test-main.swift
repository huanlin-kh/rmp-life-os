import Foundation

@main
enum ResultClarificationDomainClassifierV2Tests {
    static func main() {
        let beauty = ResultClarificationDomainClassifierV2.classifyLocally("我想变美")
        precondition(beauty.primary == .appearance && beauty.confidence == .high)

        let money = ResultClarificationDomainClassifierV2.classifyLocally("我想赚钱")
        precondition(money.primary == .wealthIncome && money.confidence == .high)

        let family = ResultClarificationDomainClassifierV2.classifyLocally("家庭和睦")
        precondition(family.primary == .marriageFamily)

        let exam = ResultClarificationDomainClassifierV2.classifyLocally("考教师资格证")
        precondition(exam.primary == .examCertification)

        let unknown = ResultClarificationDomainClassifierV2.classifyLocally("我说不清楚想要什么")
        precondition(unknown.confidence == .low)
        precondition(!unknown.alternatives.isEmpty)

        let request = DomainAIClassificationRequest(
            text: unknown.normalizedText,
            revision: 7,
            allowedDomains: ResultDomain.allCases
        )
        precondition(request.revision == 7)

        let response = DomainAIClassificationResponse(
            domain: .lifeDirection,
            confidence: 0.61,
            reason: "表达指向人生选择",
            revision: 6
        )
        precondition(!response.matches(currentRevision: 7))

        print("PASS result clarification domain classifier v2")
    }
}
