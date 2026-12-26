import Foundation

enum APIError: LocalizedError {
    case http(status: Int, code: String, message: String)
    case transport(String)
    case decoding(String)

    var errorDescription: String? {
        switch self {
        case let .http(status, code, message):
            if !message.isEmpty { return message }
            return "请求失败（\(status) \(code)）"
        case let .transport(text):
            return text
        case let .decoding(text):
            return "数据解析失败：\(text)"
        }
    }

    var code: String {
        if case let .http(_, code, _) = self { return code }
        return ""
    }

    var isTokenExpired: Bool { code == "TOKEN_EXPIRED" }
    var isRefreshInvalid: Bool {
        code == "REFRESH_TOKEN_INVALID" || code == "REFRESH_TOKEN_EXPIRED"
    }
}

actor TokenRefresher {
    static let shared = TokenRefresher()
    private var task: Task<TokenBundle, Error>?

    func refresh() async throws -> TokenBundle {
        if let task { return try await task.value }
        let newTask = Task<TokenBundle, Error> {
            try await APIClient.shared.performRefresh()
        }
        task = newTask
        defer { task = nil }
        return try await newTask.value
    }
}

final class APIClient {
    static let shared = APIClient()

    let root = "https://dcn1ow9br67n.doubaoapps.com/app/app_17kt59rsmc4"
    let clientId = "olkm-ios-app"
    let clientKey = "olkm-ios-client-key-2026-v1"
    let clientVersion = "1.0.0"

    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 25
        config.timeoutIntervalForResource = 40
        config.httpAdditionalHeaders = ["Accept": "application/json"]
        session = URLSession(configuration: config)
    }

    // MARK: - 公开请求方法

    func get<T: Decodable>(_ path: String, as type: T.Type, auth: Bool = true) async throws -> T {
        let data = try await raw(path: path, method: "GET", body: nil, auth: auth, allowRefresh: true)
        return try decode(data, as: type)
    }

    func post<T: Decodable>(_ path: String, body: [String: Any]?, as type: T.Type, auth: Bool = true) async throws -> T {
        let data = try await raw(path: path, method: "POST", body: body, auth: auth, allowRefresh: true)
        return try decode(data, as: type)
    }

    func postNoContent(_ path: String, body: [String: Any]?, auth: Bool = true) async throws {
        _ = try await raw(path: path, method: "POST", body: body, auth: auth, allowRefresh: true)
    }

    // MARK: - 刷新

    func performRefresh() async throws -> TokenBundle {
        guard let refresh = TokenStore.shared.refreshToken, !refresh.isEmpty else {
            throw APIError.http(status: 401, code: "REFRESH_TOKEN_INVALID", message: "登录已失效，请重新登录")
        }
        let data = try await raw(
            path: "/api/client/auth/refresh",
            method: "POST",
            body: ["refreshToken": refresh],
            auth: false,
            allowRefresh: false
        )
        let bundle = try decode(data, as: TokenBundle.self)
        TokenStore.shared.save(tokens: bundle)
        return bundle
    }

    // MARK: - 底层

    private func buildURL(_ path: String) -> URL? {
        URL(string: root + path)
    }

    private func makeRequest(path: String, method: String, body: [String: Any]?, auth: Bool) throws -> URLRequest {
        guard let url = buildURL(path) else {
            throw APIError.transport("接口地址无效")
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue(clientId, forHTTPHeaderField: "x-olkm-client-id")
        request.setValue(clientKey, forHTTPHeaderField: "x-olkm-client-key")
        request.setValue(TokenStore.shared.deviceId, forHTTPHeaderField: "x-olkm-device-id")
        request.setValue("ipados", forHTTPHeaderField: "x-olkm-platform")
        request.setValue(clientVersion, forHTTPHeaderField: "x-olkm-client-version")

        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body, options: [])
        } else if method == "POST" {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = Data("{}".utf8)
        }

        if auth, let token = TokenStore.shared.accessToken, !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        return request
    }

    private func raw(path: String, method: String, body: [String: Any]?, auth: Bool, allowRefresh: Bool) async throws -> Data {
        let request = try makeRequest(path: path, method: method, body: body, auth: auth)

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw APIError.transport("网络连接失败，请检查网络后重试")
        }

        guard let http = response as? HTTPURLResponse else {
            throw APIError.transport("服务器响应异常")
        }

        if (200...299).contains(http.statusCode) {
            return data
        }

        // 403 可能是网关返回的纯文本
        if http.statusCode == 403, jsonError(data) == nil {
            throw APIError.http(status: 403, code: "FORBIDDEN", message: "客户端身份校验失败，请确认使用官方客户端")
        }

        let parsed = jsonError(data)
        let code = parsed?.code ?? "HTTP_\(http.statusCode)"
        let message = parsed?.message ?? "请求失败（\(http.statusCode)）"

        // 访问令牌过期，尝试刷新后重试一次
        if auth, allowRefresh, http.statusCode == 401, code == "TOKEN_EXPIRED" {
            do {
                _ = try await TokenRefresher.shared.refresh()
                return try await raw(path: path, method: method, body: body, auth: auth, allowRefresh: false)
            } catch {
                TokenStore.shared.clear()
                if let apiError = error as? APIError {
                    throw apiError
                }
                throw APIError.http(status: 401, code: "TOKEN_EXPIRED", message: "登录已过期，请重新登录")
            }
        }

        throw APIError.http(status: http.statusCode, code: code, message: message)
    }

    private func jsonError(_ data: Data) -> (code: String, message: String)? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        let errorObject = (object["error"] as? [String: Any]) ?? object
        let code = (errorObject["code"] as? String) ?? (object["code"] as? String)
        var message = (errorObject["message"] as? String) ?? (object["message"] as? String) ?? ""

        // details 里可能带字段级中文提示
        if let details = errorObject["details"] as? String,
           let detailData = details.data(using: .utf8),
           let detailObject = try? JSONSerialization.jsonObject(with: detailData) as? [String: Any],
           let messages = detailObject["message"] as? [String],
           let first = messages.first,
           !first.isEmpty {
            message = first
        }

        guard let code, !code.isEmpty || !message.isEmpty else { return nil }
        return (code, message)
    }

    private func decode<T: Decodable>(_ data: Data, as type: T.Type) throws -> T {
        if data.isEmpty {
            throw APIError.decoding("响应为空")
        }
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw APIError.decoding(error.localizedDescription)
        }
    }
}
