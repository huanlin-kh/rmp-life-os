//
//  LegacyRuntimeBoundary.swift
//  mylifeos
//
//  Gate 3 compatibility boundary. Legacy bytes remain in their existing keys,
//  while all admitted writes pass through one fail-closed policy.
//

import Foundation

enum LegacyRuntimeBoundaryError: Error, Equatable {
    case unknownKey(String)
    case invalidValue(String)
}

enum LegacyRuntimeKey: String, CaseIterable {
    case actionTasksV2 = "action_tasks_v2"
    case actionPreferredMainTaskIdV1 = "action_preferred_main_task_id_v1"
    case gameTotalCoinsV1 = "game_total_coins_v1"
    case actionFocusDailyTargetMinutesV1 = "action_focus_daily_target_minutes_v1"
    case actionFocusDailyTargetTaskIdV1 = "action_focus_daily_target_task_id_v1"
    case expeditionLevelRequiredFocusSecondsV1 = "expedition_level_required_focus_seconds_v1"
    case expeditionStepFocusContextV1 = "expedition_step_focus_ctx_v1"
    case expeditionStepFocusSecondsAccumulatedV2 = "expedition_step_focus_sec_accum_v2"
    case expeditionStepTargetSecondsOverrideV1 = "expedition_step_target_sec_override_v1"
}

enum LegacyRuntimeCommand {
    case setString(String, key: String)
    case setInteger(Int, key: String)
    case setData(Data, key: String)
    case setIntegerArray([Int], key: String)
    case remove(key: String)
}

struct LegacyRuntimeSnapshot: Equatable {
    let key: String
    let valueWasPresent: Bool
}

enum LegacyRuntimeBoundary {
    private static let dynamicKeyPrefixes = [
        "action_sop_assist_draft_v1_",
        "action_task_completed_sop_snapshot_v1_",
        "focus_step_coins_credited_v1_",
    ]

    static func authorizeLegacyWrite(_ key: String) throws {
        let isExactKey = LegacyRuntimeKey(rawValue: key) != nil
        let isDynamicKey = dynamicKeyPrefixes.contains(where: key.hasPrefix)
        guard isExactKey || isDynamicKey else {
            throw LegacyRuntimeBoundaryError.unknownKey(key)
        }
    }

    static func string(
        for key: LegacyRuntimeKey,
        default fallback: String = "",
        defaults: UserDefaults = .standard
    ) -> String {
        defaults.string(forKey: key.rawValue) ?? fallback
    }

    static func integer(
        for key: LegacyRuntimeKey,
        default fallback: Int = 0,
        defaults: UserDefaults = .standard
    ) -> Int {
        defaults.object(forKey: key.rawValue) == nil ? fallback : defaults.integer(forKey: key.rawValue)
    }

    @discardableResult
    static func send(
        _ command: LegacyRuntimeCommand,
        defaults: UserDefaults = .standard
    ) throws -> LegacyRuntimeSnapshot {
        let key: String
        switch command {
        case let .setString(value, commandKey):
            key = commandKey
            try authorizeLegacyWrite(key)
            defaults.set(value, forKey: key)
        case let .setInteger(value, commandKey):
            key = commandKey
            try authorizeLegacyWrite(key)
            defaults.set(value, forKey: key)
        case let .setData(value, commandKey):
            key = commandKey
            try authorizeLegacyWrite(key)
            defaults.set(value, forKey: key)
        case let .setIntegerArray(value, commandKey):
            key = commandKey
            try authorizeLegacyWrite(key)
            defaults.set(value, forKey: key)
        case let .remove(commandKey):
            key = commandKey
            try authorizeLegacyWrite(key)
            defaults.removeObject(forKey: key)
        }
        return LegacyRuntimeSnapshot(key: key, valueWasPresent: defaults.object(forKey: key) != nil)
    }

    /// Audited adapter for newly admitted legacy operations. Frozen callers may
    /// retain the synchronous compatibility API until separately migrated.
    @discardableResult
    static func sendGoverned(
        _ command: LegacyRuntimeCommand,
        requestId: String,
        governanceAudit: any GovernanceAuditRecording = GovernanceAuditComposition.live,
        defaults: UserDefaults = .standard
    ) async throws -> LegacyRuntimeSnapshot {
        let key = command.key
        do {
            try authorizeLegacyWrite(key)
        } catch {
            try await record(
                .commandRejected,
                key: key,
                requestId: requestId,
                status: .rejected,
                reason: "legacy_key_rejected",
                governanceAudit: governanceAudit
            )
            throw error
        }
        try await record(
            .commandAccepted,
            key: key,
            requestId: requestId,
            status: .accepted,
            reason: "legacy_write_admitted",
            governanceAudit: governanceAudit
        )
        return try send(command, defaults: defaults)
    }

    private static func record(
        _ eventType: GovernanceAuditEventType,
        key: String,
        requestId: String,
        status: GovernanceAuditResultStatus,
        reason: String,
        governanceAudit: any GovernanceAuditRecording
    ) async throws {
        let now = ISO8601DateFormatter().string(from: Date())
        _ = try await governanceAudit.record(GovernanceAuditDraft(
            eventId: UUID().uuidString,
            eventType: eventType,
            occurredAt: now,
            actorType: .system,
            actorReference: "legacy-runtime-boundary",
            sessionId: "legacy-runtime",
            requestId: requestId,
            correlationId: requestId,
            causationId: nil,
            inputVersion: nil,
            outputVersion: nil,
            resultStatus: status,
            reasonCode: reason,
            source: "legacy_runtime_boundary",
            metadata: ["entityReference": key, "operation": "legacy_write"]
        ))
    }
}

private extension LegacyRuntimeCommand {
    var key: String {
        switch self {
        case let .setString(_, key), let .setInteger(_, key),
             let .setData(_, key), let .setIntegerArray(_, key), let .remove(key):
            return key
        }
    }
}
