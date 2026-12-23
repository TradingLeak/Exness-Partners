import SwiftUI
import UIKit

struct LinksView: View {

    @EnvironmentObject private var session: SessionStore

    @State private var defaultLink: DefaultLink?
    @State private var links: [PartnerLink] = []
    @State private var campaigns: [Campaign] = []
    @State private var rebateGroups: [RebateGroup] = []
    @State private var autoRebates: [AutoRebate] = []
    @State private var isLoading: Bool = true
    @State private var errorMessage: String?
    @State private var copiedMessage: String?
    @State private var affiliationEmail: String = ""
    @State private var affiliationResult: String?
    @State private var shareURL: URL?

    var body: some View {
        NavigationView {
            ScrollView {
                if isLoading {
                    LoadingView()
                        .frame(height: 400)
                } else {
                    VStack(spacing: 16) {
                        if let error = errorMessage {
                            ErrorBanner(message: error)
                        }
                        if let copied = copiedMessage {
                            Text(copied)
                                .font(.caption)
                                .foregroundColor(Theme.green)
                        }
                        defaultLinkCard
                        linksCard
                        affiliationCard
                        campaignsCard
                        rebatesCard
                    }
                    .padding(16)
                }
            }
            .background(Theme.background)
            .navigationTitle("Liên kết & Rebate")
            .navigationBarTitleDisplayMode(.large)
            .refreshable { await loadData() }
            .task { await loadData() }
            .sheet(isPresented: Binding(
                get: { shareURL != nil },
                set: { if !$0 { shareURL = nil } }
            )) {
                if let url = shareURL {
                    ShareSheet(items: [url])
                }
            }
        }
    }

    // MARK: - Cards

    private var defaultLinkCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Link Partner mặc định")
                if let link = defaultLink?.displayLink {
                    Text(link)
                        .font(.caption)
                        .foregroundColor(Theme.yellow)
                        .textSelection(.enabled)
                    HStack(spacing: 10) {
                        Button("Sao chép") { copyToClipboard(link) }
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Theme.yellow)
                            .foregroundColor(.black)
                            .cornerRadius(8)
                        if let url = URL(string: link) {
                            Button {
                                shareURL = url
                            } label: {
                                Label("Chia sẻ", systemImage: "square.and.arrow.up")
                                    .font(.subheadline)
                            }
                        }
                    }
                } else {
                    Text("Không lấy được link mặc định.")
                        .font(.subheadline)
                        .foregroundColor(Theme.secondaryText)
                }
            }
        }
    }

    private var linksCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Tất cả link", trailing: "\(links.count)")
                if links.isEmpty {
                    Text("Chưa có link nào.")
                        .font(.subheadline)
                        .foregroundColor(Theme.secondaryText)
                } else {
                    ForEach(links) { link in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(link.linkCode ?? "—")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                Text(link.rewardSchema ?? "")
                                    .font(.caption2)
                                    .foregroundColor(Theme.secondaryText)
                            }
                            Spacer()
                            if link.isDefault == true {
                                Text("Mặc định")
                                    .font(.caption2)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Theme.yellow.opacity(0.2))
                                    .foregroundColor(Theme.yellow)
                                    .cornerRadius(4)
                            }
                            if link.isBlocked == true {
                                Text("Đã chặn")
                                    .font(.caption2)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Theme.red.opacity(0.2))
                                    .foregroundColor(Theme.red)
                                    .cornerRadius(4)
                            }
                        }
                        .padding(.vertical, 4)
                        Divider().background(Theme.cardBorder)
                    }
                }
            }
        }
    }

    private var affiliationCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Kiểm tra liên kết client")
                Text("Nhập email client để kiểm tra xem client có thuộc về bạn không.")
                    .font(.caption)
                    .foregroundColor(Theme.secondaryText)
                HStack {
                    TextField("Email client", text: $affiliationEmail)
                        .keyboardType(.emailAddress)
                        .textContentType(.email)
                        .autocorrectionDisabled(true)
                        .textInputAutocapitalization(.never)
                        .padding(10)
                        .background(Color.white.opacity(0.06))
                        .cornerRadius(8)
                    Button("Kiểm tra") {
                        Task { await checkAffiliation() }
                    }
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Theme.yellow)
                    .foregroundColor(.black)
                    .cornerRadius(8)
                    .disabled(affiliationEmail.isEmpty)
                }
                if let result = affiliationResult {
                    Text(result)
                        .font(.subheadline)
                        .foregroundColor(Theme.secondaryText)
                }
            }
        }
    }

    private var campaignsCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Chiến dịch", trailing: "\(campaigns.count)")
                if campaigns.isEmpty {
                    Text("Chưa có chiến dịch nào.")
                        .font(.subheadline)
                        .foregroundColor(Theme.secondaryText)
                } else {
                    ForEach(campaigns) { campaign in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(campaign.title ?? campaign.campaignCode ?? "—")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Text("\(campaign.linkCount ?? 0) link • \(campaign.rewardSchema ?? "")")
                                .font(.caption2)
                                .foregroundColor(Theme.secondaryText)
                            if let base = campaign.baseLink, !base.isEmpty {
                                Text(base)
                                    .font(.caption2)
                                    .foregroundColor(Theme.yellow)
                                    .lineLimit(1)
                            }
                        }
                        .padding(.vertical, 4)
                        Divider().background(Theme.cardBorder)
                    }
                }
            }
        }
    }

    private var rebatesCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Rebate")
                if rebateGroups.isEmpty && autoRebates.isEmpty {
                    Text("Chưa có nhóm rebate nào.")
                        .font(.subheadline)
                        .foregroundColor(Theme.secondaryText)
                }
                if !rebateGroups.isEmpty {
                    Text("Nhóm rebate")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    ForEach(rebateGroups, id: \.listID) { group in
                        HStack {
                            Text(group.groupTitle ?? "—")
                                .font(.subheadline)
                            Spacer()
                            Text("\(AppFormatters.numberString(group.rebatePercent))% • \(group.clientsCount ?? 0) client")
                                .font(.caption)
                                .foregroundColor(Theme.secondaryText)
                        }
                        .padding(.vertical, 3)
                    }
                }
                if !autoRebates.isEmpty {
                    Divider().background(Theme.cardBorder)
                    Text("Rebate gần đây")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    ForEach(autoRebates.prefix(5), id: \.listID) { rebate in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(rebate.groupName ?? "—")
                                    .font(.subheadline)
                                Text("\(AppFormatters.dateString(parseAPIDate(rebate.date))) • \(rebate.status ?? "")")
                                    .font(.caption2)
                                    .foregroundColor(Theme.secondaryText)
                            }
                            Spacer()
                            Text(AppFormatters.usdString(rebate.processedRebateUsd ?? rebate.topayRebateUsd))
                                .font(.subheadline)
                                .fontWeight(.semibold)
                        }
                        .padding(.vertical, 3)
                    }
                }
            }
        }
    }

    // MARK: - Actions

    private func copyToClipboard(_ text: String) {
        UIPasteboard.general.string = text
        copiedMessage = "Đã sao chép link vào clipboard ✓"
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            copiedMessage = nil
        }
    }

    private func checkAffiliation() async {
        guard let token = session.token else { return }
        do {
            let result = try await session.apiClient.checkAffiliation(email: affiliationEmail, token: token)
            if result.affiliation == true {
                affiliationResult = "✅ Client thuộc về bạn. Tài khoản: \((result.accounts ?? []).joined(separator: ", "))"
            } else {
                affiliationResult = "❌ Client chưa thuộc về bạn (hoặc không tồn tại)."
            }
        } catch {
            affiliationResult = "Lỗi: \(error.localizedDescription)"
        }
    }

    private func loadData() async {
        guard let token = session.token else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        async let defaultLinkTask = session.apiClient.fetchDefaultLink(token: token)
        async let linksTask = session.apiClient.fetchLinks(token: token)
        async let campaignsTask = session.apiClient.fetchCampaigns(token: token)
        async let groupsTask = session.apiClient.fetchRebateGroups(token: token)
        async let rebatesTask = session.apiClient.fetchAutoRebates(token: token, page: 1, pageSize: 10)

        do {
            let (dl, ls, cs, gs, rs) = try await (defaultLinkTask, linksTask, campaignsTask, groupsTask, rebatesTask)
            defaultLink = dl
            links = ls.data
            campaigns = cs.data
            rebateGroups = gs.data
            autoRebates = rs.data
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

/// UIActivityViewController wrapper (ShareLink requires iOS 16).
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
