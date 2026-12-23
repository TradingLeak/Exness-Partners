import SwiftUI

struct SettingsView: View {

    @EnvironmentObject private var session: SessionStore
    @EnvironmentObject private var monitor: CommissionMonitor

    @State private var notificationStatus: String = "Chưa kiểm tra"
    @State private var showLogoutConfirm: Bool = false

    private let intervalOptions: [(String, TimeInterval)] = [
        ("30 giây", 30),
        ("1 phút", 60),
        ("2 phút", 120),
        ("5 phút", 300)
    ]

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Thông báo hoa hồng")) {
                    Toggle("Bật thông báo khi có hoa hồng", isOn: $monitor.notificationsEnabled)
                    HStack {
                        Text("Trạng thái quyền thông báo")
                        Spacer()
                        Text(notificationStatus)
                            .foregroundColor(Theme.secondaryText)
                    }
                    Button("Xin quyền thông báo") {
                        Task {
                            let granted = await NotificationManager.requestAuthorization()
                            notificationStatus = granted ? "Đã cấp quyền ✓" : "Chưa cấp quyền"
                        }
                    }
                    Button("Gửi thông báo thử") {
                        NotificationManager.sendTestNotification()
                    }
                    Text("Khi phát hiện hoa hồng mới, app sẽ hiện popup ngay trong app và gửi thông báo đẩy (local notification) kể cả khi app đang chạy nền.")
                        .font(.caption)
                        .foregroundColor(Theme.secondaryText)
                }

                Section(header: Text("Tần suất kiểm tra")) {
                    Picker("Kiểm tra mỗi", selection: $monitor.pollInterval) {
                        ForEach(intervalOptions, id: \.1) { label, value in
                            Text(label).tag(value)
                        }
                    }
                    .pickerStyle(.menu)
                    Text("Tần suất càng ngắn càng phát hiện nhanh, nhưng tốn pin hơn. Khuyến nghị: 1 phút.")
                        .font(.caption)
                        .foregroundColor(Theme.secondaryText)
                    HStack {
                        Text("Lần kiểm tra gần nhất")
                        Spacer()
                        Text(AppFormatters.dateTimeString(monitor.lastCheckedAt))
                            .foregroundColor(Theme.secondaryText)
                    }
                    Button("Kiểm tra ngay bây giờ") {
                        Task { await monitor.checkNow() }
                    }
                }

                Section(header: Text("Tài khoản")) {
                    HStack {
                        Text("Email")
                        Spacer()
                        Text(session.email)
                            .foregroundColor(Theme.secondaryText)
                    }
                    HStack {
                        Text("Ghi nhớ đăng nhập")
                        Spacer()
                        Text(session.hasStoredCredentials ? "Đang bật" : "Đang tắt")
                            .foregroundColor(Theme.secondaryText)
                    }
                    Button(role: .destructive) {
                        showLogoutConfirm = true
                    } label: {
                        Text("Đăng xuất")
                    }
                }

                Section(header: Text("Về app")) {
                    HStack {
                        Text("Phiên bản")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(Theme.secondaryText)
                    }
                    HStack {
                        Text("API")
                        Spacer()
                        Text("my.exnessaffiliates.com/api")
                            .font(.caption)
                            .foregroundColor(Theme.secondaryText)
                    }
                    Link("Tài liệu Partnership API", destination: URL(string: "https://my.exnessaffiliates.com/api/schema/")!)
                    Link("Mở Partner Personal Area", destination: URL(string: "https://www.exnessaffiliates.com")!)
                }
            }
            .background(Theme.background)
            .navigationTitle("Cài đặt")
            .navigationBarTitleDisplayMode(.large)
            .task {
                let status = await NotificationManager.authorizationStatus()
                switch status {
                case .authorized: notificationStatus = "Đã cấp quyền ✓"
                case .denied: notificationStatus = "Đã từ chối"
                case .notDetermined: notificationStatus = "Chưa hỏi"
                case .provisional: notificationStatus = "Tạm thời"
                case .ephemeral: notificationStatus = "Tạm thời"
                @unknown default: notificationStatus = "Không rõ"
                }
            }
            .alert(isPresented: $showLogoutConfirm) {
                Alert(
                    title: Text("Đăng xuất?"),
                    message: Text("Bạn sẽ cần đăng nhập lại để xem hoa hồng."),
                    primaryButton: .destructive(Text("Đăng xuất")) {
                        monitor.stop()
                        session.logout()
                    },
                    secondaryButton: .cancel(Text("Hủy"))
                )
            }
        }
    }
}
