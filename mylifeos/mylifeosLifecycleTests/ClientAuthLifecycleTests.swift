import Foundation
import XCTest
@testable import mylifeos

@MainActor
final class ClientAuthLifecycleTests: XCTestCase {
    private let relayURL = URL(string: "https://relay.invalid/functions/v1/ai-relay")!
    private let supabaseURL = URL(string: "https://example.supabase.co")!
    private let publishableKey = "sb_publishable_aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"

    func testColdStartRestoresValidSessionIntoRelayProjection() async throws {
        let session = try makeSession(token: "valid-token")
        let provider = FakeClientAuthSessionProvider(restored: session)
        let authority = RelaySessionAuthority()
        let controller = makeController(provider: provider, authority: authority)

        await controller.restoreClientAuthSession()

        XCTAssertEqual(controller.state, .authenticated)
        let snapshot = try await authority.current()
        XCTAssertEqual(snapshot.accessToken, session.accessToken)
        XCTAssertEqual(snapshot.sessionID, session.sessionID)
        XCTAssertEqual(snapshot.relayURL, relayURL)
    }

    func testMissingSessionFailsClosedWithoutRelayProjection() async {
        let provider = FakeClientAuthSessionProvider(restored: nil)
        let authority = RelaySessionAuthority()
        let controller = makeController(provider: provider, authority: authority)

        await controller.restoreClientAuthSession()

        XCTAssertEqual(controller.state, .unauthenticated)
        await assertNotConfigured(authority)
    }

    func testExpiredRestoreFailsClosedAndClearsPreviousProjection() async throws {
        let provider = FakeClientAuthSessionProvider(restored: try makeSession(token: "old-token"))
        let authority = RelaySessionAuthority()
        let controller = makeController(provider: provider, authority: authority)
        await controller.restoreClientAuthSession()
        provider.restoreError = .expired_session

        await controller.restoreClientAuthSession()

        XCTAssertEqual(controller.state, .failClosed("expired_session"))
        await assertNotConfigured(authority)
    }

    func testRefreshAtomicallyReplacesRelayProjection() async throws {
        let first = try makeSession(token: "first-token")
        let second = try makeSession(token: "second-token")
        let provider = FakeClientAuthSessionProvider(restored: first)
        let authority = RelaySessionAuthority()
        let controller = makeController(provider: provider, authority: authority)
        await controller.restoreClientAuthSession()

        provider.send(.tokenRefreshed(second))

        await eventually { (try? await authority.current().accessToken) == second.accessToken }
        XCTAssertEqual(controller.state, .authenticated)
    }

    func testSignOutClearsRelayProjection() async throws {
        let provider = FakeClientAuthSessionProvider(restored: try makeSession(token: "valid-token"))
        let authority = RelaySessionAuthority()
        let controller = makeController(provider: provider, authority: authority)
        await controller.restoreClientAuthSession()

        provider.send(.signedOut)

        await eventually { controller.state == .unauthenticated }
        await assertNotConfigured(authority)
    }

    func testExplicitSignInAndSignOutUseProviderBoundary() async throws {
        let signedIn = try makeSession(token: "signed-in-token")
        let provider = FakeClientAuthSessionProvider(restored: nil)
        provider.signInSession = signedIn
        let authority = RelaySessionAuthority()
        let controller = makeController(provider: provider, authority: authority)

        await controller.signIn(email: "synthetic@example.invalid", password: "ephemeral-password")
        XCTAssertEqual(controller.state, .authenticated)
        XCTAssertEqual(provider.signInCount, 1)
        let signedInSnapshot = try await authority.current()
        XCTAssertEqual(signedInSnapshot.accessToken, signedIn.accessToken)

        await controller.signOut()
        XCTAssertEqual(controller.state, .unauthenticated)
        XCTAssertEqual(provider.signOutCount, 1)
        await assertNotConfigured(authority)
    }

    func testInitialMissingSessionCannotOverwriteSuccessfulExplicitSignIn() async throws {
        let signedIn = try makeSession(token: "signed-in-token")
        let provider = FakeClientAuthSessionProvider(restored: nil)
        provider.signInSession = signedIn
        provider.holdNextSignIn = true
        let authority = RelaySessionAuthority()
        let controller = makeController(provider: provider, authority: authority)

        let signInTask = Task {
            await controller.signIn(
                email: "synthetic@example.invalid",
                password: "ephemeral-password"
            )
        }
        await eventually { provider.hasPendingSignIn }
        XCTAssertFalse(provider.hasAuthObserver)
        provider.send(.initialSession(nil))
        provider.resumePendingSignIn()
        await signInTask.value
        await eventually { provider.hasAuthObserver }

        XCTAssertEqual(controller.state, .authenticated)
        let snapshot = try await authority.current()
        XCTAssertEqual(snapshot.accessToken, signedIn.accessToken)
    }

    func testLateInitialMissingSessionAfterObserverSubscriptionCannotClearExplicitSignIn() async throws {
        let signedIn = try makeSession(token: "signed-in-token")
        let provider = FakeClientAuthSessionProvider(restored: nil)
        provider.signInSession = signedIn
        provider.eventsOnNextObserver = [.initialSession(nil)]
        let authority = RelaySessionAuthority()
        let controller = makeController(provider: provider, authority: authority)

        await controller.signIn(
            email: "synthetic@example.invalid",
            password: "ephemeral-password"
        )
        await eventually { provider.hasDeliveredEventsOnNextObserver }
        await drainActorTasks()

        XCTAssertEqual(controller.state, .authenticated)
        let snapshot = try await authority.current()
        XCTAssertEqual(snapshot.accessToken, signedIn.accessToken)
    }

    func testLateInitialOldSessionAfterExplicitSignInCannotReplaceCurrentProjection() async throws {
        let signedIn = try makeSession(token: "signed-in-token")
        let staleInitial = try makeSession(token: "stale-initial-token")
        let provider = FakeClientAuthSessionProvider(restored: nil)
        provider.signInSession = signedIn
        provider.eventsOnNextObserver = [.initialSession(staleInitial)]
        let authority = RelaySessionAuthority()
        let controller = makeController(provider: provider, authority: authority)

        await controller.signIn(
            email: "synthetic@example.invalid",
            password: "ephemeral-password"
        )
        await eventually { provider.hasDeliveredEventsOnNextObserver }
        await drainActorTasks()

        XCTAssertEqual(controller.state, .authenticated)
        let snapshot = try await authority.current()
        XCTAssertEqual(snapshot.accessToken, signedIn.accessToken)
    }

    func testRealSignedOutEventAfterExplicitSignInStillClearsProjection() async throws {
        let signedIn = try makeSession(token: "signed-in-token")
        let provider = FakeClientAuthSessionProvider(restored: nil)
        provider.signInSession = signedIn
        let authority = RelaySessionAuthority()
        let controller = makeController(provider: provider, authority: authority)

        await controller.signIn(
            email: "synthetic@example.invalid",
            password: "ephemeral-password"
        )
        await eventually { provider.hasAuthObserver }
        provider.send(.signedOut)

        await eventually { controller.state == .unauthenticated }
        await assertNotConfigured(authority)
    }

    func testBackgroundClearsInMemoryProjectionAndRestartRestoresOnlyFromProvider() async throws {
        let provider = FakeClientAuthSessionProvider(restored: try makeSession(token: "before-background"))
        let authority = RelaySessionAuthority()
        let controller = makeController(provider: provider, authority: authority)
        await controller.restoreClientAuthSession()

        await controller.suspendClientAuthSession()
        XCTAssertEqual(controller.state, .suspended)
        await assertNotConfigured(authority)

        provider.restored = try makeSession(token: "restored-after-restart")
        await controller.restoreClientAuthSession()
        let restoredSnapshot = try await authority.current()
        XCTAssertEqual(restoredSnapshot.accessToken, "restored-after-restart")
    }

    func testRelayRevocationInvalidationClearsSession() async throws {
        let provider = FakeClientAuthSessionProvider(restored: try makeSession(token: "revoked-token"))
        let authority = RelaySessionAuthority()
        let controller = makeController(provider: provider, authority: authority)
        await controller.restoreClientAuthSession()

        await authority.invalidate(.revoked)

        await eventually { controller.state == .failClosed("revoked") }
        await assertNotConfigured(authority)
    }

    func testConcurrentRefreshConvergesOnNewestProviderEvent() async throws {
        let provider = FakeClientAuthSessionProvider(restored: try makeSession(token: "initial"))
        let authority = RelaySessionAuthority()
        let controller = makeController(provider: provider, authority: authority)
        await controller.restoreClientAuthSession()

        provider.send(.tokenRefreshed(try makeSession(token: "refresh-one")))
        provider.send(.tokenRefreshed(try makeSession(token: "refresh-two")))

        await eventually { (try? await authority.current().accessToken) == "refresh-two" }
        XCTAssertEqual(controller.state, .authenticated)
    }

    func testLateRestoreCannotOverwriteNewerSignIn() async throws {
        let restored = try makeSession(token: "late-restore")
        let signedIn = try makeSession(token: "new-sign-in")
        let provider = FakeClientAuthSessionProvider(restored: restored)
        provider.holdNextRestore = true
        provider.signInSession = signedIn
        let authority = RelaySessionAuthority()
        let controller = makeController(provider: provider, authority: authority)

        let restoreTask = Task { await controller.restoreClientAuthSession() }
        await eventually { provider.hasPendingRestore }
        await controller.signIn(email: "synthetic@example.invalid", password: "ephemeral-password")
        provider.resumePendingRestore()
        await restoreTask.value

        let snapshot = try await authority.current()
        XCTAssertEqual(snapshot.accessToken, signedIn.accessToken)
        XCTAssertEqual(snapshot.userID, signedIn.userID)
        XCTAssertEqual(controller.state, .authenticated)
    }

    func testPublishableKeyValidationRejectsServerSecretsAndAcceptsPublicForms() throws {
        XCTAssertNoThrow(try ClientAuthEnvironment.validatedPublishableKey(publishableKey))
        XCTAssertThrowsError(
            try ClientAuthEnvironment.validatedPublishableKey(
                "sb_secret_aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
            )
        )
        XCTAssertThrowsError(
            try ClientAuthEnvironment.validatedPublishableKey(makeJWT(role: "service_role"))
        )
        XCTAssertNoThrow(
            try ClientAuthEnvironment.validatedPublishableKey(makeJWT(role: "anon"))
        )
    }

    func testJWTProjectionRequiresMatchingUserAndSessionUUIDs() throws {
        let userID = UUID()
        let sessionID = UUID()
        let identities = try ClientAuthSession.identities(
            fromAccessToken: makeJWT(userID: userID, sessionID: sessionID)
        )
        XCTAssertEqual(identities.userID, userID)
        XCTAssertEqual(identities.sessionID, sessionID)
        XCTAssertThrowsError(
            try ClientAuthSession.identities(
                fromAccessToken: makeJWT(sub: "not-a-uuid", sessionID: sessionID)
            )
        )
    }

    func testExpiredRelayProjectionFailsClosedLocally() async throws {
        let authority = RelaySessionAuthority()
        let projectionID = await authority.beginTransition(clearCurrent: true)
        let configured = try await authority.configure(
            relayURL: relayURL,
            accessToken: "ephemeral-token",
            publishableKey: publishableKey,
            userID: UUID(),
            sessionID: UUID(),
            expiresAt: Date().addingTimeInterval(0.05),
            projectionID: projectionID
        )
        XCTAssertTrue(configured)
        try await Task.sleep(for: .milliseconds(80))
        await assertNotConfigured(authority, expectedExpired: true)
    }

    func testOldRequestInvalidationCannotClearNewProjection() async throws {
        let authority = RelaySessionAuthority()
        let oldProjectionID = await authority.beginTransition(clearCurrent: true)
        let oldConfigured = try await authority.configure(
            relayURL: relayURL,
            accessToken: "old-token",
            publishableKey: publishableKey,
            userID: UUID(),
            sessionID: UUID(),
            expiresAt: Date().addingTimeInterval(3_600),
            projectionID: oldProjectionID
        )
        XCTAssertTrue(oldConfigured)
        let newProjectionID = await authority.beginTransition(clearCurrent: false)
        let newConfigured = try await authority.configure(
            relayURL: relayURL,
            accessToken: "new-token",
            publishableKey: publishableKey,
            userID: UUID(),
            sessionID: UUID(),
            expiresAt: Date().addingTimeInterval(3_600),
            projectionID: newProjectionID
        )
        XCTAssertTrue(newConfigured)

        let invalidated = await authority.invalidate(
            .expired,
            ifProjectionID: oldProjectionID
        )
        XCTAssertFalse(invalidated)
        let snapshot = try await authority.current()
        XCTAssertEqual(snapshot.accessToken, "new-token")
    }

    func testPendingSignOutCannotBeReopenedByTokenRefresh() async throws {
        let provider = FakeClientAuthSessionProvider(restored: try makeSession(token: "initial"))
        provider.holdNextSignOut = true
        let authority = RelaySessionAuthority()
        let controller = makeController(provider: provider, authority: authority)
        await controller.restoreClientAuthSession()

        let signOutTask = Task { await controller.signOut() }
        await eventually { provider.hasPendingSignOut }
        provider.send(.tokenRefreshed(try makeSession(token: "stale-refresh")))
        provider.resumePendingSignOut()
        await signOutTask.value

        XCTAssertEqual(controller.state, .unauthenticated)
        await assertNotConfigured(authority)
    }

    func testRevocationCannotBeReopenedByTokenRefresh() async throws {
        let provider = FakeClientAuthSessionProvider(restored: try makeSession(token: "initial"))
        let authority = RelaySessionAuthority()
        let controller = makeController(provider: provider, authority: authority)
        await controller.restoreClientAuthSession()

        await authority.invalidate(.revoked)
        await eventually { controller.state == .failClosed("revoked") }
        provider.send(.tokenRefreshed(try makeSession(token: "stale-refresh")))
        try? await Task.sleep(for: .milliseconds(50))

        XCTAssertEqual(controller.state, .failClosed("revoked"))
        await assertNotConfigured(authority)
    }

    func testRelayURLProtocolReadsStreamedRequestBody() throws {
        let body = try XCTUnwrap(
            """
            {"model":"general","messages":[{"role":"user","content":"Synthetic staging boundary check"}]}
            """.data(using: .utf8)
        )
        var request = URLRequest(url: APIConfig.relayInterceptURL)
        request.httpMethod = "POST"
        request.httpBodyStream = InputStream(data: body)

        XCTAssertEqual(try RelayURLProtocol.bodyData(from: request), body)
    }

    private func makeController(
        provider: FakeClientAuthSessionProvider,
        authority: RelaySessionAuthority
    ) -> ClientAuthLifecycleController {
        ClientAuthLifecycleController(
            provider: provider,
            environment: try! ClientAuthEnvironment(
                supabaseURL: supabaseURL,
                supabasePublishableKey: publishableKey,
                relayURL: relayURL
            ),
            relayAuthority: authority
        )
    }

    private func makeSession(token: String) throws -> ClientAuthSession {
        try ClientAuthSession(
            accessToken: token,
            userID: UUID(),
            sessionID: UUID(),
            expiresAt: Date().addingTimeInterval(3_600)
        )
    }

    private func assertNotConfigured(
        _ authority: RelaySessionAuthority,
        expectedExpired: Bool = false
    ) async {
        do {
            _ = try await authority.current()
            XCTFail("Relay projection must be absent")
        } catch let error as RelaySessionAuthorityError {
            let expected: Bool
            if expectedExpired, case .expiredSession = error {
                expected = true
            } else if !expectedExpired, case .notConfigured = error {
                expected = true
            } else {
                expected = false
            }
            guard expected else {
                XCTFail("Unexpected Relay authority error: \(error)")
                return
            }
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    private func makeJWT(
        userID: UUID = UUID(),
        sessionID: UUID = UUID(),
        role: String = "authenticated"
    ) -> String {
        makeJWT(sub: userID.uuidString.lowercased(), sessionID: sessionID, role: role)
    }

    private func makeJWT(
        sub: String,
        sessionID: UUID = UUID(),
        role: String = "authenticated"
    ) -> String {
        func base64URL(_ object: [String: Any]) -> String {
            let data = try! JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
            return data.base64EncodedString()
                .replacingOccurrences(of: "+", with: "-")
                .replacingOccurrences(of: "/", with: "_")
                .replacingOccurrences(of: "=", with: "")
        }
        let header = base64URL(["alg": "HS256", "typ": "JWT"])
        let payload = base64URL([
            "role": role,
            "session_id": sessionID.uuidString.lowercased(),
            "sub": sub,
        ])
        return "\(header).\(payload).synthetic-signature"
    }

    private func eventually(
        timeout: TimeInterval = 1,
        condition: @escaping @MainActor () async -> Bool
    ) async {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if await condition() { return }
            try? await Task.sleep(for: .milliseconds(10))
        }
        XCTFail("Condition did not become true before timeout")
    }

    private func drainActorTasks() async {
        for _ in 0 ..< 20 {
            await Task.yield()
        }
    }
}

@MainActor
private final class FakeClientAuthSessionProvider: ClientAuthSessionProvider {
    var restored: ClientAuthSession?
    var restoreError: ClientAuthSessionError?
    var signInSession: ClientAuthSession?
    var holdNextRestore = false
    var holdNextSignIn = false
    var holdNextSignOut = false
    var eventsOnNextObserver: [ClientAuthEvent] = []
    private(set) var signInCount = 0
    private(set) var signOutCount = 0
    private(set) var hasPendingRestore = false
    private(set) var hasPendingSignIn = false
    private(set) var hasPendingSignOut = false
    private(set) var hasAuthObserver = false
    private(set) var hasDeliveredEventsOnNextObserver = false
    private var continuation: AsyncStream<ClientAuthEvent>.Continuation?
    private var restoreContinuation: CheckedContinuation<ClientAuthSession?, Error>?
    private var signInContinuation: CheckedContinuation<ClientAuthSession, Error>?
    private var signOutContinuation: CheckedContinuation<Void, Error>?

    init(restored: ClientAuthSession?) {
        self.restored = restored
    }

    func restoreSession() async throws -> ClientAuthSession? {
        if let restoreError { throw restoreError }
        if holdNextRestore {
            holdNextRestore = false
            hasPendingRestore = true
            return try await withCheckedThrowingContinuation { continuation in
                restoreContinuation = continuation
            }
        }
        return restored
    }

    func authEvents() -> AsyncStream<ClientAuthEvent> {
        AsyncStream { continuation in
            hasAuthObserver = true
            self.continuation = continuation
            let events = eventsOnNextObserver
            eventsOnNextObserver = []
            for event in events {
                continuation.yield(event)
            }
            hasDeliveredEventsOnNextObserver = !events.isEmpty
        }
    }

    func signIn(email _: String, password _: String) async throws -> ClientAuthSession {
        signInCount += 1
        guard let signInSession else { throw ClientAuthSessionError.invalid_session }
        if holdNextSignIn {
            holdNextSignIn = false
            hasPendingSignIn = true
            return try await withCheckedThrowingContinuation { continuation in
                signInContinuation = continuation
            }
        }
        return signInSession
    }

    func signOut() async throws {
        signOutCount += 1
        if holdNextSignOut {
            holdNextSignOut = false
            hasPendingSignOut = true
            try await withCheckedThrowingContinuation { continuation in
                signOutContinuation = continuation
            }
        }
    }

    func send(_ event: ClientAuthEvent) {
        continuation?.yield(event)
    }

    func resumePendingRestore() {
        hasPendingRestore = false
        restoreContinuation?.resume(returning: restored)
        restoreContinuation = nil
    }

    func resumePendingSignIn() {
        guard let signInSession else { return }
        hasPendingSignIn = false
        signInContinuation?.resume(returning: signInSession)
        signInContinuation = nil
    }

    func resumePendingSignOut() {
        hasPendingSignOut = false
        signOutContinuation?.resume()
        signOutContinuation = nil
    }
}
