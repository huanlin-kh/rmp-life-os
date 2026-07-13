import Foundation

let promptPath = "mylifeos/mylifeos/Models/ResultClarificationV4Prompt.swift"
let refinementPath = "mylifeos/mylifeos/Models/ResultClarificationRefinement.swift"
let classifierPath = "mylifeos/mylifeos/Models/ResultClarificationClassifier.swift"
let chatPath = "mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift"

let prompt = try String(contentsOfFile: promptPath, encoding: .utf8)
let refinement = try String(contentsOfFile: refinementPath, encoding: .utf8)
let classifier = try String(contentsOfFile: classifierPath, encoding: .utf8)
let chat = try String(contentsOfFile: chatPath, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let promptRequiredSnippets = [
    "RMP 结果澄清AI V5",
    "具体目标\n    >\n    半具体目标\n    >\n    抽象表达",
    "每轮开始先判断：\n    当前输入\n    是不是新目标",
    "立即判定：\n    NEW_GOAL",
    "优先判断：\n    是否已经是具体目标",
    "禁止进入抽象表达库。",
    "专有名词白名单",
    "国奖\n    国家奖学金\n    奖学金",
    "禁止归类：\n    人生方向",
    "用户选择：\n    A\n\n    以后：",
    "禁止分类循环",
    "每一轮必须：\n    比上一轮更具体",
    "AI自检（每轮必做）",
    "我想拿国奖",
    "A 获得国家奖学金",
    "我要考公上岸",
    "A 国考录取",
    "我想有一段爱情",
]

for snippet in promptRequiredSnippets where !prompt.contains(snippet) {
    fail("missing V5 prompt snippet: \(snippet)")
}

let forbiddenPromptSnippets = [
    "用户第一句话通常不是目标",
    "你是目标裁判",
]

for snippet in forbiddenPromptSnippets where prompt.contains(snippet) {
    fail("stale V4 prompt rule remains: \(snippet)")
}

let classifierRequiredSnippets = [
    "\"国奖\"",
    "\"国家奖学金\"",
    "\"奖学金\"",
    "\"考编\"",
    "\"CPA\"",
    "\"教资\"",
    "\"法考\"",
    "\"爱情\"",
]

for snippet in classifierRequiredSnippets where !classifier.contains(snippet) {
    fail("missing classifier priority keyword: \(snippet)")
}

let refinementRequiredSnippets = [
    "具体目标 > 半具体目标 > 抽象表达",
    "国奖、考公、考研、雅思、收入、存款、减肥、产品",
    "错误进入人生方向领域",
]

for snippet in refinementRequiredSnippets where !refinement.contains(snippet) {
    fail("missing refinement state-machine guard: \(snippet)")
}

let chatRequiredSnippets = [
    "\"国奖\"",
    "\"国家奖学金\"",
    "\"奖学金\"",
    "\"考编\"",
    "\"CPA\"",
    "\"教资\"",
    "\"法考\"",
    "\"产品\"",
]

for snippet in chatRequiredSnippets where !chat.contains(snippet) {
    fail("missing new-goal reset keyword in chat: \(snippet)")
}

print("PASS result clarification V5 state machine prompt checks")
