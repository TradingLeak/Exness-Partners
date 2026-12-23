import SwiftUI

struct DashboardView: View {

    @EnvironmentObject private var session: SessionStore
    @EnvironmentObject private var monitor: CommissionMonitor

    @State private var walletAccounts: [WalletAccount] = []
    @State private var byDayData: [RewardByDay] = []
    @State private var recentRewards: [RewardItem] = []
    @State private var rewardsTotals: RewardsTotals?
    @State private var isLoading: Bool = true
    @State private var errorMessage: String?

    private var totalBalance: Double {
        walletAccounts.reduce(0.0) { $0 + ($1.balance ?? 0) }
    }

    private var todayReward: Double {
        let today = Calendar.current.startOfDay(for: Date())
        return byDayData
            .filter { ($0.date ?? .distantPast) >= today }
            .reduce(0.0) { $0 + ($1.rewardUsd ?? 0) }
    }

    private var last7DaysReward: Double {
        let from = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        return byDayData
            .filter { ($0.date ?? .distantPast) >= from }
            .reduce(0.0) { $0 + ($1.rewardUsd ?? 0) }
    }

    private var last30DaysReward: Double {
        byDayData.reduce(0.0) { $0 + ($1.rewardUsd ?? 0) }
    }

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
                        balanceCard
                        statsGrid
                        chartCard
                        partnerInfoCard
                        recentRewardsCard
                        lastUpdatedFooter
                    }
                    .padding(16)
                }
            }
            .background(Theme.background)
            .navigationTitle("Tổng quan")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { Task { await loadData() } }) {
                        if monitor.isChecking {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: Theme.yellow))
                        } else {
                            Image(systemName: "arrow.clockwise")
                                .foregroundColor(Theme.yellow)
                        }
                    }
                }
            }
            .refreshable {
                await loadData()
            }
            .task {
                await loadData()
            }
        }
    }

    // MARK: - Cards

    private var balanceCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Số dư ví Partner")
                            .font(.caption)
                            .foregroundColor(Theme.secondaryText)
                        Text(AppFormatters.usdString(totalBalance))
                            .font(.system(size: 34, weight: .bold))
                            .foregroundColor(Theme.yellow)
                    }
                    Spacer()
                }

                if walletAccounts.isEmpty {
                    Text("Chưa có ví nào. Số dư sẽ hiện khi API trả về.")
                        .font(.subheadline)
                        .foregroundColor(Theme.secondaryText)
                } else {
                    Divider().background(Theme.cardBorder)
                    ForEach(walletAccounts, id: \.id) { account in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(account.name ?? "Ví")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                Text(account.type ?? "")
                                    .font(.caption2)
                                    .foregroundColor(Theme.secondaryText)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(AppFormatters.usdString(account.balance))
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                Text(account.currency ?? "USD")
                                    .font(.caption2)
                                    .foregroundColor(Theme.secondaryText)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
    }

    private var statsGrid: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                StatTile(title: "Hôm nay", value: AppFormatters.usdString(todayReward), subtitle: nil, valueColor: Theme.green)
                StatTile(title: "7 ngày qua", value: AppFormatters.usdString(last7DaysReward), subtitle: nil)
            }
            HStack(spacing: 12) {
                StatTile(title: "30 ngày qua", value: AppFormatters.usdString(last30DaysReward), subtitle: nil)
                StatTile(title: "Tổng hoa hồng", value: AppFormatters.usdString(rewardsTotals?.rewardUsd), subtitle: rewardsTotals?.count.map { "\($0) lượt" })
            }
        }
    }

    private var chartCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Hoa hồng 30 ngày", trailing: AppFormatters.usdString(last30DaysReward))
                RewardChartView(data: byDayData)
            }
        }
    }

    private var partnerInfoCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(title: "Thông tin Partner")
                infoRow(label: "Email", value: session.email.isEmpty ? "—" : session.email)
                infoRow(label: "Mã Partner", value: session.partnerCode.isEmpty ? "—" : session.partnerCode)
                infoRow(label: "Cấp bậc", value: session.partnerLevel.isEmpty ? "—" : session.partnerLevel)
                infoRow(label: "Tên", value: session.partnerName.isEmpty ? "—" : session.partnerName)
            }
        }
    }

    private var recentRewardsCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Hoa hồng gần nhất", trailing: "\(recentRewards.count) mục")
                if recentRewards.isEmpty {
                    Text("Chưa có hoa hồng nào trong danh sách.")
                        .font(.subheadline)
                        .foregroundColor(Theme.secondaryText)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 12)
                } else {
                    ForEach(recentRewards.prefix(5), id: \.listID) { reward in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Client \(reward.clientAccount ?? reward.clientUid ?? "—")")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                Text(AppFormatters.dateTimeString(reward.date))
                                    .font(.caption2)
                                    .foregroundColor(Theme.secondaryText)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(AppFormatters.usdSignedString(reward.rewardUsd))
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                                    .foregroundColor(Theme.green)
                                Text("\(AppFormatters.numberString(reward.volumeLots)) lots")
                                    .font(.caption2)
                                    .foregroundColor(Theme.secondaryText)
                            }
                        }
                        .padding(.vertical, 4)
                        Divider().background(Theme.cardBorder)
                    }
                }
            }
        }
    }

    private var lastUpdatedFooter: some View {
        Text("Cập nhật lúc \(AppFormatters.dateTimeString(monitor.lastCheckedAt ?? Date())) • Tự động kiểm tra mỗi \(Int(monitor.pollInterval))s")
            .font(.caption2)
            .foregroundColor(Theme.secondaryText)
            .frame(maxWidth: .infinity)
    }

    private func infoRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundColor(Theme.secondaryText)
            Spacer()
            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
        }
    }

    // MARK: - Data

    private func loadData() async {
        guard let token = session.token else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let today = Date()
        let from = Calendar.current.date(byAdding: .day, value: -30, to: today) ?? today

        async let walletTask = session.apiClient.fetchWalletAccounts(token: token)
        async let byDayTask = session.apiClient.fetchRewardsByDay(
            token: token,
            dateFrom: AppFormatters.apiDate.string(from: from),
            dateTo: AppFormatters.apiDate.string(from: today)
        )
        async let rewardsTask = session.apiClient.fetchRewards(token: token, page: 1, pageSize: 10)

        do {
            let (wallet, byDay, rewards) = try await (walletTask, byDayTask, rewardsTask)
            walletAccounts = wallet.accounts
            byDayData = byDay.data.sorted { ($0.date ?? .distantPast) < ($1.date ?? .distantPast) }
            recentRewards = rewards.data
            rewardsTotals = rewards.totals
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
