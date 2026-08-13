import Foundation

nonisolated enum GovernanceAuditComposition {
    static let live = makeLocal(fileURL: liveFileURL)

    private static var liveFileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base
            .appendingPathComponent("RMP", isDirectory: true)
            .appendingPathComponent("governance-audit-v1.jsonl", isDirectory: false)
    }

    static func makeInMemory() -> GovernanceAuditRuntime {
        GovernanceAuditRuntime(store: GovernanceAuditInMemoryStore())
    }

    static func makeLocal(fileURL: URL) -> GovernanceAuditRuntime {
        GovernanceAuditRuntime(store: GovernanceAuditLocalStore(fileURL: fileURL))
    }
}

actor GovernanceAuditNoopRecorder: GovernanceAuditRecording {
    @discardableResult
    func record(_ draft: GovernanceAuditDraft) async throws -> GovernanceAuditEvent {
        throw GovernanceAuditRuntimeError.integrityFailure
    }
}
