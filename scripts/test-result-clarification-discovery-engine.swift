import Foundation

let discoveryPath = "mylifeos/mylifeos/Models/ResultClarificationDiscoveryEngine.swift"
let promptPath = "mylifeos/mylifeos/Models/ResultClarificationV4Prompt.swift"

let discovery = try String(contentsOfFile: discoveryPath, encoding: .utf8)
let prompt = try String(contentsOfFile: promptPath, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

guard discovery.contains("ResultClarificationConstitution.constitutionPrompt") else {
    fail("discovery engine must delegate to constitution")
}

guard prompt.contains("ResultClarificationConstitution.constitutionPrompt") else {
    fail("rolePrompt must use constitution at top")
}

guard !prompt.contains("ResultClarificationDiscoveryEngine.discoveryEnginePrompt") else {
    fail("rolePrompt should not inject deprecated discoveryEnginePrompt directly")
}

print("PASS result clarification discovery engine delegates to constitution")
