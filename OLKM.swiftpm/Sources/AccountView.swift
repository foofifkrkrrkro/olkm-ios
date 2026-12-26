import SwiftUI

struct HomeTabView: View {
    @EnvironmentObject var session: AppSession

    var body: some View {
        TabView {
            AccountView()
                .tabItem { Label("账号", systemImage: "person.crop.circle") }

            MallView()
                .tabItem { Label("商城", systemImage: "bag") }

            OwnedView()
                .tabItem { Label("已拥有", systemImage: "checkmark.seal") }

            RedeemView()
                .tabItem { Label("兑换", systemImage: "ticket") }

            LogsView()
                .tabItem { Label("日志", systemImage: "clock.arrow.circlepath") }
        }
        .tint(Theme.primary)
    }
}

struct AccountView: View {
    @EnvironmentObject var session: AppSession
    @State private var showNickname = false
    @State private var showPassword = false
    @State private var showLogoutAlert = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    profileCard

                    VStack(spacing: 0) {
                        navRow(icon: "pencil", title: "修改昵称") { showNickname = true }
                        Divider().background(Theme.border)
                        navRow(icon: "lock.rotation", title: "修改密码") { showPassword = true }
                        Divider().background(Theme.border)
                        NavigationLink {
                            DevicesView()
                        } label: {
                            rowLabel(icon: "iphone.gen3", title: "登录设备", chevron: true)
                        }
                    }
                    .cardStyle()

                    Button {
                        showLogoutAlert = true
                    } label: {
                        Text("退出登录")
                    }
                    .buttonStyle(SecondaryButtonStyle())

                    Text("Moustache 工作室 · OLKM 团队")
                        .font(.system(size: 11))
                        .foregroundColor(Theme.textDim.opacity(0.7))
                        .padding(.top, 6)
                }
                .padding(18)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("账号")
            .navigationBarTitleDisplayMode(.inline)
            .refreshable { await session.refreshProfile() }
            .sheet(isPresented: $showNickname) {
                ChangeNicknameSheet()
                    .environmentObject(session)
                    .presentationDetents([.medium])
            }
            .sheet(isPresented: $showPassword) {
                ChangePasswordSheet()
                    .environmentObject(session)
                    .presentationDetents([.medium, .large])
            }
            .alert("确认退出登录？", isPresented: $showLogoutAlert) {
                Button("取消", role: .cancel) {}
                Button("退出", role: .destructive) {
                    Task { await session.logout() }
                }
            }
        }
    }

    private var profileCard: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle().fill(Theme.primary.opacity(0.16)).frame(width: 74, height: 74)
                Text(initial)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundColor(Theme.primary)
            }

            VStack(spacing: 4) {
                Text(session.user?.nickname ?? "OLKM 用户")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(Theme.text)
                Text("@\(session.user?.username ?? "-")")
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundColor(Theme.textDim)
            }

            if let email = session.user?.email {
                HStack(spacing: 6) {
                    Text(email)
                        .font(.system(size: 12))
                        .foregroundColor(Theme.textDim)
                    if session.user?.emailVerified == true {
                        Text("已验证")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(Theme.accent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                Capsule().fill(Theme.accent.opacity(0.15))
                            )
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .cardStyle()
    }

    private var initial: String {
        let name = session.user?.nickname ?? "O"
        return String(name.prefix(1)).uppercased()
    }

    private func navRow(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            rowLabel(icon: icon, title: title, chevron: true)
        }
    }

    private func rowLabel(icon: String, title: String, chevron: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .frame(width: 22)
                .foregroundColor(Theme.primary)
            Text(title)
                .font(.system(size: 15))
                .foregroundColor(Theme.text)
            Spacer()
            if chevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Theme.textDim)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 15)
        .contentShape(Rectangle())
    }
}

struct ChangeNicknameSheet: View {
    @EnvironmentObject var session: AppSession
    @Environment(\.dismiss) private var dismiss

    @State private var nickname = ""
    @State private var loading = false
    @State private var errorText: String?

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                TextField("新的昵称", text: $nickname)
                    .fieldBox()

                if let errorText { ErrorBanner(text: errorText) }

                Button {
                    Task { await save() }
                } label: {
                    if loading {
                        ProgressView().tint(Theme.background)
                    } else {
                        Text("保存")
                    }
                }
                .buttonStyle(PrimaryButtonStyle(enabled: !nickname.trimmingCharacters(in: .whitespaces).isEmpty && !loading))
                .disabled(nickname.trimmingCharacters(in: .whitespaces).isEmpty || loading)

                Text("昵称全局唯一，被占用时需要换一个")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.textDim)

                Spacer()
            }
            .padding(20)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("修改昵称")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { nickname = session.user?.nickname ?? "" }
        }
    }

    private func save() async {
        errorText = nil
        loading = true
        defer { loading = false }
        do {
            let profile = try await APIClient.shared.post(
                "/api/auth/update-nickname",
                body: ["nickname": nickname.trimmingCharacters(in: .whitespaces)],
                as: UserProfile.self
            )
            session.setUser(profile)
            dismiss()
        } catch {
            errorText = (error as? LocalizedError)?.errorDescription ?? "保存失败，请重试"
        }
    }
}

struct ChangePasswordSheet: View {
    @EnvironmentObject var session: AppSession
    @Environment(\.dismiss) private var dismiss

    @State private var current = ""
    @State private var newPassword = ""
    @State private var confirm = ""
    @State private var loading = false
    @State private var errorText: String?

    private var canSubmit: Bool {
        !current.isEmpty && newPassword.count >= 8 && confirm == newPassword && !loading
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("原密码").font(.system(size: 13)).foregroundColor(Theme.textDim)
                    SecureField("请输入原密码", text: $current).fieldBox()
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("新密码").font(.system(size: 13)).foregroundColor(Theme.textDim)
                    SecureField("至少 8 位", text: $newPassword).fieldBox()
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("确认新密码").font(.system(size: 13)).foregroundColor(Theme.textDim)
                    SecureField("再次输入新密码", text: $confirm).fieldBox()
                }

                if !confirm.isEmpty && confirm != newPassword {
                    Text("两次输入的密码不一致").font(.system(size: 12)).foregroundColor(Theme.danger)
                }

                if let errorText { ErrorBanner(text: errorText) }

                Button {
                    Task { await save() }
                } label: {
                    if loading {
                        ProgressView().tint(Theme.background)
                    } else {
                        Text("修改密码")
                    }
                }
                .buttonStyle(PrimaryButtonStyle(enabled: canSubmit))
                .disabled(!canSubmit)

                Text("修改成功后所有设备都会被下线，需要重新登录")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.textDim)

                Spacer()
            }
            .padding(20)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("修改密码")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func save() async {
        errorText = nil
        loading = true
        defer { loading = false }
        do {
            _ = try await APIClient.shared.post(
                "/api/auth/change-password",
                body: ["currentPassword": current, "newPassword": newPassword],
                as: SimpleSuccess.self
            )
            dismiss()
            await session.logout()
        } catch {
            errorText = (error as? LocalizedError)?.errorDescription ?? "修改失败，请重试"
        }
    }
}
