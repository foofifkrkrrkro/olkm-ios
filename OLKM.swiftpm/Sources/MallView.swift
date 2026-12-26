import SwiftUI

struct MallView: View {
    @State private var apps: [MallApp] = []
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
                            Image(systemName: "bag")
                                .font(.system(size: 34))
                                .foregroundColor(Theme.textDim)
                            Text("商城暂时没有付费应用")
                                .font(.system(size: 14))
                                .foregroundColor(Theme.textDim)
                        }
                        .padding(.top, 50)
                    }

                    ForEach(apps) { app in
                        NavigationLink {
                            MallDetailView(app: app)
                        } label: {
                            MallRow(app: app)
                        }
                        .buttonStyle(.plain)
                    }

                    Text("付费应用通过兑换码开通，兑换码由官方渠道提供")
                        .font(.system(size: 11))
                        .foregroundColor(Theme.textDim.opacity(0.8))
                        .padding(.top, 8)
                }
                .padding(18)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("应用商城")
            .navigationBarTitleDisplayMode(.inline)
            .task { if apps.isEmpty { await load() } }
            .refreshable { await load() }
        }
    }

    private func load() async {
        errorText = nil
        do {
            let result = try await APIClient.shared.get("/api/mall/apps", as: MallList.self)
            apps = result.items
            loading = false
        } catch {
            loading = false
            errorText = (error as? LocalizedError)?.errorDescription ?? "加载失败"
        }
    }
}

struct MallRow: View {
    let app: MallApp

    var body: some View {
        HStack(spacing: 14) {
            AppIcon(url: app.iconUrl, name: app.name)

            VStack(alignment: .leading, spacing: 4) {
                Text(app.name)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(Theme.text)
                Text(app.paidSummary ?? app.description ?? "付费应用")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.textDim)
                    .lineLimit(1)
                Text(app.developerName ?? "Moustache 工作室旗下 OLKM 团队")
                    .font(.system(size: 11))
                    .foregroundColor(Theme.textDim.opacity(0.8))
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 6) {
                Text(app.priceText)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(Theme.accent)
                Text(app.owned == true ? "已拥有" : "未解锁")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(app.owned == true ? Theme.primary : Theme.textDim)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(
                        Capsule().fill((app.owned == true ? Theme.primary : Theme.textDim).opacity(0.14))
                    )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

struct MallDetailView: View {
    let app: MallApp

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 16) {
                    AppIcon(url: app.iconUrl, name: app.name, size: 70)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(app.name)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(Theme.text)
                        Text(app.developerName ?? "Moustache 工作室旗下 OLKM 团队")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.textDim)
                    }
                    Spacer()
                }
                .cardStyle()

                VStack(alignment: .leading, spacing: 10) {
                    Text("价格")
                        .font(.system(size: 12))
                        .foregroundColor(Theme.textDim)
                    Text(app.priceText)
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(Theme.accent)
                    if let summary = app.paidSummary, !summary.isEmpty {
                        Text(summary)
                            .font(.system(size: 13))
                            .foregroundColor(Theme.text)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()

                if let description = app.description, !description.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("应用介绍")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.textDim)
                        Text(description)
                            .font(.system(size: 14))
                            .foregroundColor(Theme.text)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardStyle()
                }

                VStack(alignment: .leading, spacing: 10) {
                    if app.owned == true {
                        InfoBanner(text: "你已拥有该应用，可直接使用")
                    } else {
                        Text("在「兑换」页输入兑换码即可开通该应用")
                            .font(.system(size: 13))
                            .foregroundColor(Theme.text)
                        Text("兑换码请通过官方渠道获取")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.textDim)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()
            }
            .padding(18)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(app.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct AppIcon: View {
    let url: String?
    let name: String
    var size: CGFloat = 48

    var body: some View {
        Group {
            if let url, let imageURL = URL(string: url) {
                AsyncImage(url: imageURL) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else {
                        placeholder
                    }
                }
            } else {
                placeholder
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.22))
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.22)
                .stroke(Theme.border, lineWidth: 1)
        )
    }

    private var placeholder: some View {
        ZStack {
            Theme.surfaceHigh
            Text(String(name.prefix(1)).uppercased())
                .font(.system(size: size * 0.42, weight: .bold, design: .rounded))
                .foregroundColor(Theme.primary)
        }
    }
}
