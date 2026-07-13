import Foundation

@main
enum TestDirectionBranchDetection {
    static func main() {
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        ResultClarificationCaseLibrary.configureDataDirectory(root.appendingPathComponent("mylifeos/mylifeos/Data"))

        let cases: [(String, Bool, String)] = [
            ("我要考公上岸", true, "考公互斥路线"),
            ("我想考证", true, "考证互斥证书"),
            ("我想创业", true, "创业互斥形态"),
            ("我要考研上岸", false, "考研组成节点"),
            ("我要成为健身教练", false, "健身教练组成"),
            ("我要开咖啡店", false, "咖啡店组成"),
        ]

        var failed = 0
        for (input, wantBranch, label) in cases {
            let c = ResultClarificationClassifier.classify(userInput: input)
            let isBranch = c.interactionNodeType == ResultClarificationGoalStructure.InteractionNode.directionBranch.rawValue
            let reply = ResultClarificationGoalStructure.buildReply(classification: c) ?? ResultClarificationClassifier.buildReasoningReply(classification: c)
            let hasCheckmarks = reply.contains("✓")
            let hasConfirm = reply.contains("是，这就是我的目标") || reply.contains("通常包含")
            let hasBranchFormat = reply.contains("更接近") || reply.contains("A ")

            let ok = isBranch == wantBranch
                && (wantBranch ? (!hasCheckmarks && !hasConfirm && hasBranchFormat) : (hasConfirm || hasCheckmarks))
            if !ok {
                failed += 1
                fputs("FAIL \(label) input=\(input)\n  branch=\(isBranch) want=\(wantBranch)\n  reply=\(reply.prefix(200))\n", stderr)
            } else {
                print("PASS \(label)")
            }
        }

        if failed > 0 { exit(1) }
        print("All direction_branch detection tests passed")
    }
}
