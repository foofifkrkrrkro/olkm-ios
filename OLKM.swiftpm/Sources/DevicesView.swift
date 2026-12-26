import SwiftUI

struct DevicesView: View {
    @EnvironmentObject var session: AppSession

    @State private var items: [SessionItem] = []
    @State private var loading = true
    @State private var errorText: String?
    @State private var busyId: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if loading && items.isEmpty {
                    ProgressView().tint(Theme.primary).padding(.top, 40)
                }

                if let errorText {
                    ErrorBanner(text: errorText)
                }

                ForEach(items) { item in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: item.current == true ? "ipad.gen2" : "iphone.gen3")
                                .foregroundColor(Theme.primary)
                            Text(item.displayName)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(Theme.text)
                            Spacer()
                            if item.current == true {
                                Text("本机")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(Theme.accent)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(Theme.accent.opacity(0.16)))
                            }
                        }

                        HStack(spacing: 14) {
                            if let ip = item.ip, !ip.isEmpty {
                                meta("IP", ip)
                            }
                            if let location = item.location, !location.isEmpty {
                                meta("位置", location)
                            }
                        }

                        if let last = item.lastActiveAt {
                            Text("最近活跃：\(format(last))")
                                .font(.system(size: 11))
                                .foregroundColor(Theme.textDim)
                        }

                        if item.current != true {
                            Button {
                                Task { await revoke(item) }
                            } label: {
                                HStack(spacing: 6) {
                                    if busyId == item.id {
                                        ProgressView().scaleEffect(0.7)
                                    }
                                    Text("下线该设备")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(Theme.danger)
                                }
                            }
                            .disabled(busyId != nil)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardStyle()
                }
            }
            .padding(18)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("登录设备")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        .refreshable { await load() }
    }

    private func meta(_ label: String, _ value: String) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(Theme.textDim)
            Text(value)
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(Theme.textDim)
        }
    }

    private func format(_ iso: String) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let date = formatter.date(from: iso) ?? ISO8601DateFormatter().date(from: iso)
        guard let date else { return iso }
        let display = DateFormatter()
        display.locale = Locale(identifier: "zh_CN")
        display.dateFormat = "MM-dd HH:mm"
        return display.string(from: date)
    }

    private func load() async {
        errorText = nil
        do {
            let result = try await APIClient.shared.get("/api/auth/sessions", as: SessionList.self)
            items = result.items
            loading = false
        } catch {
            loading = false
            errorText = (error as? LocalizedError)?.errorDescription ?? "加载失败"
        }
    }

    private func revoke(_ item: SessionItem) async {
        busyId = item.id
        defer { busyId = nil }
        do {
            try await APIClient.shared.postNoContent("/api/auth/sessions/\(item.id)/revoke", body: [:])
            if item.current == true {
                await session.logout()
            } else {
                await load()
            }
        } catch {
            errorText = (error as? LocalizedError)?.errorDescription ?? "操作失败"
        }
    }
}
