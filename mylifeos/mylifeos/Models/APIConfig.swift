import Foundation

enum APIConfig {
    enum AIProvider: String { case deepSeek; case openAI }
    enum AIUseCase {
        case general
        case research
        case blueprint
        case growthPath
    }

    private static let relayReadinessMarker = "relay-session"
    static let relayInterceptURL = URL(string: "https://relay.rmp.invalid/v1/generate")!
    static let deepSeekChatModel = "general"
    static let deepSeekChatCompletionsURL = relayInterceptURL.absoluteString

    static let aiURLSession: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 90
        configuration.timeoutIntervalForResource = 180
        configuration.waitsForConnectivity = true
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        guard let relayProtocolClass = NSClassFromString("RMPRelayURLProtocol") as? URLProtocol.Type else {
            preconditionFailure("Relay URL loading boundary is unavailable.")
        }
        configuration.protocolClasses = [relayProtocolClass]
        return URLSession(configuration: configuration)
    }()
    static let deepSeekURLSession = aiURLSession

    static func chatCompletionsURL(for useCase: AIUseCase) -> String {
        return relayInterceptURL.absoluteString
    }
    static func chatModel(for useCase: AIUseCase) -> String {
        switch useCase {
        case .general: return "general"
        case .research: return "research"
        case .blueprint: return "blueprint"
        case .growthPath: return "growth-path"
        }
    }
    static func responsesModel(for useCase: AIUseCase) -> String { chatModel(for: useCase) }
    static func resolvedAPIKey(for useCase: AIUseCase) -> String? { relayReadinessMarker }
    static func resolvedAPIKey() -> String? { resolvedAPIKey(for: .general) }
    static func providerLabel(for useCase: AIUseCase) -> String {
        switch useCase {
        case .general: return "RMP Relay"
        case .research: return "RMP Relay Research"
        case .blueprint: return "RMP Relay Blueprint"
        case .growthPath: return "RMP Relay Growth Path"
        }
    }

    enum AIHTTPError: LocalizedError {
        case missingAPIKey(provider: AIProvider)
        case badStatus(code: Int, summary: String?, provider: AIProvider)
        case transport(underlying: Error, provider: AIProvider)

        var errorDescription: String? {
            switch self {
            case .missingAPIKey: return "Relay 会话尚未配置。"
            case .badStatus(let code, let summary, _):
                let tail = summary.map { " \($0)" } ?? ""
                switch code {
                case 401: return "认证失败（401）。\(tail)"
                case 403: return "授权拒绝（403）。\(tail)"
                case 409: return "请求正在安全处理中（409）。\(tail)"
                case 429: return "请求额度不足（429）。\(tail)"
                case 499: return "请求已取消（499）。\(tail)"
                case 502: return "上游结果未通过校验（502）。\(tail)"
                case 504: return "请求超时（504）。\(tail)"
                default: return "Relay 暂时不可用（\(code)）。\(tail)"
                }
            case .transport(let error, _):
                if let urlError = error as? URLError {
                    switch urlError.code {
                    case .notConnectedToInternet: return "未连接互联网。"
                    case .timedOut: return "连接 Relay 超时。"
                    case .cancelled: return "请求已取消。"
                    default: break
                    }
                }
                return "Relay 请求失败：\(error.localizedDescription)"
            }
        }
    }
    typealias DeepSeekHTTPError = AIHTTPError

    static func aiErrorSummary(from data: Data) -> String? {
        struct ErrorEnvelope: Decodable {
            struct ErrorBody: Decodable { let message: String? }
            let error: ErrorBody?
        }
        guard let envelope = try? JSONDecoder().decode(ErrorEnvelope.self, from: data),
              let message = envelope.error?.message?.trimmingCharacters(in: .whitespacesAndNewlines),
              !message.isEmpty else { return nil }
        return String(message.prefix(400))
    }
    static func deepSeekErrorSummary(from data: Data) -> String? { aiErrorSummary(from: data) }
}
