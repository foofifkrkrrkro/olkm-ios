import Foundation
import Combine

@MainActor
final class AppSession: ObservableObject {
    @Published var user: UserProfile?
    @Published var loggedIn = false
    @Published var booting = true
    @Published var notice: String?

    func boot() async {
        booting = true
        defer { booting = false }
        guard TokenStore.shared.isLoggedIn else {
            loggedIn = false
            return
        }
        do {
            let profile = try await APIClient.shared.get("/api/auth/profile", as: UserProfile.self)
            user = profile
            loggedIn = true
        } catch {
            TokenStore.shared.clear()
            user = nil
            loggedIn = false
        }
    }

    func apply(tokens: TokenBundle) {
        TokenStore.shared.save(tokens: tokens)
        if let profile = tokens.user {
            user = profile
        }
        loggedIn = true
    }

    func setUser(_ profile: UserProfile) {
        user = profile
        loggedIn = true
    }

    func refreshProfile() async {
        guard loggedIn else { return }
        if let profile = try? await APIClient.shared.get("/api/auth/profile", as: UserProfile.self) {
            user = profile
        }
    }

    func logout() async {
        let refresh = TokenStore.shared.refreshToken
        var body: [String: Any] = [:]
        if let refresh { body["refreshToken"] = refresh }
        try? await APIClient.shared.postNoContent("/api/client/auth/logout", body: body, auth: true)
        TokenStore.shared.clear()
        user = nil
        loggedIn = false
    }

    func handleAuthFailure() {
        TokenStore.shared.clear()
        user = nil
        loggedIn = false
    }
}
