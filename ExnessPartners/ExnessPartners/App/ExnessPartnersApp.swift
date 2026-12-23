import SwiftUI

@main
struct ExnessPartnersApp: App {

    @StateObject private var session: SessionStore
    @StateObject private var monitor: CommissionMonitor
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let session = SessionStore()
        let monitor = CommissionMonitor(apiClient: session.apiClient)
        _session = StateObject(wrappedValue: session)
        _monitor = StateObject(wrappedValue: monitor)
        // Register the background refresh task as early as possible.
        BackgroundRefresh.register(apiClient: session.apiClient)
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if session.isLoggedIn {
                    MainTabView()
                } else {
                    LoginView()
                }
            }
            .environmentObject(session)
            .environmentObject(monitor)
            .preferredColorScheme(.dark)
            .onChange(of: scenePhase) { phase in
                switch phase {
                case .active:
                    if session.isLoggedIn {
                        monitor.start()
                    }
                    NotificationManager.clearBadge()
                case .background:
                    monitor.stop()
                    BackgroundRefresh.schedule()
                default:
                    break
                }
            }
        }
    }
}
