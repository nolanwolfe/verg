import SwiftUI
import UIKit

/// Main app entry point
@main
struct VergApp: App {
    // MARK: - Services
    @StateObject private var storageService = StorageService.shared
    @StateObject private var purchaseService = PurchaseService.shared
    @Environment(\.scenePhase) private var scenePhase

    // MARK: - Initialization
    init() {
        configurePurchases()
        configureAppearance()
        warmServices()
    }

    /// Build the singletons here rather than letting a view build them.
    ///
    /// `CandleService.shared` was first touched by `HomeView`'s
    /// `@StateObject private var viewModel = HomeViewModel()`, whose
    /// autoclosure SwiftUI evaluates *during* the first view update. Its
    /// init calls `refreshDaysLit()`, which writes `StorageService.stats`
    /// and then its own four published properties — two objects publishing
    /// mid-update, which is precisely the two "Publishing changes from
    /// within view updates is not allowed" faults the app logged on every
    /// launch.
    ///
    /// Constructing it before there is a view to update makes the same work
    /// happen at the same moment in the launch sequence, just outside a
    /// SwiftUI transaction. `CandleService` pulls `StorageService` and
    /// `PurchaseService` in as its own dependencies, so touching it is
    /// enough.
    private func warmServices() {
        _ = CandleService.shared
    }

    // MARK: - Purchase Configuration
    private func configurePurchases() {
        // PurchaseService handles both StoreKit testing and RevenueCat
        // Set revenueCatAPIKey in PurchaseService.swift when ready for production
        PurchaseService.shared.configure()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(storageService)
                .environmentObject(purchaseService)
                // Left open across midnight (a session that runs late, a phone on
                // the desk): scenePhase never changes, so the day has to be noticed
                // on its own.
                .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: DispatchQueue.main)) { _ in
                    CandleService.shared.refreshDaysLit()
                    ReminderService.reschedule()
                }
                // Appearance is resolved in ContentView, which knows which
                // tab is on screen — the candle tabs are dark whatever the
                // setting says, and that has to reach the window so the
                // status bar and tab bar come with them.
        }
        // Screen brightness is the app's for as long as the app is in front,
        // and the user's again the moment it isn't. This is the *only* place
        // it is handed back — screens no longer restore it on disappear, so
        // moving between tabs leaves it alone.
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                BrightnessService.shared.reapplyAfterForeground()
                AppLockService.shared.handleDidBecomeActive()
                // The audio session goes inactive while backgrounded and
                // does not come back on its own; without this, ambience is
                // silent for the rest of the process after one trip out.
                AudioService.shared.reactivateSession()
                // Back after midnight, or after days away: the candle has to
                // re-evaluate before anything reads it, or Home keeps
                // yesterday's "written today" and the calendar misses the gap.
                CandleService.shared.refreshDaysLit()
                ReminderService.reschedule()
            case .background:
                // `.background` only. `.inactive` also fires for a pulled-down
                // Control Center, a notification banner, or a glance at the
                // app switcher — handing brightness back on any of those made
                // the screen jump while the app was still on screen, which is
                // exactly the reset this service exists to prevent.
                BrightnessService.shared.relinquish()
                // The one phase that locks. See AppLockService's type note
                // for why `.inactive` must not.
                AppLockService.shared.handleDidEnterBackground()
            case .inactive:
                // Momentary — the app is still on screen. Leave brightness be.
                // The lock covers the app-switcher snapshot here but does not
                // engage: Control Center and notification banners land here
                // too, and locking on those throws the user out mid-session.
                AppLockService.shared.handleWillResignActive()
            @unknown default:
                break
            }
        }
    }

    // MARK: - Appearance Configuration
    private func configureAppearance() {
        // Tab bar appearance
        let tabBarAppearance = UITabBarAppearance()
        tabBarAppearance.configureWithOpaqueBackground()
        tabBarAppearance.backgroundColor = UIColor(Theme.Colors.background)

        UITabBar.appearance().standardAppearance = tabBarAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabBarAppearance

        // Navigation bar appearance
        let navBarAppearance = UINavigationBarAppearance()
        navBarAppearance.configureWithOpaqueBackground()
        navBarAppearance.backgroundColor = UIColor(Theme.Colors.background)
        navBarAppearance.titleTextAttributes = [
            .foregroundColor: UIColor(Theme.Colors.primaryText)
        ]
        navBarAppearance.largeTitleTextAttributes = [
            .foregroundColor: UIColor(Theme.Colors.primaryText)
        ]

        UINavigationBar.appearance().standardAppearance = navBarAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navBarAppearance
        UINavigationBar.appearance().compactAppearance = navBarAppearance

        // Tint color
        UIView.appearance(whenContainedInInstancesOf: [UIAlertController.self]).tintColor = UIColor(Theme.Colors.accent)
    }
}
