import Foundation

@main
enum ClientRelaySmokeMain {
    static func main() throws {
        let requestID = UUID(uuidString: "11111111-1111-4111-8111-111111111111")!
        let sessionID = UUID(uuidString: "22222222-2222-4222-8222-222222222222")!
        let canonicalBody = Data(#"{"model":"general","messages":[{"role":"system","content":"system"},{"role":"user","content":"synthetic input"}]}"#.utf8)
        let changedBody = Data(#"{"model":"general","messages":[{"role":"system","content":"system"},{"role":"user","content":"changed input"}]}"#.utf8)

        let first = try RelayRequestAdapter.makeRelayRequest(
            from: canonicalBody,
            requestID: requestID,
            sessionID: sessionID,
            modelProfile: "general"
        )
        let duplicate = try RelayRequestAdapter.makeRelayRequest(
            from: canonicalBody,
            requestID: requestID,
            sessionID: sessionID,
            modelProfile: "general"
        )
        let changed = try RelayRequestAdapter.makeRelayRequest(
            from: changedBody,
            requestID: requestID,
            sessionID: sessionID,
            modelProfile: "general"
        )
        let explicit = try RelayRequestAdapter.makeRelayRequest(
            from: canonicalBody,
            requestID: requestID,
            sessionID: sessionID,
            modelProfile: "deepseek-chat-v1"
        )

        precondition(first.modelProfile == "deepseek-chat-v1")
        precondition(explicit.modelProfile == "deepseek-chat-v1")
        precondition(first.fingerprint.range(of: #"^[a-f0-9]{64}$"#, options: .regularExpression) != nil)
        precondition(!first.fingerprint.contains("sha256:"))
        precondition(first.fingerprint == duplicate.fingerprint)
        precondition(first.fingerprint == explicit.fingerprint)
        precondition(first.fingerprint == "3cdf403fd67e8463275b334f2d8e49559ad7b255cde9499f50b6d9e2e2e89f89")
        precondition(first.fingerprint != changed.fingerprint)
        precondition(first.sessionId == sessionID.uuidString.lowercased())
        let encoded = try JSONEncoder().encode(first)
        let json = String(decoding: encoded, as: UTF8.self)
        precondition(json.contains(#""modelProfile":"deepseek-chat-v1""#))
        precondition(!json.contains(#""modelProfile":"general""#))
        for invalid in ["", "unknown", "DeepSeek-Chat-V1", " deepseek-chat-v1 ", "openai-compatible-v1"] {
            precondition((try? RelayRequestAdapter.makeRelayRequest(
                from: canonicalBody,
                requestID: requestID,
                sessionID: sessionID,
                modelProfile: invalid
            )) == nil)
        }
        print("client-relay-fingerprint-pass")
    }
}
