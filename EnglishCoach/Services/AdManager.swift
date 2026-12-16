import Foundation
import UIKit
import GoogleMobileAds
import UserMessagingPlatform

// MARK: - Ad Service Protocol

@MainActor
public protocol AdServiceProtocol: AnyObject {
    var isRewardedAdReady: Bool { get }
    var isInterstitialAdReady: Bool { get }
    var canShowQuizInterstitial: Bool { get }
    
    func initialize()
    func loadRewardedAd()
    func loadInterstitialAd()
    
    func showRewardedAd(
        from viewController: UIViewController?,
        onRewardEarned: @escaping () -> Void,
        onDismissed: (() -> Void)?
    )
    
    func showRewardedAd(
        from viewController: UIViewController?,
        onRewardEarned: @escaping (_ sessionID: String) -> Void,
        onDismissed: (() -> Void)?
    )
    
    func showRewardedAd(completion: @escaping (Bool) -> Void)
    
    func showInterstitialAd(
        from viewController: UIViewController?,
        onDismissed: @escaping () -> Void
    )
    
    func showInterstitialAd(completion: @escaping () -> Void)
}

// MARK: - AdManager (Google AdMob Implementation)

@MainActor
public final class AdManager: NSObject, ObservableObject, AdServiceProtocol {
    public static let shared = AdManager()
    
    // MARK: - AdMob Identifiers (Official & Test IDs)
    // Google Official Test IDs
    public static let testApplicationID = "ca-app-pub-3940256099942544~1458002511"
    public static let testRewardedAdUnitID = "ca-app-pub-3940256099942544/1712485313"
    public static let testInterstitialAdUnitID = "ca-app-pub-3940256099942544/4411468910"
    
    // Official Production IDs
    public static let productionApplicationID = "ca-app-pub-9011851536297498~4450047672"
    public static let productionRewardedAdUnitID = "ca-app-pub-9011851536297498/7044063608"
    public static let productionInterstitialAdUnitID: String? = nil
    
    // Environment-aware ad unit resolution
    private var customRewardedAdUnitID: String? = nil
    public var rewardedAdUnitID: String {
        get {
            if let custom = customRewardedAdUnitID {
                return custom
            }
            #if DEBUG
            return AdManager.testRewardedAdUnitID
            #else
            return AdManager.productionRewardedAdUnitID
            #endif
        }
        set {
            customRewardedAdUnitID = newValue
        }
    }
    
    private var customInterstitialAdUnitID: String? = nil
    public var interstitialAdUnitID: String {
        get {
            if let custom = customInterstitialAdUnitID {
                return custom
            }
            #if DEBUG
            return AdManager.testInterstitialAdUnitID
            #else
            return AdManager.productionInterstitialAdUnitID ?? AdManager.testInterstitialAdUnitID
            #endif
        }
        set {
            customInterstitialAdUnitID = newValue
        }
    }
    
    // MARK: - Anti-Duplicate Rewarded Ad Session Tracking
    private let kClaimedRewardSessionIDs = "admob_claimed_reward_session_ids"
    private var claimedRewardSessionIDs: Set<String> = []
    private var currentSessionID: String? = nil
    
    // MARK: - Published State
    @Published public private(set) var isRewardedAdReady: Bool = false
    @Published public private(set) var isInterstitialAdReady: Bool = false
    @Published public private(set) var isInitialized: Bool = false
    
    // MARK: - Internal Ad Objects
    private var rewardedAd: GADRewardedAd?
    private var interstitialAd: GADInterstitialAd?
    private var isRewardedLoading: Bool = false
    private var isInterstitialLoading: Bool = false
    
    // MARK: - Presentation Callbacks
    private var activeRewardEarnedCallback: (() -> Void)?
    private var activeRewardedDismissedCallback: (() -> Void)?
    private var activeInterstitialDismissedCallback: (() -> Void)?
    private var didEarnRewardInCurrentSession: Bool = false
    
    // MARK: - Interstitial Session Gating & Frequency Control
    // Zero Ad Interference Principle: Interstitial ads are completely removed.
    private var lastQuizInterstitialDate: Date? = nil
    
    public var canShowQuizInterstitial: Bool {
        // Strict Rule: Never show interstitials in next version (zero ad interference during study)
        return false
    }
    
    private override init() {
        super.init()
        let saved = UserDefaults.standard.stringArray(forKey: kClaimedRewardSessionIDs) ?? []
        self.claimedRewardSessionIDs = Set(saved)
    }
    
    /// Anti-duplicate validation: returns true if this reward session has never been claimed before.
    @discardableResult
    public func claimReward(for sessionID: String) -> Bool {
        guard !claimedRewardSessionIDs.contains(sessionID) else {
            print("AdMob: Session \(sessionID) has already claimed reward. Duplicate rejected.")
            return false
        }
        claimedRewardSessionIDs.insert(sessionID)
        UserDefaults.standard.set(Array(claimedRewardSessionIDs), forKey: kClaimedRewardSessionIDs)
        return true
    }
    
    public func resetClaimedRewardsForTesting() {
        claimedRewardSessionIDs.removeAll()
        UserDefaults.standard.removeObject(forKey: kClaimedRewardSessionIDs)
    }
    
    // MARK: - Initialization & Consent
    
    public func initialize() {
        guard !isInitialized else { return }
        isInitialized = true
        
        // Consent handling via Google User Messaging Platform (UMP)
        let parameters = UMPRequestParameters()
        // Do not tag under-age of consent unless configured
        parameters.tagForUnderAgeOfConsent = false
        
        UMPConsentInformation.sharedInstance.requestConsentInfoUpdate(with: parameters) { [weak self] requestConsentError in
            guard let self = self else { return }
            
            if let error = requestConsentError {
                print("AdMob UMP: Consent info update failed: \(error.localizedDescription). Proceeding with initialization.")
                Task { @MainActor [weak self] in
                    self?.startGoogleMobileAdsSDK()
                }
                return
            }
            
            Task { @MainActor [weak self] in
                let topVC = UIViewController.topMostViewController()
                UMPConsentForm.loadAndPresentIfRequired(from: topVC) { [weak self] loadAndPresentError in
                    if let error = loadAndPresentError {
                        print("AdMob UMP: Consent form presentation failed: \(error.localizedDescription)")
                    }
                    Task { @MainActor [weak self] in
                        self?.startGoogleMobileAdsSDK()
                    }
                }
            }
        }
    }
    
    private func startGoogleMobileAdsSDK() {
        // Enforce Google UMP consent rule: do not issue ad requests unless canRequestAds is true
        guard UMPConsentInformation.sharedInstance.canRequestAds else {
            print("AdMob UMP: canRequestAds is false. Ad loading deferred until valid consent state.")
            return
        }
        GADMobileAds.sharedInstance().audioVideoManager.audioSessionIsApplicationManaged = true
        GADMobileAds.sharedInstance().start { [weak self] status in
            print("AdMob: SDK initialized successfully.")
            Task { @MainActor in
                self?.loadPreloadAdsIfEligible()
            }
        }
    }
    
    /// Checks whether Google UMP requires presenting the Privacy Options Form (e.g. EEA/UK GDPR).
    public var isPrivacyOptionsFormRequired: Bool {
        return UMPConsentInformation.sharedInstance.privacyOptionsRequirementStatus == .required
    }
    
    /// Presents Google UMP Privacy Options Form to allow users to review or revoke ad consent anytime.
    public func presentPrivacyOptions(from viewController: UIViewController? = nil, completion: ((Error?) -> Void)? = nil) {
        let topVC = viewController ?? UIViewController.topMostViewController()
        guard let presentingVC = topVC else {
            completion?(nil)
            return
        }
        UMPConsentForm.presentPrivacyOptionsForm(from: presentingVC) { [weak self] formError in
            if let error = formError {
                print("AdMob UMP: Privacy options form presentation error: \(error.localizedDescription)")
            }
            if UMPConsentInformation.sharedInstance.canRequestAds {
                self?.startGoogleMobileAdsSDK()
            }
            completion?(formError)
        }
    }
    
    private func loadPreloadAdsIfEligible() {
        guard !PremiumManager.shared.isPremium else { return }
        loadRewardedAd()
    }
    
    // MARK: - Rewarded Ad Handling
    
    public func loadRewardedAd() {
        guard !PremiumManager.shared.isPremium else { return }
        guard !isRewardedLoading, rewardedAd == nil else { return }
        
        isRewardedLoading = true
        let request = GADRequest()
        
        GADRewardedAd.load(withAdUnitID: rewardedAdUnitID, request: request) { [weak self] ad, error in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                self.isRewardedLoading = false
                
                if let error = error {
                    print("AdMob: Rewarded ad load failed: \(error.localizedDescription)")
                    self.rewardedAd = nil
                    self.isRewardedAdReady = false
                    return
                }
                
                self.rewardedAd = ad
                self.rewardedAd?.fullScreenContentDelegate = self
                self.isRewardedAdReady = true
                print("AdMob: Rewarded ad loaded and ready.")
            }
        }
    }
    
    public func showRewardedAd(
        from viewController: UIViewController? = nil,
        onRewardEarned: @escaping (_ sessionID: String) -> Void,
        onDismissed: (() -> Void)? = nil
    ) {
        // Guard: Premium users must not see rewarded ads
        guard !PremiumManager.shared.isPremium else {
            onDismissed?()
            return
        }
        
        guard let rewardedAd = self.rewardedAd, isRewardedAdReady else {
            print("AdMob: Rewarded ad requested but not ready.")
            loadRewardedAd()
            onDismissed?()
            return
        }
        
        let presentingVC = viewController ?? UIViewController.topMostViewController()
        guard let presentingVC = presentingVC else {
            print("AdMob: No presenting view controller found for rewarded ad.")
            onDismissed?()
            return
        }
        
        let sessionID = UUID().uuidString
        self.currentSessionID = sessionID
        self.activeRewardEarnedCallback = {
            onRewardEarned(sessionID)
        }
        self.activeRewardedDismissedCallback = onDismissed
        self.didEarnRewardInCurrentSession = false
        self.isRewardedAdReady = false
        
        rewardedAd.present(fromRootViewController: presentingVC) { [weak self] in
            // Reward granted by Google Mobile Ads SDK upon verified completion
            print("AdMob: User verified and earned reward for session \(sessionID).")
            self?.didEarnRewardInCurrentSession = true
        }
    }
    
    public func showRewardedAd(
        from viewController: UIViewController? = nil,
        onRewardEarned: @escaping () -> Void,
        onDismissed: (() -> Void)? = nil
    ) {
        showRewardedAd(
            from: viewController,
            onRewardEarned: { [weak self] sessionID in
                if self?.claimReward(for: sessionID) == true {
                    onRewardEarned()
                }
            },
            onDismissed: onDismissed
        )
    }
    
    public func showRewardedAd(completion: @escaping (Bool) -> Void) {
        var didReward = false
        showRewardedAd(
            from: nil,
            onRewardEarned: { [weak self] sessionID in
                if self?.claimReward(for: sessionID) == true {
                    didReward = true
                    completion(true)
                }
            },
            onDismissed: {
                if !didReward {
                    completion(false)
                }
            }
        )
    }
    
    // MARK: - Interstitial Ad Handling
    
    public func loadInterstitialAd() {
        guard !PremiumManager.shared.isPremium else { return }
        guard !isInterstitialLoading, interstitialAd == nil else { return }
        
        isInterstitialLoading = true
        let request = GADRequest()
        
        GADInterstitialAd.load(withAdUnitID: interstitialAdUnitID, request: request) { [weak self] ad, error in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                self.isInterstitialLoading = false
                
                if let error = error {
                    print("AdMob: Interstitial ad load failed: \(error.localizedDescription)")
                    self.interstitialAd = nil
                    self.isInterstitialAdReady = false
                    return
                }
                
                self.interstitialAd = ad
                self.interstitialAd?.fullScreenContentDelegate = self
                self.isInterstitialAdReady = true
                print("AdMob: Interstitial ad loaded and ready.")
            }
        }
    }
    
    public func showInterstitialAd(
        from viewController: UIViewController?,
        onDismissed: @escaping () -> Void
    ) {
        // Guard: Premium users must never see interstitials
        guard !PremiumManager.shared.isPremium else {
            onDismissed()
            return
        }
        
        guard let interstitialAd = self.interstitialAd, isInterstitialAdReady else {
            print("AdMob: Interstitial ad requested but not ready. Falling back immediately.")
            loadInterstitialAd()
            onDismissed()
            return
        }
        
        let presentingVC = viewController ?? UIViewController.topMostViewController()
        guard let presentingVC = presentingVC else {
            print("AdMob: No presenting view controller found for interstitial ad.")
            onDismissed()
            return
        }
        
        self.activeInterstitialDismissedCallback = onDismissed
        self.lastQuizInterstitialDate = Date()
        
        interstitialAd.present(fromRootViewController: presentingVC)
    }
    
    public func showInterstitialAd(completion: @escaping () -> Void) {
        showInterstitialAd(from: nil, onDismissed: completion)
    }
}

// MARK: - GADFullScreenContentDelegate

extension AdManager: GADFullScreenContentDelegate {
    public nonisolated func adDidRecordImpression(_ ad: GADFullScreenPresentingAd) {
        print("AdMob: Full screen ad recorded impression.")
    }
    
    public nonisolated func ad(_ ad: GADFullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        print("AdMob: Full screen ad failed to present: \(error.localizedDescription)")
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            if ad is GADRewardedAd {
                self.rewardedAd = nil
                self.isRewardedAdReady = false
                let dismissed = self.activeRewardedDismissedCallback
                self.activeRewardEarnedCallback = nil
                self.activeRewardedDismissedCallback = nil
                self.didEarnRewardInCurrentSession = false
                dismissed?()
                self.loadRewardedAd()
            } else if ad is GADInterstitialAd {
                self.interstitialAd = nil
                self.isInterstitialAdReady = false
                let dismissed = self.activeInterstitialDismissedCallback
                self.activeInterstitialDismissedCallback = nil
                dismissed?()
                self.loadInterstitialAd()
            }
        }
    }
    
    public nonisolated func adDidDismissFullScreenContent(_ ad: GADFullScreenPresentingAd) {
        print("AdMob: Full screen ad dismissed.")
        Task { @MainActor [weak self] in
            guard let self = self else { return }
            if ad is GADRewardedAd {
                let rewardEarned = self.didEarnRewardInCurrentSession
                let rewardCallback = self.activeRewardEarnedCallback
                let dismissedCallback = self.activeRewardedDismissedCallback
                
                self.rewardedAd = nil
                self.isRewardedAdReady = false
                self.activeRewardEarnedCallback = nil
                self.activeRewardedDismissedCallback = nil
                self.didEarnRewardInCurrentSession = false
                
                if rewardEarned {
                    rewardCallback?()
                }
                dismissedCallback?()
                
                // Preload next rewarded ad
                self.loadRewardedAd()
            } else if ad is GADInterstitialAd {
                let dismissedCallback = self.activeInterstitialDismissedCallback
                self.interstitialAd = nil
                self.isInterstitialAdReady = false
                self.activeInterstitialDismissedCallback = nil
                
                dismissedCallback?()
                
                // Preload next interstitial ad
                self.loadInterstitialAd()
            }
        }
    }
}

// MARK: - Mock Ad Service for Deterministic Unit Testing

@MainActor
public final class MockAdService: AdServiceProtocol {
    public var isRewardedAdReady: Bool = true
    public var isInterstitialAdReady: Bool = true
    public var shouldGrantRewardOnShow: Bool = true
    public var shouldFailToPresent: Bool = false
    public var isPremiumUser: Bool = false
    
    public private(set) var rewardedAdLoadCount: Int = 0
    public private(set) var interstitialAdLoadCount: Int = 0
    public private(set) var rewardedAdShowCount: Int = 0
    public private(set) var interstitialAdShowCount: Int = 0
    
    public var canShowQuizInterstitial: Bool {
        return !isPremiumUser && isInterstitialAdReady
    }
    
    public init(isPremiumUser: Bool = false) {
        self.isPremiumUser = isPremiumUser
    }
    
    public func initialize() {}
    
    public func loadRewardedAd() {
        rewardedAdLoadCount += 1
        isRewardedAdReady = true
    }
    
    public func loadInterstitialAd() {
        interstitialAdLoadCount += 1
        isInterstitialAdReady = true
    }
    
    public func showRewardedAd(
        from viewController: UIViewController?,
        onRewardEarned: @escaping () -> Void,
        onDismissed: (() -> Void)?
    ) {
        guard !isPremiumUser else {
            onDismissed?()
            return
        }
        guard isRewardedAdReady, !shouldFailToPresent else {
            onDismissed?()
            return
        }
        rewardedAdShowCount += 1
        if shouldGrantRewardOnShow {
            onRewardEarned()
        }
        onDismissed?()
    }
    
    public func showRewardedAd(
        from viewController: UIViewController?,
        onRewardEarned: @escaping (_ sessionID: String) -> Void,
        onDismissed: (() -> Void)?
    ) {
        guard !isPremiumUser else {
            onDismissed?()
            return
        }
        guard isRewardedAdReady, !shouldFailToPresent else {
            onDismissed?()
            return
        }
        rewardedAdShowCount += 1
        let sessionID = UUID().uuidString
        if shouldGrantRewardOnShow {
            onRewardEarned(sessionID)
        }
        onDismissed?()
    }
    
    public func showRewardedAd(completion: @escaping (Bool) -> Void) {
        var didReward = false
        showRewardedAd(
            from: nil,
            onRewardEarned: {
                didReward = true
                completion(true)
            },
            onDismissed: {
                if !didReward {
                    completion(false)
                }
            }
        )
    }
    
    public func showInterstitialAd(
        from viewController: UIViewController?,
        onDismissed: @escaping () -> Void
    ) {
        guard !isPremiumUser else {
            onDismissed()
            return
        }
        guard isInterstitialAdReady, !shouldFailToPresent else {
            onDismissed()
            return
        }
        interstitialAdShowCount += 1
        onDismissed()
    }
    
    public func showInterstitialAd(completion: @escaping () -> Void) {
        showInterstitialAd(from: nil, onDismissed: completion)
    }
}

// MARK: - UIViewController Helper for Modal Ad Presentation

extension UIViewController {
    @MainActor
    public static func topMostViewController() -> UIViewController? {
        guard let windowScene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }) ??
            UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else {
            return nil
        }
        
        let root = windowScene.windows.first(where: { $0.isKeyWindow })?.rootViewController
        return findTopMost(from: root)
    }
    
    @MainActor
    private static func findTopMost(from vc: UIViewController?) -> UIViewController? {
        if let nav = vc as? UINavigationController {
            return findTopMost(from: nav.visibleViewController)
        }
        if let tab = vc as? UITabBarController {
            return findTopMost(from: tab.selectedViewController)
        }
        if let presented = vc?.presentedViewController {
            return findTopMost(from: presented)
        }
        return vc
    }
}
