import SwiftUI

struct ForgotPasswordView: View {
    @Binding var path: [AuthRoute]

    @StateObject private var timer = CooldownTimer()
    @State private var step = 1
    @State private var email = ""
    @State private var code = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var loading = false
    @State private var resending = false
    @State private var errorText: String?
    @State private var infoText: String?
    @State private var done = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("找回密码")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(Theme.text)
                    Text(step == 1 ? "输入注册邮箱，我们会发送 6 位重置验证码" : "输入验证码并设置新密码")
                        .font(.system(size: 13))
                        .foregroundColor(Theme.textDim)
                }
                .padding(.top, 20)

                if done {
                    InfoBanner(text: "密码已重置，请用新密码登录")
                    Button {
                        path.removeAll()
                    } label: {
                        Text("返回登录")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                } else if step == 1 {
                    stepOne
                } else {
                    stepTwo
                }
            }
            .padding(24)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(done)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var stepOne: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                Text("注册邮箱")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Theme.textDim)
                TextField("请输入注册邮箱", text: $email)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .fieldBox()
            }

            if let errorText { ErrorBanner(text: errorText) }
            if let infoText { InfoBanner(text: infoText) }

            Button {
                Task { await sendCode() }
            } label: {
                if loading {
                    ProgressView().tint(Theme.background)
                } else {
                    Text("发送重置验证码")
                }
            }
            .buttonStyle(PrimaryButtonStyle(enabled: !email.isEmpty && !loading))
            .disabled(email.isEmpty || loading)
        }
    }

    private var stepTwo: some View {
        VStack(alignment: .leading, spacing: 16) {
            InfoBanner(text: "验证码已发送至 \(email)，10 分钟内有效")

            VStack(alignment: .leading, spacing: 10) {
                Text("验证码")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Theme.textDim)
                TextField("请输入 6 位验证码", text: $code)
                    .keyboardType(.numberPad)
                    .textContentType(.oneTimeCode)
                    .fieldBox()
                    .onChange(of: code) { newValue in
                        let filtered = newValue.filter { $0.isNumber }
                        code = String(filtered.prefix(6))
                    }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("新密码")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Theme.textDim)
                SecureField("至少 8 位", text: $newPassword)
                    .fieldBox()
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("确认新密码")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Theme.textDim)
                SecureField("再次输入新密码", text: $confirmPassword)
                    .fieldBox()
            }

            if !newPassword.isEmpty && newPassword.count < 8 {
                Text("密码至少 8 位").font(.system(size: 12)).foregroundColor(Theme.accent)
            }
            if !confirmPassword.isEmpty && confirmPassword != newPassword {
                Text("两次输入的密码不一致").font(.system(size: 12)).foregroundColor(Theme.danger)
            }

            if let errorText { ErrorBanner(text: errorText) }

            Button {
                Task { await confirmReset() }
            } label: {
                if loading {
                    ProgressView().tint(Theme.background)
                } else {
                    Text("重置密码")
                }
            }
            .buttonStyle(PrimaryButtonStyle(enabled: canConfirm))
            .disabled(!canConfirm)

            HStack {
                Text("没收到？").font(.system(size: 13)).foregroundColor(Theme.textDim)
                CountdownButton(title: "重新发送", remaining: timer.remaining) {
                    Task { await sendCode() }
                }
                if resending { ProgressView().scaleEffect(0.7) }
                Spacer()
            }
        }
    }

    private var canConfirm: Bool {
        code.count == 6 && newPassword.count >= 8 && confirmPassword == newPassword && !loading
    }

    private func sendCode() async {
        errorText = nil
        infoText = nil
        let input = email.trimmingCharacters(in: .whitespaces)
        if input.isEmpty || !input.contains("@") {
            errorText = "请输入有效的邮箱地址"
            return
        }
        loading = true
        defer { loading = false }
        do {
            let result = try await APIClient.shared.post(
                "/api/client/auth/password-reset/send-code",
                body: ["email": input],
                as: SendCodeResult.self,
                auth: false
            )
            step = 2
            infoText = result.message ?? "如果该邮箱已注册，验证码已发送，请查收"
            timer.start(seconds: result.cooldownSeconds ?? 60)
        } catch {
            errorText = (error as? LocalizedError)?.errorDescription ?? "发送失败，请稍后重试"
        }
    }

    private func confirmReset() async {
        errorText = nil
        loading = true
        defer { loading = false }
        do {
            _ = try await APIClient.shared.post(
                "/api/client/auth/password-reset/confirm",
                body: [
                    "email": email.trimmingCharacters(in: .whitespaces),
                    "code": code,
                    "newPassword": newPassword,
                    "confirmNewPassword": confirmPassword
                ],
                as: SimpleSuccess.self,
                auth: false
            )
            done = true
        } catch {
            errorText = (error as? LocalizedError)?.errorDescription ?? "重置失败，请重试"
        }
    }
}
