import SwiftUI

@MainActor
enum ApplicationAIComposition {
    static let live = ApplicationAICapability(
        governanceAudit: GovernanceAuditComposition.live
    )

    static let intentRouter: ApplicationIntentRouter = {
        let handler = ApplicationIntentHandler { intent, stage in
            let timestamp = ISO8601DateFormatter().string(from: Date())
            let mapping: (GovernanceAuditEventType, GovernanceAuditResultStatus, String)
            switch stage {
            case .received: mapping = (.intentReceived, .received, "intent_received")
            case .accepted: mapping = (.commandAccepted, .accepted, "intent_accepted")
            case .rejected: mapping = (.commandRejected, .rejected, "intent_rejected")
            case .succeeded: mapping = (.commandAccepted, .succeeded, "intent_succeeded")
            case .failed: mapping = (.commandRejected, .failed, "intent_failed")
            case .cancelled: mapping = (.commandRejected, .cancelled, "intent_cancelled")
            }
            _ = try await GovernanceAuditComposition.live.record(GovernanceAuditDraft(
                eventId: UUID().uuidString,
                eventType: mapping.0,
                occurredAt: timestamp,
                actorType: .human,
                actorReference: intent.actorReference,
                sessionId: "application-intent-session",
                requestId: intent.requestId,
                correlationId: intent.correlationId,
                causationId: nil,
                inputVersion: intent.expectedVersion,
                outputVersion: nil,
                resultStatus: mapping.1,
                reasonCode: mapping.2,
                source: intent.payload["source"] ?? "swiftui-intent",
                metadata: [
                    "operation": intent.operation.rawValue,
                    "entityType": intent.target.rawValue,
                    "redactionResult": "not_required",
                ]
            ))
        }
        return ApplicationIntentRouter(
            session: ApplicationIntentSession(handler: handler),
            applicationAI: live
        )
    }()
}
