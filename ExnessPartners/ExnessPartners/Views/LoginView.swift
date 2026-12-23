import SwiftUI

struct LoginView: View {

    @EnvironmentObject private var session: SessionStore
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var remember: Bool = true
    @State private var showPassword: Bool = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    header
                    form
                    if let error = session.errorMessage {
                        ErrorBanner(message: error)
                    }
                    footer
                }
                .padding(24)
            }
            .background(Theme.background)
            .navigationTitle("Đăng nhập")
            .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear {
            if let storedEmail = KeychainHelper.read(forKey: KeychainHelper.emailKey) {
                email = storedEmail
            }
        }
    }

    private var header: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Theme.yellow)
                    .frame(width: 84, height: 84)
                Text("E")
                    .font(.system(size: 44, weight: .black))
                    .foregroundColor(.black)
            }
            Text("Exness Partners")
                .font(.largeTitle)
                .fontWeight(.bold)
            Text("Theo dõi hoa hồng IB theo thời gian thực\nSố dư • Lịch sử • Thông báo tức thì")
                .font(.subheadline)
                .foregroundColor(Theme.secondaryText)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 24)
    }

    private var form: some View {
        CardContainer {
            VStack(spacing: 16) {
                TextField("Email Exness Partners", text: $email)
                    .keyboardType(.emailAddress)
                    .textContentType(.emailAddress)
                    .autocorrectionDisabled(true)
                    .textInputAutocapitalization(.never)
                    .padding(12)
                    .background(Color.white.opacity(0.06))
                    .cornerRadius(10)

                HStack {
                    if showPassword {
                        TextField("Mật khẩu", text: $password)
                    } else {
                        SecureField("Mật khẩu", text: $password)
                    }
                    Button(action: { showPassword.toggle() }) {
                        Image(systemName: showPassword ? "eye.slash" : "eye")
                            .foregroundColor(Theme.secondaryText)
                    }
                }
                .padding(12)
                .background(Color.white.opacity(0.06))
                .cornerRadius(10)

                Toggle("Ghi nhớ đăng nhập (để tự động kiểm tra hoa hồng khi chạy nền)", isOn: $remember)
                    .font(.subheadline)
                    .tint(Theme.yellow)

                PrimaryButton(title: "Đăng nhập", isLoading: session.isLoading) {
                    Task {
                        await session.login(email: email.trimmingCharacters(in: .whitespaces),
                                            password: password,
                                            remember: remember)
                    }
                }
                .disabled(email.isEmpty || password.isEmpty)

                Text("Mật khẩu được lưu trong Keychain của iPhone và chỉ gửi tới máy chủ chính thức của Exness (my.exnessaffiliates.com).")
                    .font(.caption2)
                    .foregroundColor(Theme.secondaryText)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 8) {
            Text("Chưa có tài khoản Partner?")
                .font(.subheadline)
                .foregroundColor(Theme.secondaryText)
            Link("Đăng ký tại exnessaffiliates.com", destination: URL(string: "https://www.exnessaffiliates.com")!)
                .font(.subheadline)
                .foregroundColor(Theme.yellow)
            Link("Xem tài liệu Partnership API", destination: URL(string: "https://my.exnessaffiliates.com/api/schema/")!)
                .font(.caption)
                .foregroundColor(Theme.secondaryText)
        }
        .padding(.top, 8)
    }
}
