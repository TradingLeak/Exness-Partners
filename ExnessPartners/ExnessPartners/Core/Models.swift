import Foundation

// MARK: - Flexible JSON value
//
// The Exness Partnership API sometimes returns numbers as strings
// (e.g. "123.45") and vice versa. FlexValue tolerates both.

enum FlexValue: Decodable {
    case number(Double)
    case string(String)
    case bool(Bool)
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
            return
        }
        if let value = try? container.decode(Double.self) {
            self = .number(value)
            return
        }
        if let value = try? container.decode(String.self) {
            self = .string(value)
            return
        }
        if let value = try? container.decode(Bool.self) {
            self = .bool(value)
            return
        }
        self = .null
    }

    var double: Double? {
        switch self {
        case .number(let value): return value
        case .string(let value): return Double(value.replacingOccurrences(of: ",", with: ""))
        case .bool, .null: return nil
        }
    }

    var int: Int? {
        guard let value = double else { return nil }
        return Int(value)
    }

    var string: String? {
        switch self {
        case .string(let value): return value
        case .number(let value):
            if value.truncatingRemainder(dividingBy: 1) == 0 {
                return String(Int(value))
            }
            return String(value)
        case .bool(let value): return value ? "true" : "false"
        case .null: return nil
        }
    }

    var bool: Bool? {
        switch self {
        case .bool(let value): return value
        case .string(let value):
            let lower = value.lowercased()
            if lower == "true" || lower == "1" { return true }
            if lower == "false" || lower == "0" { return false }
            return nil
        case .number(let value): return value != 0
        case .null: return nil
        }
    }
}

// MARK: - Date parsing

/// Parses the many date shapes returned by the Exness API.
func parseAPIDate(_ raw: String?) -> Date? {
    guard let raw = raw, !raw.isEmpty else { return nil }
    let trimmed = raw.trimmingCharacters(in: .whitespaces)

    let isoWithFraction = ISO8601DateFormatter()
    isoWithFraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    if let date = isoWithFraction.date(from: trimmed) { return date }

    let iso = ISO8601DateFormatter()
    iso.formatOptions = [.withInternetDateTime]
    if let date = iso.date(from: trimmed) { return date }

    let patterns = [
        "yyyy-MM-dd'T'HH:mm:ss",
        "yyyy-MM-dd HH:mm:ss",
        "yyyy-MM-dd HH:mm",
        "yyyy-MM-dd"
    ]
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = TimeZone(secondsFromGMT: 0)
    for pattern in patterns {
        formatter.dateFormat = pattern
        if let date = formatter.date(from: trimmed) { return date }
    }
    return nil
}

// MARK: - Auth

struct AuthResponse: Decodable {
    let token: String?
}

// MARK: - Wallet

struct WalletAccount: Decodable, Identifiable {
    let id: String?
    let name: String?
    let currency: String?
    let balance: Double?
    let type: String?
    let reservedRebatesAmount: Double?

    enum CodingKeys: String, CodingKey {
        case id, name, currency, balance, type
        case reservedRebatesAmount = "reserved_rebates_amount"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try? container.decodeIfPresent(FlexValue.self, forKey: .id)?.string
        name = try? container.decodeIfPresent(FlexValue.self, forKey: .name)?.string
        currency = try? container.decodeIfPresent(FlexValue.self, forKey: .currency)?.string
        balance = try? container.decodeIfPresent(FlexValue.self, forKey: .balance)?.double
        type = try? container.decodeIfPresent(FlexValue.self, forKey: .type)?.string
        reservedRebatesAmount = try? container.decodeIfPresent(FlexValue.self, forKey: .reservedRebatesAmount)?.double
    }
}

struct WalletAccountsResponse: Decodable {
    let accounts: [WalletAccount]

    enum CodingKeys: String, CodingKey {
        case accounts
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        accounts = (try? container.decodeIfPresent([WalletAccount].self, forKey: .accounts)) ?? []
    }
}

// MARK: - Rewards (commission history)

struct RewardItem: Decodable, Identifiable {
    let id: Int?
    let rewardDate: String?
    let rewardDatetime: String?
    let partnerAccount: String?
    let clientAccountType: String?
    let country: String?
    let platform: String?
    let clientUid: String?
    let currency: String?
    let volumeLots: Double?
    let volumeMlnUsd: Double?
    let reward: Double?
    let rewardUsd: Double?
    let ordersCount: Int?
    let rewardOrder: String?
    let partnerAccountName: String?
    let clientAccount: String?
    let linkCode: String?

    enum CodingKeys: String, CodingKey {
        case id
        case rewardDate = "reward_date"
        case rewardDatetime = "reward_datetime"
        case partnerAccount = "partner_account"
        case clientAccountType = "client_account_type"
        case country, platform
        case clientUid = "client_uid"
        case currency
        case volumeLots = "volume_lots"
        case volumeMlnUsd = "volume_mln_usd"
        case reward
        case rewardUsd = "reward_usd"
        case ordersCount = "orders_count"
        case rewardOrder = "reward_order"
        case partnerAccountName = "partner_account_name"
        case clientAccount = "client_account"
        case linkCode = "link_code"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try? container.decodeIfPresent(FlexValue.self, forKey: .id)?.int
        rewardDate = try? container.decodeIfPresent(FlexValue.self, forKey: .rewardDate)?.string
        rewardDatetime = try? container.decodeIfPresent(FlexValue.self, forKey: .rewardDatetime)?.string
        partnerAccount = try? container.decodeIfPresent(FlexValue.self, forKey: .partnerAccount)?.string
        clientAccountType = try? container.decodeIfPresent(FlexValue.self, forKey: .clientAccountType)?.string
        country = try? container.decodeIfPresent(FlexValue.self, forKey: .country)?.string
        platform = try? container.decodeIfPresent(FlexValue.self, forKey: .platform)?.string
        clientUid = try? container.decodeIfPresent(FlexValue.self, forKey: .clientUid)?.string
        currency = try? container.decodeIfPresent(FlexValue.self, forKey: .currency)?.string
        volumeLots = try? container.decodeIfPresent(FlexValue.self, forKey: .volumeLots)?.double
        volumeMlnUsd = try? container.decodeIfPresent(FlexValue.self, forKey: .volumeMlnUsd)?.double
        reward = try? container.decodeIfPresent(FlexValue.self, forKey: .reward)?.double
        rewardUsd = try? container.decodeIfPresent(FlexValue.self, forKey: .rewardUsd)?.double
        ordersCount = try? container.decodeIfPresent(FlexValue.self, forKey: .ordersCount)?.int
        rewardOrder = try? container.decodeIfPresent(FlexValue.self, forKey: .rewardOrder)?.string
        partnerAccountName = try? container.decodeIfPresent(FlexValue.self, forKey: .partnerAccountName)?.string
        clientAccount = try? container.decodeIfPresent(FlexValue.self, forKey: .clientAccount)?.string
        linkCode = try? container.decodeIfPresent(FlexValue.self, forKey: .linkCode)?.string
    }

    var date: Date? {
        parseAPIDate(rewardDatetime) ?? parseAPIDate(rewardDate)
    }

    /// Stable identity for SwiftUI lists.
    var listID: String {
        if let id = id { return "id-\(id)" }
        return "\(clientAccount ?? "")-\(rewardDatetime ?? "")-\(rewardUsd ?? 0)"
    }
}

struct RewardsTotals: Decodable {
    let count: Int?
    let volumeMlnUsd: Double?
    let volumeLots: Double?
    let reward: Double?
    let rewardUsd: Double?
    let ordersCount: Int?

    enum CodingKeys: String, CodingKey {
        case count
        case volumeMlnUsd = "volume_mln_usd"
        case volumeLots = "volume_lots"
        case reward
        case rewardUsd = "reward_usd"
        case ordersCount = "orders_count"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        count = try? container.decodeIfPresent(FlexValue.self, forKey: .count)?.int
        volumeMlnUsd = try? container.decodeIfPresent(FlexValue.self, forKey: .volumeMlnUsd)?.double
        volumeLots = try? container.decodeIfPresent(FlexValue.self, forKey: .volumeLots)?.double
        reward = try? container.decodeIfPresent(FlexValue.self, forKey: .reward)?.double
        rewardUsd = try? container.decodeIfPresent(FlexValue.self, forKey: .rewardUsd)?.double
        ordersCount = try? container.decodeIfPresent(FlexValue.self, forKey: .ordersCount)?.int
    }
}

struct RewardsResponse: Decodable {
    let data: [RewardItem]
    let totals: RewardsTotals?

    enum CodingKeys: String, CodingKey {
        case data, results, totals
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        data = (try? container.decodeIfPresent([RewardItem].self, forKey: .data))
            ?? (try? container.decodeIfPresent([RewardItem].self, forKey: .results))
            ?? []
        totals = try? container.decodeIfPresent(RewardsTotals.self, forKey: .totals)
    }
}

// MARK: - Rewards by day (chart)

struct RewardByDay: Decodable, Identifiable {
    let amount: Double?
    let volumeMlnUsd: Double?
    let volumeLots: Double?
    let reward: Double?
    let rewardUsd: Double?
    let ordersCount: Int?
    let rewardDate: String?

    enum CodingKeys: String, CodingKey {
        case amount
        case volumeMlnUsd = "volume_mln_usd"
        case volumeLots = "volume_lots"
        case reward
        case rewardUsd = "reward_usd"
        case ordersCount = "orders_count"
        case rewardDate = "reward_date"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        amount = try? container.decodeIfPresent(FlexValue.self, forKey: .amount)?.double
        volumeMlnUsd = try? container.decodeIfPresent(FlexValue.self, forKey: .volumeMlnUsd)?.double
        volumeLots = try? container.decodeIfPresent(FlexValue.self, forKey: .volumeLots)?.double
        reward = try? container.decodeIfPresent(FlexValue.self, forKey: .reward)?.double
        rewardUsd = try? container.decodeIfPresent(FlexValue.self, forKey: .rewardUsd)?.double
        ordersCount = try? container.decodeIfPresent(FlexValue.self, forKey: .ordersCount)?.int
        rewardDate = try? container.decodeIfPresent(FlexValue.self, forKey: .rewardDate)?.string
    }

    var id: String { rewardDate ?? "\(rewardUsd ?? 0)" }
    var date: Date? { parseAPIDate(rewardDate) }
}

struct ByDayResponse: Decodable {
    let data: [RewardByDay]
    let totals: RewardsTotals?

    enum CodingKeys: String, CodingKey {
        case data, results, totals
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        data = (try? container.decodeIfPresent([RewardByDay].self, forKey: .data))
            ?? (try? container.decodeIfPresent([RewardByDay].self, forKey: .results))
            ?? []
        totals = try? container.decodeIfPresent(RewardsTotals.self, forKey: .totals)
    }
}

// MARK: - Clients

struct ClientItem: Decodable, Identifiable {
    let partnerAccount: String?
    let clientUid: String?
    let regDate: String?
    let clientCountry: String?
    let volumeLots: Double?
    let volumeMlnUsd: Double?
    let rewardUsd: Double?
    let tradeFn: String?
    let clientStatus: String?
    let kycPassed: Bool?
    let ftdReceived: Bool?
    let fttMade: Bool?
    let clientBalance: Double?
    let clientEquity: Double?
    let depositAmount: Double?
    let ftdAmount: Double?
    let comment: String?

    enum CodingKeys: String, CodingKey {
        case partnerAccount = "partner_account"
        case clientUid = "client_uid"
        case regDate = "reg_date"
        case clientCountry = "client_country"
        case volumeLots = "volume_lots"
        case volumeMlnUsd = "volume_mln_usd"
        case rewardUsd = "reward_usd"
        case tradeFn = "trade_fn"
        case clientStatus = "client_status"
        case kycPassed = "kyc_passed"
        case ftdReceived = "ftd_received"
        case fttMade = "ftt_made"
        case clientBalance = "client_balance"
        case clientEquity = "client_equity"
        case depositAmount = "deposit_amount"
        case ftdAmount = "ftd_amount"
        case comment
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        partnerAccount = try? container.decodeIfPresent(FlexValue.self, forKey: .partnerAccount)?.string
        clientUid = try? container.decodeIfPresent(FlexValue.self, forKey: .clientUid)?.string
        regDate = try? container.decodeIfPresent(FlexValue.self, forKey: .regDate)?.string
        clientCountry = try? container.decodeIfPresent(FlexValue.self, forKey: .clientCountry)?.string
        volumeLots = try? container.decodeIfPresent(FlexValue.self, forKey: .volumeLots)?.double
        volumeMlnUsd = try? container.decodeIfPresent(FlexValue.self, forKey: .volumeMlnUsd)?.double
        rewardUsd = try? container.decodeIfPresent(FlexValue.self, forKey: .rewardUsd)?.double
        tradeFn = try? container.decodeIfPresent(FlexValue.self, forKey: .tradeFn)?.string
        clientStatus = try? container.decodeIfPresent(FlexValue.self, forKey: .clientStatus)?.string
        kycPassed = try? container.decodeIfPresent(FlexValue.self, forKey: .kycPassed)?.bool
        ftdReceived = try? container.decodeIfPresent(FlexValue.self, forKey: .ftdReceived)?.bool
        fttMade = try? container.decodeIfPresent(FlexValue.self, forKey: .fttMade)?.bool
        clientBalance = try? container.decodeIfPresent(FlexValue.self, forKey: .clientBalance)?.double
        clientEquity = try? container.decodeIfPresent(FlexValue.self, forKey: .clientEquity)?.double
        depositAmount = try? container.decodeIfPresent(FlexValue.self, forKey: .depositAmount)?.double
        ftdAmount = try? container.decodeIfPresent(FlexValue.self, forKey: .ftdAmount)?.double
        comment = try? container.decodeIfPresent(FlexValue.self, forKey: .comment)?.string
    }

    var id: String { clientUid ?? partnerAccount ?? UUID().uuidString }
}

struct ClientsResponse: Decodable {
    let data: [ClientItem]
    let totals: RewardsTotals?

    enum CodingKeys: String, CodingKey {
        case data, results, totals
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        data = (try? container.decodeIfPresent([ClientItem].self, forKey: .data))
            ?? (try? container.decodeIfPresent([ClientItem].self, forKey: .results))
            ?? []
        totals = try? container.decodeIfPresent(RewardsTotals.self, forKey: .totals)
    }
}

// MARK: - Partner links

struct PartnerLink: Decodable, Identifiable {
    let rewardSchema: String?
    let linkCode: String?
    let isDefault: Bool?
    let isBlocked: Bool?
    let isCustom: Bool?
    let partnerAccount: String?

    enum CodingKeys: String, CodingKey {
        case rewardSchema = "reward_schema"
        case linkCode = "link_code"
        case isDefault = "is_default"
        case isBlocked = "is_blocked"
        case isCustom = "is_custom"
        case partnerAccount = "partner_account"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        rewardSchema = try? container.decodeIfPresent(FlexValue.self, forKey: .rewardSchema)?.string
        linkCode = try? container.decodeIfPresent(FlexValue.self, forKey: .linkCode)?.string
        isDefault = try? container.decodeIfPresent(FlexValue.self, forKey: .isDefault)?.bool
        isBlocked = try? container.decodeIfPresent(FlexValue.self, forKey: .isBlocked)?.bool
        isCustom = try? container.decodeIfPresent(FlexValue.self, forKey: .isCustom)?.bool
        partnerAccount = try? container.decodeIfPresent(FlexValue.self, forKey: .partnerAccount)?.string
    }

    var id: String { linkCode ?? UUID().uuidString }
}

struct LinksResponse: Decodable {
    let data: [PartnerLink]
    let total: Int?

    enum CodingKeys: String, CodingKey {
        case data, results, total
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        data = (try? container.decodeIfPresent([PartnerLink].self, forKey: .data))
            ?? (try? container.decodeIfPresent([PartnerLink].self, forKey: .results))
            ?? []
        total = try? container.decodeIfPresent(FlexValue.self, forKey: .total)?.int
    }
}

struct DefaultLink: Decodable {
    let fullDefaultLink: String?
    let domain: String?
    let code: String?
    let path: String?
    let url: String?

    enum CodingKeys: String, CodingKey {
        case fullDefaultLink = "full_default_link"
        case domain, code, path, url
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        fullDefaultLink = try? container.decodeIfPresent(FlexValue.self, forKey: .fullDefaultLink)?.string
        domain = try? container.decodeIfPresent(FlexValue.self, forKey: .domain)?.string
        code = try? container.decodeIfPresent(FlexValue.self, forKey: .code)?.string
        path = try? container.decodeIfPresent(FlexValue.self, forKey: .path)?.string
        url = try? container.decodeIfPresent(FlexValue.self, forKey: .url)?.string
    }

    var displayLink: String? {
        fullDefaultLink ?? url
    }
}

// MARK: - Campaigns

struct CampaignLink: Decodable {
    let link: String?
    let platform: String?
    let os: String?
    let tags: [String]?
    let linkCode: String?
    let isBlocked: Bool?
    let isCustom: Bool?

    enum CodingKeys: String, CodingKey {
        case link, platform, os, tags
        case linkCode = "link_code"
        case isBlocked = "is_blocked"
        case isCustom = "is_custom"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        link = try? container.decodeIfPresent(FlexValue.self, forKey: .link)?.string
        platform = try? container.decodeIfPresent(FlexValue.self, forKey: .platform)?.string
        os = try? container.decodeIfPresent(FlexValue.self, forKey: .os)?.string
        tags = (try? container.decodeIfPresent([String].self, forKey: .tags)) ?? []
        linkCode = try? container.decodeIfPresent(FlexValue.self, forKey: .linkCode)?.string
        isBlocked = try? container.decodeIfPresent(FlexValue.self, forKey: .isBlocked)?.bool
        isCustom = try? container.decodeIfPresent(FlexValue.self, forKey: .isCustom)?.bool
    }
}

struct Campaign: Decodable, Identifiable {
    let campaignCode: String?
    let title: String?
    let linkCount: Int?
    let archived: Bool?
    let baseLink: String?
    let linkCode: String?
    let created: String?
    let rewardSchema: String?
    let links: [CampaignLink]?

    enum CodingKeys: String, CodingKey {
        case campaignCode = "campaign_code"
        case title
        case linkCount = "link_count"
        case archived
        case baseLink = "base_link"
        case linkCode = "link_code"
        case created
        case rewardSchema = "reward_schema"
        case links
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        campaignCode = try? container.decodeIfPresent(FlexValue.self, forKey: .campaignCode)?.string
        title = try? container.decodeIfPresent(FlexValue.self, forKey: .title)?.string
        linkCount = try? container.decodeIfPresent(FlexValue.self, forKey: .linkCount)?.int
        archived = try? container.decodeIfPresent(FlexValue.self, forKey: .archived)?.bool
        baseLink = try? container.decodeIfPresent(FlexValue.self, forKey: .baseLink)?.string
        linkCode = try? container.decodeIfPresent(FlexValue.self, forKey: .linkCode)?.string
        created = try? container.decodeIfPresent(FlexValue.self, forKey: .created)?.string
        rewardSchema = try? container.decodeIfPresent(FlexValue.self, forKey: .rewardSchema)?.string
        links = (try? container.decodeIfPresent([CampaignLink].self, forKey: .links)) ?? []
    }

    var id: String { campaignCode ?? title ?? UUID().uuidString }
}

struct CampaignsResponse: Decodable {
    let data: [Campaign]

    enum CodingKeys: String, CodingKey {
        case data, results
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        data = (try? container.decodeIfPresent([Campaign].self, forKey: .data))
            ?? (try? container.decodeIfPresent([Campaign].self, forKey: .results))
            ?? []
    }
}

// MARK: - Rebates

struct RebateGroup: Decodable, Identifiable {
    let id: Int?
    let partnerUid: String?
    let groupTitle: String?
    let groupType: String?
    let clientsCount: Int?
    let rebatePercent: Double?
    let created: String?
    let isDefault: Bool?
    let rebatePeriod: String?

    enum CodingKeys: String, CodingKey {
        case id
        case partnerUid = "partner_uid"
        case groupTitle = "group_title"
        case groupType = "group_type"
        case clientsCount = "clients_count"
        case rebatePercent = "rebate_percent"
        case created
        case isDefault = "is_default"
        case rebatePeriod = "rebate_period"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try? container.decodeIfPresent(FlexValue.self, forKey: .id)?.int
        partnerUid = try? container.decodeIfPresent(FlexValue.self, forKey: .partnerUid)?.string
        groupTitle = try? container.decodeIfPresent(FlexValue.self, forKey: .groupTitle)?.string
        groupType = try? container.decodeIfPresent(FlexValue.self, forKey: .groupType)?.string
        clientsCount = try? container.decodeIfPresent(FlexValue.self, forKey: .clientsCount)?.int
        rebatePercent = try? container.decodeIfPresent(FlexValue.self, forKey: .rebatePercent)?.double
        created = try? container.decodeIfPresent(FlexValue.self, forKey: .created)?.string
        isDefault = try? container.decodeIfPresent(FlexValue.self, forKey: .isDefault)?.bool
        rebatePeriod = try? container.decodeIfPresent(FlexValue.self, forKey: .rebatePeriod)?.string
    }

    var listID: String {
        if let id = id { return "group-\(id)" }
        return groupTitle ?? UUID().uuidString
    }
}

struct RebateGroupsResponse: Decodable {
    let data: [RebateGroup]

    enum CodingKeys: String, CodingKey {
        case data, results
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        data = (try? container.decodeIfPresent([RebateGroup].self, forKey: .data))
            ?? (try? container.decodeIfPresent([RebateGroup].self, forKey: .results))
            ?? []
    }
}

struct AutoRebate: Decodable, Identifiable {
    let id: Int?
    let date: String?
    let clientsCount: Int?
    let clientsApprovedCount: Int?
    let clientsRejectedCount: Int?
    let rewardUsd: Double?
    let topayRebateUsd: Double?
    let status: String?
    let rejectedRebateUsd: Double?
    let errorRebateUsd: Double?
    let processedRebateUsd: Double?
    let groupId: Int?
    let groupName: String?
    let clientsPendingCount: Int?
    let pendingRewardUsd: Double?

    enum CodingKeys: String, CodingKey {
        case id, date
        case clientsCount = "clients_count"
        case clientsApprovedCount = "clients_approved_count"
        case clientsRejectedCount = "clients_rejected_count"
        case rewardUsd = "reward_usd"
        case topayRebateUsd = "topay_rebate_usd"
        case status
        case rejectedRebateUsd = "rejected_rebate_usd"
        case errorRebateUsd = "error_rebate_usd"
        case processedRebateUsd = "processed_rebate_usd"
        case groupId = "group_id"
        case groupName = "group_name"
        case clientsPendingCount = "clients_pending_count"
        case pendingRewardUsd = "pending_reward_usd"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try? container.decodeIfPresent(FlexValue.self, forKey: .id)?.int
        date = try? container.decodeIfPresent(FlexValue.self, forKey: .date)?.string
        clientsCount = try? container.decodeIfPresent(FlexValue.self, forKey: .clientsCount)?.int
        clientsApprovedCount = try? container.decodeIfPresent(FlexValue.self, forKey: .clientsApprovedCount)?.int
        clientsRejectedCount = try? container.decodeIfPresent(FlexValue.self, forKey: .clientsRejectedCount)?.int
        rewardUsd = try? container.decodeIfPresent(FlexValue.self, forKey: .rewardUsd)?.double
        topayRebateUsd = try? container.decodeIfPresent(FlexValue.self, forKey: .topayRebateUsd)?.double
        status = try? container.decodeIfPresent(FlexValue.self, forKey: .status)?.string
        rejectedRebateUsd = try? container.decodeIfPresent(FlexValue.self, forKey: .rejectedRebateUsd)?.double
        errorRebateUsd = try? container.decodeIfPresent(FlexValue.self, forKey: .errorRebateUsd)?.double
        processedRebateUsd = try? container.decodeIfPresent(FlexValue.self, forKey: .processedRebateUsd)?.double
        groupId = try? container.decodeIfPresent(FlexValue.self, forKey: .groupId)?.int
        groupName = try? container.decodeIfPresent(FlexValue.self, forKey: .groupName)?.string
        clientsPendingCount = try? container.decodeIfPresent(FlexValue.self, forKey: .clientsPendingCount)?.int
        pendingRewardUsd = try? container.decodeIfPresent(FlexValue.self, forKey: .pendingRewardUsd)?.double
    }

    var listID: String {
        if let id = id { return "rebate-\(id)" }
        return "\(groupName ?? "")-\(date ?? "")"
    }
}

struct AutoRebatesResponse: Decodable {
    let data: [AutoRebate]

    enum CodingKeys: String, CodingKey {
        case data, results
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        data = (try? container.decodeIfPresent([AutoRebate].self, forKey: .data))
            ?? (try? container.decodeIfPresent([AutoRebate].self, forKey: .results))
            ?? []
    }
}

// MARK: - Affiliation check

struct AffiliationResponse: Decodable {
    let affiliation: Bool?
    let accounts: [String]?
    let clientUid: String?

    enum CodingKeys: String, CodingKey {
        case affiliation, accounts
        case clientUid = "client_uid"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        affiliation = try? container.decodeIfPresent(FlexValue.self, forKey: .affiliation)?.bool
        accounts = (try? container.decodeIfPresent([String].self, forKey: .accounts)) ?? []
        clientUid = try? container.decodeIfPresent(FlexValue.self, forKey: .clientUid)?.string
    }
}
