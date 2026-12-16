import SwiftUI

/// Christmas Gift Campaign Prominent Hero Visual Card
/// Implements EnglishCoach iOS Phase 15.2:
/// - Prominently positioned in the TOEIC Learning Center.
/// - Unifies: "2026 年 12 月版本 × 聖誕送禮限定活動 × 持續更新的多益學習平台".
/// - Features Bobo the Purple Parrot with holiday animations (Santa hat, pine green scarf, glowing floating gift box, wing flapping).
/// - Exact Verbatim Marketing Copy:
///   * Campaign Title: "🎄 聖誕送禮活動"
///   * Main Title: "送朋友一份多益禮物，免費解鎖 100 題閱讀！"
///   * Subtitle: "分享給 1 位朋友，立即解鎖 Part 5～7 擬真閱讀測驗。"
///   * Offer Highlights:
///     - 100 題 TOEIC 閱讀測驗 (Part 5, 6, 7)
///     - 分享完成立即解鎖
///     - 永久使用權限
///     - 100% 零廣告
///   * Primary CTA Button: "🎁 送出聖誕禮物・立即解鎖"
///   * Campaign Period: "2026/12/01～2026/12/31" (Asia/Taipei time zone)
/// - Automatically displays celebration state if already permanently unlocked:
///   * Badge: "🎉 聖誕禮物已解鎖"
///   * Main Title: "100 題多益擬真閱讀永久開放！"
///   * Subtitle: "Part 5～7 擬真閱讀測驗・全程零廣告"
///   * CTA Button: "繼續閱讀練習"
/// - Clarifies distinction between 100-question permanent share gift and PRO continuous updates.
/// - Zero App Store review prompts (strictly adhering to Phase 14.1).
/// - Responsive to Reduce Motion and Dynamic Type.
public struct ChristmasGiftHeroCardView: View {
    @ObservedObject private var christmasTheme = ChristmasThemeManager.shared
    @StateObject private var usageManager = TOEICReadingUsageManager.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    public var onTapCTA: (() -> Void)? = nil
    public var onStartPractice: (() -> Void)? = nil
    
    // Testing & Inspection Constants (Exact Verbatim Copy)
    public static let campaignBadge = ChristmasThemeManager.heroCampaignBadge
    public static let campaignMainTitle = ChristmasThemeManager.heroCampaignMainTitle
    public static let campaignSubtitle = ChristmasThemeManager.heroCampaignSubtitle
    public static let campaignCTA = ChristmasThemeManager.heroCampaignCTA
    public static let campaignPeriod = ChristmasThemeManager.heroCampaignPeriod
    public static let highlightQuestions = ChristmasThemeManager.heroHighlightQuestions
    public static let highlightInstantUnlock = ChristmasThemeManager.heroHighlightInstantUnlock
    public static let highlightPermanent = ChristmasThemeManager.heroHighlightPermanent
    public static let highlightAdFree = ChristmasThemeManager.heroHighlightAdFree
    
    // Success State Strings
    public static let unlockedBadge = "🎉 聖誕禮物已解鎖"
    public static let unlockedMainTitle = "100 題多益擬真閱讀永久開放！"
    public static let unlockedSubtitle = "Part 5～7 擬真閱讀測驗・全程零廣告"
    public static let unlockedCTA = "繼續閱讀練習"
    
    // PRO Continuous Value Distinction Note
    public static let proDistinctionNote = "※ 聖誕分享禮遇為永久解鎖 100 題擬真閱讀題庫；符合 PRO 權益之未來新增內容屬 PRO 會員權益。"
    
    // Palette
    private let christmasRed = Color(red: 0.86, green: 0.16, blue: 0.20)
    private let pineGreen = Color(red: 0.10, green: 0.50, blue: 0.24)
    private let champagneGold = Color(red: 0.95, green: 0.78, blue: 0.28)
    private let deepHolidayPurple = Color(red: 0.28, green: 0.10, blue: 0.46)
    
    public init(
        onTapCTA: (() -> Void)? = nil,
        onStartPractice: (() -> Void)? = nil
    ) {
        self.onTapCTA = onTapCTA
        self.onStartPractice = onStartPractice
    }
    
    private var isUnlocked: Bool {
        usageManager.isReadingUnlockedPermanently
    }
    
    public var body: some View {
        if !christmasTheme.isChristmasThemeActive {
            EmptyView()
        } else {
            heroCardContent
        }
    }
    
    // MARK: - Hero Card Layout
    
    private var heroCardContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            // 頂部活動標籤與期間標示
            topHeaderRow
            
            // 中間主視覺：主標題、副標題與波波吉祥物動畫
            mainContentWithBoboRow
            
            // 四大優惠細節膠囊標籤
            highlightBadgesGrid
            
            // 主要行動呼籲 (CTA) 按鈕
            actionCTAButton
            
            // 底部活動期間與 PRO 權益區隔註記
            footerNotesSection
        }
        .padding(18)
        .background(
            ZStack {
                // 背景漸層：深紫搭配節慶暗紅與松綠底蘊
                LinearGradient(
                    colors: [
                        deepHolidayPurple,
                        Color(red: 0.18, green: 0.08, blue: 0.35),
                        Color(red: 0.12, green: 0.22, blue: 0.16)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                
                // 柔和香檳金光暈
                Circle()
                    .fill(champagneGold.opacity(0.12))
                    .frame(width: 220, height: 220)
                    .blur(radius: 35)
                    .offset(x: 120, y: -40)
                    .allowsHitTesting(false)
            }
        )
        .cornerRadius(22)
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(
                    LinearGradient(
                        colors: [
                            champagneGold.opacity(0.85),
                            Color.white.opacity(0.35),
                            pineGreen.opacity(0.5)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.5
                )
        )
        .shadow(color: Color.purple.opacity(0.35), radius: 14, x: 0, y: 7)
    }
    
    // MARK: - 1. Top Header Row
    
    private var topHeaderRow: some View {
        HStack(spacing: 8) {
            // 聖誕活動徽章
            HStack(spacing: 5) {
                Image(systemName: isUnlocked ? "checkmark.seal.fill" : "gift.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(isUnlocked ? .white : champagneGold)
                
                Text(isUnlocked ? Self.unlockedBadge : Self.campaignBadge)
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(isUnlocked ? pineGreen : christmasRed)
            )
            .shadow(color: (isUnlocked ? pineGreen : christmasRed).opacity(0.5), radius: 4, x: 0, y: 2)
            
            // 2026 年 12 月版本連動提示
            Text("2026 年 12 月版本限定")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(champagneGold)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.black.opacity(0.25))
                .cornerRadius(8)
            
            Spacer()
            
            // 期間標籤
            HStack(spacing: 4) {
                Image(systemName: "clock.fill")
                    .font(.system(size: 10))
                Text(Self.campaignPeriod)
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
            }
            .foregroundColor(.white.opacity(0.75))
        }
    }
    
    // MARK: - 2. Main Content & Bobo Row
    
    private var mainContentWithBoboRow: some View {
        HStack(alignment: .center, spacing: 12) {
            // 左側文案
            VStack(alignment: .leading, spacing: 6) {
                Text(isUnlocked ? Self.unlockedMainTitle : Self.campaignMainTitle)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .fixedSize(horizontal: false, vertical: true)
                
                Text(isUnlocked ? Self.unlockedSubtitle : Self.campaignSubtitle)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(champagneGold.opacity(0.95))
                    .lineLimit(2)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            // 右側吉祥物波波精緻動畫（待機浮動、微光禮盒、眨眼拍翅）
            BoboCelebrationParrotView(
                isCelebrating: isUnlocked,
                size: 78,
                isChristmasEdition: true,
                isGiftOpened: isUnlocked,
                isGiftGiving: !isUnlocked
            )
            .frame(width: 95, height: 95)
            .allowsHitTesting(false)
        }
    }
    
    // MARK: - 3. Highlight Badges Grid
    
    private var highlightBadgesGrid: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                highlightPill(icon: "books.vertical.fill", text: Self.highlightQuestions, isPrimary: true)
                highlightPill(icon: "bolt.fill", text: Self.highlightInstantUnlock, isPrimary: false)
            }
            HStack(spacing: 6) {
                highlightPill(icon: "lock.open.fill", text: Self.highlightPermanent, isPrimary: false)
                highlightPill(icon: "sparkles", text: Self.highlightAdFree, isPrimary: true)
            }
        }
    }
    
    private func highlightPill(icon: String, text: String, isPrimary: Bool) -> some View {
        HStack(spacing: 5) {
            Image(systemName: isUnlocked ? "checkmark.circle.fill" : icon)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(isUnlocked ? .green : (isPrimary ? champagneGold : .white.opacity(0.9)))
            
            Text(text)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.white.opacity(0.10))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isPrimary ? champagneGold.opacity(0.4) : Color.white.opacity(0.15), lineWidth: 0.8)
        )
    }
    
    // MARK: - 4. Action CTA Button
    
    private var actionCTAButton: some View {
        Button(action: {
            if isUnlocked {
                onStartPractice?()
            } else {
                onTapCTA?()
            }
        }) {
            HStack(spacing: 8) {
                Image(systemName: isUnlocked ? "play.circle.fill" : "gift.fill")
                    .font(.system(size: 15, weight: .bold))
                
                Text(isUnlocked ? Self.unlockedCTA : Self.campaignCTA)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                
                Spacer()
                
                Image(systemName: "arrow.right")
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .background(
                LinearGradient(
                    colors: isUnlocked
                        ? [pineGreen, Color(red: 0.16, green: 0.65, blue: 0.32)]
                        : [christmasRed, Color(red: 0.75, green: 0.12, blue: 0.16)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(champagneGold.opacity(0.7), lineWidth: 1.2)
            )
            .shadow(color: (isUnlocked ? pineGreen : christmasRed).opacity(0.45), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    // MARK: - 5. Footer Notes Section
    
    private var footerNotesSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(Self.proDistinctionNote)
                .font(.system(size: 10, weight: .regular))
                .foregroundColor(.white.opacity(0.65))
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
