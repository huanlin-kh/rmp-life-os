import Foundation

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let cases: [(title: String, expectedStages: Int)] = [
    ("喝水", 2),
    ("写3条市场反馈", 3),
    ("开发App", 5),
]

for item in cases {
    let patch = TaskComplexityEngine.makePatch(
        input: TaskComplexityInput(goalTitle: item.title, actionTitle: item.title)
    )
    let validation = validateTaskComplexityPatch(patch)
    if !validation.ok {
        fail("integration patch should validate for \(item.title): \(validation.errors.joined(separator: "; "))")
    }
    if patch.expeditionSessionDraft.totalStages != item.expectedStages {
        fail("unexpected stage count for \(item.title): \(patch.expeditionSessionDraft.totalStages)")
    }
    if patch.expeditionSessionDraft.stages.count > 5 {
        fail("UI expedition stages must stay compact")
    }
    if patch.expeditionSessionDraft.stages.first?.status != .active {
        fail("first stage should start active for \(item.title)")
    }
    if patch.expeditionSessionDraft.stages.dropFirst().contains(where: { $0.status != .locked }) {
        fail("future stages should start locked for \(item.title)")
    }
}

print("PASS task complexity integration")
