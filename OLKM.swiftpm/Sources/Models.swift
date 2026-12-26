import Foundation

// MARK: - 用户资料

struct UserProfile: Codable, Identifiable, Equatable {
    let id: String
    let username: String
    let nickname: String
    let email: String?
    let emailVerified: Bool
    let avatarUrl: String?
    let status: String
    let twoFactorEnabled: Bool
    let createdAt: String?
    let lastLoginAt: String?
}

// MARK: - 令牌

struct TokenBundle: Codable {
    let tokenType: String?
    let accessToken: String
    let expiresIn: Int?
    let refreshToken: String
    let refreshExpiresIn: Int?
    let user: UserProfile?
}

// MARK: - 验证码投递

struct EmailCodeDelivery: Codable {
    let maskedEmail: String?
    let expiresInSeconds: Int?
    let cooldownSeconds: Int?
    let mailConfigured: Bool?
    let devCode: String?
}

struct SendCodeResult: Codable {
    let sent: Bool?
    let message: String?
    let maskedEmail: String?
    let expiresInSeconds: Int?
    let cooldownSeconds: Int?
    let mailConfigured: Bool?
    let devCode: String?
}

// MARK: - 注册

struct RegisterResult: Codable {
    let requiresEmailVerification: Bool?
    let delivery: EmailCodeDelivery?
}

struct VerifyEmailResult: Codable {
    let user: UserProfile?
}

// MARK: - 登录

struct LoginResult: Codable {
    let requiresVerification: Bool
    let pendingToken: String?
    let delivery: EmailCodeDelivery?
    let tokenType: String?
    let accessToken: String?
    let expiresIn: Int?
    let refreshToken: String?
    let refreshExpiresIn: Int?
    let user: UserProfile?
}

// MARK: - 配置

struct ClientConfig: Codable {
    let clientId: String?
    let accessTokenTtlSeconds: Int?
    let refreshTokenTtlSeconds: Int?
    let latestVersion: String?
    let minSupportedVersion: String?
    let apiBasePath: String?
}

struct VersionCheckResult: Codable {
    let platform: String?
    let currentVersion: String?
    let latestVersion: String?
    let minSupportedVersion: String?
    let mustUpgrade: Bool?
    let updateUrl: String?
    let releaseNotes: String?
}

// MARK: - 设备会话

struct SessionItem: Codable, Identifiable {
    let id: String
    let ip: String?
    let userAgent: String?
    let browser: String?
    let os: String?
    let device: String?
    let location: String?
    let lastActiveAt: String?
    let createdAt: String?
    let expiresAt: String?
    let current: Bool?

    var displayName: String {
        if current == true { return "当前设备" }
        let parts = [os, device, browser].compactMap { $0 }.filter { !$0.isEmpty }
        if parts.isEmpty { return "未知设备" }
        return parts.joined(separator: " · ")
    }
}

struct SessionList: Codable {
    let items: [SessionItem]
}

// MARK: - 商城

struct MallApp: Codable, Identifiable {
    let id: String
    let name: String
    let description: String?
    let paidSummary: String?
    let iconUrl: String?
    let appUrl: String?
    let clientId: String?
    let pricingType: String?
    let price: Double?
    let developerName: String?
    let owned: Bool?
    let entitlementSource: String?
    let grantedAt: String?

    var priceText: String {
        if let price, price > 0 {
            return "¥" + String(format: "%.2f", price)
        }
        return "免费"
    }
}

struct MallList: Codable {
    let items: [MallApp]
}

struct RedeemApp: Codable {
    let id: String?
    let name: String?
    let description: String?
    let paidSummary: String?
    let iconUrl: String?
    let appUrl: String?
    let pricingType: String?
    let price: Double?
    let developerName: String?
    let owned: Bool?
    let entitlementSource: String?
    let grantedAt: String?
}

struct RedeemEntitlement: Codable {
    let source: String?
    let grantedAt: String?
}

struct RedeemResult: Codable {
    let success: Bool
    let message: String?
    let app: RedeemApp?
    let entitlement: RedeemEntitlement?
}

// MARK: - 已拥有

struct OwnedApp: Codable, Identifiable {
    let appId: String
    let name: String
    let iconUrl: String?
    let appUrl: String?
    let description: String?
    let paidSummary: String?
    let pricingType: String?
    let price: Double?
    let source: String?
    let grantedAt: String?

    var id: String { appId }
}

struct OwnedList: Codable {
    let items: [OwnedApp]
}

// MARK: - 活动日志

struct ActivityLogItem: Codable, Identifiable {
    let id: String
    let action: String
    let actionLabel: String?
    let ip: String?
    let browser: String?
    let os: String?
    let device: String?
    let location: String?
    let status: String?
    let detail: String?
    let appId: String?
    let createdAt: String?
}

struct ActivityLogPage: Codable {
    let items: [ActivityLogItem]
    let total: Int
    let page: Int
    let pageSize: Int
}

// MARK: - 通用

struct SimpleSuccess: Codable {
    let success: Bool?
    let revoked: Int?
}
