//
//  RMPCoreActionEngine.swift
//  mylifeos
//
//  与 rmp-core/action-engine 对齐
//

import Foundation

enum RMPCoreActionEngine {
    static let defaultMinutes = 15

    static func build(
        firstFlag: String,
        causalReason: String? = nil,
        newEvidenceAfterDone: String? = nil,
        estimatedMinutes: Int? = nil
    ) -> RMPActionSnapshot? {
        let title = firstFlag.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return nil }

        let minutes: Int = {
            guard let estimatedMinutes, estimatedMinutes > 0 else { return defaultMinutes }
            return min(estimatedMinutes, 60)
        }()

        return RMPActionSnapshot(
            title: title,
            completionStandard: "在\(minutes)分钟内完成「\(title)」并留下可核对记录",
            estimatedMinutes: minutes,
            causalReason: causalReason?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
                ?? "这是当前阶段获得下一份证据的最小动作",
            evidenceGained: newEvidenceAfterDone?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
                ?? "产出1条可核对的新证据"
        )
    }
}

private extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}
