import Foundation

actor RelaySessionAuthority {
    static let shared = RelaySessionAuthority()
    struct Snapshot: Sendable {
        let relayURL: URL
        let accessToken: String
        let publishableKey: String
        let sessionID: UUID
    }
    private var snapshot: Snapshot?

    func configure(relayURL: URL, accessToken: String, publishableKey: String, sessionID: UUID) throws {
        guard relayURL.scheme == "https", relayURL.host != nil else { throw RelaySessionAuthorityError.invalidRelayURL }
        guard !accessToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !publishableKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { throw RelaySessionAuthorityError.missingSessionIdentity }
        snapshot = Snapshot(relayURL: relayURL, accessToken: accessToken, publishableKey: publishableKey, sessionID: sessionID)
    }
    func current() throws -> Snapshot {
        guard let snapshot else { throw RelaySessionAuthorityError.notConfigured }
        return snapshot
    }
    func clear() { snapshot = nil }
}

enum RelaySessionAuthorityError: LocalizedError {
    case invalidRelayURL
    case missingSessionIdentity
    case notConfigured
    var errorDescription: String? {
        switch self {
        case .invalidRelayURL: return "Relay 地址无效。"
        case .missingSessionIdentity: return "Relay 会话身份缺失。"
        case .notConfigured: return "Relay 尚未配置。"
        }
    }
}
