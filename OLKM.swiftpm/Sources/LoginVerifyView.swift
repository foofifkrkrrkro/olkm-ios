import SwiftUI

struct LoginVerifyView: View {
    @EnvironmentObject var session: AppSession
    @Binding var path: [AuthRoute]

    let pendingToken: String
    let maskedEmail: String
    let cooldown: Int

    @StateObject private var timer = CooldownTimer()
    @State private var code = ""
    @State private var loading = false
    @State private var resending = false
    @State private var errorText: String?
    @State private var infoText: String?

    private var canSubmit: Bool {
        code.count == 6 && !loading
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("邮箱验证")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(Theme.text)
                    Text("验证码已发送至 \(maskedEmail.isEmpty ? "你的邮箱" : maskedEmail)，10 分钟内有效")
                        .font(.system(size: 13))
                        .foregroundColor(Theme.textDim)
                }
                .padding(.top, 20)

                VStack(alignment: .leading, spacing: 10) {
                    Text("6 位验证码")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(Theme.textDim)
                    TextField("请输入验证码", text: $code)
                        .keyboardType(.numberPad)
                        .textContentType(.oneTimeCode)
                        .fieldBox()
                        .onChange(of: code) { newValue in
                            let filtered = newValue.filter { $0.isNumber }
                            if filtered.count > 6 {
                                code = String(filtered.prefix(6))
                            } else if filtered != newValue {
                                code = filtered
                            }
                        }
                }

                if let errorText { ErrorBanner(text: errorText) }
                if let infoText { InfoBanner(text: infoText) }

                Button {
                    Task { await submit() }
                } label: {
                    if loading {
                        ProgressView().tint(Theme.background)
                    } else {
                        Text("验证并登录")
                    }
                }
                .buttonStyle(PrimaryButtonStyle(enabled: canSubmit))
                .disabled(!canSubmit)

                HStack {
                    Text("没收到？")
                        .font(.system(size: 13))
                        .foregroundColor(Theme.textDim)
                    CountdownButton(title: "重新发送", remaining: timer.remaining) {
                        Task { await resend() }
                    }
                    if resending {
                        ProgressView().scaleEffect(0.7)
                    }
                    Spacer()
                }

                Button {
                    path.removeLast()
                } label: {
                    Text("返回登录")
                        .font(.system(size: 14))
                        .foregroundColor(Theme.textDim)
                }
                .padding(.top, 8)
            }
            .padding(24)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if timer.remaining == 0 && cooldown > 0 {
                timer.start(seconds: cooldown)
            }
        }
    }

    private func submit() async {
        errorText = nil
        infoText = nil
        loading = true
        defer { loading = false }
        do {
            let tokens = try await APIClient.shared.post(
                "/api/client/auth/verify-login",
                body: ["pendingToken": pendingToken, "code": code],
                as: TokenBundle.self,
                auth: false
            )
            session.apply(tokens: tokens)
        } catch {
            errorText = (error as? LocalizedError)?.errorDescription ?? "验证失败，请重试"
        }
    }

    private func resend() async {
        errorText = nil
        infoText = nil
        resending = true
        defer { resending = false }
        do {
            let result = try await APIClient.shared.post(
                "/api/client/auth/resend-login-code",
                body: ["pendingToken": pendingToken],
                as: SendCodeResult.self,
                auth: false
            )
            infoText = "验证码已重新发送" + (result.devCode.map { "（测试码：\($0)）" } ?? "")
            timer.start(seconds: result.cooldownSeconds ?? 60)
        } catch {
            errorText = (error as? LocalizedError)?.errorDescription ?? "发送失败，请稍后重试"
        }
    }
}
