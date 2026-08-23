import Foundation

@objc(RMPRelayURLProtocol)
final class RelayURLProtocol: URLProtocol, @unchecked Sendable {
    static let interceptURL = APIConfig.relayInterceptURL
    private static let handledKey = "RMPRelayURLProtocolHandled"
    private static let maximumRequestBodyBytes = 131_072
    private var relayTask: URLSessionDataTask?
    private var startupTask: Task<Void, Never>?

    override class func canInit(with request: URLRequest) -> Bool {
        request.url?.host == interceptURL.host && URLProtocol.property(forKey: handledKey, in: request) == nil
    }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() { startupTask = Task { [weak self] in await self?.startRelayLoading() } }
    override func stopLoading() { startupTask?.cancel(); relayTask?.cancel() }

    private func startRelayLoading() async {
        do {
            let snapshot = try await RelaySessionAuthority.shared.current()
            let supplied = request.value(forHTTPHeaderField: "x-correlation-id")?.trimmingCharacters(in: .whitespacesAndNewlines)
            let correlationID: String
            if let supplied, !supplied.isEmpty {
                guard UUID(uuidString: supplied) != nil else { throw RelayURLProtocolError.invalidCorrelationID }
                correlationID = supplied.lowercased()
            } else { correlationID = UUID().uuidString.lowercased() }
            let body = try Self.bodyData(from: request)
            let relayRequest = try RelayRequestAdapter.makeRelayRequest(from: body, requestID: UUID(),
                sessionID: snapshot.sessionID, modelProfile: request.value(forHTTPHeaderField: "x-rmp-model-profile") ?? "general")
            var outbound = URLRequest(url: snapshot.relayURL)
            outbound.httpMethod = "POST"; outbound.timeoutInterval = request.timeoutInterval
            outbound.httpBody = try JSONEncoder().encode(relayRequest)
            outbound.setValue("application/json", forHTTPHeaderField: "Content-Type")
            outbound.setValue("Bearer \(snapshot.accessToken)", forHTTPHeaderField: "Authorization")
            outbound.setValue(snapshot.publishableKey, forHTTPHeaderField: "apikey")
            outbound.setValue(correlationID, forHTTPHeaderField: "x-correlation-id")
            let markedRequest = (outbound as NSURLRequest).mutableCopy() as! NSMutableURLRequest
            URLProtocol.setProperty(true, forKey: Self.handledKey, in: markedRequest)
            let configuration = URLSessionConfiguration.ephemeral; configuration.protocolClasses = []
            let session = URLSession(configuration: configuration)
            relayTask = session.dataTask(with: markedRequest as URLRequest) { [weak self] data, response, error in
                guard let self else { return }
                if let error { self.client?.urlProtocol(self, didFailWithError: error); return }
                guard let http = response as? HTTPURLResponse, let data else {
                    self.client?.urlProtocol(self, didFailWithError: RelayURLProtocolError.invalidResponse); return
                }
                Task {
                    await self.finishRelayLoading(
                        data: data,
                        response: http,
                        snapshot: snapshot,
                        correlationID: correlationID
                    )
                }
            }
            relayTask?.resume()
        } catch { client?.urlProtocol(self, didFailWithError: error) }
    }

    static func bodyData(from request: URLRequest) throws -> Data {
        if let body = request.httpBody {
            guard !body.isEmpty, body.count <= maximumRequestBodyBytes else {
                throw RelayURLProtocolError.invalidRequestBody
            }
            return body
        }
        guard let stream = request.httpBodyStream else {
            throw RelayURLProtocolError.invalidRequestBody
        }

        stream.open()
        defer { stream.close() }
        var body = Data()
        var buffer = [UInt8](repeating: 0, count: 4_096)
        while true {
            let count = stream.read(&buffer, maxLength: buffer.count)
            if count < 0 { throw RelayURLProtocolError.invalidRequestBody }
            if count == 0 { break }
            guard body.count + count <= maximumRequestBodyBytes else {
                throw RelayURLProtocolError.invalidRequestBody
            }
            body.append(buffer, count: count)
        }
        guard !body.isEmpty else { throw RelayURLProtocolError.invalidRequestBody }
        return body
    }

    private func finishRelayLoading(
        data: Data,
        response http: HTTPURLResponse,
        snapshot: RelaySessionAuthority.Snapshot,
        correlationID: String
    ) async {
        do {
            let safeError = RelayRequestAdapter.safeError(from: data)
            if !(200 ..< 300).contains(http.statusCode) {
                switch safeError {
                case .UNAUTHORIZED:
                    await RelaySessionAuthority.shared.invalidate(
                        .expired,
                        ifProjectionID: snapshot.projectionID
                    )
                case .REVOKED:
                    await RelaySessionAuthority.shared.invalidate(
                        .revoked,
                        ifProjectionID: snapshot.projectionID
                    )
                default:
                    break
                }
            }
            let output = try (200 ..< 300).contains(http.statusCode)
                ? RelayRequestAdapter.makeLegacyResponse(from: data)
                : JSONEncoder().encode(RelayErrorResponse(error: RelayErrorBody(
                    code: safeError,
                    message: "请求未完成。",
                    correlationId: correlationID
                )))
            let safeResponse = HTTPURLResponse(
                url: Self.interceptURL,
                statusCode: http.statusCode,
                httpVersion: "HTTP/1.1",
                headerFields: ["Content-Type": "application/json", "x-correlation-id": correlationID]
            )!
            client?.urlProtocol(self, didReceive: safeResponse, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: output)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }
}

enum RelayURLProtocolError: LocalizedError {
    case invalidCorrelationID
    case invalidRequestBody
    case invalidResponse
    var errorDescription: String? {
        switch self {
        case .invalidCorrelationID:
            return "Correlation ID 必须是 UUID。"
        case .invalidRequestBody:
            return "Relay 请求内容无效。"
        case .invalidResponse:
            return "Relay 返回无效响应。"
        }
    }
}
