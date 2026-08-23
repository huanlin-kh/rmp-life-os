import Foundation

enum ClientAuthEvent: Sendable, Equatable {
    case initialSession(ClientAuthSession?)
    case signedIn(ClientAuthSession)
    case tokenRefreshed(ClientAuthSession)
    case signedOut
    case userDeleted
    case invalidSession
}

@MainActor
protocol ClientAuthSessionProvider: AnyObject {
    func restoreSession() async throws -> ClientAuthSession?
    func signIn(email: String, password: String) async throws -> ClientAuthSession
    func signOut() async throws
    func authEvents() -> AsyncStream<ClientAuthEvent>
}
