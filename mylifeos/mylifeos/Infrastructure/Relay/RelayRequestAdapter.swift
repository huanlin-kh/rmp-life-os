import CryptoKit
import Foundation

enum RelayRequestAdapter {
    private struct LegacyMessage: Codable { let role: String; let content: String }
    private struct LegacyRequest: Codable { let model: String?; let messages: [LegacyMessage] }
    private struct LegacyChoice: Codable { let message: LegacyMessage }
    private struct LegacyResponse: Codable { let choices: [LegacyChoice] }

    static func makeRelayRequest(from body: Data, requestID: UUID, sessionID: UUID, modelProfile: String) throws -> RelayRequest {
        let legacy = try JSONDecoder().decode(LegacyRequest.self, from: body)
        let text = legacy.messages.filter { $0.role == "user" || $0.role == "system" }.map(\.content)
            .joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, text.utf8.count <= 65_536 else { throw RelayAdapterError.invalidInput }
        let digest = SHA256.hash(data: Data((modelProfile + "\n" + text).utf8)).map { String(format: "%02x", $0) }.joined()
        return RelayRequest(version: RelayContract.version, requestId: requestID.uuidString.lowercased(),
                            sessionId: sessionID.uuidString.lowercased(), operation: .generate,
                            modelProfile: modelProfile, input: RelayInput(text: text), fingerprint: "sha256:\(digest)")
    }

    static func makeLegacyResponse(from body: Data) throws -> Data {
        let relay = try JSONDecoder().decode(RelaySuccessResponse.self, from: body)
        guard relay.version == RelayContract.version, UUID(uuidString: relay.requestId) != nil,
              UUID(uuidString: relay.correlationId) != nil, !relay.output.text.isEmpty
        else { throw RelayAdapterError.invalidOutput }
        return try JSONEncoder().encode(LegacyResponse(choices: [LegacyChoice(message: LegacyMessage(role: "assistant", content: relay.output.text))]))
    }

    static func safeError(from body: Data) -> RelaySafeErrorCode {
        (try? JSONDecoder().decode(RelayErrorResponse.self, from: body).error.code) ?? .UNAVAILABLE
    }
}

enum RelayAdapterError: LocalizedError {
    case invalidInput
    case invalidOutput
    var errorDescription: String? { self == .invalidInput ? "请求内容不符合 Relay Contract。" : "Relay 返回内容未通过安全校验。" }
}
