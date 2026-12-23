import SwiftUI

struct MainTabView: View {

    @EnvironmentObject private var monitor: CommissionMonitor

    var body: some View {
        ZStack {
            TabView {
                DashboardView()
                    .tabItem {
                        Label("Tổng quan", systemImage: "chart.bar.fill")
                    }

                RewardsHistoryView()
                    .tabItem {
                        Label("Hoa hồng", systemImage: "dollarsign.circle.fill")
                    }

                ClientsView()
                    .tabItem {
                        Label("Khách hàng", systemImage: "person.2.fill")
                    }

                LinksView()
                    .tabItem {
                        Label("Liên kết", systemImage: "link")
                    }

                SettingsView()
                    .tabItem {
                        Label("Cài đặt", systemImage: "gearshape.fill")
                    }
            }
            .tint(Theme.yellow)

            // Instant in-app popup when new commission arrives.
            if let event = monitor.newCommissionEvent {
                CommissionPopupView(event: event) {
                    monitor.dismissEvent()
                }
                .transition(.scale.combined(with: .opacity))
                .zIndex(1)
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: monitor.newCommissionEvent?.id)
    }
}
