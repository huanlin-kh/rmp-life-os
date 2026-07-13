import Foundation

@main
enum ResultClarificationContentAuditMain {
    static func main() throws {
        let root = URL(
            fileURLWithPath: ProcessInfo.processInfo.environment["RC_TEST_ROOT"]
                ?? FileManager.default.currentDirectoryPath
        )
        let dataDirectory = root.appendingPathComponent("mylifeos/mylifeos/Data")
        let names = [
            "ResultClarificationAbstractInputs.json",
            "ResultClarificationClarifyTree.json",
            "ResultClarificationRuleLibrary.json",
            "ResultClarificationSpecificResults.json",
            "ResultClarificationStandardTemplates.json",
            "ResultClarificationSubCategories.json",
        ]

        let reports = try names.map { name in
            try ResultClarificationContentAudit.audit(
                data: Data(contentsOf: dataDirectory.appendingPathComponent(name)),
                sourceFile: name
            )
        }
        let report = ResultClarificationContentAudit.merge(reports)
        let casesURL = root.appendingPathComponent("scripts/result-clarification-1000-cases.json")
        let caseAudit = try ResultClarificationContentAudit.auditAndNormalizeCaseLibrary(
            data: Data(contentsOf: casesURL),
            sourceFile: casesURL.lastPathComponent
        )

        precondition(report.summary.scanned > 0, "审计必须扫描系统内容")
        precondition(caseAudit.caseCount == 1000, "必须审查全部1000个案例")
        precondition(
            caseAudit.corrections.contains {
                $0.reasonCode == "LEGACY_MINIMUM_ROUNDS_RULE"
            },
            "旧的固定两轮收敛规则必须自动修正"
        )
        precondition(
            report.findings.contains {
                $0.text == "被动收入覆盖生活费" && $0.action == .markTerminal
            },
            "结果句候选必须自动标记为终点"
        )

        let execution = ResultClarificationContentAudit.audit(
            text: "内容定位",
            sourceFile: "synthetic",
            sourcePath: "$.options[0]"
        )
        precondition(execution.action == .removeCandidate, "执行候选必须自动移除")

        let placeholder = ResultClarificationContentAudit.audit(
            text: "TBD",
            sourceFile: "synthetic",
            sourcePath: "$.candidateResults[0]"
        )
        precondition(placeholder.action == .quarantine, "未知占位候选必须隔离")

        let outputDirectory = root
            .appendingPathComponent("artifacts/result-clarification-content-audit")
        try FileManager.default.createDirectory(
            at: outputDirectory,
            withIntermediateDirectories: true
        )
        let output = outputDirectory.appendingPathComponent("latest-report.json")
        let normalizedCases = outputDirectory.appendingPathComponent("latest-normalized-1000-cases.json")
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(report).write(to: output, options: .atomic)
        try caseAudit.normalizedData.write(to: normalizedCases, options: .atomic)

        print(
            "PASS content audit · scanned=\(report.summary.scanned) "
                + "corrected=\(report.summary.corrected) "
                + "quarantined=\(report.summary.quarantined) "
                + "cases=\(caseAudit.caseCount) "
                + "caseCorrections=\(caseAudit.corrections.count)"
        )
    }
}
