import SwiftUI

struct OwnedView: View {
    @State private var apps: [OwnedApp] = []
    @State private var loading = true
    @State private var errorText: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    if let errorText { ErrorBanner(text: errorText) }

                    if loading && apps.isEmpty {
                        ProgressView().tint(Theme.primary).padding(.top, 40)
                    }

                    if !loading && apps.isEmpty && errorText == nil {
                        VStack(spacing: 8) {
                            Image(systemName: "checkmark.seal")
                                .font(.system(size: 34))
                                .foregroundColor(Theme.textDim)
                            Text("还没有已拥有的应用")
                                .font(.system(size: 14))
                                .foregroundColor(Theme.textDim)
                            Text("用兑换码解锁后，应用会出现在这里")
                                .font(.system(size: 12))
                                .foregroundColor(Theme.textDim.opacity(0.8))
                        }
                        .padding(.top, 50)
                    }

                    ForEach(apps) { app in
                        HStack(spacing: 14) {
                            AppIcon(url: app.iconUrl, name: app.name)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(app.name)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(Theme.text)
                                Text(app.paidSummary ?? app.description ?? "已解锁应用")
                                    .font(.system(size: 12))
                                    .foregroundColor(Theme.textDim)
                                    .lineLimit(1)
                                Text(sourceText(app))
                                    .font(.system(size: 11))
                                    .foregroundColor(Theme.textDim.opacity(0.8))
                            }
                            Spacer()
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 20))
                                .foregroundColor(Theme.primary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .cardStyle()
                    }
                }
                .padding(18)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("已拥有")
            .navigationBarTitleDisplayMode(.inline)
            .task { if apps.isEmpty { await load() } }
            .refreshable { await load() }
        }
    }

    private func sourceText(_ app: OwnedApp) -> String {
        let source = app.source == "official_grant" ? "官方授予" : "兑换码开通"
        if let granted = app.grantedAt {
            return "\(source) · \(shortDate(granted))"
        }
        return source
    }

    private func shortDate(_ iso: String) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let date = formatter.date(from: iso) ?? ISO8601DateFormatter().date(from: iso)
        guard let date else { return iso }
        let display = DateFormatter()
        display.locale = Locale(identifier: "zh_CN")
        display.dateFormat = "yyyy-MM-dd"
        return display.string(from: date)
    }

    private func load() async {
        errorText = nil
        do {
            let result = try await APIClient.shared.get("/api/entitlements", as: OwnedList.self)
            apps = result.items
            loading = false
        } catch {
            loading = false
            errorText = (error as? LocalizedError)?.errorDescription ?? "加载失败"
        }
    }
}

struct RedeemView: View {
    @State private var code = ""
    @State private var loading = false
    @State private var errorText: String?
    @State private var successText: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("输入兑换码")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(Theme.text)
                        Text("兑换码由官方渠道提供，输入后立即开通对应应用的权益")
                            .font(.system(size: 13))
                            .foregroundColor(Theme.textDim)
                    }
                    .padding(.top, 12)

                    TextField("请输入兑换码", text: $code)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled(true)
                        .font(.system(size: 16, design: .monospaced))
                        .fieldBox()

                    if let errorText { ErrorBanner(text: errorText) }
                    if let successText { InfoBanner(text: successText) }

                    Button {
                        Task { await redeem() }
                    } label: {
                        if loading {
                            ProgressView().tint(Theme.background)
                        } else {
                            Text("立即兑换")
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle(enabled: !code.trimmingCharacters(in: .whitespaces).isEmpty && !loading))
                    .disabled(code.trimmingCharacters(in: .whitespaces).isEmpty || loading)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("说明")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(Theme.textDim)
                        Text("· 每张兑换码只能使用一次")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.textDim)
                        Text("· 兑换后权益永久有效")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.textDim)
                        Text("· 连续输错会被临时锁定，请核对后再提交")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.textDim)
                    }
                    .padding(.top, 4)
                }
                .padding(18)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("兑换")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func redeem() async {
        errorText = nil
        successText = nil
        let input = code.trimmingCharacters(in: .whitespaces)
        guard !input.isEmpty else { return }
        loading = true
        defer { loading = false }
        do {
            let result = try await APIClient.shared.post(
                "/api/redeem-codes/redeem",
                body: ["code": input],
                as: RedeemResult.self
            )
            successText = result.message ?? "兑换成功"
            code = ""
        } catch {
            errorText = (error as? LocalizedError)?.errorDescription ?? "兑换失败，请核对兑换码"
        }
    }
}
