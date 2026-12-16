import SwiftUI
import StoreKit

public struct PremiumView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var practiceManager = DailyPracticeManager.shared
    @ObservedObject private var christmasTheme = ChristmasThemeManager.shared
    
    public enum PaywallContext: Equatable {
        case quiz
        case voice
        case reading
        case photo
        case general
    }
    
    public enum PlanSelection: Equatable {
        case annual
        case monthly
        case lifetime
    }
    
    public static var defaultPlan: PlanSelection {
        return .monthly
    }
    
    public static func resolveDefaultPlan(currentPlan: PlanSelection?, preferMonthly: Bool = false) -> PlanSelection {
        if let current = currentPlan, current != .lifetime {
            return current
        } else {
            return preferMonthly ? .monthly : .annual
        }
    }
    
    public static func resolvePhase11DefaultPlan(currentPlan: PlanSelection?) -> PlanSelection {
        if let current = currentPlan, current != .lifetime {
            return current
        } else {
            return .monthly
        }
    }
    
    public let context: PaywallContext
    @State private var selectedPlan: PlanSelection = .monthly
    @State private var hasUserManuallySelectedPlan: Bool = false
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var showRewardedAdOffer = false
    
    public init(context: PaywallContext = .general) {
        self.context = context
    }
    
    private var currentPlan: PlanSelection? {
        guard premiumManager.isPremium, let id = premiumManager.activeProductID else {
            return nil
        }
        switch id {
        case PremiumManager.monthlySubscriptionID:
            return .monthly
        case PremiumManager.annualSubscriptionID:
            return .annual
        case PremiumManager.legacyLifetimeProductID:
            return .lifetime
        default:
            return nil
        }
    }
    
    public var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 14) {
                        // Header Badge
                        headerBadge
                        
                        // Plan Comparison Card (Free vs PRO)
                        comparisonCard
                        
                        // Phase 15: Continuous PRO Content Promise
                        proContinuousPromiseCard
                        
                        // Plan Options (Annual, Monthly, Lifetime)
                        planSelector
                        
                        // Action Buttons & Legal Info
                        actionSection
                    }
                    .padding(.vertical, 12)
                }
            }
            .navigationTitle(premiumManager.isPremium ? "管理會員方案" : "EnglishCoach PRO")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { handleCloseAction() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundColor(.secondary.opacity(0.8))
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("關閉付費牆")
                    .accessibilityIdentifier("paywall_close_button")
                }
            }
            .confirmationDialog(rewardedPromptTitle, isPresented: $showRewardedAdOffer, titleVisibility: .visible) {
                switch context {
                case .quiz:
                    if canShowQuizRewardedAd {
                        Button("觀看廣告，解鎖額外 5 個單字＋5 題測驗") {
                            playRewardedAd(for: .quiz)
                        }
                    }
                    Button("暫不用", role: .cancel) {
                        dismiss()
                    }
                case .voice:
                    if canShowVoiceRewardedAd {
                        Button("觀看廣告，領取 10 句語音額度") {
                            playRewardedAd(for: .voice)
                        }
                    }
                    Button("暫不用", role: .cancel) {
                        dismiss()
                    }
                case .reading:
                    Button("確定", role: .cancel) {
                        dismiss()
                    }
                case .photo:
                    if canShowPhotoRewardedAd {
                        Button("觀看廣告，領取 10 次照片翻譯額度") {
                            playRewardedAd(for: .photo)
                        }
                    }
                    Button("暫不用", role: .cancel) {
                        dismiss()
                    }
                case .general:
                    if canShowQuizRewardedAd {
                        Button("觀看廣告，解鎖額外 5 個單字＋5 題測驗") {
                            playRewardedAd(for: .quiz)
                        }
                    }
                    if canShowVoiceRewardedAd {
                        Button("觀看廣告，領取 10 句語音額度") {
                            playRewardedAd(for: .voice)
                        }
                    }
                    if canShowPhotoRewardedAd {
                        Button("觀看廣告，領取 10 次照片翻譯額度") {
                            playRewardedAd(for: .photo)
                        }
                    }
                    Button("暫不用", role: .cancel) {
                        dismiss()
                    }
                }
            } message: {
                Text(rewardedPromptMessage)
            }
            .alert("提示", isPresented: $showingAlert) {
                Button("確定", role: .cancel) {
                    premiumManager.clearMessages()
                }
            } message: {
                Text(alertMessage)
            }
            .onChange(of: premiumManager.errorMessage) { msg in
                if let msg = msg, !msg.isEmpty {
                    alertMessage = msg
                    showingAlert = true
                }
            }
            .onChange(of: premiumManager.purchaseSuccessMessage) { msg in
                if let msg = msg, !msg.isEmpty {
                    alertMessage = msg
                    showingAlert = true
                }
            }
            .onChange(of: premiumManager.activeProductID) { _ in
                syncDefaultPlan()
            }
            .task {
                await premiumManager.loadProducts()
                await premiumManager.refreshEntitlements()
                syncDefaultPlan()
            }
            .onAppear {
                AppReviewManager.shared.isPaywallActive = true
            }
            .onDisappear {
                AppReviewManager.shared.isPaywallActive = false
            }
        }
    }
    
    private func syncDefaultPlan() {
        if let current = currentPlan, current != .lifetime {
            selectedPlan = current
        } else if !hasUserManuallySelectedPlan {
            selectedPlan = .monthly
        }
    }
    
    private var headerBadge: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.purple.opacity(0.18), .orange.opacity(0.18)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 68, height: 68)
                
                Image(systemName: "crown.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.purple, .orange],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: Color.purple.opacity(0.35), radius: 6, x: 0, y: 3)
            }
            
            VStack(spacing: 4) {
                if premiumManager.isPremium {
                    Text("管理與變更會員方案")
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    
                    Text(headerSubtitle)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                } else if practiceManager.isDailyLimitReached {
                    if !practiceManager.canClaimRewardedQuiz {
                        Text("今日測驗額度已用完 (15/15)")
                            .font(.system(size: 21, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                        
                        Text("已完成今日所有免費測驗與獎勵題目，升級 PRO 享無限題數與無廣告體驗")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                    } else {
                        Text("今日免費測驗已完成 (10/10)")
                            .font(.system(size: 21, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                        
                        Text("升級 PRO 解鎖無每日額度上限，或可透過廣告領取額外 5 個單字＋5 題測驗")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                    }
                } else if VoiceTranslationUsageManager.shared.isDailyLimitReached {
                    Text("今日免費語音已使用完畢")
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    
                    Text("升級 PRO 解鎖無限制雙向語音即時翻譯與零廣告干擾")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                } else if PhotoTranslationUsageManager.shared.isDailyLimitReached {
                    Text("今日免費拍照翻譯已達上限 (10/10)")
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    
                    Text("升級 PRO 解鎖無限次相機與相簿翻譯與零廣告干擾")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                } else {
                    Text("升級 EnglishCoach PRO")
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    
                    Text("解鎖無廣告干擾、聽力無限暢聽與全題庫進階特權")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                }
            }
        }
        .padding(.top, 2)
    }
    
    private var headerSubtitle: String {
        switch currentPlan {
        case .monthly:
            return "您目前使用月訂閱方案，可隨時切換年訂閱享更多優惠"
        case .annual:
            return "您目前使用年訂閱方案，可隨時管理或變更訂閱方案"
        case .lifetime:
            return "您已擁有終身尊榮會員，享有全部單字庫與完整 Premium 權限"
        default:
            return "檢視或管理您的會員方案權限"
        }
    }
    
    private var comparisonCard: some View {
        VStack(spacing: 8) {
            featureRow(
                icon: "headphones.circle.fill",
                color: .purple,
                title: "TOEIC 聽力無限暢聽",
                freeText: "每日免費 1 題／段（廣告 +1）",
                premiumText: "PRO 全題庫無限暢聽・免廣告"
            )
            
            featureRow(
                icon: "books.vertical.fill",
                color: .blue,
                title: "3,600 核心商務多益單字庫",
                freeText: "每日 10 個核心單字測驗",
                premiumText: "完整 3,600 字庫全開・無上限"
            )
            
            featureRow(
                icon: "camera.viewfinder",
                color: .teal,
                title: "照片翻譯與雙向語音",
                freeText: "每日各 10 次基礎體驗",
                premiumText: "PRO 無每日翻譯上限・免廣告"
            )
            
            featureRow(
                icon: "book.pages.fill",
                color: .indigo,
                title: "TOEIC 閱讀題庫全開放",
                freeText: "試做 1 題・分享永久解鎖",
                premiumText: "PRO 會員直接解鎖・免分享"
            )
        }
        .padding(.horizontal, 20)
    }
    
    @ViewBuilder
    private func featureRow(icon: String, color: Color, title: String, freeText: String, premiumText: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(color)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                Text("免費：\(freeText)")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
            .layoutPriority(1)
            
            Spacer(minLength: 6)
            
            Text(premiumText)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundColor(.purple)
                .multilineTextAlignment(.trailing)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(Color.purple.opacity(0.1))
                .cornerRadius(6)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.02), radius: 3, x: 0, y: 1)
    }
    
    // MARK: - Phase 15: Continuous PRO Content Promise Card
    
    private var proContinuousPromiseCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.orange)
                Text(TOEICContentVersionManager.proContinuousPromiseTitle)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
            }
            Text(TOEICContentVersionManager.proContinuousPromiseDescription)
                .font(.system(size: 11.5))
                .foregroundColor(.secondary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.orange.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.orange.opacity(0.20), lineWidth: 1)
                )
        )
        .padding(.horizontal, 20)
    }
    
    private var planSelector: some View {
        VStack(spacing: 10) {
            // 1. Monthly Plan (Top Position, Default Selection - NT$99 / month)
            let monthlyPriceText: String = {
                if let p = premiumManager.monthlyProduct {
                    return "\(p.displayPrice)／月"
                } else {
                    return "NT$99／月"
                }
            }()
            let monthlyBadge: String? = {
                if currentPlan == .monthly {
                    return "目前方案"
                } else if selectedPlan == .monthly {
                    return "預設方案"
                } else {
                    return nil
                }
            }()
            let isMonthlyCurrent = currentPlan == .monthly
            let displayMonthly = premiumManager.monthlyProduct?.displayPrice ?? "NT$99"
            let monthlySubPrice: String = {
                if currentPlan == .lifetime {
                    return "已享有終身權益，無需訂閱"
                } else {
                    return "按月彈性續訂 \(displayMonthly)／月・可隨時取消"
                }
            }()
            planCard(
                plan: .monthly,
                title: "月訂閱方案",
                badge: monthlyBadge,
                isCurrentPlan: isMonthlyCurrent,
                price: monthlyPriceText,
                priceSubtitle: nil,
                subPrice: monthlySubPrice,
                isSelected: selectedPlan == .monthly
            )
            
            // 2. Annual Plan (Bottom Position, NT$490 / year, save 58%, manual switch available)
            let annualPriceText: String = {
                if let p = premiumManager.annualProduct {
                    return "\(p.displayPrice)／年"
                } else {
                    return "NT$490／年"
                }
            }()
            let annualEquivalentMonthlyText: String? = "平均每月約 NT$40.8"
            let annualBadge: String? = {
                if currentPlan == .annual {
                    return "目前方案"
                } else if currentPlan == .lifetime {
                    return nil
                }
                if christmasTheme.isChristmasThemeActive {
                    return ChristmasThemeManager.annualChristmasBadge
                }
                return "超值優惠・省 58%"
            }()
            let isAnnualCurrent = currentPlan == .annual
            let displayAnnual = premiumManager.annualProduct?.displayPrice ?? "NT$490"
            let annualSubPrice: String = {
                if currentPlan == .lifetime {
                    return "已享有終身權益，無需訂閱"
                } else {
                    if christmasTheme.isChristmasThemeActive {
                        return ChristmasThemeManager.annualChristmasSubtitle
                    }
                    return "按年自動續訂 \(displayAnnual)／年・相較月繳一年 NT$1,188，省 NT$698"
                }
            }()
            planCard(
                plan: .annual,
                title: "年訂閱方案",
                badge: annualBadge,
                isCurrentPlan: isAnnualCurrent,
                price: annualPriceText,
                priceSubtitle: annualEquivalentMonthlyText,
                subPrice: annualSubPrice,
                isSelected: selectedPlan == .annual
            )
            
            if selectedPlan == .annual {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 13))
                        .foregroundColor(.purple)
                        .padding(.top, 2)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("年訂閱推薦方案說明")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.primary)
                        Text("• 方案費用為 \(displayAnnual)／年（平均每月約 NT$40.8，省 58%・現省 NT$698）。\n• 按年自動續訂，確認購買後向 Apple ID 收費，可隨時在「設定」>「訂閱項目」取消。")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.purple.opacity(0.08))
                .cornerRadius(10)
            } else if selectedPlan == .monthly {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 13))
                        .foregroundColor(.blue)
                        .padding(.top, 2)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("月訂閱方案說明")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.primary)
                        Text("• 方案費用為 \(displayMonthly)／月。\n• 按月彈性自動續訂，確認購買後向 Apple ID 收費，可隨時在「設定」>「訂閱項目」取消。")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.blue.opacity(0.08))
                .cornerRadius(10)
            }
        }
        .padding(.horizontal, 20)
    }
    
    @ViewBuilder
    private func planCard(
        plan: PlanSelection,
        title: String,
        badge: String?,
        isCurrentPlan: Bool,
        price: String,
        priceSubtitle: String? = nil,
        subPrice: String,
        isSelected: Bool
    ) -> some View {
        Button(action: {
            hasUserManuallySelectedPlan = true
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                selectedPlan = plan
            }
        }) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(isSelected ? Color.purple : Color.secondary.opacity(0.4), lineWidth: 2)
                        .frame(width: 22, height: 22)
                    
                    if isSelected {
                        Circle()
                            .fill(Color.purple)
                            .frame(width: 14, height: 14)
                    }
                }
                
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 8) {
                        Text(title)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                        
                        if let badge = badge {
                            Text(badge)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(
                                    Group {
                                        if isCurrentPlan {
                                            Color.green
                                        } else {
                                            Color.purple
                                        }
                                    }
                                )
                                .cornerRadius(6)
                        }
                    }
                    
                    Text(subPrice)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text(price)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(isSelected ? .purple : .primary)
                    
                    if let priceSubtitle = priceSubtitle {
                        Text(priceSubtitle)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(.orange)
                    }
                }
                .fixedSize(horizontal: true, vertical: false)
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(18)
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(isSelected ? Color.purple : Color.clear, lineWidth: 2)
            )
            .shadow(color: isSelected ? Color.purple.opacity(0.15) : Color.black.opacity(0.02), radius: 8, x: 0, y: 3)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private var selectedProduct: Product? {
        switch selectedPlan {
        case .annual:
            return premiumManager.annualProduct
        case .monthly:
            return premiumManager.monthlyProduct
        case .lifetime:
            return premiumManager.legacyProduct
        }
    }
    
    private var isActionButtonEnabled: Bool {
        guard selectedProduct != nil && !premiumManager.isLoading else {
            return false
        }
        
        guard premiumManager.isPremium else {
            return true
        }
        
        guard let current = currentPlan else {
            return true
        }
        
        // Cannot re-purchase current plan
        if selectedPlan == current {
            return false
        }
        
        // Lifetime users cannot purchase subscriptions
        if current == .lifetime {
            return false
        }
        
        return true
    }
    
    private var actionButtonTitle: String {
        if premiumManager.isLoading {
            return "處理中..."
        }
        guard selectedProduct != nil else {
            return "取得商品資訊中..."
        }
        
        guard premiumManager.isPremium, let current = currentPlan else {
            return "立即解鎖 PRO 尊榮會員"
        }
        
        if selectedPlan == current {
            return "目前生效方案"
        }
        
        switch (current, selectedPlan) {
        case (.monthly, .annual):
            return "變更為年訂閱"
        case (.annual, .monthly):
            return "變更為月訂閱"
        case (.lifetime, _):
            return "您已擁有終身尊榮會員"
        default:
            return "變更方案"
        }
    }
    
    private var actionSection: some View {
        VStack(spacing: 16) {
            Button(action: {
                executeSelectedPurchase()
            }) {
                HStack(spacing: 8) {
                    if premiumManager.isLoading {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Text(actionButtonTitle)
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                    }
                }
                .foregroundColor(isActionButtonEnabled ? .white : .secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    Group {
                        if isActionButtonEnabled {
                            LinearGradient(
                                colors: [.purple, .blue],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        } else {
                            LinearGradient(
                                colors: [Color(.systemGray5), Color(.systemGray5)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        }
                    }
                )
                .cornerRadius(18)
                .shadow(color: isActionButtonEnabled ? Color.purple.opacity(0.35) : Color.clear, radius: 10, x: 0, y: 5)
            }
            .disabled(!isActionButtonEnabled)
            
            Button(action: {
                Task {
                    await premiumManager.restore()
                }
            }) {
                HStack(spacing: 6) {
                    if premiumManager.isLoading {
                        ProgressView()
                            .scaleEffect(0.8)
                    }
                    Text("恢復購買 (Restore Purchases)")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundColor(.purple)
                }
                .padding(.vertical, 4)
            }
            .disabled(premiumManager.isLoading)
            
            Button(action: {
                dismiss()
            }) {
                Text("先開始今日練習（略過）")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .disabled(premiumManager.isLoading)
            
            // Legal & Terms
            HStack(spacing: 12) {
                Link("管理訂閱", destination: URL(string: "https://apps.apple.com/account/subscriptions")!)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.purple)
                
                Text("•")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                
                Link("使用條款", destination: URL(string: "https://chunchiech.github.io/EnglishCoach/terms-of-service.html") ?? URL(string: "https://apple.com")!)
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                
                Text("•")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                
                Link("隱私權政策", destination: URL(string: "https://chunchiech.github.io/EnglishCoach/privacy-policy.html") ?? URL(string: "https://apple.com")!)
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
            .padding(.top, 2)
        }
        .padding(.horizontal, 24)
        .padding(.top, 4)
    }
    
    private var canShowQuizRewardedAd: Bool {
        !premiumManager.isPremium && practiceManager.canClaimRewardedQuiz
    }
    
    private var canShowVoiceRewardedAd: Bool {
        !premiumManager.isPremium && VoiceTranslationUsageManager.shared.canClaimRewardedTranslations
    }
    
    private var canShowPhotoRewardedAd: Bool {
        !premiumManager.isPremium && PhotoTranslationUsageManager.shared.canClaimRewardedAd()
    }
    
    public func handleCloseAction() {
        showRewardedAdOffer = false
        showingAlert = false
        dismiss()
    }
    
    private var rewardedPromptTitle: String {
        "想繼續挑戰嗎？"
    }
    
    private var rewardedPromptMessage: String {
        switch context {
        case .quiz:
            return canShowQuizRewardedAd ? "觀看 30 秒短片，即可免費解鎖額外 5 個單字＋5 題測驗！" : "今日單字測驗額度已達上限（15 題）。"
        case .voice:
            return canShowVoiceRewardedAd ? "觀看 30 秒短片，即可免費再解鎖 10 句語音！" : "今日語音翻譯額度已達上限。"
        case .reading:
            return "多益閱讀全題庫全面免費開放，無每日題數限制。"
        case .photo:
            return canShowPhotoRewardedAd ? "觀看 30 秒短片，即可免費再解鎖 10 次照片翻譯！" : "今日照片翻譯額度已達上限。"
        case .general:
            if canShowQuizRewardedAd {
                return "觀看 30 秒短片，即可免費解鎖額外 5 個單字＋5 題測驗！"
            } else if canShowVoiceRewardedAd {
                return "觀看 30 秒短片，即可免費再解鎖 10 句語音！"
            } else if canShowPhotoRewardedAd {
                return "觀看 30 秒短片，即可免費再解鎖 10 次照片翻譯！"
            } else {
                return "今日免費額度已全數使用完畢。"
            }
        }
    }
    
    private func playRewardedAd(for targetContext: PaywallContext) {
        AdManager.shared.showRewardedAd { sessionID in
            switch targetContext {
            case .voice:
                let success = VoiceTranslationUsageManager.shared.grantBonusVoiceTranslations(count: 10, sessionID: sessionID)
                if success {
                    alertMessage = "🎉 已成功解鎖 10 句語音翻譯額度！"
                } else {
                    alertMessage = "今日語音獎勵已達上限或已領取。"
                }
            case .reading:
                break
            case .photo:
                let success = PhotoTranslationUsageManager.shared.grantBonusTranslations(count: 10, sessionID: sessionID)
                if success {
                    alertMessage = "🎉 已成功解鎖 10 次照片翻譯額度！"
                } else {
                    alertMessage = "今日照片翻譯獎勵已達上限或已領取。"
                }
            case .quiz, .general:
                let success = DailyPracticeManager.shared.grantDailyComboReward(count: 5, sessionID: sessionID)
                if success {
                    alertMessage = "🎉 已成功解鎖額外 5 個單字＋5 題測驗額度！"
                } else {
                    alertMessage = "今日測驗額度已達上限（15 題）或今日獎勵已領取過。"
                }
            }
            showingAlert = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                dismiss()
            }
        } onDismissed: {
            // Dismissed callback without reward - no quota granted
        }
    }
    
    private func executeSelectedPurchase() {
        guard let product = selectedProduct else {
            Task {
                await premiumManager.loadProducts()
            }
            return
        }
        
        Task {
            let success = await premiumManager.purchase(product: product)
            if success {
                dismiss()
            }
        }
    }
}
