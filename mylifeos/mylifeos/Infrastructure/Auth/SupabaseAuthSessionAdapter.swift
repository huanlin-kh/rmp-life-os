import Foundation
import Supabase

@MainActor
final class SupabaseAuthSessionAdapter: ClientAuthSessionProvider {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    convenience init(environment: ClientAuthEnvironment) {
        self.init(
            client: SupabaseClient(
                supabaseURL: environment.supabaseURL,
                supabaseKey: environment.supabasePublishableKey
            )
        )
    }

    func restoreSession() async throws -> ClientAuthSession? {
        do {
            return try project(try await client.auth.session)
        } catch let error as ClientAuthSessionError {
            throw error
        } catch {
            if client.auth.currentSession == nil { return nil }
            throw ClientAuthSessionError.invalid_session
        }
    }

    func signIn(email: String, password: String) async throws -> ClientAuthSession {
        do {
            return try project(try await client.auth.signIn(email: email, password: password))
        } catch let error as ClientAuthSessionError {
            throw error
        } catch {
            throw ClientAuthSessionError.invalid_session
        }
    }

    func signOut() async throws {
        do {
            try await client.auth.signOut()
        } catch {
            throw ClientAuthSessionError.invalid_session
        }
    }

    func authEvents() -> AsyncStream<ClientAuthEvent> {
        let changes = client.auth.authStateChanges
        return AsyncStream { continuation in
            let task = Task { @MainActor in
                for await (event, session) in changes {
                    switch event {
                    case .initialSession:
                        continuation.yield(.initialSession(projectIfValid(session)))
                    case .signedIn, .passwordRecovery, .userUpdated, .mfaChallengeVerified:
                        guard let projected = projectIfValid(session) else {
                            continuation.yield(.invalidSession)
                            continue
                        }
                        continuation.yield(.signedIn(projected))
                    case .tokenRefreshed:
                        guard let projected = projectIfValid(session) else {
                            continuation.yield(.invalidSession)
                            continue
                        }
                        continuation.yield(.tokenRefreshed(projected))
                    case .signedOut:
                        continuation.yield(.signedOut)
                    case .userDeleted:
                        continuation.yield(.userDeleted)
                    }
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func projectIfValid(_ session: Session?) -> ClientAuthSession? {
        guard let session else { return nil }
        return try? project(session)
    }

    private func project(_ session: Session) throws -> ClientAuthSession {
        let identities = try ClientAuthSession.identities(fromAccessToken: session.accessToken)
        guard identities.userID == session.user.id else {
            throw ClientAuthSessionError.invalid_session
        }
        return try ClientAuthSession(
            accessToken: session.accessToken,
            userID: identities.userID,
            sessionID: identities.sessionID,
            expiresAt: Date(timeIntervalSince1970: session.expiresAt)
        )
    }
}

@MainActor
final class UnavailableClientAuthSessionProvider: ClientAuthSessionProvider {
    func restoreSession() async throws -> ClientAuthSession? {
        throw ClientAuthSessionError.invalid_session
    }

    func signIn(email _: String, password _: String) async throws -> ClientAuthSession {
        throw ClientAuthSessionError.invalid_session
    }

    func signOut() async throws {
        throw ClientAuthSessionError.invalid_session
    }

    func authEvents() -> AsyncStream<ClientAuthEvent> {
        AsyncStream { continuation in
            continuation.yield(.invalidSession)
            continuation.finish()
        }
    }
}
