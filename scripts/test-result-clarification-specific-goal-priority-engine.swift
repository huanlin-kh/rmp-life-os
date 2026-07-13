import Foundation

let enginePath = "mylifeos/mylifeos/Models/ResultClarificationSpecificGoalEngine.swift"
let promptPath = "mylifeos/mylifeos/Models/ResultClarificationV4Prompt.swift"

let engine = try String(contentsOfFile: enginePath, encoding: .utf8)
let prompt = try String(contentsOfFile: promptPath, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let requiredEngineSnippets = [
    "RMP 结果澄清AI核心规则（最高优先级）",
    "【具体目标识别】",
    "SPECIFIC_GOAL = TRUE",
    "超级优先级铁律",
    "数字、城市、学校、考试名称、证书名称、奖项名称",
    "四级案例库",
    "国奖案例库",
    "用户增长案例库",
    "深圳公务员案例库",
    "我要英语四级",
    "我要100个付费用户",
    "我要拿国奖",
    "我要考深圳公务员",
]

for snippet in requiredEngineSnippets where !engine.contains(snippet) {
    fail("missing engine snippet: \(snippet)")
}

guard engine.contains("# RMP 结果澄清AI核心规则（最高优先级）") else {
    fail("priority engine prompt missing core header")
}

guard prompt.contains("ResultClarificationSpecificGoalEngine.priorityEnginePrompt") else {
    fail("rolePrompt must prepend priorityEnginePrompt at the top")
}

guard prompt.contains("SPECIFIC_GOAL = FALSE 时生效") ||
      prompt.contains("SPECIFIC_GOAL = TRUE 时，以上【具体目标优先识别引擎】覆盖一切") else {
    fail("rolePrompt must declare engine overrides V5 rules")
}

let v5RequiredSnippets = [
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

for snippet in v5RequiredSnippets where !prompt.contains(snippet) {
    fail("missing V5 prompt snippet: \(snippet)")
}

print("PASS result clarification specific-goal priority engine checks")
