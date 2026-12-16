import SwiftUI

public struct LessonCelebrationView: View {
    public static let recommendedFeaturesCount: Int = 2
    public static let showsPhotoTranslation: Bool = false
    public static let listeningCTA: String = "開始聽力練習"
    public static let readingCTA: String = "挑戰閱讀測驗"
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject private var readingUsageManager = TOEICReadingUsageManager.shared
    @ObservedObject private var streakManager = StudyStreakManager.shared
    
    @State private var isAnimating: Bool = false
    @State private var showPaywall: Bool = false
    @State private var showShareUnlockSheet: Bool = false
    
    public var onNavigateToTranslation: (() -> Void)? = nil
    public var onNavigateToReview: (() -> Void)? = nil
    public var onNavigateToListening: (() -> Void)? = nil
    public var onNavigateToReading: (() -> Void)? = nil
    public var onDismiss: (() -> Void)? = nil
    
    public init(
        onNavigateToTranslation: (() -> Void)? = nil,
        onNavigateToReview: (() -> Void)? = nil,
        onNavigateToListening: (() -> Void)? = nil,
        onNavigateToReading: (() -> Void)? = nil,
        onDismiss: (() -> Void)? = nil
    ) {
        self.onNavigateToTranslation = onNavigateToTranslation
        self.onNavigateToReview = onNavigateToReview
        self.onNavigateToListening = onNavigateToListening
        self.onNavigateToReading = onNavigateToReading
        self.onDismiss = onDismiss
    }
    
    public var body: some View {
        NavigationView {
            ZStack {
                // Background
                LinearGradient(
                    colors: [
                        Color.purple.opacity(0.12),
                        Color.blue.opacity(0.06),
                        Color(.systemGroupedBackground)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        // Top Bar with Skip Button
                        HStack {
                            Spacer()
                            Button("跳過") {
                                handleDismiss()
                            }
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                            .foregroundColor(.secondary)
                            .padding(.trailing, 20)
                            .padding(.top, 12)
                        }
                        
                        // Animated Purple Parrot Hero
                        parrotHeroView
                            .padding(.top, 10)
                        
                        // Main Congratulations Content
                        VStack(spacing: 12) {
                            // Consecutive Study Streak Badge
                            HStack(spacing: 6) {
                                Text("🔥")
                                    .font(.system(size: 16))
                                Text("連續學習 \(max(1, streakManager.currentStreak)) 天")
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .foregroundColor(.orange)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Color.orange.opacity(0.12))
                            .cornerRadius(12)
                            
                            Text("太棒了！今天的練習完成 🎉")
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundColor(.primary)
                                .multilineTextAlignment(.center)
                            
                            Text("謝謝你今天和 EnglishCoach 一起學英文！每天進步一點點，就是很棒的開始。")
                                .font(.system(size: 15, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .lineSpacing(4)
                                .padding(.horizontal, 28)
                        }
                        
                        // Recommended Next Practice (2 Core Options: Listening & Reading)
                        VStack(alignment: .leading, spacing: 10) {
                            Text("推薦下一步學習")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 4)
                            
                            // 1. TOEIC Listening Recommendation
                            celebrationRecommendationCard(
                                title: "TOEIC 英文聽力",
                                subtitle: "Part 1~4 精選聽力題目・多段變速與逐句精聽",
                                ctaText: Self.listeningCTA,
                                iconName: "headphones",
                                gradientColors: [Color.purple.opacity(0.2), Color.indigo.opacity(0.2)],
                                iconColor: .purple,
                                badgeText: "Part 1~4",
                                badgeColor: .indigo,
                                action: {
                                    handleDismiss()
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                        if let onNavigateToListening = onNavigateToListening {
                                            onNavigateToListening()
                                        } else if let onNavigateToReview = onNavigateToReview {
                                            onNavigateToReview()
                                        }
                                    }
                                }
                            )
                            
                            // 2. TOEIC Reading Recommendation
                            celebrationRecommendationCard(
                                title: "TOEIC 英文閱讀測驗",
                                subtitle: "Part 5~7 擬真測驗・即時詳解破題",
                                ctaText: Self.readingCTA,
                                iconName: "book.pages.fill",
                                gradientColors: [Color.indigo.opacity(0.18), Color.blue.opacity(0.18)],
                                iconColor: .indigo,
                                badgeText: "Part 5~7",
                                badgeColor: .blue,
                                action: {
                                    handleDismiss()
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                        if let onNavigateToReading = onNavigateToReading {
                                            onNavigateToReading()
                                        } else if let onNavigateToTranslation = onNavigateToTranslation {
                                            onNavigateToTranslation()
                                        }
                                    }
                                }
                            )
                        }
                        .padding(.horizontal, 24)
                        
                        // Secondary Action: Rest today
                        Button(action: {
                            handleDismiss()
                        }) {
                            Text("今天先休息")
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                                .foregroundColor(.secondary)
                                .padding(.vertical, 8)
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, 4)
                        .padding(.bottom, 24)
                    }
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showPaywall) {
                PremiumView(context: .general)
            }
            .sheet(isPresented: $showShareUnlockSheet) {
                TOEICReadingShareUnlockView()
            }
        }
        .navigationViewStyle(.stack)
        .onAppear {
            streakManager.recordStudyActivity()
            if !reduceMotion {
                withAnimation(Animation.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
                    isAnimating = true
                }
            }
        }
    }
    
    @ViewBuilder
    private func celebrationRecommendationCard(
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
            VStack(alignment: .leading, spacing: 10) {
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
                    
                    Spacer(minLength: 4)
                }
                
                HStack {
                    Spacer()
                    HStack(spacing: 4) {
                        Text(ctaText)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                        Image(systemName: "arrow.right.circle.fill")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        LinearGradient(
                            colors: [.purple, .indigo],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(12)
                    .shadow(color: Color.purple.opacity(0.25), radius: 4, x: 0, y: 2)
                }
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(18)
            .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 3)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private var parrotHeroView: some View {
        ZStack {
            // Soft Particle Stars
            if !reduceMotion {
                ForEach(0..<6, id: \.self) { i in
                    Image(systemName: "sparkle")
                        .font(.system(size: CGFloat(12 + (i * 3))))
                        .foregroundColor(i % 2 == 0 ? .purple.opacity(0.6) : .orange.opacity(0.7))
                        .offset(
                            x: particleOffsetX(for: i),
                            y: particleOffsetY(for: i)
                        )
                        .scaleEffect(isAnimating ? 1.15 : 0.85)
                }
            }
            
            // Soft Purple Glow Backdrop
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.purple.opacity(0.25), Color.clear],
                        center: .center,
                        startRadius: 20,
                        endRadius: 90
                    )
                )
                .frame(width: 170, height: 170)
                .scaleEffect(isAnimating && !reduceMotion ? 1.08 : 0.95)
            
            // Official Purple Parrot App Icon
            parrotImage
                .offset(y: isAnimating && !reduceMotion ? -6 : 6)
                .rotationEffect(Angle(degrees: isAnimating && !reduceMotion ? 1.8 : -1.8))
        }
        .frame(height: 150)
    }
    
    private var parrotImage: some View {
        Group {
            if let uiImage = UIImage(named: "PurpleParrot") ?? getAppIcon() {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 104, height: 104)
                    .clipShape(RoundedRectangle(cornerRadius: 23, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 23, style: .continuous)
                            .stroke(Color.white.opacity(0.6), lineWidth: 1.5)
                    )
                    .shadow(color: Color.purple.opacity(0.35), radius: 14, x: 0, y: 7)
            } else {
                Image(systemName: "crown.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.purple)
            }
        }
    }
    
    private func getAppIcon() -> UIImage? {
        if let icons = Bundle.main.infoDictionary?["CFBundleIcons"] as? [String: Any],
           let primaryIcon = icons["CFBundlePrimaryIcon"] as? [String: Any],
           let iconFiles = primaryIcon["CFBundleIconFiles"] as? [String],
           let lastIcon = iconFiles.last {
            return UIImage(named: lastIcon)
        }
        return nil
    }
    
    private func particleOffsetX(for index: Int) -> CGFloat {
        let offsets: [CGFloat] = [-65, 70, -75, 60, -35, 45]
        return offsets[index % offsets.count]
    }
    
    private func particleOffsetY(for index: Int) -> CGFloat {
        let offsets: [CGFloat] = [-50, -45, 30, 40, -65, 55]
        return offsets[index % offsets.count]
    }
    
    private func handleDismiss() {
        dismiss()
        onDismiss?()
    }
}
