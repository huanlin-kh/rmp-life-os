import Foundation

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let validation = validateTaskComplexityKnowledgeLibrary()
if !validation.ok {
    fail("knowledge library validation failed: \(validation.errors.joined(separator: "; "))")
}

let low = classifyTaskComplexity(goalTitle: "喝水")
if low.band != .low || low.complexityScore != 2 || low.recommendedStages != 2 {
    fail("low complexity classification mismatch: \(low)")
}

let medium = classifyTaskComplexity(goalTitle: "修改首页UI")
if medium.band != .medium || medium.complexityScore != 5 || medium.recommendedStages != 3 {
    fail("medium complexity classification mismatch: \(medium)")
}

let high = classifyTaskComplexity(goalTitle: "开发App")
if high.band != .high || high.complexityScore != 8 || high.recommendedStages != 5 {
    fail("high complexity classification mismatch: \(high)")
}

let mappingChecks: [(Double, Int)] = [
    (0, 2),
    (3, 2),
    (3.1, 3),
    (6, 3),
    (6.1, 5),
    (10, 5),
]

for (score, expectedStages) in mappingChecks {
    let actual = generateStages(complexityScore: score)
    if actual != expectedStages {
        fail("stage mapping mismatch for score \(score): expected \(expectedStages), got \(actual)")
    }
}

print("PASS task complexity knowledge library")
