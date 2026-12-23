import SwiftUI
import UIKit

/// Instant in-app popup shown the moment new commission is detected.
struct CommissionPopupView: View {

    let event: NewCommissionEvent
    var onDismiss: () -> Void

    @State private var autoDismissWork: DispatchWorkItem?

    var body: some View {
        VStack {
            Spacer()
            VStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Theme.yellow)
                        .frame(width: 72, height: 72)
                    Text("💰")
                        .font(.system(size: 36))
                }
                .scaleEffect(1.0)

                Text("Hoa hồng mới!")
                    .font(.title2)
                    .fontWeight(.bold)

                Text(AppFormatters.usdSignedString(event.amount))
                    .font(.system(size: 40, weight: .black))
                    .foregroundColor(Theme.yellow)

                if event.rewardsCount > 1 {
                    Text("\(event.rewardsCount) khoản hoa hồng mới")
                        .font(.subheadline)
                        .foregroundColor(Theme.secondaryText)
                }
                if let client = event.clientAccount {
                    Text("Từ client \(client)")
                        .font(.subheadline)
                        .foregroundColor(Theme.secondaryText)
                }
                if let date = event.date {
                    Text(AppFormatters.dateTimeString(date))
                        .font(.caption)
                        .foregroundColor(Theme.secondaryText)
                }

                HStack(spacing: 12) {
                    Button("Đóng") {
                        cancelAutoDismiss()
                        onDismiss()
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(10)

                    Button("Xem lịch sử") {
                        cancelAutoDismiss()
                        onDismiss()
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
                    .background(Theme.yellow)
                    .foregroundColor(.black)
                    .font(.system(size: 16, weight: .bold))
                    .cornerRadius(10)
                }
                .padding(.top, 4)
            }
            .padding(28)
            .background(Color(red: 0.12, green: 0.12, blue: 0.16))
            .cornerRadius(24)
            .overlay(
                RoundedRectangle(cornerRadius: 24)
                    .stroke(Theme.yellow.opacity(0.5), lineWidth: 1.5)
            )
            .shadow(color: .black.opacity(0.6), radius: 24, x: 0, y: 12)
            .padding(24)
            Spacer()
        }
        .background(Color.black.opacity(0.55))
        .onAppear {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            let work = DispatchWorkItem { onDismiss() }
            autoDismissWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 10, execute: work)
        }
        .onDisappear {
            cancelAutoDismiss()
        }
    }

    private func cancelAutoDismiss() {
        autoDismissWork?.cancel()
        autoDismissWork = nil
    }
}
