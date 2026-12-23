import Foundation
import Combine
import BackgroundTasks

/// A newly detected commission. Drives the in-app popup.
struct NewCommissionEvent: Identifiable {
    let id = UUID()
    let amount: Double
    let date: Date?
    let clientAccount: String?
    let rewardsCount: Int
}

/// Result of one commission check.
struct CommissionCheckResult {
    let newRewards: [RewardItem]
    let totalNewAmount: Double
    let balance: Double?
}

/// Shared one-shot checker used by both the foreground poller and the
/// background refresh task. Compares the newest rewards against the last
/// seen reward stored in UserDefaults and reports anything new.
enum CommissionChecker {

    static let lastSeenRewardIDKey = "lastSeenRewardID"
    static let lastSeenRewardDateKey = "lastSeenRewardDate"
    static let lastBalanceKey = "lastKnownBalance"

    static func checkOnce(apiClient: APIClient) async -> CommissionCheckResult? {
        guard let token = KeychainHelper.read(forKey: KeychainHelper.tokenKey) else {
            return nil
        }
        do {
            async let rewardsTask = apiClient.fetchRewards(token: token, page: 1, pageSize: 20)
            async let walletTask = apiClient.fetchWalletAccounts(token: token)
            let (rewards, wallet) = try await (rewardsTask, walletTask)

            let balance = wallet.accounts.reduce(0.0) { $0 + ($1.balance ?? 0) }
            let newRewards = detectNewRewards(from: rewards.data)
            let totalNew = newRewards.reduce(0.0) { $0 + ($1.rewardUsd ?? 0) }

            UserDefaults.standard.set(balance, forKey: lastBalanceKey)
            return CommissionCheckResult(newRewards: newRewards, totalNewAmount: totalNew, balance: balance)
        } catch {
            return nil
        }
    }

    /// Returns rewards newer than the last seen one and updates the marker.
    static func detectNewRewards(from rewards: [RewardItem]) -> [RewardItem] {
        guard let newest = rewards.first else { return [] }
        let lastID = UserDefaults.standard.integer(forKey: lastSeenRewardIDKey)
        let lastDate = UserDefaults.standard.object(forKey: lastSeenRewardDateKey) as? Date

        // First run: just record the marker, don't spam notifications.
        if lastID == 0 && lastDate == nil {
            storeMarker(for: newest)
            return []
        }

        var fresh: [RewardItem] = []
        for reward in rewards {
            if let id = reward.id, id > lastID {
                fresh.append(reward)
            } else if let date = reward.date, let lastDate = lastDate, date > lastDate, reward.id == nil {
                fresh.append(reward)
            }
        }
        // Fallback: if IDs are unavailable, compare by date only.
        if fresh.isEmpty, let lastDate = lastDate {
            fresh = rewards.filter { ($0.date ?? .distantPast) > lastDate }
        }

        storeMarker(for: newest)
        return fresh.filter { ($0.rewardUsd ?? 0) > 0 }
    }

    private static func storeMarker(for reward: RewardItem) {
        if let id = reward.id {
            UserDefaults.standard.set(id, forKey: lastSeenRewardIDKey)
        }
        if let date = reward.date {
            UserDefaults.standard.set(date, forKey: lastSeenRewardDateKey)
        }
    }

    /// Seeds the marker from the current newest reward without notifying.
    /// Called right after login so the first poll doesn't fire a popup.
    static func seedMarker(apiClient: APIClient) async {
        guard let token = KeychainHelper.read(forKey: KeychainHelper.tokenKey) else { return }
        do {
            let rewards = try await apiClient.fetchRewards(token: token, page: 1, pageSize: 1)
            if let newest = rewards.data.first {
                storeMarker(for: newest)
            }
        } catch {
            // Non-fatal.
        }
    }
}

/// Foreground polling engine. Polls the rewards endpoint on a timer,
/// publishes dashboard state, and fires popups + local notifications
/// the instant new commission appears.
final class CommissionMonitor: ObservableObject {

    @Published var isChecking: Bool = false
    @Published var lastCheckedAt: Date?
    @Published var lastError: String?
    @Published var newCommissionEvent: NewCommissionEvent?
    @Published var balance: Double?
    @Published var recentRewards: [RewardItem] = []

    /// Polling interval in seconds (persisted).
    @Published var pollInterval: TimeInterval {
        didSet {
            UserDefaults.standard.set(pollInterval, forKey: "pollInterval")
            restartTimer()
        }
    }

    /// Whether local notifications are enabled for new commissions.
    @Published var notificationsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(notificationsEnabled, forKey: "notificationsEnabled")
        }
    }

    private let apiClient: APIClient
    private var timer: Timer?
    private var cancellables = Set<AnyCancellable>()

    init(apiClient: APIClient) {
        self.apiClient = apiClient
        self.pollInterval = TimeInterval(UserDefaults.standard.double(forKey: "pollInterval") > 0
                                         ? UserDefaults.standard.double(forKey: "pollInterval") : 60)
        self.notificationsEnabled = UserDefaults.standard.object(forKey: "notificationsEnabled") as? Bool ?? true
    }

    func start() {
        restartTimer()
        Task { await checkNow() }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func dismissEvent() {
        newCommissionEvent = nil
    }

    func checkNow() async {
        guard !isChecking else { return }
        isChecking = true
        defer { isChecking = false }
        lastCheckedAt = Date()

        guard let result = await CommissionChecker.checkOnce(apiClient: apiClient) else {
            lastError = "Không kiểm tra được. Kiểm tra mạng hoặc đăng nhập lại."
            return
        }
        lastError = nil
        balance = result.balance
        recentRewards = Array(result.newRewards)

        if !result.newRewards.isEmpty {
            let first = result.newRewards.first
            newCommissionEvent = NewCommissionEvent(
                amount: result.totalNewAmount,
                date: first?.date,
                clientAccount: first?.clientAccount,
                rewardsCount: result.newRewards.count
            )
            if notificationsEnabled {
                NotificationManager.sendCommissionNotification(
                    amount: result.totalNewAmount,
                    date: first?.date,
                    clientAccount: first?.clientAccount
                )
            }
        }
    }

    private func restartTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: pollInterval, repeats: true) { [weak self] _ in
            Task { await self?.checkNow() }
        }
    }
}

// MARK: - Background refresh

enum BackgroundRefresh {

    static let taskIdentifier = "com.tradingleak.exnesspartners.refresh"

    static func register(apiClient: APIClient) {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: taskIdentifier, using: nil) { task in
            guard let refreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            handle(refreshTask: refreshTask, apiClient: apiClient)
        }
    }

    static func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: taskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }

    private static func handle(refreshTask: BGAppRefreshTask, apiClient: APIClient) {
        schedule() // chain the next one
        let work = Task {
            if let result = await CommissionChecker.checkOnce(apiClient: apiClient),
               !result.newRewards.isEmpty {
                let first = result.newRewards.first
                NotificationManager.sendCommissionNotification(
                    amount: result.totalNewAmount,
                    date: first?.date,
                    clientAccount: first?.clientAccount
                )
            }
            refreshTask.setTaskCompleted(success: true)
        }
        refreshTask.expirationHandler = {
            work.cancel()
            refreshTask.setTaskCompleted(success: false)
        }
    }
}
