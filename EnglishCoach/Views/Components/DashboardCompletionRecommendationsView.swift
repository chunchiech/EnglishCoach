import SwiftUI

public struct DashboardCompletionRecommendationsView: View {
    public static let recommendedFeaturesCount: Int = 2
    public static let showsPhotoTranslation: Bool = false
    public static let listeningTitle: String = "TOEIC 英文聽力"
    public static let listeningSubtitle: String = "Part 1~4 精選聽力題目・多段變速與逐句精聽"
    public static let listeningCTA: String = "開始聽力練習"
    public static let readingTitle: String = "TOEIC 英文閱讀測驗"
    public static let readingSubtitle: String = "Part 5~7 擬真測驗・即時詳解破題"
    public static let readingCTA: String = "挑戰閱讀測驗"
    
    public var onSelectPhotoTranslation: () -> Void
    public var onSelectListening: () -> Void
    public var onSelectReading: () -> Void
    public var onSelectCelebration: () -> Void
    
    public init(
        onSelectPhotoTranslation: @escaping () -> Void = {},
        onSelectListening: @escaping () -> Void,
        onSelectReading: @escaping () -> Void,
        onSelectCelebration: @escaping () -> Void
    ) {
        self.onSelectPhotoTranslation = onSelectPhotoTranslation
        self.onSelectListening = onSelectListening
        self.onSelectReading = onSelectReading
        self.onSelectCelebration = onSelectCelebration
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.purple)
                    Text("太棒了！今天的練習完成 🎉")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                }
                
                Text("繼續挑戰不同英語能力，讓每天的進步更多一點。")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .padding(.leading, 28)
            }
            .padding(.horizontal, 4)
            
            // 2 Primary Recommendation Cards: TOEIC Listening & TOEIC Reading
            VStack(spacing: 10) {
                // 1. TOEIC Listening
                recommendationCard(
                    title: Self.listeningTitle,
                    subtitle: Self.listeningSubtitle,
                    ctaText: Self.listeningCTA,
                    iconName: "headphones",
                    gradientColors: [Color.purple.opacity(0.2), Color.indigo.opacity(0.2)],
                    iconColor: .purple,
                    badgeText: "Part 1~4",
                    badgeColor: .indigo,
                    action: onSelectListening
                )
                
                // 2. TOEIC Reading
                recommendationCard(
                    title: Self.readingTitle,
                    subtitle: Self.readingSubtitle,
                    ctaText: Self.readingCTA,
                    iconName: "book.pages.fill",
                    gradientColors: [Color.indigo.opacity(0.18), Color.blue.opacity(0.18)],
                    iconColor: .indigo,
                    badgeText: "Part 5~7",
                    badgeColor: .blue,
                    action: onSelectReading
                )
            }
            
            // Celebration Replay Button
            Button(action: onSelectCelebration) {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 13, weight: .bold))
                    Text("查看今日學習成就與動畫 🦜")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                }
                .foregroundColor(.purple)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color.purple.opacity(0.08))
                .cornerRadius(12)
            }
            .buttonStyle(PlainButtonStyle())
            .padding(.top, 2)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 22)
                        .stroke(Color.purple.opacity(0.15), lineWidth: 1)
                )
        )
        .shadow(color: Color.purple.opacity(0.06), radius: 10, x: 0, y: 4)
        .padding(.horizontal, 24)
    }
    
    @ViewBuilder
    private func recommendationCard(
        title: String,
        subtitle: String,
        ctaText: String,
        iconName: String,
        gradientColors: [Color],
        iconColor: Color,
        badgeText: String,
        badgeColor: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: gradientColors,
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 44, height: 44)
                    Image(systemName: iconName)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(iconColor)
                }
                
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                        
                        Text(badgeText)
                            .font(.system(size: 10, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(badgeColor.opacity(0.12))
                            .foregroundColor(badgeColor)
                            .cornerRadius(4)
                    }
                    
                    Text(subtitle)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                
                Spacer(minLength: 6)
                
                Text(ctaText)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(.purple)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Color.purple.opacity(0.1))
                    .cornerRadius(8)
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.secondary.opacity(0.8))
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .background(Color(.systemBackground).opacity(0.7))
            .cornerRadius(14)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
    }
}
