import Foundation

enum APIError: Error, LocalizedError {
    case network(String)
    case unauthorized
    case tokenExpired
    case server(statusCode: Int, message: String)
    case decoding(String)
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .network(let message):
            return "Lỗi mạng: \(message)"
        case .unauthorized:
            return "Sai email hoặc mật khẩu."
        case .tokenExpired:
            return "Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại."
        case .server(let code, let message):
            return "Lỗi máy chủ (\(code)): \(message)"
        case .decoding(let message):
            return "Không đọc được dữ liệu: \(message)"
        case .unknown(let message):
            return message
        }
    }
}

/// Client for the official Exness Partnership API.
/// Base URL: https://my.exnessaffiliates.com/api
/// Auth: POST /auth/ {email, password} -> {token}, then header "Authorization: JWT <token>"
final class APIClient {

    static let baseURLString = "https://my.exnessaffiliates.com/api"

    private let session: URLSession
    private let decoder = JSONDecoder()

    /// Called when a 401 is received so the session layer can re-login.
    var onTokenExpired: (() async -> Bool)?

    init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: - Auth

    /// Logs in with email/password and returns the JWT token.
    /// Tries the v1 endpoint first, then falls back to v2.
    func login(email: String, password: String) async throws -> String {
        let body: [String: String] = ["email": email, "password": password]
        for path in ["/auth/", "/v2/auth/"] {
            do {
                let data = try await postRaw(path: path, body: body, token: nil)
                let response = try decoder.decode(AuthResponse.self, from: data)
                if let token = response.token, !token.isEmpty {
                    return token
                }
            } catch let error as APIError {
                if case .unauthorized = error {
                    throw error
                }
                // Try the next endpoint on other failures.
                continue
            } catch {
                continue
            }
        }
        throw APIError.unauthorized
    }

    // MARK: - Partner

    func fetchSummary(token: String) async throws -> [String: Any] {
        let data = try await getRaw(path: "/partner/summary/", token: token)
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw APIError.decoding("Summary không phải JSON object")
        }
        return json
    }

    func fetchDefaultLink(token: String) async throws -> DefaultLink {
        try await getDecoded(path: "/partner/default_link/", token: token)
    }

    func fetchLinks(token: String) async throws -> LinksResponse {
        try await getDecoded(path: "/partner/links/", token: token)
    }

    func checkAffiliation(email: String, token: String) async throws -> AffiliationResponse {
        try await postDecoded(path: "/partner/affiliation/", body: ["email": email], token: token)
    }

    // MARK: - Wallet

    func fetchWalletAccounts(token: String) async throws -> WalletAccountsResponse {
        try await getDecoded(path: "/wallet/accounts/", token: token)
    }

    // MARK: - Reports

    func fetchRewards(token: String,
                      page: Int = 1,
                      pageSize: Int = 50,
                      dateFrom: String? = nil,
                      dateTo: String? = nil,
                      clientAccount: String? = nil,
                      clientUid: String? = nil) async throws -> RewardsResponse {
        var query: [String: String] = [
            "page": "\(page)",
            "page_size": "\(pageSize)",
            "ordering": "-reward_datetime"
        ]
        if let dateFrom = dateFrom { query["date_from"] = dateFrom }
        if let dateTo = dateTo { query["date_to"] = dateTo }
        if let clientAccount = clientAccount, !clientAccount.isEmpty { query["client_account"] = clientAccount }
        if let clientUid = clientUid, !clientUid.isEmpty { query["client_uid"] = clientUid }
        return try await getDecoded(path: "/reports/rewards/", query: query, token: token)
    }

    func fetchRewardsByDay(token: String, dateFrom: String, dateTo: String) async throws -> ByDayResponse {
        try await getDecoded(path: "/reports/rewards/byday/",
                             query: ["date_from": dateFrom, "date_to": dateTo],
                             token: token)
    }

    func fetchSecondLevelRewards(token: String, page: Int = 1, pageSize: Int = 50) async throws -> RewardsResponse {
        try await getDecoded(path: "/reports/rewards/secondlevel/",
                             query: ["page": "\(page)", "page_size": "\(pageSize)"],
                             token: token)
    }

    func fetchClients(token: String, page: Int = 1, pageSize: Int = 50) async throws -> ClientsResponse {
        try await getDecoded(path: "/v2/reports/clients/",
                             query: ["page": "\(page)", "page_size": "\(pageSize)"],
                             token: token)
    }

    // MARK: - Campaigns & rebates

    func fetchCampaigns(token: String) async throws -> CampaignsResponse {
        try await getDecoded(path: "/v2/campaigns/", token: token)
    }

    func fetchRebateGroups(token: String) async throws -> RebateGroupsResponse {
        try await getDecoded(path: "/v2/autorebates/groups/", token: token)
    }

    func fetchAutoRebates(token: String, page: Int = 1, pageSize: Int = 50) async throws -> AutoRebatesResponse {
        try await getDecoded(path: "/v2/autorebates/",
                             query: ["page": "\(page)", "page_size": "\(pageSize)"],
                             token: token)
    }

    // MARK: - Low level helpers

    func getDecoded<T: Decodable>(path: String, query: [String: String] = [:], token: String) async throws -> T {
        let data = try await getRaw(path: path, query: query, token: token)
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError.decoding(error.localizedDescription)
        }
    }

    func postDecoded<T: Decodable>(path: String, body: [String: String], token: String) async throws -> T {
        let data = try await postRaw(path: path, body: body, token: token)
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError.decoding(error.localizedDescription)
        }
    }

    func getRaw(path: String, query: [String: String] = [:], token: String) async throws -> Data {
        var components = URLComponents(string: Self.baseURLString + path)
        if !query.isEmpty {
            components?.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        guard let url = components?.url else {
            throw APIError.unknown("URL không hợp lệ")
        }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("JWT \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 30
        return try await perform(request: request, token: token, isRetry: false)
    }

    func postRaw(path: String, body: [String: String], token: String?) async throws -> Data {
        guard let url = URL(string: Self.baseURLString + path) else {
            throw APIError.unknown("URL không hợp lệ")
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let token = token {
            request.setValue("JWT \(token)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.timeoutInterval = 30
        return try await perform(request: request, token: token, isRetry: false)
    }

    private func perform(request: URLRequest, token: String?, isRetry: Bool) async throws -> Data {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw APIError.network(error.localizedDescription)
        }
        guard let http = response as? HTTPURLResponse else {
            throw APIError.network("Không nhận được phản hồi từ máy chủ")
        }
        switch http.statusCode {
        case 200..<300:
            return data
        case 401:
            // Token expired / invalid: try to re-login once with stored credentials.
            if !isRetry, token != nil, let handler = onTokenExpired, await handler() {
                if let newToken = KeychainHelper.read(forKey: KeychainHelper.tokenKey),
                   newToken != token {
                    var retryRequest = request
                    retryRequest.setValue("JWT \(newToken)", forHTTPHeaderField: "Authorization")
                    return try await perform(request: retryRequest, token: newToken, isRetry: true)
                }
            }
            throw APIError.tokenExpired
        case 403:
            throw APIError.server(statusCode: 403, message: "Không có quyền truy cập")
        case 429:
            throw APIError.server(statusCode: 429, message: "Quá nhiều yêu cầu, thử lại sau")
        default:
            let message = extractErrorMessage(from: data) ?? "HTTP \(http.statusCode)"
            throw APIError.server(statusCode: http.statusCode, message: message)
        }
    }

    private func extractErrorMessage(from data: Data) -> String? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        if let detail = json["detail"] as? String { return detail }
        if let message = json["message"] as? String { return message }
        if let nonField = json["non_field_errors"] as? [String], let first = nonField.first { return first }
        return nil
    }
}
