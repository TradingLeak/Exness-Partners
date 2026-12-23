import SwiftUI

struct ClientsView: View {

    @EnvironmentObject private var session: SessionStore

    @State private var clients: [ClientItem] = []
    @State private var totals: RewardsTotals?
    @State private var page: Int = 1
    @State private var isLoading: Bool = true
    @State private var isLoadingMore: Bool = false
    @State private var errorMessage: String?
    @State private var searchText: String = ""
    @State private var sortByReward: Bool = true

    private let pageSize = 50

    var body: some View {
        NavigationView {
            Group {
                if isLoading {
                    LoadingView()
                } else if clients.isEmpty {
                    EmptyStateView(icon: "👥", title: "Chưa có khách hàng", message: "Client đăng ký qua link của bạn sẽ xuất hiện ở đây.")
                } else {
                    List {
                        if let error = errorMessage {
                            Section {
                                ErrorBanner(message: error)
                            }
                        }
                        if let totals = totals {
                            Section(header: Text("Tổng quan")) {
                                HStack {
                                    Text("Tổng hoa hồng từ client")
                                    Spacer()
                                    Text(AppFormatters.usdString(totals.rewardUsd))
                                        .fontWeight(.bold)
                                        .foregroundColor(Theme.green)
                                }
                                HStack {
                                    Text("Tổng volume")
                                        .foregroundColor(Theme.secondaryText)
                                    Spacer()
                                    Text("\(AppFormatters.numberString(totals.volumeLots)) lots")
                                }
                            }
                        }
                        Section(header: Text("Danh sách (\(displayedClients.count))")) {
                            ForEach(displayedClients) { client in
                                clientRow(client)
                            }
                            if canLoadMore {
                                Button(action: { Task { await loadMore() } }) {
                                    HStack {
                                        if isLoadingMore { ProgressView() }
                                        Text(isLoadingMore ? "Đang tải..." : "Tải thêm")
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                    .refreshable { await loadData(reset: true) }
                }
            }
            .background(Theme.background)
            .navigationTitle("Khách hàng")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $searchText, prompt: "Tìm UID / tài khoản / quốc gia...")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(sortByReward ? "Hoa hồng ↓" : "Mới nhất ↓") {
                        sortByReward.toggle()
                    }
                    .font(.caption)
                }
            }
            .task { await loadData(reset: true) }
        }
    }

    private var canLoadMore: Bool {
        if let count = totals?.count {
            return clients.count < count
        }
        return clients.count >= page * pageSize
    }

    private var displayedClients: [ClientItem] {
        let query = searchText.trimmingCharacters(in: .whitespaces).lowercased()
        var result = clients
        if !query.isEmpty {
            result = result.filter {
                ($0.clientUid?.lowercased().contains(query) ?? false)
                    || ($0.partnerAccount?.lowercased().contains(query) ?? false)
                    || ($0.clientCountry?.lowercased().contains(query) ?? false)
            }
        }
        if sortByReward {
            result.sort { ($0.rewardUsd ?? 0) > ($1.rewardUsd ?? 0) }
        } else {
            result.sort { (parseAPIDate($0.regDate) ?? .distantPast) > (parseAPIDate($1.regDate) ?? .distantPast) }
        }
        return result
    }

    private func clientRow(_ client: ClientItem) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(client.clientUid ?? client.partnerAccount ?? "—")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Text("Đăng ký \(AppFormatters.dateString(parseAPIDate(client.regDate))) • \(client.clientCountry ?? "")")
                        .font(.caption2)
                        .foregroundColor(Theme.secondaryText)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(AppFormatters.usdString(client.rewardUsd))
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(Theme.green)
                    Text("\(AppFormatters.numberString(client.volumeLots)) lots")
                        .font(.caption2)
                        .foregroundColor(Theme.secondaryText)
                }
            }
            HStack(spacing: 6) {
                badge(text: client.clientStatus ?? "—", active: true)
                if client.ftdReceived == true {
                    badge(text: "FTD", active: true)
                }
                if client.fttMade == true {
                    badge(text: "FTQ", active: true)
                }
                if client.kycPassed == true {
                    badge(text: "KYC", active: true)
                }
                if let deposit = client.depositAmount, deposit > 0 {
                    Text("Nạp: \(AppFormatters.usdString(deposit))")
                        .font(.caption2)
                        .foregroundColor(Theme.secondaryText)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func badge(text: String, active: Bool) -> some View {
        Text(text)
            .font(.caption2)
            .fontWeight(.medium)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(active ? Theme.green.opacity(0.18) : Color.white.opacity(0.08))
            .foregroundColor(active ? Theme.green : Theme.secondaryText)
            .cornerRadius(4)
    }

    private func loadData(reset: Bool) async {
        guard let token = session.token else { return }
        if reset {
            page = 1
            isLoading = true
        } else {
            isLoadingMore = true
        }
        errorMessage = nil
        defer {
            isLoading = false
            isLoadingMore = false
        }
        do {
            let response = try await session.apiClient.fetchClients(token: token, page: page, pageSize: pageSize)
            if reset {
                clients = response.data
            } else {
                clients.append(contentsOf: response.data)
            }
            totals = response.totals
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func loadMore() async {
        page += 1
        await loadData(reset: false)
    }
}
