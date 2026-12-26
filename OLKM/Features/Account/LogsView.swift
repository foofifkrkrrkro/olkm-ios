import SwiftUI

struct LogsView: View {
    @State private var items: [ActivityLogItem] = []
    @State private var page = 1
    @State private var total = 0
    @State private var loading = false
    @State private var errorText: String?

    private let pageSize = 20

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 10) {
                    if let errorText { ErrorBanner(text: errorText) }

                    if loading && items.isEmpty {
                        ProgressView().tint(Theme.primary).padding(.top, 40)
                    }

                    if !loading && items.isEmpty && errorText == nil {
                        Text("暂无活动记录")
                            .font(.system(size: 14))
                            .foregroundColor(Theme.textDim)
                            .padding(.top, 40)
                    }

                    ForEach(items) { item in
                        HStack(alignment: .top, spacing: 12) {
                            Circle()
                                .fill((item.status == "failed" ? Theme.danger : Theme.primary).opacity(0.18))
                                .frame(width: 34, height: 34)
                                .overlay(
                                    Image(systemName: item.status == "failed" ? "xmark" : "checkmark")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(item.status == "failed" ? Theme.danger : Theme.primary)
                                )

                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.actionLabel ?? item.action)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundColor(Theme.text)
                                if let detail = item.detail, !detail.isEmpty {
                                    Text(detail)
                                        .font(.system(size: 12))
                                        .foregroundColor(Theme.textDim)
                                        .lineLimit(2)
                                }
                                Text(metaLine(item))
                                    .font(.system(size: 11))
                                    .foregroundColor(Theme.textDim.opacity(0.85))
                            }
                            Spacer()
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .cardStyle()
                        .onAppear {
                            if item.id == items.last?.id {
                                Task { await loadMoreIfNeeded() }
                            }
                        }
                    }

                    if loading && !items.isEmpty {
                        ProgressView().tint(Theme.primary).padding(.vertical, 12)
                    }
                }
                .padding(18)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("活动日志")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                if items.isEmpty { await reload() }
            }
            .refreshable { await reload() }
        }
    }

    private func metaLine(_ item: ActivityLogItem) -> String {
        var parts: [String] = []
        if let created = item.createdAt { parts.append(shortDate(created)) }
        if let ip = item.ip, !ip.isEmpty { parts.append(ip) }
        if let device = item.device, !device.isEmpty { parts.append(device) }
        return parts.joined(separator: " · ")
    }

    private func shortDate(_ iso: String) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let date = formatter.date(from: iso) ?? ISO8601DateFormatter().date(from: iso)
        guard let date else { return iso }
        let display = DateFormatter()
        display.locale = Locale(identifier: "zh_CN")
        display.dateFormat = "MM-dd HH:mm"
        return display.string(from: date)
    }

    private func reload() async {
        page = 1
        items = []
        errorText = nil
        await load()
    }

    private func loadMoreIfNeeded() async {
        guard !loading, items.count < total else { return }
        page += 1
        await load()
    }

    private func load() async {
        guard !loading else { return }
        loading = true
        defer { loading = false }
        do {
            let result = try await APIClient.shared.get(
                "/api/auth/activity-logs?page=\(page)&pageSize=\(pageSize)",
                as: ActivityLogPage.self
            )
            if page == 1 {
                items = result.items
            } else {
                items.append(contentsOf: result.items)
            }
            total = result.total
        } catch {
            errorText = (error as? LocalizedError)?.errorDescription ?? "加载失败"
        }
    }
}
