import Foundation

struct ClientAuthEnvironment: Sendable, Equatable {
    let supabaseURL: URL
    let supabasePublishableKey: String
    let relayURL: URL

    init(
        supabaseURL: URL,
        supabasePublishableKey: String,
        relayURL: URL
    ) throws {
        guard Self.isSecureEndpoint(supabaseURL), Self.isSecureEndpoint(relayURL) else {
            throw ClientAuthEnvironmentError.invalidURL("endpoint")
        }
        self.supabaseURL = supabaseURL
        self.supabasePublishableKey = try Self.validatedPublishableKey(
            supabasePublishableKey
        )
        self.relayURL = relayURL
    }

    static func load(
        bundle: Bundle = .main,
        process: ProcessInfo = .processInfo
    ) throws -> ClientAuthEnvironment {
        let supabaseURL = try requiredURL(
            named: "RMP_SUPABASE_URL",
            bundle: bundle,
            process: process
        )
        let publishableKey = try requiredValue(
            named: "RMP_SUPABASE_PUBLISHABLE_KEY",
            bundle: bundle,
            process: process
        )
        let relayURL = try requiredURL(
            named: "RMP_RELAY_URL",
            bundle: bundle,
            process: process
        )
        return try ClientAuthEnvironment(
            supabaseURL: supabaseURL,
            supabasePublishableKey: publishableKey,
            relayURL: relayURL
        )
    }

    nonisolated static func validatedPublishableKey(_ raw: String) throws -> String {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("sb_publishable_") {
            let suffix = String(value.dropFirst("sb_publishable_".count))
            guard suffix.range(
                of: "^[A-Za-z0-9_-]{16,}$",
                options: .regularExpression
            ) != nil else {
                throw ClientAuthEnvironmentError.invalidPublishableKey
            }
            return value
        }

        let parts = value.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3,
              let payload = decodeBase64URL(String(parts[1])),
              let object = try? JSONSerialization.jsonObject(with: payload) as? [String: Any],
              let role = object["role"] as? String,
              role == "anon"
        else {
            throw ClientAuthEnvironmentError.invalidPublishableKey
        }
        return value
    }

    private static func requiredValue(
        named name: String,
        bundle: Bundle,
        process: ProcessInfo
    ) throws -> String {
        let bundleValue = bundle.object(forInfoDictionaryKey: name) as? String
        let raw = bundleValue ?? process.environment[name]
        guard let value = raw?.trimmingCharacters(in: .whitespacesAndNewlines),
              !value.isEmpty
        else {
            throw ClientAuthEnvironmentError.missingValue(name)
        }
        return value
    }

    private static func requiredURL(
        named name: String,
        bundle: Bundle,
        process: ProcessInfo
    ) throws -> URL {
        let value = try requiredValue(named: name, bundle: bundle, process: process)
        guard let url = URL(string: value), Self.isSecureEndpoint(url)
        else {
            throw ClientAuthEnvironmentError.invalidURL(name)
        }
        return url
    }

    private static func isSecureEndpoint(_ url: URL) -> Bool {
        url.scheme == "https" && url.host != nil && url.user == nil && url.password == nil
    }

    nonisolated private static func decodeBase64URL(_ value: String) -> Data? {
        var normalized = value
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        normalized.append(String(repeating: "=", count: (4 - normalized.count % 4) % 4))
        return Data(base64Encoded: normalized)
    }
}

enum ClientAuthEnvironmentError: Error, Equatable {
    case missingValue(String)
    case invalidURL(String)
    case invalidPublishableKey
}
