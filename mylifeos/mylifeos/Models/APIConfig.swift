//
//  APIConfig.swift
//  mylifeos
//
//  AI 接口配置：通用任务走 DeepSeek；调研 / 问诊走南坡万中转站（OpenAI 兼容协议）。
//

import Foundation

enum APIConfig {
    enum AIProvider: String {
        case deepSeek
        case openAI
    }

    enum AIUseCase {
        case general
        case research
        /// 领地 → 阶段 → 关卡 → 关键动作（远征蓝图生成链）
        case blueprint
        /// 新手引导的目标专属战略成长路径，必须走 premium 线路。
        case growthPath
    }

    // MARK: - DeepSeek（general）

    static let deepSeekBaseURL = "https://api.deepseek.com"
    static let deepSeekChatCompletionsURL = "\(deepSeekBaseURL)/v1/chat/completions"
    static let deepSeekChatModel = "deepseek-chat"

    /// 优先使用环境变量 `DEEPSEEK_API_KEY`；仓库内禁止保存真实密钥。
    static let deepSeekAPIKey = ""

    // MARK: - OpenAI-compatible relay（research / blueprint）

    /// 南坡万中转站默认线路；可用 `OPENAI_BASE_URL` 覆盖。
    static let openAIBaseURL = resolvedOpenAIBaseURL()
    static let openAIChatCompletionsURL = "\(openAIBaseURL)/v1/chat/completions"
    static let openAIResponsesURL = "\(openAIBaseURL)/v1/responses"
    static let openAIChatModel = "claude-sonnet-4-6"
    static let openAIBlueprintChatModel = "claude-sonnet-4-6"
    static let openAIGrowthPathChatModel = "claude-opus-4-8"
    static let openAIBlueprintResponsesModel = "claude-sonnet-4-6"

    /// 优先读取 `NANPOWAN_API_KEY`，兼容 `OPENAI_API_KEY` 与 Info.plist 配置。
    static let openAIAPIKey = ""

    static let aiURLSession: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 90
        configuration.timeoutIntervalForResource = 180
        configuration.waitsForConnectivity = true
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: configuration)
    }()

    static let deepSeekURLSession = aiURLSession

    // MARK: - Resolver

    static func chatCompletionsURL(for useCase: AIUseCase) -> String {
        switch provider(for: useCase) {
        case .deepSeek: return deepSeekChatCompletionsURL
        case .openAI: return openAIChatCompletionsURL
        }
    }

    static func chatModel(for useCase: AIUseCase) -> String {
        switch provider(for: useCase) {
        case .deepSeek:
            return deepSeekChatModel
        case .openAI:
            switch useCase {
            case .growthPath:
                let env = ProcessInfo.processInfo.environment["OPENAI_GROWTH_PATH_MODEL"]?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                return env.isEmpty ? openAIGrowthPathChatModel : env
            case .blueprint:
                let env = ProcessInfo.processInfo.environment["OPENAI_BLUEPRINT_MODEL"]?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                return normalizedBlueprintModel(env.isEmpty ? openAIBlueprintChatModel : env)
            case .research:
                let env = ProcessInfo.processInfo.environment["OPENAI_CHAT_MODEL"]?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                return env.isEmpty ? openAIChatModel : env
            case .general:
                return deepSeekChatModel
            }
        }
    }

    static func responsesModel(for useCase: AIUseCase) -> String {
        switch provider(for: useCase) {
        case .deepSeek:
            return deepSeekChatModel
        case .openAI:
            switch useCase {
            case .growthPath:
                let env = ProcessInfo.processInfo.environment["OPENAI_GROWTH_PATH_MODEL"]?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                return env.isEmpty ? openAIGrowthPathChatModel : env
            case .blueprint:
                let env = ProcessInfo.processInfo.environment["OPENAI_BLUEPRINT_MODEL"]?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                return normalizedBlueprintModel(env.isEmpty ? openAIBlueprintResponsesModel : env)
            case .research:
                let env = ProcessInfo.processInfo.environment["OPENAI_CHAT_MODEL"]?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                return env.isEmpty ? openAIChatModel : env
            case .general:
                return deepSeekChatModel
            }
        }
    }

    static func resolvedAPIKey(for useCase: AIUseCase) -> String? {
        switch provider(for: useCase) {
        case .deepSeek: return resolvedDeepSeekAPIKey()
        case .openAI: return resolvedOpenAIAPIKey()
        }
    }

    static func resolvedAPIKey() -> String? {
        resolvedAPIKey(for: .general)
    }

    static func providerLabel(for useCase: AIUseCase) -> String {
        switch provider(for: useCase) {
        case .deepSeek:
            return "DeepSeek"
        case .openAI:
            switch useCase {
            case .growthPath: return "南坡万 Growth Path Strategist AI"
            case .blueprint: return "南坡万 Blueprint AI"
            case .research, .general: return "南坡万 ChatGPT"
            }
        }
    }

    private static func provider(for useCase: AIUseCase) -> AIProvider {
        switch useCase {
        case .general: return .deepSeek
        case .research: return .openAI
        case .growthPath: return .openAI
        case .blueprint:
            return resolvedOpenAIAPIKey() == nil ? .deepSeek : .openAI
        }
    }

    private static func resolvedDeepSeekAPIKey() -> String? {
        let env = ProcessInfo.processInfo.environment["DEEPSEEK_API_KEY"]?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !env.isEmpty { return env }
        let fallback = deepSeekAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
        return fallback.isEmpty ? nil : fallback
    }

    private static func resolvedOpenAIBaseURL() -> String {
        let env = ProcessInfo.processInfo.environment["OPENAI_BASE_URL"]?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let raw = env.isEmpty ? "https://hk.nbwcode.top" : env
        let trimmed = raw.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        if trimmed.hasSuffix("/v1") {
            return String(trimmed.dropLast(3))
        }
        return trimmed
    }

    private static func normalizedBlueprintModel(_ raw: String) -> String {
        let model = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        switch model {
        case "gpt-5-xhigh", "gpt-5.2", "gpt-5.4", "gpt-5.5", "gpt-5.5-xhigh":
            return "claude-sonnet-4-6"
        default:
            return model.isEmpty ? openAIBlueprintResponsesModel : model
        }
    }

    private static func resolvedOpenAIAPIKey() -> String? {
        let relayEnv = ProcessInfo.processInfo.environment["NANPOWAN_API_KEY"]?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !relayEnv.isEmpty { return relayEnv }
        let env = ProcessInfo.processInfo.environment["OPENAI_API_KEY"]?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !env.isEmpty { return env }
        let info = (Bundle.main.object(forInfoDictionaryKey: "OPENAI_API_KEY") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !info.isEmpty, !info.hasPrefix("$(") { return info }
        let camelInfo = (Bundle.main.object(forInfoDictionaryKey: "OpenAIAPIKey") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !camelInfo.isEmpty, !camelInfo.hasPrefix("$(") { return camelInfo }
        let fallback = openAIAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
        return fallback.isEmpty ? nil : fallback
    }

    // MARK: - Errors

    enum AIHTTPError: LocalizedError {
        case missingAPIKey(provider: AIProvider)
        case badStatus(code: Int, summary: String?, provider: AIProvider)
        case transport(underlying: Error, provider: AIProvider)

        var errorDescription: String? {
            switch self {
            case .missingAPIKey(let provider):
                switch provider {
                case .deepSeek:
                    return "未配置 DeepSeek API Key。请在 Xcode Scheme 环境变量设置 DEEPSEEK_API_KEY。"
                case .openAI:
                    return "未配置南坡万中转站 API Key。请在本机 Scheme 环境变量设置 NANPOWAN_API_KEY 或 OPENAI_API_KEY。"
                }
            case .badStatus(let code, let summary, let provider):
                let name = provider == .openAI ? "南坡万中转站" : "DeepSeek"
                let tail = summary.map { " \($0)" } ?? ""
                switch code {
                case 401: return "\(name) 鉴权失败（401）：API Key 无效或已失效。\(tail)"
                case 402, 403: return "\(name) 账户或权限异常（\(code)）。\(tail)"
                case 429: return "\(name) 请求过于频繁（429）。\(tail)"
                default: return "\(name) 接口 HTTP \(code)。\(tail)"
                }
            case .transport(let error, let provider):
                let name = provider == .openAI ? "南坡万中转站" : "DeepSeek"
                if let urlError = error as? URLError {
                    switch urlError.code {
                    case .notConnectedToInternet:
                        return "未连接互联网。请检查 Wi‑Fi / 蜂窝网络。"
                    case .timedOut:
                        return "连接 \(name) 超时，请稍后重试或更换网络。"
                    default:
                        break
                    }
                }
                return "请求 \(name) 失败：\(error.localizedDescription)"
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
              !message.isEmpty
        else { return nil }
        return String(message.prefix(400))
    }

    static func deepSeekErrorSummary(from data: Data) -> String? {
        aiErrorSummary(from: data)
    }
}
