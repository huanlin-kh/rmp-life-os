import Foundation

@main
enum DeepFocusFlowIntegrationTest {
    static func main() throws {
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let required: [String: [String]] = [
            "mylifeos/mylifeos/DeepFocus/Models/DeepFocusSession.swift": [
                "struct DeepFocusSession: Identifiable, Codable, Equatable",
                "let blockedApps: DeepFocusBlockedApps",
                "var interruptCount: Int",
            ],
            "mylifeos/mylifeos/DeepFocus/ViewModels/DeepFocusFlowViewModel.swift": [
                "enum Phase: Equatable",
                "case launchCountdown",
                "case focusing",
                "case settlement",
                "func requestScreenTimeAuthorization() async",
                "func confirmAndStart(",
            ],
            "mylifeos/mylifeos/DeepFocus/Views/DeepFocusFlowView.swift": [
                "深渊模式即将开启",
                "确认进入深渊",
                "🔥 深渊模式进行中",
                "恭喜完成深渊挑战！",
                "行动晶石 +30",
                "世界推进 +1",
                "经验值 +50",
            ],
            "mylifeos/mylifeos/Views/ActionPageLayout.swift": [
                "showDeepFocusFlow",
                "DeepFocusFlowView(",
            ],
            "docs/DeepFocusRealDeviceTestPlan.md": [
                "Family Controls Distribution",
                "真机",
                "拒绝授权",
                "到期解禁",
            ],
        ]

        for (path, snippets) in required {
            let url = root.appendingPathComponent(path)
            guard let text = try? String(contentsOf: url, encoding: .utf8) else {
                fail("missing file: \(path)")
            }
            for snippet in snippets where !text.contains(snippet) {
                fail("\(path) missing: \(snippet)")
            }
        }

        print("PASS Deep Focus flow integration")
    }

    private static func fail(_ message: String) -> Never {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}
