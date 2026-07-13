import Foundation

let repo = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func read(_ relativePath: String) -> String {
    let url = repo.appendingPathComponent(relativePath)
    guard let text = try? String(contentsOf: url, encoding: .utf8) else {
        fputs("FAIL: missing \(relativePath)\n", stderr)
        exit(1)
    }
    return text
}

func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

let generatedPage = read("mylifeos/mylifeos/Views/TerritoryPlanningBlueprintGeneratedPage.swift")
let blueprintLayout = read("mylifeos/mylifeos/Views/BlueprintPageLayout.swift")
let aiService = read("mylifeos/mylifeos/Models/BlueprintPlanAIService.swift")
let starterGuide = read("mylifeos/mylifeos/Views/StarterGuidePage.swift")

expect(
    generatedPage.contains("let onGenerateVisualBlueprint: (TerritoryPlanningBlueprintPreview, String?) async throws -> Void"),
    "visual route generation callback should be async throwing"
)
expect(
    generatedPage.contains("@State private var isGeneratingVisualBlueprint = false"),
    "generated page should show/guard AI generation progress"
)
expect(
    generatedPage.contains("Task { await generateVisualBlueprintFromAI() }"),
    "visual route button should start an async AI generation task"
)
expect(
    generatedPage.contains("try await onGenerateVisualBlueprint(preview, nil)"),
    "visual route button should await the generation callback"
)
expect(
    generatedPage.contains("生成路径规划图"),
    "button copy should match the route planning action"
)
expect(
    !generatedPage.contains("                onGenerateVisualBlueprint(preview, nil)\n"),
    "button should not synchronously submit the existing preview"
)

expect(
    blueprintLayout.contains("generateBlueprintPlanFromPlanningDraft(requiresAI: Bool = false)"),
    "planning draft generation should expose a strict AI mode"
)
expect(
    blueprintLayout.contains("BlueprintPlanAIService.generateBlueprintPlan(input: input, requiresAI: requiresAI)"),
    "layout should pass strict AI requirement into the AI service"
)
expect(
    blueprintLayout.contains("handleBlueprintGeneratedVisualRouteAI() async throws"),
    "generated page confirmation should have a dedicated AI route generation handler"
)
expect(
    blueprintLayout.contains("generateBlueprintPlanFromPlanningDraft(requiresAI: true)"),
    "visual route handler should call AI using previously collected planning input"
)
expect(
    blueprintLayout.contains("TerritoryPlanningBlueprintPreview.from(\n            plan: result.plan,\n            draft: planningDraft\n        )"),
    "visual route handler should build the preview from the AI plan"
)
expect(
    blueprintLayout.contains("rawBlueprintPlanJSON: result.rawJSON"),
    "visual route handler should persist the AI raw JSON"
)

expect(
    aiService.contains("requiresAI: Bool = false"),
    "AI service should keep fallback mode while supporting strict AI mode"
)
expect(
    aiService.contains("case missingAIConfiguration"),
    "strict AI mode should fail clearly when AI is not configured"
)
expect(
    aiService.contains("remotePlanOrThrow"),
    "strict AI mode should throw instead of falling back to local planning"
)

expect(
    starterGuide.contains("@State private var isGeneratingPathPlanningMap = false"),
    "starter guide should show/guard route planning AI progress"
)
expect(
    starterGuide.contains("Task { await generatePathPlanningMapWithAI() }"),
    "starter guide route button should start an async AI generation task"
)
expect(
    starterGuide.contains("SOPAIService().expeditionGenerateLevels("),
    "starter guide route generation should call AI with prior starter-guide information"
)
expect(
    starterGuide.contains("ExpeditionBlueprintStore.shared.setGeneratedLevels(levels, for: .expedition)"),
    "starter guide should persist AI-generated route levels"
)
expect(
    starterGuide.contains("AI 未返回可用的路径规划图"),
    "starter guide should surface a clear AI failure when no route is generated"
)
expect(
    !starterGuide.contains("private func generatePathPlanningMap() {\n        onSkip()\n    }"),
    "starter guide route button should not skip without AI generation"
)

print("blueprint visual route AI generation source assertions passed")
