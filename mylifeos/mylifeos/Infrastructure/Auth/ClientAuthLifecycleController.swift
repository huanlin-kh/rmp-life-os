import Combine
import Foundation

@MainActor
final class ClientAuthLifecycleController: ObservableObject {
    enum State: Equatable {
        case idle
        case restoring
        case authenticating
        case authenticated
        case unauthenticated
        case failClosed(String)
        case suspended
    }

    // These names are also the deterministic lifecycle matrix identities.
    enum Boundary: String, CaseIterable {
        case cold_start_valid_session
        case cold_start_missing_session
        case refresh_valid_session
        case refresh_invalid_session
        case sign_out
        case revocation
        case expiry
        case background
        case restart
    }

    @Published private(set) var state: State = .idle

    private let provider: any ClientAuthSessionProvider
    private let relayAuthority: RelaySessionAuthority
    private let environment: ClientAuthEnvironment?
    private var eventTask: Task<Void, Never>?
    private var relayInvalidationTask: Task<Void, Never>?
    private var generation = 0
    private var explicitAuthorityGeneration: Int?
    private var operationGeneration: UInt64 = 0

    private struct Operation: Equatable {
        let generation: UInt64
        let projectionID: UInt64
    }

    init(
        provider: any ClientAuthSessionProvider,
        environment: ClientAuthEnvironment?,
        relayAuthority: RelaySessionAuthority = .shared
    ) {
        self.provider = provider
        self.environment = environment
        self.relayAuthority = relayAuthority
    }

    static func live() -> ClientAuthLifecycleController {
        do {
            let environment = try ClientAuthEnvironment.load()
            return ClientAuthLifecycleController(
                provider: SupabaseAuthSessionAdapter(environment: environment),
                environment: environment
            )
        } catch {
            return ClientAuthLifecycleController(
                provider: UnavailableClientAuthSessionProvider(),
                environment: nil
            )
        }
    }

    func restoreClientAuthSession() async {
        generation += 1
        let currentGeneration = generation
        let operation = await beginOperation(clearCurrent: true)
        state = .restoring
        startObservingEvents(for: currentGeneration)
        do {
            guard let session = try await provider.restoreSession() else {
                await clear(
                    boundary: .cold_start_missing_session,
                    state: .unauthenticated,
                    operation: operation
                )
                return
            }
            try await configure(session, boundary: .cold_start_valid_session, operation: operation)
        } catch let error as ClientAuthSessionError {
            await clear(
                boundary: boundary(for: error),
                state: .failClosed(String(describing: error)),
                operation: operation
            )
        } catch {
            await clear(
                boundary: .refresh_invalid_session,
                state: .failClosed("invalid_session"),
                operation: operation
            )
        }
    }

    func signIn(email: String, password: String) async {
        generation += 1
        let currentGeneration = generation
        let operation = await beginOperation(clearCurrent: true)
        state = .authenticating
        do {
            let session = try await provider.signIn(email: email, password: password)
            try await configure(session, boundary: .cold_start_valid_session, operation: operation)
            guard isCurrent(operation), state == .authenticated else { return }
            explicitAuthorityGeneration = currentGeneration
            startObservingEvents(for: currentGeneration)
        } catch let error as ClientAuthSessionError {
            await clear(
                boundary: boundary(for: error),
                state: .failClosed(String(describing: error)),
                operation: operation
            )
        } catch {
            await clear(
                boundary: .refresh_invalid_session,
                state: .failClosed("invalid_session"),
                operation: operation
            )
        }
    }

    func signOut() async {
        endObservationEpoch()
        let operation = await beginOperation(clearCurrent: true)
        do {
            try await provider.signOut()
            await clear(boundary: .sign_out, state: .unauthenticated, operation: operation)
        } catch {
            await clear(boundary: .sign_out, state: .failClosed("sign_out_failed"), operation: operation)
        }
    }

    func suspendClientAuthSession() async {
        generation += 1
        eventTask?.cancel()
        eventTask = nil
        relayInvalidationTask?.cancel()
        relayInvalidationTask = nil
        operationGeneration &+= 1
        state = .suspended
        _ = await relayAuthority.beginTransition(clearCurrent: true)
    }

    func destroyClientAuthSession() async {
        generation += 1
        eventTask?.cancel()
        eventTask = nil
        relayInvalidationTask?.cancel()
        relayInvalidationTask = nil
        operationGeneration &+= 1
        state = .unauthenticated
        await relayAuthority.invalidate(.signedOut)
    }

    private func startObservingEvents(for observedGeneration: Int) {
        eventTask?.cancel()
        let events = provider.authEvents()
        eventTask = Task { @MainActor [weak self] in
            for await event in events {
                guard let self, self.generation == observedGeneration else { return }
                await self.consume(event, observedGeneration: observedGeneration)
            }
        }
        relayInvalidationTask?.cancel()
        relayInvalidationTask = Task { @MainActor [weak self] in
            guard let self else { return }
            let invalidations = await self.relayAuthority.invalidationEvents()
            for await invalidation in invalidations {
                guard self.generation == observedGeneration else { return }
                await self.consume(invalidation)
            }
        }
    }

    private func consume(_ invalidation: RelaySessionInvalidation) async {
        switch invalidation {
        case .revoked, .signedOut:
            endObservationEpoch()
        case .expired:
            break
        }
        let operation = await beginOperation(clearCurrent: true)
        switch invalidation {
        case .expired:
            await clear(boundary: .expiry, state: .failClosed("expired_session"), operation: operation)
        case .revoked:
            await clear(boundary: .revocation, state: .failClosed("revoked"), operation: operation)
        case .signedOut:
            await clear(boundary: .sign_out, state: .unauthenticated, operation: operation)
        }
    }

    private func consume(_ event: ClientAuthEvent, observedGeneration: Int) async {
        if case .initialSession = event,
           explicitAuthorityGeneration == observedGeneration
        {
            return
        }
        switch event {
        case .initialSession(nil), .signedOut, .userDeleted, .invalidSession:
            endObservationEpoch()
        default:
            break
        }
        let clearCurrent: Bool
        switch event {
        case .tokenRefreshed:
            clearCurrent = false
        default:
            clearCurrent = true
        }
        let operation = await beginOperation(clearCurrent: clearCurrent)
        do {
            switch event {
            case let .initialSession(session):
                if let session {
                    try await configure(
                        session,
                        boundary: .cold_start_valid_session,
                        operation: operation
                    )
                } else {
                    await clear(
                        boundary: .cold_start_missing_session,
                        state: .unauthenticated,
                        operation: operation
                    )
                }
            case let .signedIn(session):
                try await configure(session, boundary: .cold_start_valid_session, operation: operation)
            case let .tokenRefreshed(session):
                try await configure(session, boundary: .refresh_valid_session, operation: operation)
            case .signedOut, .userDeleted:
                await clear(boundary: .sign_out, state: .unauthenticated, operation: operation)
            case .invalidSession:
                await clear(
                    boundary: .refresh_invalid_session,
                    state: .failClosed("invalid_session"),
                    operation: operation
                )
            }
        } catch let error as ClientAuthSessionError {
            await clear(
                boundary: boundary(for: error),
                state: .failClosed(String(describing: error)),
                operation: operation
            )
        } catch {
            await clear(
                boundary: .refresh_invalid_session,
                state: .failClosed("invalid_session"),
                operation: operation
            )
        }
    }

    private func beginOperation(clearCurrent: Bool) async -> Operation {
        operationGeneration &+= 1
        let generation = operationGeneration
        let projectionID = await relayAuthority.beginTransition(clearCurrent: clearCurrent)
        return Operation(generation: generation, projectionID: projectionID)
    }

    private func endObservationEpoch() {
        generation += 1
        eventTask?.cancel()
        eventTask = nil
        relayInvalidationTask?.cancel()
        relayInvalidationTask = nil
    }

    private func isCurrent(_ operation: Operation) -> Bool {
        operation.generation == operationGeneration
    }

    private func configure(
        _ session: ClientAuthSession,
        boundary: Boundary,
        operation: Operation
    ) async throws {
        guard isCurrent(operation) else { return }
        guard let environment else { throw ClientAuthSessionError.invalid_session }
        guard session.expiresAt > Date() else { throw ClientAuthSessionError.expired_session }
        let configured = try await relayAuthority.configure(
            relayURL: environment.relayURL,
            accessToken: session.accessToken,
            publishableKey: environment.supabasePublishableKey,
            userID: session.userID,
            sessionID: session.sessionID,
            expiresAt: session.expiresAt,
            projectionID: operation.projectionID
        )
        guard configured, isCurrent(operation) else {
            _ = await relayAuthority.clear(ifProjectionID: operation.projectionID)
            return
        }
        _ = boundary
        state = .authenticated
    }

    private func clear(boundary: Boundary, state nextState: State, operation: Operation) async {
        guard isCurrent(operation) else { return }
        _ = boundary
        _ = await relayAuthority.clear(ifProjectionID: operation.projectionID)
        guard isCurrent(operation) else { return }
        state = nextState
    }

    private func boundary(for error: ClientAuthSessionError) -> Boundary {
        switch error {
        case .invalid_session: return .refresh_invalid_session
        case .expired_session: return .expiry
        }
    }
}
