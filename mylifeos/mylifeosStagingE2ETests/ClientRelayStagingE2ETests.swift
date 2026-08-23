import XCTest
@testable import mylifeos

@MainActor
final class ClientRelayStagingE2ETests: XCTestCase {
    func testProductionRootAuthenticatesAndUsesRelayBoundary() async throws {
        let process = ProcessInfo.processInfo
        XCTAssertNil(process.environment["PROVIDER_API_KEY"], "Provider secret must never enter the Client")
        _ = try ClientAuthEnvironment.load(process: process)
        let email = try requiredEnvironment("RMP_STAGING_SYNTHETIC_EMAIL")
        let password = try requiredEnvironment("RMP_STAGING_SYNTHETIC_PASSWORD")
        let expectedStatus = Int(try requiredEnvironment("RMP_STAGING_EXPECTED_HTTP_STATUS"))
        let correlationID = UUID()
        let root = ApplicationCompositionRoot.live()

        await root.clientAuthLifecycle.signIn(email: email, password: password)
        XCTAssertEqual(root.clientAuthLifecycle.state, .authenticated)

        var request = URLRequest(url: APIConfig.relayInterceptURL)
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(correlationID.uuidString.lowercased(), forHTTPHeaderField: "x-correlation-id")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "model": "general",
            "messages": [["role": "user", "content": "Synthetic staging boundary check"]],
        ])

        let (data, response) = try await APIConfig.aiURLSession.data(for: request)
        let http = try XCTUnwrap(response as? HTTPURLResponse)
        XCTAssertEqual(http.statusCode, expectedStatus)
        XCTAssertEqual(http.value(forHTTPHeaderField: "x-correlation-id"), correlationID.uuidString.lowercased())
        XCTAssertFalse(data.isEmpty)

        await root.clientAuthLifecycle.signOut()
        XCTAssertEqual(root.clientAuthLifecycle.state, .unauthenticated)
    }

    private func requiredEnvironment(_ name: String) throws -> String {
        guard let value = ProcessInfo.processInfo.environment[name]?.trimmingCharacters(in: .whitespacesAndNewlines),
              !value.isEmpty
        else {
            throw StagingE2EInputError.missing(name)
        }
        return value
    }
}

private enum StagingE2EInputError: Error, Equatable {
    case missing(String)
}
