import Foundation

enum RelaySessionInvalidation: Sendable, Equatable {
    case expired
    case revoked
    case signedOut
}

actor RelaySessionAuthority {
    static let shared = RelaySessionAuthority()
    struct Snapshot: Sendable {
        let relayURL: URL
        let accessToken: String
        let publishableKey: String
        let userID: UUID
        let sessionID: UUID
        let expiresAt: Date
        let projectionID: UInt64
    }
    private var snapshot: Snapshot?
    private var latestProjectionID: UInt64 = 0
    private var invalidationContinuations: [UUID: AsyncStream<RelaySessionInvalidation>.Continuation] = [:]

    func beginTransition(clearCurrent: Bool) -> UInt64 {
        latestProjectionID &+= 1
        if clearCurrent { snapshot = nil }
        return latestProjectionID
    }

    func configure(
        relayURL: URL,
        accessToken: String,
        publishableKey: String,
        userID: UUID,
        sessionID: UUID,
        expiresAt: Date,
        projectionID: UInt64
    ) throws -> Bool {
        guard projectionID == latestProjectionID else { return false }
        guard relayURL.scheme == "https", relayURL.host != nil else { throw RelaySessionAuthorityError.invalidRelayURL }
        guard !accessToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              (try? ClientAuthEnvironment.validatedPublishableKey(publishableKey)) != nil
        else { throw RelaySessionAuthorityError.missingSessionIdentity }
        guard expiresAt > Date() else { throw RelaySessionAuthorityError.expiredSession }
        snapshot = Snapshot(
            relayURL: relayURL,
            accessToken: accessToken,
            publishableKey: publishableKey,
            userID: userID,
            sessionID: sessionID,
            expiresAt: expiresAt,
            projectionID: projectionID
        )
        return true
    }
    func current(now: Date = Date()) throws -> Snapshot {
        guard let snapshot else { throw RelaySessionAuthorityError.notConfigured }
        guard snapshot.expiresAt > now else {
            self.snapshot = nil
            for continuation in invalidationContinuations.values {
                continuation.yield(.expired)
            }
            throw RelaySessionAuthorityError.expiredSession
        }
        return snapshot
    }
    func clear() {
        latestProjectionID &+= 1
        snapshot = nil
    }

    @discardableResult
    func clear(ifProjectionID projectionID: UInt64) -> Bool {
        guard projectionID == latestProjectionID else { return false }
        snapshot = nil
        return true
    }

    func invalidationEvents() -> AsyncStream<RelaySessionInvalidation> {
        let identifier = UUID()
        return AsyncStream { continuation in
            invalidationContinuations[identifier] = continuation
            continuation.onTermination = { [weak self] _ in
                Task { await self?.removeInvalidationContinuation(identifier) }
            }
        }
    }

    @discardableResult
    func invalidate(
        _ reason: RelaySessionInvalidation,
        ifProjectionID projectionID: UInt64? = nil
    ) -> Bool {
        if let projectionID, snapshot?.projectionID != projectionID {
            return false
        }
        latestProjectionID &+= 1
        snapshot = nil
        for continuation in invalidationContinuations.values {
            continuation.yield(reason)
        }
        return true
    }

    private func removeInvalidationContinuation(_ identifier: UUID) {
        invalidationContinuations[identifier] = nil
    }
}

enum RelaySessionAuthorityError: LocalizedError {
    case invalidRelayURL
    case missingSessionIdentity
    case notConfigured
    case expiredSession
    var errorDescription: String? {
        switch self {
        case .invalidRelayURL: return "Relay 地址无效。"
        case .missingSessionIdentity: return "Relay 会话身份缺失。"
        case .notConfigured: return "Relay 尚未配置。"
        case .expiredSession: return "Relay 会话已过期。"
        }
    }
}
