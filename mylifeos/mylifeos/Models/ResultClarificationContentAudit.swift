//
//  ResultClarificationContentAudit.swift
//  mylifeos
//
//  系统内容审查与运行时规范化：案例库只提供参考，违规候选自动移除或标记终点。
//

import Foundation

enum ResultClarificationContentAudit {

    enum Action: String, Codable, Equatable {
        case keep
        case markTerminal = "mark_terminal"
        case removeCandidate = "remove_candidate"
        case moveToVerification = "move_to_verification"
        case quarantine
    }

    struct Finding: Codable, Equatable {
        let sourceFile: String
        let sourcePath: String
        let text: String
        let originalRole: String
        let detectedRole: String
        let action: Action
        let reasonCode: String
        let reason: String
    }

    struct Summary: Codable, Equatable {
        var scanned: Int = 0
        var kept: Int = 0
        var corrected: Int = 0
        var quarantined: Int = 0
        var roleTotals: [String: Int] = [:]
        var sourceTotals: [String: Int] = [:]
    }

    struct Report: Codable, Equatable {
        var summary: Summary
        var findings: [Finding]
    }

    struct AuditedCandidate: Equatable {
        let text: String
        let isTerminal: Bool
    }

    struct CaseCorrection: Codable, Equatable {
        let sourceFile: String
        let sourcePath: String
        let reasonCode: String
        let originalValue: String
        let correctedValue: String
    }

    struct CaseLibraryAudit {
        let caseCount: Int
        let corrections: [CaseCorrection]
        let normalizedData: Data
    }

    static func audit(data: Data, sourceFile: String) throws -> Report {
        let root = try JSONSerialization.jsonObject(with: data)
        var findings: [Finding] = []
        scan(root, path: "$", sourceFile: sourceFile, findings: &findings)
        return Report(summary: summarize(findings), findings: findings)
    }

    static func audit(text: String, sourceFile: String, sourcePath: String) -> Finding {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let candidate = isCandidatePath(sourcePath)
        let verdict = GoalClarificationStopGate.evaluate(currentNode: value)

        if value.isEmpty || ["a", "b", "c", "d", "待定", "todo", "tbd"].contains(value.lowercased()) {
            return Finding(
                sourceFile: sourceFile,
                sourcePath: sourcePath,
                text: value,
                originalRole: candidate ? "candidate" : "reference",
                detectedRole: "unknown",
                action: candidate ? .quarantine : .keep,
                reasonCode: "EMPTY_OR_PLACEHOLDER",
                reason: "空内容或占位符不能进入运行时候选"
            )
        }

        if candidate, verdict.layer == .execution {
            return Finding(
                sourceFile: sourceFile,
                sourcePath: sourcePath,
                text: value,
                originalRole: "candidate",
                detectedRole: "execution",
                action: .removeCandidate,
                reasonCode: "EXECUTION_NOT_RESULT",
                reason: verdict.reason
            )
        }

        if candidate, verdict.layer == .verificationTarget {
            return Finding(
                sourceFile: sourceFile,
                sourcePath: sourcePath,
                text: value,
                originalRole: "candidate",
                detectedRole: "verification_target",
                action: .moveToVerification,
                reasonCode: "VERIFICATION_TARGET_IN_CLARIFICATION",
                reason: verdict.reason
            )
        }

        if candidate, verdict.isFinalResult {
            return Finding(
                sourceFile: sourceFile,
                sourcePath: sourcePath,
                text: value,
                originalRole: "candidate",
                detectedRole: "outcome",
                action: .markTerminal,
                reasonCode: "RESULT_SENTENCE_MUST_TERMINATE",
                reason: "已是可交给验证目标AI量化的结果句"
            )
        }

        return Finding(
            sourceFile: sourceFile,
            sourcePath: sourcePath,
            text: value,
            originalRole: candidate ? "candidate" : "reference",
            detectedRole: verdict.layer.rawValue,
            action: .keep,
            reasonCode: "NO_CORRECTION_NEEDED",
            reason: verdict.reason
        )
    }

    static func normalizedCandidates(
        _ options: [String],
        sourceFile: String = "runtime",
        sourcePath: String = "$.candidateResults"
    ) -> [AuditedCandidate] {
        options.enumerated().compactMap { index, option in
            let finding = audit(
                text: option,
                sourceFile: sourceFile,
                sourcePath: "\(sourcePath)[\(index)]"
            )
            switch finding.action {
            case .removeCandidate, .moveToVerification, .quarantine:
                return nil
            case .markTerminal:
                return AuditedCandidate(text: option, isTerminal: true)
            case .keep:
                return AuditedCandidate(text: option, isTerminal: false)
            }
        }
    }

    static func merge(_ reports: [Report]) -> Report {
        let findings = reports.flatMap(\.findings).sorted {
            if $0.sourceFile == $1.sourceFile { return $0.sourcePath < $1.sourcePath }
            return $0.sourceFile < $1.sourceFile
        }
        return Report(summary: summarize(findings), findings: findings)
    }

    static func auditAndNormalizeCaseLibrary(
        data: Data,
        sourceFile: String
    ) throws -> CaseLibraryAudit {
        guard var cases = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            throw NSError(
                domain: "ResultClarificationContentAudit",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "案例库根节点必须是数组"]
            )
        }

        var corrections: [CaseCorrection] = []
        for index in cases.indices {
            cases[index] = normalizeCaseObject(
                cases[index],
                path: "$[\(index)]",
                sourceFile: sourceFile,
                corrections: &corrections
            )
        }

        let normalizedData = try JSONSerialization.data(
            withJSONObject: cases,
            options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        )
        return CaseLibraryAudit(
            caseCount: cases.count,
            corrections: corrections,
            normalizedData: normalizedData
        )
    }

    private static func scan(
        _ value: Any,
        path: String,
        sourceFile: String,
        findings: inout [Finding]
    ) {
        if let text = value as? String {
            findings.append(audit(text: text, sourceFile: sourceFile, sourcePath: path))
            return
        }
        if let array = value as? [Any] {
            for (index, child) in array.enumerated() {
                scan(child, path: "\(path)[\(index)]", sourceFile: sourceFile, findings: &findings)
            }
            return
        }
        if let dictionary = value as? [String: Any] {
            for key in dictionary.keys.sorted() {
                if let child = dictionary[key] {
                    scan(
                        child,
                        path: "\(path).\(key)",
                        sourceFile: sourceFile,
                        findings: &findings
                    )
                }
            }
        }
    }

    private static func normalizeCaseObject(
        _ object: [String: Any],
        path: String,
        sourceFile: String,
        corrections: inout [CaseCorrection]
    ) -> [String: Any] {
        var result = object
        for key in object.keys.sorted() {
            guard let value = object[key] else { continue }
            let childPath = "\(path).\(key)"

            if key == "finalConvergenceRule",
               let rule = value as? String,
               rule.contains("连续确认2轮") {
                let corrected = "currentNode 已是结果句时立即收敛；否则继续诊断最大缺口，最多3轮后输出 partial_result。"
                result[key] = corrected
                corrections.append(
                    CaseCorrection(
                        sourceFile: sourceFile,
                        sourcePath: childPath,
                        reasonCode: "LEGACY_MINIMUM_ROUNDS_RULE",
                        originalValue: rule,
                        correctedValue: corrected
                    )
                )
                continue
            }

            if ["A", "B", "C", "D"].contains(key),
               let options = value as? [String] {
                let normalized = normalizedCandidates(
                    options,
                    sourceFile: sourceFile,
                    sourcePath: childPath
                ).map(\.text)
                if normalized != options {
                    result[key] = normalized
                    corrections.append(
                        CaseCorrection(
                            sourceFile: sourceFile,
                            sourcePath: childPath,
                            reasonCode: "UNSAFE_CASE_CANDIDATE_REMOVED",
                            originalValue: options.joined(separator: " | "),
                            correctedValue: normalized.joined(separator: " | ")
                        )
                    )
                }
                continue
            }

            if let dictionary = value as? [String: Any] {
                result[key] = normalizeCaseObject(
                    dictionary,
                    path: childPath,
                    sourceFile: sourceFile,
                    corrections: &corrections
                )
            } else if let dictionaries = value as? [[String: Any]] {
                result[key] = dictionaries.enumerated().map { offset, dictionary in
                    normalizeCaseObject(
                        dictionary,
                        path: "\(childPath)[\(offset)]",
                        sourceFile: sourceFile,
                        corrections: &corrections
                    )
                }
            }
        }
        return result
    }

    private static func isCandidatePath(_ path: String) -> Bool {
        let lower = path.lowercased()
        return ["option", "candidate", "children", "results"].contains {
            lower.contains($0)
        }
    }

    private static func summarize(_ findings: [Finding]) -> Summary {
        var summary = Summary()
        summary.scanned = findings.count
        for finding in findings {
            summary.roleTotals[finding.detectedRole, default: 0] += 1
            summary.sourceTotals[finding.sourceFile, default: 0] += 1
            switch finding.action {
            case .keep:
                summary.kept += 1
            case .quarantine:
                summary.quarantined += 1
            case .markTerminal, .removeCandidate, .moveToVerification:
                summary.corrected += 1
            }
        }
        return summary
    }
}
