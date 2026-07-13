import Foundation

let classifierPath = "mylifeos/mylifeos/Models/ResultClarificationClassifier.swift"
let promptPath = "mylifeos/mylifeos/Models/ResultClarificationV4Prompt.swift"

let classifier = try String(contentsOfFile: classifierPath, encoding: .utf8)
let prompt = try String(contentsOfFile: promptPath, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let requiredClassifierSnippets = [
    "SpecificGoalWhitelist",
    "specificGoalWhitelistMatch",
    "白名单命中 > 具体目标识别 > 一级分类 > 抽象表达库",
    "\"国奖\": \"考试\"",
    "\"考公\": \"考试\"",
    "\"雅思\": \"考试\"",
    "\"CPA\": \"考试\"",
    "\"存款\": \"财富\"",
    "\"付费用户\": \"产品\"",
    "\"减重\": \"减肥\"",
]

for snippet in requiredClassifierSnippets where !classifier.contains(snippet) {
    fail("missing classifier whitelist behavior: \(snippet)")
}

let concreteExamples = [
    "国奖",
    "考公",
    "雅思",
    "CPA",
    "存款10万",
    "100个付费用户",
    "减重10公斤",
]

for example in concreteExamples {
    guard classifier.contains(example) || prompt.contains(example) else {
        fail("missing concrete whitelist example: \(example)")
    }
}

let requiredPromptSnippets = [
    "STEP2 具体目标识别层",
    "具体目标识别库",
    "白名单命中\n    >\n    具体目标识别\n    >\n    一级分类\n    >\n    抽象表达库",
    "存款10万",
    "100个付费用户",
    "减重10公斤",
]

for snippet in requiredPromptSnippets where !prompt.contains(snippet) {
    fail("missing prompt whitelist rule: \(snippet)")
}

print("PASS result clarification specific-goal whitelist checks")
