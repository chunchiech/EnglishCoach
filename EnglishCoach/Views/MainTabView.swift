import SwiftUI

public struct MainTabView: View {
    public static let hasSeenOnboardingPaywallKey = "hasSeenOnboardingPaywall"
    
    @State private var selectedTab = 0
    @State private var showNotificationOnboarding = false
    @State private var showPersonalizedOnboarding = false
    @State private var showOnboardingPaywall = false
    
    public init() {}
    
    /// Evaluates whether the one-time post-onboarding paywall should be displayed for the current app state.
    /// Following monetization UX guidelines, onboarding does NOT force an automatic paywall popup.
    @MainActor
    public static func shouldShowOnboardingPaywall(
        userDefaults: UserDefaults = .standard
    ) -> Bool {
        return false
    }
    
    /// Pure logic evaluator for testability and custom environment checks.
    public static func shouldShowOnboardingPaywall(
        userDefaults: UserDefaults,
        isPremium: Bool
    ) -> Bool {
        return false
    }
    
    public var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView(onNavigateToTranslation: {
                selectedTab = 1
            })
            .tabItem {
                Label("首頁", systemImage: "house.fill")
            }
            .tag(0)
            
            VoiceTranslationView()
                .tabItem {
                    Label("即時翻譯", systemImage: "waveform.and.mic")
                }
                .tag(1)
            
            SettingsView()
                .tabItem {
                    Label("設定", systemImage: "gearshape.fill")
                }
                .tag(2)
        }
        .tint(.purple)
        .accentColor(.purple)
        .fullScreenCover(isPresented: $showPersonalizedOnboarding) {
            PersonalizedOnboardingView {
                checkAndShowNotificationOnboarding()
                NotificationCenter.default.post(name: .onboardingDidComplete, object: nil)
            }
        }
        .sheet(isPresented: $showNotificationOnboarding) {
            NotificationOnboardingView(onFinished: {
                showNotificationOnboarding = false
            })
        }
        .sheet(isPresented: $showOnboardingPaywall) {
            PremiumView()
        }
        .onAppear {
            checkAndShowOnboardingFlow()
        }
    }
    
    private func checkAndShowOnboardingFlow() {
        let hasCompletedPersonalized = UserDefaults.standard.bool(forKey: PersonalizedOnboardingPreferences.onboardingCompletedKey)
        if !hasCompletedPersonalized {
            showPersonalizedOnboarding = true
        } else {
            let hasCompletedNotification = UserDefaults.standard.bool(forKey: NotificationOnboardingView.onboardingFlagKey)
            if !hasCompletedNotification {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    self.showNotificationOnboarding = true
                }
            }
        }
    }
    
    private func checkAndShowNotificationOnboarding() {
        let hasCompleted = UserDefaults.standard.bool(forKey: NotificationOnboardingView.onboardingFlagKey)
        if !hasCompleted {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                self.showNotificationOnboarding = true
            }
        }
    }
    
    private func checkAndShowPostOnboardingPaywall() {
        guard Self.shouldShowOnboardingPaywall() else { return }
        UserDefaults.standard.set(true, forKey: Self.hasSeenOnboardingPaywallKey)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            // Guard against presenting paywall if user already entered daily practice
            guard !UserDefaults.standard.bool(forKey: "isDailyLearningActive") else { return }
            self.showOnboardingPaywall = true
        }
    }
}
