import SwiftUI

/// TOEIC 學習中心 (TOEIC Learning Center)
/// Phase 15.2: 整合「2026 年 12 月版本 × 聖誕送禮限定活動 × 持續更新的多益學習平台」
///
/// 視覺順序嚴格符合 Phase 15.2 規範：
/// 1. TOEIC 學習中心標題 (TOEIC Learning Center Header Banner)
/// 2. 2026 年 12 月版本徽章 (TOEICVersionHeaderBadgeView)
/// 3. 聖誕送禮主視覺卡片與波波動畫 (ChristmasGiftHeroCardView)
/// 4. 聖誕活動 CTA (內建於 ChristmasGiftHeroCardView，明確可點擊，開啟分享解鎖)
/// 5. TOEIC Vocabulary 單字學習 (3,600 核心單字與間隔記憶)
/// 6. TOEIC Listening 聽力練習 (Part 1~4 全題型聽力精練)
/// 7. TOEIC Reading 閱讀測驗 (Part 5~7 100 題擬真閱讀題庫)
/// 8. 內容持續更新說明 (TOEIC 持續更新保證與 PRO 會員後續新增權益)
public struct TOEICHomeView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var christmasTheme = ChristmasThemeManager.shared
    @ObservedObject private var versionManager = TOEICContentVersionManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var readingUsage = TOEICReadingUsageManager.shared
    
    public enum ActiveSheet: Identifiable {
        case shareUnlock
        case paywall
        case vocabulary
        case listening
        case reading
        
        public var id: String {
            switch self {
            case .shareUnlock: return "shareUnlock"
            case .paywall: return "paywall"
            case .vocabulary: return "vocabulary"
            case .listening: return "listening"
            case .reading: return "reading"
            }
        }
    }
    
    @State private var activeSheet: ActiveSheet? = nil
    
    // Testing & Inspection Constants
    public static let centerTitle = "TOEIC 學習中心"
    public static let centerSubtitle = "2026 年 12 月版本 × 聖誕送禮限定活動 × 持續更新的多益學習平台"
    public static let centerTagline = "全方位單字、聽力與閱讀擬真訓練，打造你的金色證書實力"
    public static let pillarVocabularyTitle = "TOEIC Vocabulary 單字學習"
    public static let pillarListeningTitle = "TOEIC Listening 聽力練習"
    public static let pillarReadingTitle = "TOEIC Reading 閱讀測驗"
    
    public init() {}
    
    public var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // 1. TOEIC 學習中心標題 (Header Banner)
                    headerBanner
                    
                    // 2. 2026 年 12 月版本徽章
                    TOEICVersionHeaderBadgeView()
                        .padding(.horizontal, 20)
                    
                    // 3. 聖誕送禮主視覺卡片與波波動畫 & 4. 聖誕活動 CTA
                    if christmasTheme.isChristmasThemeActive {
                        ChristmasGiftHeroCardView(
                            onTapCTA: { activeSheet = .shareUnlock },
                            onStartPractice: { activeSheet = .reading }
                        )
                        .padding(.horizontal, 20)
                    } else {
                        // 非聖誕活動期間：平滑回到一般版主視覺，不影響 2026 年 12 月版本顯示
                        standardPlatformBanner
                            .padding(.horizontal, 20)
                    }
                    
                    // 核心多益三大支柱學習功能
                    VStack(spacing: 16) {
                        // 5. TOEIC Vocabulary 單字學習
                        pillarVocabularyCard
                        
                        // 6. TOEIC Listening 聽力練習
                        pillarListeningCard
                        
                        // 7. TOEIC Reading 閱讀測驗
                        pillarReadingCard
                    }
                    .padding(.horizontal, 20)
                    
                    // 8. 內容持續更新說明 (Continuous Update Explanation)
                    continuousUpdateExplanationCard
                }
                .padding(.vertical, 16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(Self.centerTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("關閉") { dismiss() }
                        .accessibilityLabel("關閉學習中心")
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 10) {
                        #if DEBUG
                        Button(action: {
                            christmasTheme.toggleChristmasTheme()
                        }) {
                            Text(christmasTheme.isChristmasThemeActive ? "🎄" : "⚪️")
                                .font(.system(size: 14))
                        }
                        .accessibilityLabel("切換聖誕主題 (DEBUG)")
                        #endif
                        
                        if !premiumManager.isPremium {
                            Button(action: { activeSheet = .paywall }) {
                                HStack(spacing: 4) {
                                    Image(systemName: "crown.fill")
                                        .font(.system(size: 12))
                                    Text("PRO")
                                        .font(.system(size: 13, weight: .bold))
                                }
                                .foregroundColor(.purple)
                            }
                            .accessibilityLabel("升級 PRO 會員")
                        }
                    }
                }
            }
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .shareUnlock:
                    TOEICReadingShareUnlockView(onStartReading: {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            activeSheet = .reading
                        }
                    })
                case .paywall:
                    PremiumView(context: .general)
                case .vocabulary:
                    DailyLearningView(onComplete: {})
                case .listening:
                    TOEICListeningHomeView()
                case .reading:
                    TOEICReadingHomeView()
                }
            }
        }
    }
    
    // MARK: - 1. Header Banner
    
    private var headerBanner: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Image(systemName: "graduationcap.fill")
                        .font(.system(size: 12, weight: .bold))
                    Text("TOEIC Multi-Skill Center")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                }
                .foregroundColor(.white.opacity(0.95))
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.2))
                .cornerRadius(8)
                
                Spacer()
                
                HStack(spacing: 4) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 6, height: 6)
                    Text(TOEICContentVersionManager.updateStatusText)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.black.opacity(0.2))
                .cornerRadius(8)
            }
            
            Text(Self.centerTitle)
                .font(.system(size: 24, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
            
            Text(Self.centerSubtitle)
                .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                .foregroundColor(Color(red: 0.98, green: 0.88, blue: 0.45))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            
            Text(Self.centerTagline)
                .font(.system(size: 12, weight: .regular))
                .foregroundColor(.white.opacity(0.85))
                .lineSpacing(2)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color.purple, Color.indigo, Color(red: 0.16, green: 0.08, blue: 0.35)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(22)
        .padding(.horizontal, 20)
        .shadow(color: Color.purple.opacity(0.25), radius: 10, x: 0, y: 5)
    }
    
    // MARK: - Standard Platform Banner (Non-Christmas fallback)
    
    private var standardPlatformBanner: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.purple.opacity(0.12))
                    .frame(width: 44, height: 44)
                Image(systemName: "sparkles")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.purple)
            }
            
            VStack(alignment: .leading, spacing: 3) {
                Text("全真多益題庫與智慧複習")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                Text("結合間隔複習、聽力多速練耳與 100 題閱讀即時詳解")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.02), radius: 4, x: 0, y: 2)
        )
    }
    
    // MARK: - 5. Pillar 1: TOEIC Vocabulary
    
    private var pillarVocabularyCard: some View {
        pillarCard(
            title: Self.pillarVocabularyTitle,
            englishTitle: "Core Vocabulary",
            subtitle: "商務職場 3,600 高頻核心單字・例句情境與間隔記憶",
            iconName: "character.book.closed.fill",
            iconColor: .purple,
            iconBackground: Color.purple.opacity(0.12),
            badges: ["3,600 單字", "SM-2 智慧間隔"],
            ctaText: "進入單字學習",
            action: { activeSheet = .vocabulary }
        )
    }
    
    // MARK: - 6. Pillar 2: TOEIC Listening
    
    private var pillarListeningCard: some View {
        pillarCard(
            title: Self.pillarListeningTitle,
            englishTitle: "Listening Practice",
            subtitle: "Part 1~4 全四大題型精準練習・多段變速與逐句精聽",
            iconName: "headphones",
            iconColor: .indigo,
            iconBackground: Color.indigo.opacity(0.12),
            badges: ["Part 1~4", "多速播放", "逐句對照"],
            ctaText: "進入聽力練習",
            action: { activeSheet = .listening }
        )
    }
    
    // MARK: - 7. Pillar 3: TOEIC Reading
    
    private var pillarReadingCard: some View {
        let isUnlocked = readingUsage.isReadingUnlockedPermanently
        let badge3Text = isUnlocked ? "永久開放" : (christmasTheme.isChristmasThemeActive ? "聖誕送禮解鎖" : "分享即解鎖")
        let badge3Color = isUnlocked ? Color.green : (christmasTheme.isChristmasThemeActive ? Color(red: 0.86, green: 0.16, blue: 0.20) : Color.purple)
        
        return pillarCard(
            title: Self.pillarReadingTitle,
            englishTitle: "Reading Practice",
            subtitle: "Part 5~7 擬真測驗・100 題完整解析與破題線索・零廣告",
            iconName: "book.pages.fill",
            iconColor: .blue,
            iconBackground: Color.blue.opacity(0.12),
            badges: ["Part 5~7", "100 題題庫", badge3Text],
            specialBadgeColor: badge3Color,
            ctaText: "進入閱讀測驗",
            action: { activeSheet = .reading }
        )
    }
    
    @ViewBuilder
    private func pillarCard(
        title: String,
        englishTitle: String,
        subtitle: String,
        iconName: String,
        iconColor: Color,
        iconBackground: Color,
        badges: [String],
        specialBadgeColor: Color? = nil,
        ctaText: String,
        action: @escaping () -> Void
    ) -> some View {
        VStack(spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(iconBackground)
                        .frame(width: 48, height: 48)
                    
                    Image(systemName: iconName)
                        .font(.system(size: 22))
                        .foregroundColor(iconColor)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(title)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                        
                        Spacer()
                        
                        Text(englishTitle)
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                    
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            
            // Badges Row
            HStack(spacing: 6) {
                ForEach(Array(badges.enumerated()), id: \.offset) { index, badge in
                    let isSpecial = index == badges.count - 1 && specialBadgeColor != nil
                    let bColor = isSpecial ? specialBadgeColor! : iconColor
                    
                    Text(badge)
                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3.5)
                        .background(bColor.opacity(0.10))
                        .foregroundColor(bColor)
                        .cornerRadius(6)
                }
                
                Spacer()
                
                Button(action: action) {
                    HStack(spacing: 4) {
                        Text(ctaText)
                            .font(.system(size: 12.5, weight: .bold, design: .rounded))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(
                        LinearGradient(
                            colors: [iconColor, iconColor.opacity(0.8)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(10)
                    .shadow(color: iconColor.opacity(0.3), radius: 4, x: 0, y: 2)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 3)
        )
    }
    
    // MARK: - 8. Continuous Update Explanation Card
    
    private var continuousUpdateExplanationCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                    .foregroundColor(.purple)
                    .font(.system(size: 14, weight: .bold))
                Text("TOEIC 持續更新保證")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                Spacer()
                Text(versionManager.versionDisplayString)
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(.secondary)
            }
            
            Text(TOEICContentVersionManager.expansionSummaryDetailed)
                .font(.system(size: 12.5))
                .foregroundColor(.secondary)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
            
            Divider()
            
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: "crown.fill")
                        .foregroundColor(.orange)
                        .font(.system(size: 12))
                    Text(TOEICContentVersionManager.proContinuousPromiseDetailed)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(.primary)
                }
                
                Text("※ 聖誕分享禮遇為永久解鎖 100 題擬真閱讀題庫；符合 PRO 權益之未來新增內容屬 PRO 會員權益。")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 3)
        )
        .padding(.horizontal, 20)
    }
}
