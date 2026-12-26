import SwiftUI

struct RegisterView: View {
    @Binding var path: [AuthRoute]

    @State private var username = ""
    @State private var email = ""
    @State private var nickname = ""
    @State private var password = ""
    @State private var confirm = ""
    @State private var loading = false
    @State private var errorText: String?

    private var canSubmit: Bool {
        !username.isEmpty && !email.isEmpty && !nickname.isEmpty
            && password.count >= 8 && confirm == password && !loading
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("注册 OLKM 账号")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(Theme.text)
                    Text("注册后需要完成邮箱验证才能登录")
                        .font(.system(size: 13))
                        .foregroundColor(Theme.textDim)
                }
                .padding(.top, 20)

                field(title: "用户名", placeholder: "3-32 位字母、数字或下划线") {
                    TextField("请输入用户名", text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .fieldBox()
                }

                field(title: "昵称", placeholder: "全局唯一，可中文") {
                    TextField("请输入昵称", text: $nickname)
                        .fieldBox()
                }

                field(title: "邮箱", placeholder: "用于验证码与找回密码") {
                    TextField("请输入邮箱", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .fieldBox()
                }

                field(title: "密码", placeholder: "至少 8 位") {
                    SecureField("请输入密码", text: $password)
                        .fieldBox()
                }

                field(title: "确认密码", placeholder: "再次输入密码") {
                    SecureField("请再次输入密码", text: $confirm)
                        .fieldBox()
                }

                if !password.isEmpty && password.count < 8 {
                    Text("密码至少 8 位").font(.system(size: 12)).foregroundColor(Theme.accent)
                }
                if !confirm.isEmpty && confirm != password {
                    Text("两次输入的密码不一致").font(.system(size: 12)).foregroundColor(Theme.danger)
                }

                if let errorText { ErrorBanner(text: errorText) }

                Button {
                    Task { await submit() }
                } label: {
                    if loading {
                        ProgressView().tint(Theme.background)
                    } else {
                        Text("注册并发送验证码")
                    }
                }
                .buttonStyle(PrimaryButtonStyle(enabled: canSubmit))
                .disabled(!canSubmit)

                Text("注册即表示同意 OLKM 用户协议与隐私政策")
                    .font(.system(size: 11))
                    .foregroundColor(Theme.textDim.opacity(0.8))
            }
            .padding(24)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func field<Content: View>(title: String, placeholder: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Theme.textDim)
            content()
        }
    }

    private func submit() async {
        errorText = nil
        let inputEmail = email.trimmingCharacters(in: .whitespaces)
        loading = true
        defer { loading = false }
        do {
            let body: [String: Any] = [
                "username": username.trimmingCharacters(in: .whitespaces),
                "email": inputEmail,
                "password": password,
                "confirmPassword": confirm,
                "nickname": nickname.trimmingCharacters(in: .whitespaces)
            ]
            let result = try await APIClient.shared.post(
                "/api/client/auth/register",
                body: body,
                as: RegisterResult.self,
                auth: false
            )
            let masked = result.delivery?.maskedEmail ?? inputEmail
            let cooldown = result.delivery?.cooldownSeconds ?? 60
            path.append(.verifyEmail(email: inputEmail, maskedEmail: masked, cooldown: cooldown))
        } catch {
            errorText = (error as? LocalizedError)?.errorDescription ?? "注册失败，请重试"
        }
    }
}
