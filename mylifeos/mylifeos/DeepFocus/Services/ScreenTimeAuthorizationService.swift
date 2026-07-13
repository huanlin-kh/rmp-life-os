import Combine
import FamilyControls
import Foundation

@MainActor
final class ScreenTimeAuthorizationService: ObservableObject, DeepFocusAuthorizationProviding {
    @Published private(set) var state: DeepFocusAuthorizationState = .notDetermined

    init() {
        refresh()
    }

    func refresh() {
        switch AuthorizationCenter.shared.authorizationStatus {
        case .notDetermined:
            state = .notDetermined
        case .denied:
            state = .denied
        case .approved:
            state = .approved
        @unknown default:
            state = .notDetermined
        }
    }

    func requestAuthorization() async throws {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            refresh()
            guard state == .approved else {
                throw DeepFocusServiceError.authorizationDenied
            }
        } catch let error as DeepFocusServiceError {
            throw error
        } catch {
            refresh()
            throw DeepFocusServiceError.authorizationFailed(error.localizedDescription)
        }
    }
}
