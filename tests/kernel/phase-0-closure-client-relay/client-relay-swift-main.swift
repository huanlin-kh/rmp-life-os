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

        precondition(first.fingerprint.range(of: #"^[a-f0-9]{64}$"#, options: .regularExpression) != nil)
        precondition(!first.fingerprint.contains("sha256:"))
        precondition(first.fingerprint == duplicate.fingerprint)
        precondition(first.fingerprint != changed.fingerprint)
        precondition(first.sessionId == sessionID.uuidString.lowercased())
        print("client-relay-fingerprint-pass")
    }
}
