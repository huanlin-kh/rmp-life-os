import Foundation

let fileManager = FileManager.default
let scriptURL = URL(fileURLWithPath: #filePath)
let root = scriptURL.deletingLastPathComponent().deletingLastPathComponent()
let temporaryDirectory = fileManager.temporaryDirectory
    .appendingPathComponent("result-clarification-global-rules-\(UUID().uuidString)")
let mainURL = temporaryDirectory.appendingPathComponent("main.swift")
let binaryURL = temporaryDirectory.appendingPathComponent("global-rules-tests")

try fileManager.createDirectory(at: temporaryDirectory, withIntermediateDirectories: true)
defer { try? fileManager.removeItem(at: temporaryDirectory) }

let main = #"""
import Foundation

func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
    guard condition() else {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

// 1. 活跃流程中「不知道」不得跳人生方向
var prior = ResultClarificationLocalEngine.turn(
    userMessage: "我想创业",
    initialWish: "我想创业",
    prior: .init()
).state
prior.currentNode = "创业"
prior.selectedPath = ["事业", "创业"]

let unknown = ResultClarificationLocalEngine.turn(
    userMessage: "不知道",
    initialWish: "我想创业",
    prior: prior
)
expect(unknown.state.currentCategory != "人生方向", "活跃流程中不知道不得跳人生方向")
expect(ResultClarificationFallback.isFallbackMenu(unknown.state.pendingOptions), "不知道应进入 A/B/C/D 兜底菜单")
expect(unknown.state.pendingOptions.contains("我想重新描述目标"), "兜底菜单须含 A 重新描述")

// 2. 自由职业路径不得出现英语考试候选
let freelanceState = ResultClarificationGlobalRules.DialogueState(
    currentDomain: "职业",
    currentNode: "自由职业",
    confirmedPath: ["职业", "自由职业"],
    initialWish: "我想做自由职业"
)
let badEnglish = ["英语口语", "英语阅读", "英语考试", "英语写作"]
let report = ResultClarificationGlobalRules.validateCandidates(badEnglish, state: freelanceState)
expect(!report.isClean, "自由职业路径出现英语考试候选应 FAIL")

// 3. 考公路径不得出现恋爱/健康候选
let examState = ResultClarificationGlobalRules.DialogueState(
    currentDomain: "考试",
    currentNode: "考公",
    confirmedPath: ["考试", "考公"],
    initialWish: "我要考公"
)
let badLove = ["建立恋爱关系", "脱单", "体检指标正常", "减肥10斤"]
let examReport = ResultClarificationGlobalRules.validateCandidates(badLove, state: examState)
expect(!examReport.isClean, "考公路径出现恋爱/健康候选应 FAIL")

// 4. CoreEngine 活跃流程中不知道不跳人生方向
var corePrior = ResultClarificationLocalEngine.turn(
    userMessage: "我想学英语",
    initialWish: "我想学英语",
    prior: .init()
).state
corePrior.currentNode = "学英语"
corePrior.selectedPath = ["学习", "学英语"]

let coreUnknown = ResultClarificationCoreEngine.turn(
    userMessage: "不清楚",
    initialWish: "我想学英语",
    priorLocal: corePrior
)
expect(coreUnknown.localState.currentCategory != "人生方向", "CoreEngine 活跃流程不清楚不得跳人生方向")

// 5. 兜底 B 使用领域树而非案例库
let fallbackB = ResultClarificationFallback.processChoice(
    letter: "B",
    draftGoal: "",
    initialWish: "我想创业",
    selectedPath: ["事业", "创业"],
    currentNode: "创业",
    domain: "事业",
    pendingOptions: ResultClarificationGlobalRules.fallbackMenuOptions
)
expect(fallbackB != nil, "兜底 B 应返回结果")
if let fb = fallbackB {
    expect(!fb.pendingOptions.isEmpty, "兜底 B 应给出同领域候选")
    expect(!ResultClarificationNextStepMap.isLifeDirectionInput(fb.pendingOptions.joined(separator: " ")), "兜底 B 不得跳人生方向")
}

print("PASS 活跃流程不知道不跳人生方向")
print("PASS 自由职业/考公污染检测")
print("PASS CoreEngine 兜底")
print("PASS 兜底 B 同领域方向")
"""#

try main.write(to: mainURL, atomically: true, encoding: .utf8)

let sourcePaths = [
    "mylifeos/mylifeos/Models/ResultClarificationCaseLibrary.swift",
    "mylifeos/mylifeos/Models/ResultClarificationClassifier.swift",
    "mylifeos/mylifeos/Models/ResultClarificationSpecificGoalEngine.swift",
    "mylifeos/mylifeos/Models/ResultClarificationClarifyTree.swift",
    "mylifeos/mylifeos/Models/ResultClarificationRefinement.swift",
    "mylifeos/mylifeos/Models/ResultClarificationLocalEngine.swift",
    "mylifeos/mylifeos/Models/ResultClarificationFallback.swift",
    "mylifeos/mylifeos/Models/ResultClarificationNextStepMap.swift",
    "mylifeos/mylifeos/Models/ResultClarificationConvergence.swift",
    "mylifeos/mylifeos/Models/ResultClarificationGlobalRules.swift",
    "mylifeos/mylifeos/Models/ResultClarificationDomainTree.swift",
    "mylifeos/mylifeos/Models/ResultClarificationGoalStructure.swift",
    "mylifeos/mylifeos/Models/ResultClarificationRuleEngine.swift",
    "mylifeos/mylifeos/Models/ResultClarificationStateMachine.swift",
    "mylifeos/mylifeos/Models/ResultClarificationCoreEngine.swift",
].map { root.appendingPathComponent($0).path }

func run(_ executable: String, _ arguments: [String]) throws -> Int32 {
    let process = Process()
    let output = Pipe()
    process.executableURL = URL(fileURLWithPath: executable)
    process.arguments = arguments
    process.standardOutput = output
    process.standardError = output
    try process.run()
    process.waitUntilExit()
    let data = output.fileHandleForReading.readDataToEndOfFile()
    if let text = String(data: data, encoding: .utf8), !text.isEmpty {
        print(text, terminator: "")
    }
    return process.terminationStatus
}

let compileStatus = try run(
    "/usr/bin/xcrun",
    ["swiftc"] + sourcePaths + [mainURL.path, "-o", binaryURL.path]
)
guard compileStatus == 0 else { exit(compileStatus) }

let testStatus = try run(binaryURL.path, [])
exit(testStatus)
