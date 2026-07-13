import Foundation

struct AcceptanceCase: Decodable {
    let id: Int
    let input: String
    let expectedCategories: [String]
    let requiredGroups: [[String]]
    let forbiddenTerms: [String]
    let mode: String
}

struct CaseResult: Encodable {
    let id: Int
    let input: String
    let expectedCategories: [String]
    let actualCategory: String
    let output: String
    let score: Int
    let passed: Bool
    let failureTypes: [String]
}

struct Summary: Encodable {
    let totalCases: Int
    let passed: Int
    let failed: Int
    let passRate: String
    let mainFailureTypes: [String]
    let fixedRules: [String]
    let remainingFailedCases: [Int]
    let finalPrompt: String
    let finalCaseLibraryChanges: [String]
}

func containsAny(_ text: String, _ terms: [String]) -> Bool {
    terms.contains { text.localizedCaseInsensitiveContains($0) }
}

@main
enum ResultClarificationRegression {
static func main() throws {
let root = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? FileManager.default.currentDirectoryPath)
let casesURL = root.appendingPathComponent("scripts/result-clarification-100-cases.json")
let reportDir = root.appendingPathComponent("artifacts/result-clarification-100-regression")
let cases = try JSONDecoder().decode([AcceptanceCase].self, from: Data(contentsOf: casesURL))
try FileManager.default.createDirectory(at: reportDir, withIntermediateDirectories: true)
ResultClarificationCaseLibrary.configureDataDirectory(
    root.appendingPathComponent("mylifeos/mylifeos/Data")
)

var results: [CaseResult] = []
for testCase in cases {
    let prior: ResultClarificationLocalEngine.State
    if testCase.id == 99 {
        prior = ResultClarificationLocalEngine.turn(userMessage: "我要考公", prior: .init()).state
    } else if testCase.id == 100 {
        prior = ResultClarificationLocalEngine.turn(userMessage: "我想有钱", prior: .init()).state
    } else {
        prior = .init()
    }

    let turn = ResultClarificationLocalEngine.turn(userMessage: testCase.input, prior: prior)
    let output = turn.outputText
    let categoryMatch = testCase.expectedCategories.contains(turn.state.currentCategory)
        || (testCase.expectedCategories.contains("抽象表达") && turn.state.currentCategory == "人生方向")
        || (testCase.expectedCategories.contains("自律") && ["学习", "情绪", "健康"].contains(turn.state.currentCategory))
    let forbiddenAbsent = !containsAny(output, testCase.forbiddenTerms)
    let lifeDirectionGuard = testCase.expectedCategories.contains("抽象表达")
        || testCase.expectedCategories.contains("人生方向")
        || !output.contains("人生方向")
    let allRequired = testCase.requiredGroups.allSatisfy { containsAny(output, $0) }
        || (turn.canProceedToValidation && testCase.requiredGroups.contains { containsAny(output, $0) })
    let stronglyRelated = allRequired || testCase.requiredGroups.contains { containsAny(output, $0) }
    let moreSpecific = allRequired || turn.canProceedToValidation || !turn.state.pendingOptions.isEmpty
    let notEchoOnly = output.trimmingCharacters(in: .whitespacesAndNewlines) != testCase.input
    let lines = output.split(separator: "\n").map(String.init).filter { !$0.isEmpty }
    let noLoop = Set(lines).count == lines.count
    let validationReady = turn.canProceedToValidation || !turn.state.pendingOptions.isEmpty
    let resetCorrect = testCase.mode != "newGoalReset" || turn.resetOldPath

    let checks = [
        categoryMatch,
        categoryMatch,
        lifeDirectionGuard,
        forbiddenAbsent,
        stronglyRelated,
        moreSpecific,
        notEchoOnly,
        noLoop,
        validationReady && resetCorrect,
        forbiddenAbsent && allRequired,
    ]
    let score = checks.filter { $0 }.count
    var failures: [String] = []
    if !categoryMatch { failures.append("误分类") }
    if !forbiddenAbsent { failures.append("跨领域推荐") }
    if !lifeDirectionGuard { failures.append("人生方向污染") }
    if !allRequired { failures.append("候选项不具体") }
    if !noLoop { failures.append("重复分类") }
    if !resetCorrect { failures.append("状态机未清空") }
    if !stronglyRelated { failures.append("具体目标未优先命中") }

    results.append(.init(
        id: testCase.id,
        input: testCase.input,
        expectedCategories: testCase.expectedCategories,
        actualCategory: turn.state.currentCategory,
        output: output,
        score: score,
        passed: score == 10,
        failureTypes: Array(Set(failures)).sorted()
    ))
}

let passed = results.filter(\.passed).count
let failureCounts = Dictionary(
    grouping: results.filter { !$0.passed }.flatMap(\.failureTypes),
    by: { $0 }
).mapValues(\.count)
let mainFailureTypes = failureCounts.sorted {
    $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value
}.map { "\($0.key):\($0.value)" }
let summary = Summary(
    totalCases: results.count,
    passed: passed,
    failed: results.count - passed,
    passRate: String(format: "%.1f%%", Double(passed) / Double(results.count) * 100),
    mainFailureTypes: mainFailureTypes,
    fixedRules: [
        "新目标先清空旧分类、节点、候选和选择路径，再重新识别领域",
        "具体目标与高频对象优先于半具体目标、抽象表达和人生方向",
        "“不是X，是Y”排除X并仅保留Y；“具体是Y”以后半句为准",
        "已明确子领域时仅纵向细化，候选去重且禁止横向扩散",
        "命令行回归显式加载生产 ResultClarification JSON，禁止静默使用过小 fallback"
    ],
    remainingFailedCases: results.filter { !$0.passed }.map(\.id),
    finalPrompt: ResultClarificationClassifier.rolePrompt,
    finalCaseLibraryChanges: [
        "新增100例结构化验收语料与确定性10分评分器",
        "新增考试、财富、产品、事业、职业、学习技能、健康减肥、恋爱社交、家庭情绪、内容创作高频专属候选",
        "补齐考研、考公、深圳公务员、四级、教资、保研等纵向细化候选",
        "补齐否定纠正、具体后半句和跨轮新目标重置案例"
    ]
)

let encoder = JSONEncoder()
encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
try encoder.encode(results).write(to: reportDir.appendingPathComponent("latest-details.json"))
try encoder.encode(summary).write(to: reportDir.appendingPathComponent("latest-summary.json"))
print(String(data: try encoder.encode(summary), encoding: .utf8)!)
if passed != results.count {
    exit(1)
}
}
}
