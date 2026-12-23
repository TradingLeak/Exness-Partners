import Foundation
import Combine

/// Holds the login session: JWT token, email, partner info.
/// Token + credentials live in the Keychain, never in UserDefaults.
final class SessionStore: ObservableObject {

    @Published var isLoggedIn: Bool = false
    @Published var email: String = ""
    @Published var partnerCode: String = ""
    @Published var partnerLevel: String = ""
    @Published var partnerName: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    let apiClient = APIClient()

    var token: String? {
        KeychainHelper.read(forKey: KeychainHelper.tokenKey)
    }

    var hasStoredCredentials: Bool {
        KeychainHelper.read(forKey: KeychainHelper.emailKey) != nil
            && KeychainHelper.read(forKey: KeychainHelper.passwordKey) != nil
    }

    init() {
        // Wire automatic re-login when the token expires.
        apiClient.onTokenExpired = { [weak self] in
            await self?.refreshToken() ?? false
        }
        if token != nil, let storedEmail = KeychainHelper.read(forKey: KeychainHelper.emailKey) {
            email = storedEmail
            isLoggedIn = true
        }
    }

    // MARK: - Login / logout

    func login(email: String, password: String, remember: Bool) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let newToken = try await apiClient.login(email: email, password: password)
            KeychainHelper.save(newToken, forKey: KeychainHelper.tokenKey)
            self.email = email
            if remember {
                KeychainHelper.save(email, forKey: KeychainHelper.emailKey)
                KeychainHelper.save(password, forKey: KeychainHelper.passwordKey)
            } else {
                KeychainHelper.delete(forKey: KeychainHelper.emailKey)
                KeychainHelper.delete(forKey: KeychainHelper.passwordKey)
            }
            isLoggedIn = true
            await loadPartnerInfo()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func logout() {
        KeychainHelper.clearAll()
        isLoggedIn = false
        email = ""
        partnerCode = ""
        partnerLevel = ""
        partnerName = ""
        errorMessage = nil
    }

    // MARK: - Token refresh

    /// Re-login with stored credentials. Returns true on success.
    @discardableResult
    func refreshToken() async -> Bool {
        guard let storedEmail = KeychainHelper.read(forKey: KeychainHelper.emailKey),
              let storedPassword = KeychainHelper.read(forKey: KeychainHelper.passwordKey) else {
            return false
        }
        do {
            let newToken = try await apiClient.login(email: storedEmail, password: storedPassword)
            KeychainHelper.save(newToken, forKey: KeychainHelper.tokenKey)
            return true
        } catch {
            return false
        }
    }

    // MARK: - Partner info

    func loadPartnerInfo() async {
        guard let token = token else { return }
        do {
            let summary = try await apiClient.fetchSummary(token: token)
            partnerCode = firstString(summary, keys: ["partner_code", "code", "partnerCode"]) ?? ""
            partnerLevel = firstString(summary, keys: ["level", "partner_level", "reward_schema", "tier", "status"]) ?? ""
            partnerName = firstString(summary, keys: ["name", "partner_name", "full_name", "nickname"]) ?? ""
        } catch {
            // Summary is best-effort; wallet/rewards still work without it.
        }
    }

    private func firstString(_ dict: [String: Any], keys: [String]) -> String? {
        for key in keys {
            if let value = dict[key] as? String, !value.isEmpty {
                return value
            }
            if let value = dict[key] as? NSNumber {
                return value.stringValue
            }
        }
        return nil
    }
}
