import Foundation

let root = "mylifeos/mylifeos/Models"
let files = [
    "\(root)/TaskComplexityKnowledgeLibrary.swift",
    "\(root)/TaskComplexityContract.swift",
    "\(root)/TaskComplexityEngine.swift",
]

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let joined = try files.map { try String(contentsOfFile: $0, encoding: .utf8) }.joined(separator: "\n")

let forbiddenSnippets = [
    "OpenAI",
    "URLSession",
    "ConversationState",
    "UserDefaults",
    "AppStorage",
    "SwiftUI",
    "View",
    "Prompt",
    "LLM",
    "AVAudio",
]

for snippet in forbiddenSnippets where joined.contains(snippet) {
    fail("Task Complexity module violates architecture boundary with snippet: \(snippet)")
}

let requiredSnippets = [
    "taskComplexityRules",
    "validateTaskComplexityKnowledgeLibrary",
    "taskComplexityAllowedPatchFields",
    "validateTaskComplexityPatch",
    "enum TaskComplexityEngine",
    "classifyTaskComplexity(goalTitle:",
]

for snippet in requiredSnippets where !joined.contains(snippet) {
    fail("missing architecture-required snippet: \(snippet)")
}

print("PASS task complexity architecture")
