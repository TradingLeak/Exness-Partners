import SwiftUI

struct RewardsHistoryView: View {

    @EnvironmentObject private var session: SessionStore

    @State private var rewards: [RewardItem] = []
    @State private var totals: RewardsTotals?
    @State private var page: Int = 1
    @State private var isLoading: Bool = true
    @State private var isLoadingMore: Bool = false
    @State private var errorMessage: String?
    @State private var searchText: String = ""
    @State private var rangeDays: Int = 30

    private let pageSize = 50

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                filterBar
                if isLoading {
                    LoadingView()
                } else if rewards.isEmpty {
                    EmptyStateView(icon: "💸", title: "Chưa có hoa hồng", message: "Hoa hồng sẽ xuất hiện ở đây khi client của bạn giao dịch.")
                } else {
                    List {
                        if let totals = totals {
                            Section(header: Text("Tổng trong kỳ")) {
                                HStack {
                                    Text("Tổng hoa hồng")
                                        .font(.subheadline)
                                    Spacer()
                                    Text(AppFormatters.usdString(totals.rewardUsd))
                                        .font(.headline)
                                        .foregroundColor(Theme.green)
                                }
                                HStack {
                                    Text("Tổng volume")
                                        .font(.subheadline)
                                        .foregroundColor(Theme.secondaryText)
                                    Spacer()
                                    Text("\(AppFormatters.numberString(totals.volumeLots)) lots")
                                        .font(.subheadline)
                                }
                                HStack {
                                    Text("Số lệnh")
                                        .font(.subheadline)
                                        .foregroundColor(Theme.secondaryText)
                                    Spacer()
                                    Text(AppFormatters.intString(totals.ordersCount))
                                        .font(.subheadline)
                                }
                            }
                        }

                        Section(header: Text("Chi tiết (\(rewards.count))")) {
                            ForEach(filteredRewards, id: \.listID) { reward in
                                rewardRow(reward)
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
            .navigationTitle("Lịch sử hoa hồng")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $searchText, prompt: "Tìm client account / UID...")
            .task { await loadData(reset: true) }
        }
    }

    private var canLoadMore: Bool {
        if let count = totals?.count {
            return rewards.count < count
        }
        return rewards.count >= page * pageSize
    }

    private var filteredRewards: [RewardItem] {
        let query = searchText.trimmingCharacters(in: .whitespaces).lowercased()
        guard !query.isEmpty else { return rewards }
        return rewards.filter {
            ($0.clientAccount?.lowercased().contains(query) ?? false)
                || ($0.clientUid?.lowercased().contains(query) ?? false)
                || ($0.country?.lowercased().contains(query) ?? false)
        }
    }

    private var filterBar: some View {
        HStack(spacing: 8) {
            ForEach([7, 30, 90, 365], id: \.self) { days in
                Button(days == 365 ? "1 năm" : "\(days) ngày") {
                    rangeDays = days
                    Task { await loadData(reset: true) }
                }
                .font(.caption)
                .fontWeight(rangeDays == days ? .bold : .regular)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(rangeDays == days ? Theme.yellow : Color.white.opacity(0.08))
                .foregroundColor(rangeDays == days ? .black : .white)
                .cornerRadius(8)
            }
            Spacer()
            if let error = errorMessage {
                Text(error)
                    .font(.caption2)
                    .foregroundColor(Theme.red)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private func rewardRow(_ reward: RewardItem) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("Client \(reward.clientAccount ?? reward.clientUid ?? "—")")
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(AppFormatters.dateTimeString(reward.date))
                    .font(.caption2)
                    .foregroundColor(Theme.secondaryText)
                HStack(spacing: 6) {
                    if let type = reward.clientAccountType, !type.isEmpty {
                        Text(type)
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.white.opacity(0.08))
                            .cornerRadius(4)
                    }
                    if let country = reward.country, !country.isEmpty {
                        Text(country)
                            .font(.caption2)
                            .foregroundColor(Theme.secondaryText)
                    }
                    if let platform = reward.platform, !platform.isEmpty {
                        Text(platform)
                            .font(.caption2)
                            .foregroundColor(Theme.secondaryText)
                    }
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 3) {
                Text(AppFormatters.usdSignedString(reward.rewardUsd))
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundColor(Theme.green)
                Text("\(AppFormatters.numberString(reward.volumeLots)) lots • \(reward.ordersCount ?? 0) lệnh")
                    .font(.caption2)
                    .foregroundColor(Theme.secondaryText)
            }
        }
        .padding(.vertical, 4)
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

        let today = Date()
        let from = Calendar.current.date(byAdding: .day, value: -rangeDays, to: today) ?? today
        do {
            let response = try await session.apiClient.fetchRewards(
                token: token,
                page: page,
                pageSize: pageSize,
                dateFrom: AppFormatters.apiDate.string(from: from),
                dateTo: AppFormatters.apiDate.string(from: today)
            )
            if reset {
                rewards = response.data
            } else {
                rewards.append(contentsOf: response.data)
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
