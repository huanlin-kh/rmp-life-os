import Foundation

struct ClientAuthSession: Sendable, Equatable {
    let accessToken: String
    let userID: UUID
    let sessionID: UUID
    let expiresAt: Date

    init(
        accessToken: String,
        userID: UUID,
        sessionID: UUID,
        expiresAt: Date,
        now: Date = Date()
    ) throws {
        guard !accessToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ClientAuthSessionError.invalid_session
        }
        guard expiresAt > now else {
            throw ClientAuthSessionError.expired_session
        }
        self.accessToken = accessToken
        self.userID = userID
        self.sessionID = sessionID
        self.expiresAt = expiresAt
    }

    static func identities(
        fromAccessToken accessToken: String
    ) throws -> (userID: UUID, sessionID: UUID) {
        let parts = accessToken.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3 else { throw ClientAuthSessionError.invalid_session }
        var payload = String(parts[1])
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        payload.append(String(repeating: "=", count: (4 - payload.count % 4) % 4))
        guard let data = Data(base64Encoded: payload),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rawUserID = object["sub"] as? String,
              let userID = UUID(uuidString: rawUserID),
              let rawSessionID = object["session_id"] as? String,
              let sessionID = UUID(uuidString: rawSessionID)
        else {
            throw ClientAuthSessionError.invalid_session
        }
        return (userID, sessionID)
    }
}

enum ClientAuthSessionError: Error, Equatable {
    case invalid_session
    case expired_session
}
