import CryptoKit
import Foundation

enum RelayRequestAdapter {
    private static let fingerprintVersion = "relay-request-v1"
    private struct LegacyMessage: Codable { let role: String; let content: String }
    private struct LegacyRequest: Codable { let model: String?; let messages: [LegacyMessage] }
    private struct LegacyChoice: Codable { let message: LegacyMessage }
    private struct LegacyResponse: Codable { let choices: [LegacyChoice] }

    static func makeRelayRequest(from body: Data, requestID: UUID, sessionID: UUID, modelProfile: String) throws -> RelayRequest {
        let legacy = try JSONDecoder().decode(LegacyRequest.self, from: body)
        let text = legacy.messages.filter { $0.role == "user" || $0.role == "system" }.map(\.content)
            .joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, text.utf8.count <= 65_536 else { throw RelayAdapterError.invalidInput }
        let relayModelProfile = try networkModelProfile(from: modelProfile)
        let canonical = "{\"fingerprintVersion\":\"\(fingerprintVersion)\",\"input\":{\"text\":\(jsonString(text))},\"modelProfile\":\(jsonString(relayModelProfile)),\"operation\":\"generate\",\"requestVersion\":\"\(RelayContract.version)\"}"
        let digest = SHA256.hash(data: Data(canonical.utf8)).map { String(format: "%02x", $0) }.joined()
        return RelayRequest(version: RelayContract.version, requestId: requestID.uuidString.lowercased(),
                            sessionId: sessionID.uuidString.lowercased(), operation: .generate,
                            modelProfile: relayModelProfile, input: RelayInput(text: text), fingerprint: digest)
    }

    private static func networkModelProfile(from modelProfile: String) throws -> String {
        switch modelProfile {
        case "general", "deepseek-chat-v1":
            return "deepseek-chat-v1"
        default:
            throw RelayAdapterError.invalidInput
        }
    }

    private static func jsonString(_ value: String) -> String {
        var result = "\""
        for scalar in value.unicodeScalars {
            switch scalar.value {
            case 0x08: result += "\\b"
            case 0x09: result += "\\t"
            case 0x0A: result += "\\n"
            case 0x0C: result += "\\f"
            case 0x0D: result += "\\r"
            case 0x22: result += "\\\""
            case 0x5C: result += "\\\\"
            case 0x00 ... 0x1F: result += String(format: "\\u%04x", scalar.value)
            default: result.unicodeScalars.append(scalar)
            }
        }
        return result + "\""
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
