import SwiftUI
import MessageUI

public struct TOEICReadingShareUnlockView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    @StateObject private var usageManager = TOEICReadingUsageManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @ObservedObject private var christmasTheme = ChristmasThemeManager.shared
    
    public enum ViewState: Equatable {
        case prompt
        case success
    }
    
    @State private var viewState: ViewState = .prompt
    @State private var cancelNote: String? = nil
    @State private var showPaywall: Bool = false
    @State private var showFeedbackSheet: Bool = false
    
    public var onStartReading: (() -> Void)? = nil
    
    // Testing & Inspection Constants
    public static let passTitle = ChristmasThemeManager.passTitle
    public static let passSubtitle = ChristmasThemeManager.passSubtitle
    public static let passMainOffer = ChristmasThemeManager.passMainOffer
    public static let passCTA = ChristmasThemeManager.passCTA
    public static let passFooter = ChristmasThemeManager.passFooter
    public static let successTitle = ChristmasThemeManager.successTitle
    public static let successSubtitle = ChristmasThemeManager.successSubtitle
    public static let successWish = ChristmasThemeManager.successWish
    public static let successButton = ChristmasThemeManager.successButton
    public static let christmasShareMessage = ChristmasThemeManager.christmasShareMessage
    
    // Neutral Review Invitation Constants (中性評價邀請：使用 SwiftUI openURL，無背景自動 requestReview)
    public static let appStoreWriteReviewURLString: String = "https://apps.apple.com/app/id6800965329?action=write-review"
    public static let appStoreWriteReviewURL: URL = URL(string: "https://apps.apple.com/app/id6800965329?action=write-review")!
    public static let reviewInviteTitle: String = "💜 邀請你分享真實心得"
    public static let reviewInviteMessage: String = "如果這份免費閱讀題庫對你有幫助，誠摯邀請你留下真實評價或建議，支持一人獨立開發者持續更新！"
    public static let reviewInviteStoreButton: String = "留下商店評價"
    public static let reviewInviteFeedbackButton: String = "提供改善建議"
    
    // Review Policy Flags (純中性手動開啟商店評論連結，不自動呼叫 StoreKit requestReview、無五星要求、無滿意度篩選)
    public static let hasReviewInvitationCard: Bool = true
    public static let hasStoreReviewButton: Bool = true
    public static let usesOfficialStoreReviewAPI: Bool = false
    public static let hasExternalStoreURL: Bool = true
    public static let requiresFiveStars: Bool = false
    public static let usesSatisfactionGating: Bool = false
    public static let hasAppStoreReviewEntry: Bool = true
    public static let autoReviewOnShareSuccess: Bool = false
    public static let autoReviewOnContinuePractice: Bool = false
    public static let hasInAppFeedbackSheet: Bool = true
    
    // Theme Colors
    private let christmasRed = Color(red: 0.86, green: 0.16, blue: 0.20)
    private let pineGreen = Color(red: 0.10, green: 0.50, blue: 0.24)
    private let champagneGold = Color(red: 0.82, green: 0.62, blue: 0.15)
    
    public init(onStartReading: (() -> Void)? = nil) {
        self.onStartReading = onStartReading
    }
    
    public var body: some View {
        NavigationView {
            ZStack {
                ScrollView {
                    VStack(spacing: 20) {
                        if viewState == .prompt && !usageManager.isReadingUnlockedPermanently {
                            if christmasTheme.isChristmasThemeActive {
                                christmasMarketingPromptSection
                            } else {
                                classicMarketingPromptSection
                            }
                        } else {
                            if christmasTheme.isChristmasThemeActive {
                                christmasUnlockSuccessSection
                            } else {
                                classicUnlockSuccessSection
                            }
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.vertical, 16)
                }
                
                // 聖誕亮片與雪花特效層（若為聖誕模式且解鎖成功）
                if christmasTheme.isChristmasThemeActive && viewState == .success && !reduceMotion {
                    ChristmasConfettiSnowOverlay()
                        .allowsHitTesting(false)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(navigationTitleString)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("關閉") {
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .semibold))
                }
            }
            .sheet(isPresented: $showPaywall) {
                PremiumView(context: .reading)
            }
            .sheet(isPresented: $showFeedbackSheet) {
                InAppFeedbackSheet()
            }
            .onAppear {
                if usageManager.isReadingUnlockedPermanently {
                    viewState = .success
                }
            }
        }
    }
    
    private var navigationTitleString: String {
        if viewState == .prompt && !usageManager.isReadingUnlockedPermanently {
            return christmasTheme.isChristmasThemeActive ? "聖誕免費閱讀通行證" : "分享解鎖"
        } else {
            return christmasTheme.isChristmasThemeActive ? "聖誕禮物已解鎖" : "解鎖成功"
        }
    }
    
    // MARK: - 1. Christmas Marketing Prompt View (聖誕免費閱讀通行證)
    
    private var christmasMarketingPromptSection: some View {
        VStack(spacing: 20) {
            // 波波鸚鵡聖誕造型（戴紅帽、圍巾、手持禮盒、雪花與星光）
            BoboCelebrationParrotView(isCelebrating: false, size: 105, isChristmasEdition: true)
                .padding(.top, 4)
            
            // 標題與副標
            VStack(spacing: 6) {
                Text(ChristmasThemeManager.passTitle)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                
                Text(ChristmasThemeManager.passSubtitle)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(pineGreen)
            }
            
            // 主要優惠橫幅（香檳金與聖誕紅）
            VStack(spacing: 6) {
                Text(ChristmasThemeManager.passMainOffer)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(christmasRed)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal, 16)
            .background(
                LinearGradient(
                    colors: [Color.red.opacity(0.10), Color.yellow.opacity(0.15)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(champagneGold.opacity(0.4), lineWidth: 1.5)
            )
            
            // 內容項目清單
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 6) {
                    Image(systemName: "gift.fill")
                        .foregroundColor(christmasRed)
                    Text("通行證專屬禮遇")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                }
                
                VStack(spacing: 10) {
                    unlockFeatureRow(
                        icon: "character.textbox",
                        tag: "Part 5",
                        tagColor: .purple,
                        title: "TOEIC Part 5",
                        description: "單句文法填空・高頻考點精解"
                    )
                    
                    unlockFeatureRow(
                        icon: "doc.text.fill",
                        tag: "Part 6",
                        tagColor: pineGreen,
                        title: "TOEIC Part 6",
                        description: "長篇段落填空・語意與時態銜接"
                    )
                    
                    unlockFeatureRow(
                        icon: "books.vertical.fill",
                        tag: "Part 7",
                        tagColor: .blue,
                        title: "TOEIC Part 7",
                        description: "單雙多篇閱讀・真實商務情境理解"
                    )
                    
                    unlockFeatureRow(
                        icon: "star.circle.fill",
                        tag: "全收錄",
                        tagColor: champagneGold,
                        title: "完整 100 題擬真閱讀題庫",
                        description: "三大題型完整演練・即時詳解破題"
                    )
                    
                    unlockFeatureRow(
                        icon: "infinity.circle.fill",
                        tag: "永久",
                        tagColor: pineGreen,
                        title: "永久免費使用",
                        description: "活動期間領取・日後永久暢讀"
                    )
                    
                    unlockFeatureRow(
                        icon: "shield.slash.fill",
                        tag: "無廣告",
                        tagColor: christmasRed,
                        title: "閱讀題庫零廣告",
                        description: "純淨不干擾・沉浸式高效率刷題"
                    )
                }
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(18)
            .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 3)
            
            if let note = cancelNote {
                HStack(spacing: 6) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 13))
                    Text(note)
                        .font(.system(size: 13))
                }
                .foregroundColor(.secondary)
                .transition(.opacity)
            }
            
            // 主要分享按鈕（聖誕風格）
            Button(action: handleShareAction) {
                HStack(spacing: 8) {
                    Text(ChristmasThemeManager.passCTA)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    LinearGradient(
                        colors: [christmasRed, Color(red: 0.70, green: 0.10, blue: 0.15)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(16)
                .shadow(color: christmasRed.opacity(0.35), radius: 8, x: 0, y: 4)
            }
            .buttonStyle(PlainButtonStyle())
            
            // 底部 PRO 升級連結
            Button(action: {
                showPaywall = true
            }) {
                HStack(spacing: 4) {
                    Text(ChristmasThemeManager.passFooter)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                    Image(systemName: "crown.fill")
                        .font(.system(size: 12))
                        .foregroundColor(.orange)
                }
                .padding(.vertical, 4)
            }
            .buttonStyle(PlainButtonStyle())
        }
    }
    
    // MARK: - 2. Classic Marketing Prompt View (一般版分享前畫面)
    
    private var classicMarketingPromptSection: some View {
        VStack(spacing: 22) {
            BoboCelebrationParrotView(isCelebrating: false, size: 105, isChristmasEdition: false)
                .padding(.top, 4)
            
            VStack(spacing: 6) {
                Text("超值分享禮遇！")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                
                Text("分享給 1 位朋友，永久解鎖 TOEIC 閱讀！")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.purple)
            }
            
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundColor(.purple)
                    Text("解鎖內容")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                }
                
                VStack(spacing: 10) {
                    unlockFeatureRow(
                        icon: "character.textbox",
                        tag: "Part 5",
                        tagColor: .purple,
                        title: "TOEIC Part 5",
                        description: "單句文法填空・高頻考點精解"
                    )
                    
                    unlockFeatureRow(
                        icon: "doc.text.fill",
                        tag: "Part 6",
                        tagColor: .indigo,
                        title: "TOEIC Part 6",
                        description: "長篇段落填空・語意與時態銜接"
                    )
                    
                    unlockFeatureRow(
                        icon: "books.vertical.fill",
                        tag: "Part 7",
                        tagColor: .blue,
                        title: "TOEIC Part 7",
                        description: "單雙多篇閱讀・真實商務情境理解"
                    )
                    
                    unlockFeatureRow(
                        icon: "star.circle.fill",
                        tag: "全收錄",
                        tagColor: .orange,
                        title: "完整 100 題閱讀題庫",
                        description: "即時詳解・關鍵核心破題技巧"
                    )
                }
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(18)
            .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 3)
            
            VStack(spacing: 6) {
                Text("✨ 一次分享，永久暢讀！")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(.purple)
                
                Text("不用額外付費，完整練習多益閱讀三大題型！")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background(Color.purple.opacity(0.08))
            .cornerRadius(14)
            
            if let note = cancelNote {
                HStack(spacing: 6) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 13))
                    Text(note)
                        .font(.system(size: 13))
                }
                .foregroundColor(.secondary)
                .transition(.opacity)
            }
            
            Button(action: handleShareAction) {
                HStack(spacing: 10) {
                    Image(systemName: "square.and.arrow.up.fill")
                        .font(.system(size: 17, weight: .bold))
                    Text("分享給朋友，立即解鎖")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    LinearGradient(
                        colors: [.purple, .indigo],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(16)
                .shadow(color: Color.purple.opacity(0.35), radius: 8, x: 0, y: 4)
            }
            .buttonStyle(PlainButtonStyle())
            
            Text("完成系統分享操作後立即解鎖・本機永久保留")
                .font(.system(size: 11))
                .foregroundColor(.secondary)
        }
    }
    
    // MARK: - 3. Christmas Unlock Success Section (聖誕解鎖成功慶祝)
    
    private var christmasUnlockSuccessSection: some View {
        VStack(spacing: 16) {
            // 波波鸚鵡聖誕慶祝（開啟禮物盒、雪花與星光）
            BoboCelebrationParrotView(isCelebrating: true, size: 115, isChristmasEdition: true, isGiftOpened: true)
                .padding(.top, 4)
            
            // 慶祝標題與純文字副標
            VStack(spacing: 8) {
                Text(ChristmasThemeManager.successTitle)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(christmasRed)
                
                Text("100 題多益擬真閱讀已為你永久開放，全程零廣告，祝你年底考上理想分數！💜")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 10)
            
            // 中性評價邀請卡片（不使用滿意度篩選、不要求五星、不與解鎖或利益交換綁定）
            neutralReviewInvitationCard
            
            // 已解鎖題型卡片
            HStack(spacing: 10) {
                unlockedPartBadge(part: "Part 5", title: "單句填空", color: .purple)
                unlockedPartBadge(part: "Part 6", title: "段落填空", color: pineGreen)
                unlockedPartBadge(part: "Part 7", title: "多篇閱讀", color: .blue)
            }
            .padding(.vertical, 2)
            
            // 主要開始練習按鈕（只執行 dismiss 與 onStartReading，絕不觸發任何評價）
            Button(action: {
                dismiss()
                onStartReading?()
            }) {
                HStack(spacing: 8) {
                    Text(ChristmasThemeManager.successButton)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    LinearGradient(
                        colors: [pineGreen, Color.purple],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(16)
                .shadow(color: pineGreen.opacity(0.35), radius: 8, x: 0, y: 4)
            }
            .buttonStyle(PlainButtonStyle())
        }
    }
    
    // MARK: - Neutral Review Invitation Card (中性評價邀請卡片)
    
    private var neutralReviewInvitationCard: some View {
        VStack(spacing: 10) {
            Text(Self.reviewInviteTitle)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundColor(.purple)
            
            Text(Self.reviewInviteMessage)
                .font(.system(size: 12.5, weight: .regular))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
            
            // 兩個並列按鈕：無滿意度篩選、無五星要求、無利益交換
            HStack(spacing: 10) {
                Button(action: {
                    openURL(Self.appStoreWriteReviewURL)
                }) {
                    HStack(spacing: 5) {
                        Image(systemName: "star.bubble.fill")
                            .font(.system(size: 12))
                        Text(Self.reviewInviteStoreButton)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.purple)
                    .cornerRadius(12)
                    .shadow(color: Color.purple.opacity(0.25), radius: 4, x: 0, y: 2)
                }
                .buttonStyle(PlainButtonStyle())
                
                Button(action: {
                    showFeedbackSheet = true
                }) {
                    HStack(spacing: 5) {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 12))
                        Text(Self.reviewInviteFeedbackButton)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(.purple)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.purple.opacity(0.12))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.purple.opacity(0.3), lineWidth: 1)
                    )
                }
                .buttonStyle(PlainButtonStyle())
            }
            .padding(.top, 4)
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.purple.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.purple.opacity(0.18), lineWidth: 1)
                )
        )
        .padding(.horizontal, 4)
    }
    
    private func unlockedPartBadge(part: String, title: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(color)
                .font(.system(size: 16))
            Text(part)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(.primary)
            Text(title)
                .font(.system(size: 10))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(color.opacity(0.10))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(color.opacity(0.25), lineWidth: 1)
        )
    }
    
    // MARK: - 4. Classic Unlock Success Section (一般版解鎖成功)
    
    private var classicUnlockSuccessSection: some View {
        VStack(spacing: 22) {
            BoboCelebrationParrotView(isCelebrating: true, size: 110, isChristmasEdition: false)
                .padding(.top, 4)
            
            VStack(spacing: 8) {
                Text("恭喜！閱讀題庫永久解鎖 🎉")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                
                Text("Part 5、Part 6、Part 7，完整 100 題現在都能自由練習了！")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 10)
            
            // 已解鎖題型卡片
            HStack(spacing: 10) {
                unlockedPartBadge(part: "Part 5", title: "單句填空", color: .purple)
                unlockedPartBadge(part: "Part 6", title: "段落填空", color: .indigo)
                unlockedPartBadge(part: "Part 7", title: "多篇閱讀", color: .blue)
            }
            .padding(.vertical, 4)
            
            Button(action: {
                dismiss()
                onStartReading?()
            }) {
                HStack(spacing: 8) {
                    Text("繼續練習")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    LinearGradient(
                        colors: [.purple, .blue],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(16)
                .shadow(color: Color.purple.opacity(0.35), radius: 8, x: 0, y: 4)
            }
            .buttonStyle(PlainButtonStyle())
        }
    }
    
    // MARK: - Feature Row Helper
    
    @ViewBuilder
    private func unlockFeatureRow(
        icon: String,
        tag: String,
        tagColor: Color,
        title: String,
        description: String
    ) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(tagColor.opacity(0.12))
                    .frame(width: 36, height: 36)
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(tagColor)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    
                    Text(tag)
                        .font(.system(size: 9, weight: .bold))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(tagColor.opacity(0.12))
                        .foregroundColor(tagColor)
                        .cornerRadius(3)
                }
                
                Text(description)
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
    }
    
    // MARK: - Actions
    
    private func handleShareAction() {
        cancelNote = nil
        let message = christmasTheme.isChristmasThemeActive
            ? ChristmasThemeManager.christmasShareMessage
            : AppShareManager.defaultShareMessage
        
        AppShareManager.shared.presentShareSheet(message: message, url: nil) { completed in
            if completed {
                // completed == true 代表系統分享操作完成，立即解鎖
                usageManager.unlockReadingViaShare()
                withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) {
                    viewState = .success
                }
            } else {
                // 使用者取消分享：不得解鎖
                cancelNote = "分享尚未完成，完成分享後即可立即解鎖聖誕禮遇喔！"
            }
        }
    }
}

// MARK: - Christmas Confetti & Snow Overlay Effect

private struct ChristmasConfettiSnowOverlay: View {
    @State private var animate = false
    
    var body: some View {
        GeometryReader { proxy in
            ZStack {
                // 飄落雪花與金色亮片
                ForEach(0..<12) { i in
                    Circle()
                        .fill(i % 3 == 0 ? Color.yellow.opacity(0.7) : (i % 2 == 0 ? Color.red.opacity(0.5) : Color.white.opacity(0.8)))
                        .frame(width: CGFloat.random(in: 4...8), height: CGFloat.random(in: 4...8))
                        .position(
                            x: CGFloat(i * 32 + 16),
                            y: animate ? proxy.size.height : -20
                        )
                        .animation(
                            Animation.linear(duration: Double.random(in: 3.5...5.5))
                                .repeatForever(autoreverses: false)
                                .delay(Double(i) * 0.25),
                            value: animate
                        )
                }
            }
            .onAppear {
                animate = true
            }
        }
    }
}

// MARK: - MFMailComposeViewController SwiftUI Wrapper

/// 系統原生郵件撰寫器（MFMailComposeViewController）的 SwiftUI 封裝
/// - 預填收件人、主旨與純文字內文
/// - 透過 Coordinator 精準回報真實結果（.sent / .cancelled / .saved / .failed）
public struct MailComposeView: UIViewControllerRepresentable {
    public let recipients: [String]
    public let subject: String
    public let body: String
    public let onResult: (MFMailComposeResult, Error?) -> Void
    
    public init(
        recipients: [String],
        subject: String,
        body: String,
        onResult: @escaping (MFMailComposeResult, Error?) -> Void
    ) {
        self.recipients = recipients
        self.subject = subject
        self.body = body
        self.onResult = onResult
    }
    
    public func makeCoordinator() -> Coordinator {
        Coordinator(onResult: onResult)
    }
    
    public func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let controller = MFMailComposeViewController()
        controller.mailComposeDelegate = context.coordinator
        controller.setToRecipients(recipients)
        controller.setSubject(subject)
        controller.setMessageBody(body, isHTML: false)
        return controller
    }
    
    public func updateUIViewController(_ uiViewController: MFMailComposeViewController, context: Context) {}
    
    public final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        private let onResult: (MFMailComposeResult, Error?) -> Void
        private var hasDeliveredResult = false
        
        init(onResult: @escaping (MFMailComposeResult, Error?) -> Void) {
            self.onResult = onResult
        }
        
        public func mailComposeController(
            _ controller: MFMailComposeViewController,
            didFinishWith result: MFMailComposeResult,
            error: Error?
        ) {
            guard !hasDeliveredResult else { return }
            hasDeliveredResult = true
            onResult(result, error)
        }
    }
}

// MARK: - In-App Feedback Sheet (App 內意見回饋功能 — MFMailComposeViewController 優先 + mailto 備援)

/// App 內意見回饋表單 (iOS)
/// 遵循隱私與誠實互動原則：
/// - 優先使用系統 `MFMailComposeViewController`（`MessageUI`），由使用者自行點擊寄送
/// - 若系統 Mail 未設定，降級嘗試經嚴格百分比編碼之 `mailto:` URL（相容 Gmail／Outlook 等第三方預設郵件 App）
/// - 僅在 `MFMailComposeResult.sent` 時顯示「郵件已送出」；開啟外部郵件 App 或撰寫畫面時絕不誤判為「已寄送」或「已收到」
/// - 具備防重複點擊（`isSubmitting` / `showMailComposer`）保護，避免連續點擊重複開啟
/// - 使用者取消、存草稿、失敗或無法開啟郵件時，完整保留原本輸入內容絕不遺失
/// - 無法開啟任何郵件服務時顯示明確提示，並提供「複製回饋內容」與「複製信箱」作為替代方案
/// - 不新增伺服器、不串接第三方追蹤、不寫入本機資料庫、不收集姓名或裝置識別碼
public struct InAppFeedbackSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    
    // Email & Policy Constants
    public static let recipientEmail: String = "chunchiech@gmail.com"
    public static let emailSubject: String = "EnglishCoach 使用者意見回饋"
    public static let showsFakeSubmissionSuccess: Bool = false
    public static let mailSentSuccessMessage: String = "郵件已送出"
    public static let externalMailOpenedNoticeMessage: String = "已為您開啟郵件撰寫畫面，請在郵件 App 中確認內容並手動點擊「寄送」完成回饋。您的原輸入內容已保留。"
    public static let mailCancelledMessage: String = "已取消寄送，您的輸入內容已為您保留。"
    public static let mailSavedDraftMessage: String = "郵件已儲存為草稿（尚未寄出），您的輸入內容已保留。"
    public static let mailSendFailedMessage: String = "郵件寄送失敗，您可以重試或複製回饋內容並寄信至 chunchiech@gmail.com。"
    public static let mailUnavailableErrorMessage: String = "目前無法開啟郵件功能，請直接寄信至 chunchiech@gmail.com。"
    
    public struct FeedbackMailPayload: Equatable {
        public let recipient: String
        public let subject: String
        public let body: String
    }
    
    public enum SubmissionStatus: Equatable {
        case idle
        case sent
        case externalMailOpened
        case cancelled
        case savedDraft
        case failedToSend
        case mailUnavailable
    }
    
    public enum SubmitDecision: Equatable {
        case blockedEmpty
        case blockedInProgress
        case presentMailComposer(FeedbackMailPayload)
        case attemptMailtoFallback(FeedbackMailPayload, URL)
        case showMailUnavailableFallback(FeedbackMailPayload)
    }
    
    @State private var selectedCategory: FeedbackCategory = .featureRequest
    @State private var feedbackText: String = ""
    @State private var submissionStatus: SubmissionStatus = .idle
    @State private var activeMailPayload: FeedbackMailPayload? = nil
    @State private var showMailComposer: Bool = false
    @State private var isSubmitting: Bool = false
    @State private var copiedContentToast: Bool = false
    @State private var copiedEmailToast: Bool = false
    
    public enum FeedbackCategory: String, CaseIterable, Identifiable {
        case featureRequest = "功能許願"
        case questionReport = "題目建議"
        case experience = "學習體驗"
        case other = "其他回饋"
        
        public var id: String { rawValue }
        
        public var icon: String {
            switch self {
            case .featureRequest: return "sparkles"
            case .questionReport: return "book.closed"
            case .experience: return "heart.fill"
            case .other: return "bubble.left.and.bubble.right"
            }
        }
    }
    
    private static let mailtoQueryValueAllowed: CharacterSet = {
        var set = CharacterSet.urlQueryAllowed
        set.remove(charactersIn: "&=+?/#")
        return set
    }()
    
    /// 檢查裝置目前是否可使用系統郵件服務
    public static func canSendMail() -> Bool {
        return MFMailComposeViewController.canSendMail()
    }
    
    /// 取得目前 App 版本號（不含任何個人資訊或裝置識別碼）
    public static func currentAppVersion(bundle: Bundle = .main) -> String? {
        guard let shortVersion = bundle.infoDictionary?["CFBundleShortVersionString"] as? String,
              !shortVersion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        if let build = bundle.infoDictionary?["CFBundleVersion"] as? String,
           !build.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "\(shortVersion) (\(build))"
        }
        return shortVersion
    }
    
    /// 組合標準郵件內文（僅含建議類別、App 版本與使用者輸入內容，不附帶任何個資或裝置識別碼）
    public static func makeEmailBody(
        category: FeedbackCategory,
        content: String,
        appVersion: String? = currentAppVersion()
    ) -> String? {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        
        var lines: [String] = [
            "建議類別：\(category.rawValue)"
        ]
        if let version = appVersion?.trimmingCharacters(in: .whitespacesAndNewlines),
           !version.isEmpty {
            lines.append("App 版本：\(version)")
        }
        lines.append("")
        lines.append("詳細內容：")
        lines.append(trimmed)
        return lines.joined(separator: "\n")
    }
    
    /// 產生完整預填郵件資料；空白內容回傳 `nil`
    public static func makeMailPayload(
        category: FeedbackCategory,
        content: String,
        appVersion: String? = currentAppVersion()
    ) -> FeedbackMailPayload? {
        guard let body = makeEmailBody(category: category, content: content, appVersion: appVersion) else {
            return nil
        }
        return FeedbackMailPayload(
            recipient: recipientEmail,
            subject: emailSubject,
            body: body
        )
    }
    
    /// 產生經完整 RFC-3986 UTF-8 百分比編碼之 `mailto:` URL（支援中文、換行與 `& = + ? / #` 符號）；空白內容回傳 `nil`
    public static func makeMailtoURL(
        category: FeedbackCategory,
        content: String,
        appVersion: String? = currentAppVersion()
    ) -> URL? {
        guard let payload = makeMailPayload(category: category, content: content, appVersion: appVersion),
              let encodedSubject = payload.subject.addingPercentEncoding(withAllowedCharacters: mailtoQueryValueAllowed),
              let encodedBody = payload.body.addingPercentEncoding(withAllowedCharacters: mailtoQueryValueAllowed) else {
            return nil
        }
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = payload.recipient
        components.percentEncodedQuery = "subject=\(encodedSubject)&body=\(encodedBody)"
        return components.url
    }
    
    /// 產生可供使用者複製貼上至其他郵件服務之完整回饋文字（用於裝置無法開啟內建郵件時之替代方式）
    public static func makeCopyableFeedbackText(
        category: FeedbackCategory,
        content: String,
        appVersion: String? = currentAppVersion()
    ) -> String? {
        guard let payload = makeMailPayload(category: category, content: content, appVersion: appVersion) else {
            return nil
        }
        return """
        收件人：\(payload.recipient)
        主旨：\(payload.subject)
        
        \(payload.body)
        """
    }
    
    /// 複製回饋內容至剪貼簿（可供替代寄信使用），回傳實際複製的文字
    @discardableResult
    public static func copyFeedbackContent(
        category: FeedbackCategory,
        content: String,
        appVersion: String? = currentAppVersion(),
        copyHandler: (String) -> Void = { UIPasteboard.general.string = $0 }
    ) -> String? {
        guard let text = makeCopyableFeedbackText(category: category, content: content, appVersion: appVersion) else {
            return nil
        }
        copyHandler(text)
        return text
    }
    
    /// 決定點擊「送出建議」後的行為（防重複觸發 / 空白攔截 / 開啟 MFMailCompose / 嘗試 mailto 備援 / 顯示不可用提示）
    public static func resolveSubmitAction(
        category: FeedbackCategory,
        content: String,
        canSendMail: Bool = canSendMail(),
        isInProgress: Bool = false,
        allowMailtoFallback: Bool = true,
        appVersion: String? = currentAppVersion()
    ) -> SubmitDecision {
        guard !isInProgress else {
            return .blockedInProgress
        }
        guard let payload = makeMailPayload(category: category, content: content, appVersion: appVersion) else {
            return .blockedEmpty
        }
        if canSendMail {
            return .presentMailComposer(payload)
        }
        if allowMailtoFallback,
           let mailtoURL = makeMailtoURL(category: category, content: content, appVersion: appVersion) {
            return .attemptMailtoFallback(payload, mailtoURL)
        }
        return .showMailUnavailableFallback(payload)
    }
    
    /// 處理 `openURL(mailto:)` 備援開啟結果：
    /// - 開啟外部郵件 App 時絕不誤判為 `.sent`，只回報 `.externalMailOpened` 並完整保留文字
    /// - 無法開啟時回報 `.mailUnavailable` 並完整保留文字
    public static func handleMailtoFallbackResult(
        accepted: Bool,
        currentText: String
    ) -> (status: SubmissionStatus, preservedText: String) {
        return (accepted ? .externalMailOpened : .mailUnavailable, currentText)
    }
    
    /// 處理 `MFMailComposeViewController` 真實回報結果：
    /// - 只有 `.sent` 才回傳 `.sent`（顯示「郵件已送出」）
    /// - `.cancelled`、`.saved`、`.failed` 皆完整保留使用者原本輸入內容
    public static func handleMailComposeResult(
        _ result: MFMailComposeResult,
        currentText: String
    ) -> (status: SubmissionStatus, preservedText: String) {
        switch result {
        case .sent:
            return (.sent, "")
        case .cancelled:
            return (.cancelled, currentText)
        case .saved:
            return (.savedDraft, currentText)
        case .failed:
            return (.failedToSend, currentText)
        @unknown default:
            return (.failedToSend, currentText)
        }
    }
    
    public init() {}
    
    public var body: some View {
        NavigationView {
            ZStack {
                Color(UIColor.systemGroupedBackground)
                    .ignoresSafeArea()
                
                if submissionStatus == .sent {
                    mailSentStateView
                } else {
                    formContentView
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(submissionStatus == .sent ? "完成" : "關閉") {
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.purple)
                }
            }
            .sheet(isPresented: $showMailComposer, onDismiss: {
                isSubmitting = false
            }) {
                if let payload = activeMailPayload {
                    MailComposeView(
                        recipients: [payload.recipient],
                        subject: payload.subject,
                        body: payload.body
                    ) { result, _ in
                        let outcome = Self.handleMailComposeResult(result, currentText: feedbackText)
                        showMailComposer = false
                        isSubmitting = false
                        withAnimation(.easeInOut) {
                            submissionStatus = outcome.status
                            feedbackText = outcome.preservedText
                        }
                    }
                }
            }
            .onChange(of: feedbackText) { _ in
                copiedContentToast = false
                copiedEmailToast = false
            }
            .onChange(of: selectedCategory) { _ in
                copiedContentToast = false
                copiedEmailToast = false
            }
        }
    }
    
    // MARK: - Form Content View
    
    private var formContentView: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Header Banner
                VStack(spacing: 8) {
                    Image(systemName: "envelope.badge.fill")
                        .font(.system(size: 36))
                        .foregroundColor(.purple)
                        .padding(.top, 10)
                    
                    Text("💜 提供改善建議")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    
                    Text("填寫後將開啟系統郵件撰寫畫面，由您確認並寄送至 \(Self.recipientEmail)。")
                        .font(.system(size: 13, weight: .regular))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                }
                
                // Category Selector (保留既有四種建議類別)
                VStack(alignment: .leading, spacing: 8) {
                    Text("建議類別")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 4)
                    
                    HStack(spacing: 8) {
                        ForEach(FeedbackCategory.allCases) { category in
                            let isSelected = selectedCategory == category
                            Button(action: {
                                selectedCategory = category
                            }) {
                                HStack(spacing: 4) {
                                    Image(systemName: category.icon)
                                        .font(.system(size: 11))
                                    Text(category.rawValue)
                                        .font(.system(size: 12, weight: isSelected ? .bold : .medium))
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(isSelected ? Color.purple : Color(UIColor.secondarySystemGroupedBackground))
                                .foregroundColor(isSelected ? .white : .primary)
                                .cornerRadius(10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(isSelected ? Color.purple : Color.gray.opacity(0.2), lineWidth: 1)
                                )
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                
                // Content Input
                VStack(alignment: .leading, spacing: 8) {
                    Text("詳細內容")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 4)
                    
                    ZStack(alignment: .topLeading) {
                        if feedbackText.isEmpty {
                            Text("請分享你具體的學習感受、想要的功能或遇到的問題...")
                                .font(.system(size: 14))
                                .foregroundColor(Color(UIColor.placeholderText))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 12)
                        }
                        
                        TextEditor(text: $feedbackText)
                            .font(.system(size: 14))
                            .frame(minHeight: 120)
                            .padding(8)
                            .scrollContentBackground(.hidden)
                    }
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                    )
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                
                // Honest Status / Fallback Banner
                statusBannerView
                
                // Submit Button
                VStack(spacing: 6) {
                    Button(action: submitFeedback) {
                        HStack(spacing: 6) {
                            Image(systemName: "paperplane.fill")
                            Text("送出建議")
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            LinearGradient(
                                colors: [.purple, Color(red: 0.35, green: 0.20, blue: 0.70)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(14)
                        .shadow(color: Color.purple.opacity(0.3), radius: 6, x: 0, y: 3)
                    }
                    .disabled(feedbackText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSubmitting || showMailComposer)
                    .opacity((feedbackText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSubmitting || showMailComposer) ? 0.6 : 1.0)
                    .buttonStyle(PlainButtonStyle())
                    
                    Text("僅在您於郵件畫面中自行按下寄送後，信件才會送至 \(Self.recipientEmail)。")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                
                // Community Support Channels
                VStack(spacing: 8) {
                    Text("或透過官方社群即時互動（問題回報／功能許願）")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                    
                    HStack(spacing: 12) {
                        Button(action: {
                            SocialLinks.openThreads()
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "at.circle.fill")
                                Text("Threads @\(SocialLinks.threadsHandle)")
                                    .font(.system(size: 12, weight: .medium))
                            }
                            .foregroundColor(.primary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color(UIColor.secondarySystemGroupedBackground))
                            .cornerRadius(8)
                        }
                        .buttonStyle(PlainButtonStyle())
                        
                        Button(action: {
                            SocialLinks.openInstagram()
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "camera.circle.fill")
                                Text("IG @\(SocialLinks.instagramHandle)")
                                    .font(.system(size: 12, weight: .medium))
                            }
                            .foregroundColor(.pink)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color(UIColor.secondarySystemGroupedBackground))
                            .cornerRadius(8)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.top, 4)
            }
            .padding(16)
        }
    }
    
    // MARK: - Status & Mail Unavailable Fallback Banner
    
    @ViewBuilder
    private var statusBannerView: some View {
        switch submissionStatus {
        case .idle, .sent:
            EmptyView()
            
        case .externalMailOpened:
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "envelope.open.fill")
                    .foregroundColor(.purple)
                    .font(.system(size: 15))
                    .padding(.top, 1)
                Text(Self.externalMailOpenedNoticeMessage)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.purple.opacity(0.08))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.purple.opacity(0.25), lineWidth: 1)
            )
            
        case .cancelled:
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "info.circle.fill")
                    .foregroundColor(.secondary)
                    .font(.system(size: 15))
                    .padding(.top, 1)
                Text(Self.mailCancelledMessage)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .cornerRadius(12)
            
        case .savedDraft:
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "doc.text.fill")
                    .foregroundColor(.purple)
                    .font(.system(size: 15))
                    .padding(.top, 1)
                Text(Self.mailSavedDraftMessage)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.purple.opacity(0.08))
            .cornerRadius(12)
            
        case .mailUnavailable, .failedToSend:
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                        .font(.system(size: 16))
                        .padding(.top, 2)
                    Text(submissionStatus == .mailUnavailable ? Self.mailUnavailableErrorMessage : Self.mailSendFailedMessage)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundColor(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                
                HStack(spacing: 8) {
                    Button(action: {
                        if Self.copyFeedbackContent(category: selectedCategory, content: feedbackText) != nil {
                            copiedContentToast = true
                            copiedEmailToast = false
                        }
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: copiedContentToast ? "checkmark" : "doc.on.doc.fill")
                                .font(.system(size: 12))
                            Text(copiedContentToast ? "已複製回饋內容" : "複製回饋內容")
                                .font(.system(size: 12, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.purple)
                        .cornerRadius(8)
                    }
                    .buttonStyle(PlainButtonStyle())
                    
                    Button(action: {
                        UIPasteboard.general.string = Self.recipientEmail
                        copiedEmailToast = true
                        copiedContentToast = false
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: copiedEmailToast ? "checkmark" : "envelope")
                                .font(.system(size: 12))
                            Text(copiedEmailToast ? "已複製信箱" : "複製信箱")
                                .font(.system(size: 12, weight: .bold))
                        }
                        .foregroundColor(.purple)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.purple.opacity(0.12))
                        .cornerRadius(8)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.orange.opacity(0.10))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.orange.opacity(0.35), lineWidth: 1)
            )
        }
    }
    
    // MARK: - Verified Mail Sent View (僅在 MFMailComposeResult.sent 回報時顯示)
    
    private var mailSentStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(.green)
                .padding(.bottom, 4)
            
            Text(Self.mailSentSuccessMessage)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(.primary)
            
            Text("感謝你主動寄送意見給我們！團隊收到郵件後會仔細閱讀每一則建議。")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            
            Button(action: {
                dismiss()
            }) {
                Text("完成")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.purple)
                    .cornerRadius(14)
            }
            .padding(.horizontal, 32)
            .padding(.top, 16)
            .buttonStyle(PlainButtonStyle())
        }
        .padding(24)
    }
    
    private func submitFeedback() {
        copiedContentToast = false
        copiedEmailToast = false
        
        switch Self.resolveSubmitAction(
            category: selectedCategory,
            content: feedbackText,
            isInProgress: isSubmitting || showMailComposer
        ) {
        case .blockedEmpty, .blockedInProgress:
            return
        case .presentMailComposer(let payload):
            isSubmitting = true
            activeMailPayload = payload
            submissionStatus = .idle
            showMailComposer = true
        case .attemptMailtoFallback(let payload, let mailtoURL):
            isSubmitting = true
            activeMailPayload = payload
            openURL(mailtoURL) { accepted in
                let outcome = Self.handleMailtoFallbackResult(accepted: accepted, currentText: feedbackText)
                isSubmitting = false
                withAnimation(.easeInOut) {
                    submissionStatus = outcome.status
                    feedbackText = outcome.preservedText
                }
            }
        case .showMailUnavailableFallback(let payload):
            activeMailPayload = payload
            withAnimation(.easeInOut) {
                submissionStatus = .mailUnavailable
            }
        }
    }
}
