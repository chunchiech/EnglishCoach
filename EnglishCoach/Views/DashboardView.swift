import SwiftUI

public struct DashboardView: View {
    @State private var stats = DatabaseManager.shared.getStatistics()
    @State private var todayWords: [Word] = []
    @State private var userLevel = UserDefaults.standard.string(forKey: "user_level") ?? Word.kLevelBasic
    
    public enum DashboardSheet: Identifiable, Equatable {
        case learning
        case quiz
        case review
        case paywall
        case translation
        case celebration
        case toeicListening
        case toeicReading
        case photoTranslation
        case toeicCenter
        case announcementCenter
        case christmasShareUnlock
        
        public var id: String {
            switch self {
            case .learning: return "learning"
            case .quiz: return "quiz"
            case .review: return "review"
            case .paywall: return "paywall"
            case .translation: return "translation"
            case .celebration: return "celebration"
            case .toeicListening: return "toeicListening"
            case .toeicReading: return "toeicReading"
            case .photoTranslation: return "photoTranslation"
            case .toeicCenter: return "toeicCenter"
            case .announcementCenter: return "announcementCenter"
            case .christmasShareUnlock: return "christmasShareUnlock"
            }
        }
        
        public static func from(announcementDestination: AnnouncementCTADestination) -> DashboardSheet {
            switch announcementDestination {
            case .christmasShareUnlock:
                return .christmasShareUnlock
            case .toeicListening:
                return .toeicListening
            case .photoTranslation:
                return .photoTranslation
            case .toeicReading:
                return .toeicReading
            case .toeicCenter:
                return .toeicCenter
            }
        }
    }
    
    @State private var activeSheet: DashboardSheet? = nil
    @State private var learningInitialIndex: Int? = nil
    @State private var reviewCount: Int = DatabaseManager.shared.getReviewList().count
    @State private var showTargetReachedAlert = false
    @State private var showTargetPickerSheet = false
    @State private var hasAcknowledgedTargetToday = false
    @State private var selectedWordForPractice: Word? = nil
    
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var practiceManager = DailyPracticeManager.shared
    @StateObject private var voiceTranslationManager = VoiceTranslationUsageManager.shared
    @ObservedObject private var streakManager = StudyStreakManager.shared
    @ObservedObject private var christmasTheme = ChristmasThemeManager.shared
    @ObservedObject private var announcementManager = AnnouncementManager.shared
    
    public var onNavigateToTranslation: (() -> Void)? = nil
    
    public init(onNavigateToTranslation: (() -> Void)? = nil) {
        self.onNavigateToTranslation = onNavigateToTranslation
    }
    
    private var todayProgress: Double {
        if premiumManager.isPremium {
            if practiceManager.premiumDailyTarget == -1 {
                return practiceManager.todayCompletedCount > 0 ? 1.0 : 0.0
            } else {
                return min(1.0, Double(practiceManager.todayCompletedCount) / Double(max(1, practiceManager.premiumDailyTarget)))
            }
        } else {
            return min(1.0, Double(practiceManager.displayedCompletedCount) / Double(max(1, practiceManager.effectiveDailyQuizLimit)))
        }
    }
    
    public var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Welcoming Header
                headerSection
                
                // Target Level Selector
                Picker("目標路徑", selection: levelBinding) {
                    Text("550+ 基礎").tag(Word.kLevelBasic)
                    Text("750+ 進階").tag(Word.kLevelAdvanced)
                    Text("860+ 金證").tag(Word.kLevelGold)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 24)
                
                // Today's Goal Card
                dailyGoalCard
                
                // Post-Daily Practice Learning Journey: Recommended Features
                if practiceManager.isTodayPracticeFullyCompleted {
                    DashboardCompletionRecommendationsView(
                        onSelectPhotoTranslation: { activeSheet = .photoTranslation },
                        onSelectListening: { activeSheet = .toeicListening },
                        onSelectReading: { activeSheet = .toeicReading },
                        onSelectCelebration: { activeSheet = .celebration }
                    )
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
                
                // Stat Blocks Grid
                statsGrid
                
                // Learning Feature Action Buttons
                actionSection
            }
            .padding(.bottom, 30)
        }
        .background(Color(.systemGroupedBackground))
        .onAppear {
            let saved = UserDefaults.standard.string(forKey: "user_level") ?? Word.kLevelBasic
            userLevel = ToeicTarget.from(rawString: saved).rawValue
            refreshData()
        }
        .onReceive(NotificationCenter.default.publisher(for: .onboardingDidComplete)) { _ in
            let saved = UserDefaults.standard.string(forKey: "user_level") ?? Word.kLevelBasic
            userLevel = ToeicTarget.from(rawString: saved).rawValue
            refreshData()
        }
        .task {
            await premiumManager.refreshEntitlements()
            refreshData()
        }
        .onChange(of: premiumManager.isPremium) { isPrem in
            if isPrem && DatabaseManager.shared.isTodayLearningCompleted() && !DatabaseManager.shared.isTodayQuizCompleted() {
                // User upgraded after completing free words: allow continuing to extra words
                UserDefaults.standard.removeObject(forKey: "today_learning_completed_date")
                learningInitialIndex = DailyPracticeManager.maxFreeDailyWords
            }
            refreshData()
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .learning:
                DailyLearningView(
                    onComplete: {
                        learningInitialIndex = nil
                        refreshData()
                    },
                    onStartQuiz: {
                        learningInitialIndex = nil
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                            activeSheet = .quiz
                        }
                    },
                    initialIndex: learningInitialIndex
                )
                .onDisappear {
                    refreshData()
                }
            case .quiz:
                QuizView(
                    onComplete: {
                        refreshData()
                    },
                    onNavigateToReview: {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                            activeSheet = .review
                        }
                    },
                    onNavigateToTranslation: {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                            if let onNavigateToTranslation = onNavigateToTranslation {
                                onNavigateToTranslation()
                            } else {
                                activeSheet = .translation
                            }
                        }
                    },
                    onNavigateToListening: {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                            activeSheet = .toeicListening
                        }
                    },
                    onNavigateToReading: {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                            activeSheet = .toeicReading
                        }
                    },
                    onStartExtraWords: {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                            learningInitialIndex = DailyPracticeManager.maxFreeDailyWords
                            activeSheet = .learning
                        }
                    }
                )
                .onDisappear {
                    refreshData()
                }
            case .review:
                ReviewView()
                    .onDisappear {
                        refreshData()
                    }
            case .paywall:
                PremiumView(context: practiceManager.isDailyLimitReached ? .quiz : .general)
            case .translation:
                VoiceTranslationView()
            case .celebration:
                LessonCelebrationView(
                    onNavigateToTranslation: {
                        activeSheet = nil
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            if let onNavigateToTranslation = onNavigateToTranslation {
                                onNavigateToTranslation()
                            } else {
                                activeSheet = .translation
                            }
                        }
                    },
                    onNavigateToReview: {
                        activeSheet = nil
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            activeSheet = .review
                        }
                    },
                    onNavigateToListening: {
                        activeSheet = nil
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            activeSheet = .toeicListening
                        }
                    },
                    onNavigateToReading: {
                        activeSheet = nil
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            activeSheet = .toeicReading
                        }
                    },
                    onDismiss: {
                        activeSheet = nil
                    }
                )
            case .toeicListening:
                TOEICListeningHomeView()
            case .toeicReading:
                TOEICReadingHomeView()
            case .photoTranslation:
                PhotoTranslationView()
            case .toeicCenter:
                TOEICHomeView()
            case .announcementCenter:
                AnnouncementCenterView(
                    manager: announcementManager,
                    onNavigate: { destination in
                        let targetSheet = DashboardSheet.from(announcementDestination: destination)
                        activeSheet = nil
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                            activeSheet = targetSheet
                        }
                    }
                )
            case .christmasShareUnlock:
                TOEICReadingShareUnlockView(
                    onStartReading: {
                        activeSheet = nil
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                            activeSheet = .toeicReading
                        }
                    }
                )
            }
        }
        .sheet(item: $selectedWordForPractice) { word in
            WordContextPracticeSheet(word: word)
        }
        .alert("今日學習已完成", isPresented: $showTargetReachedAlert) {
            Button("確定", role: .cancel) {}
            Button("⚙️ 調整每日學習量") {
                showTargetPickerSheet = true
            }
        } message: {
            Text("您已完成今日設定的 \(practiceManager.premiumDailyTarget) 題目標！如需繼續學習，可點擊「調整每日學習量」。")
        }
        .confirmationDialog("⚙️ 調整每日學習量", isPresented: $showTargetPickerSheet, titleVisibility: .visible) {
            ForEach(DailyPracticeManager.premiumTargetOptions, id: \.self) { target in
                Button("\(target) 題\(target == 10 ? " (預設)" : "")") {
                    practiceManager.setPremiumDailyTarget(target)
                    refreshData()
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("選擇適合你的每日練習節奏，隨時可進行調整。")
        }
    }
    
    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(getGreeting())
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(.purple)
                    .textCase(.uppercase)
                
                Text("EnglishCoach")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
            }
            Spacer()
            
            if premiumManager.isPremium {
                Button(action: { activeSheet = .paywall }) {
                    HStack(spacing: 5) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 12))
                            .foregroundColor(.orange)
                        Text("Premium")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(.purple)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(.purple.opacity(0.6))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.purple.opacity(0.12))
                    .clipShape(Capsule())
                }
                .buttonStyle(PlainButtonStyle())
            } else {
                Button(action: { activeSheet = .paywall }) {
                    HStack(spacing: 5) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 12))
                        Text("升級")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        LinearGradient(colors: [.purple, .indigo], startPoint: .leading, endPoint: .trailing)
                    )
                    .clipShape(Capsule())
                    .shadow(color: Color.purple.opacity(0.3), radius: 4, x: 0, y: 2)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 20)
    }
    
    private var isLearningDoneAwaitingQuiz: Bool {
        DatabaseManager.shared.isTodayLearningCompleted() && !practiceManager.isDailyLimitReached
    }
    
    private var dailyGoalButtonTitle: String {
        if isLearningDoneAwaitingQuiz {
            if practiceManager.todayRewardedQuizGrantsCount > 0 {
                return "開始額外測驗（剩餘 \(practiceManager.totalRemainingQuestions) 題）➜"
            }
            return "開始今日單字測驗 (10 題) ➜"
        }
        if !premiumManager.isPremium && practiceManager.todayRewardedWordGrantsCount > 0 && practiceManager.todayCompletedWordsCount < practiceManager.effectiveDailyWordLimit {
            return "繼續今日學習（第 11～15 單字）➜"
        }
        if !premiumManager.isPremium && learningInitialIndex != nil {
            return "繼續今日學習 ➜"
        }
        if premiumManager.isPremium && learningInitialIndex != nil && !DatabaseManager.shared.isTodayLearningCompleted() {
            return "繼續學習第 6～\(practiceManager.dailyWordTarget) 個單字 ➜"
        }
        if practiceManager.isDailyLimitReached {
            if !premiumManager.isPremium {
                return "開始即時翻譯 ➜"
            } else {
                return "🎉 今日學習已完成"
            }
        }
        if DatabaseManager.shared.isTierCompleted(level: userLevel) {
            return reviewCount > 0 ? "本目標已完成 · 前往複習 ➜" : "🎉 本目標單字已全部學完"
        }
        return todayProgress > 0 ? "繼續今日學習 ➜" : "開始今日練習"
    }
    
    private func handleDailyGoalButtonAction() {
        if isLearningDoneAwaitingQuiz {
            activeSheet = .quiz
            return
        }
        if !premiumManager.isPremium && practiceManager.todayRewardedWordGrantsCount > 0 && practiceManager.todayCompletedWordsCount < practiceManager.effectiveDailyWordLimit {
            learningInitialIndex = DailyPracticeManager.maxFreeDailyWords
            activeSheet = .learning
            return
        }
        if practiceManager.isDailyLimitReached {
            if !premiumManager.isPremium {
                if let onNavigateToTranslation = onNavigateToTranslation {
                    onNavigateToTranslation()
                } else {
                    activeSheet = .translation
                }
            } else {
                showTargetReachedAlert = true
            }
            return
        }
        if DatabaseManager.shared.isTierCompleted(level: userLevel) && reviewCount > 0 {
            activeSheet = .review
            return
        }
        UserDefaults.standard.set(true, forKey: MainTabView.hasSeenOnboardingPaywallKey)
        UserDefaults.standard.set(true, forKey: "isDailyLearningActive")
        activeSheet = .learning
    }
    
    private var dailyGoalCard: some View {
        VStack(spacing: 20) {
            HStack(spacing: 24) {
                ProgressRing(
                    progress: todayProgress,
                    size: 120,
                    strokeWidth: 12,
                    centerText: nil
                )
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("每日練習")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    
                    if !premiumManager.isPremium {
                        HStack(spacing: 6) {
                            Image(systemName: "square.stack.fill")
                                .font(.system(size: 11))
                                .foregroundColor(.purple)
                            Text("今日單字字卡：\(practiceManager.displayedCompletedWordsCount)/\(practiceManager.effectiveDailyWordLimit)")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.primary)
                        }
                        
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 11))
                                .foregroundColor(.purple)
                            Text("今日單字測驗：\(practiceManager.displayedCompletedCount)/\(practiceManager.effectiveDailyQuizLimit)")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.purple)
                        }
                        
                        HStack(spacing: 6) {
                            Image(systemName: "waveform.and.mic")
                                .font(.system(size: 11))
                                .foregroundColor(.indigo)
                            Text("今日語音翻譯：\(voiceTranslationManager.remainingFreeTranslations)/\(VoiceTranslationUsageManager.maxFreeDailyTranslations) 次")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.secondary)
                        }
                    } else {
                        HStack(spacing: 6) {
                            Image(systemName: "square.stack.fill")
                                .font(.system(size: 11))
                                .foregroundColor(.purple)
                            Text("今日單字字卡：\(practiceManager.displayedCompletedWordsCount)/\(practiceManager.effectiveDailyWordLimit)")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.primary)
                        }
                        
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 11))
                                .foregroundColor(.purple)
                            Text("今日單字測驗：\(practiceManager.displayedCompletedCount)/\(practiceManager.premiumDailyTarget)")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.purple)
                        }
                        
                        HStack(spacing: 6) {
                            Image(systemName: "waveform.and.mic")
                                .font(.system(size: 11))
                                .foregroundColor(.indigo)
                            Text("今日語音翻譯：無限暢用 (PRO)")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.secondary)
                        }
                        
                        Button(action: { showTargetPickerSheet = true }) {
                            HStack(spacing: 4) {
                                Image(systemName: "slider.horizontal.3")
                                    .font(.system(size: 11, weight: .bold))
                                Text("⚙️ 調整每日學習量：\(practiceManager.premiumDailyTarget) 題")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 9, weight: .bold))
                            }
                            .foregroundColor(.purple)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.purple.opacity(0.1))
                            .cornerRadius(8)
                        }
                    }
                }
                
                Spacer()
            }
            
            VStack(spacing: 10) {
                Button(action: {
                    handleDailyGoalButtonAction()
                }) {
                    Text(dailyGoalButtonTitle)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            LinearGradient(
                                colors: [.purple, .indigo],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(14)
                        .shadow(color: Color.purple.opacity(0.3), radius: 6, x: 0, y: 3)
                }
                
                // Rewarded Ad entry point (governed by Phase 9.1 rules)
                if practiceManager.shouldShowDailyPracticeRewardedAdButton {
                    Button(action: {
                        handleRewardedAdButtonAction()
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "play.circle.fill")
                                .font(.system(size: 15, weight: .bold))
                            Text("看廣告，解鎖 5 個單字＋5 題測驗")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            LinearGradient(
                                colors: [.orange, .purple],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(14)
                        .shadow(color: Color.orange.opacity(0.3), radius: 6, x: 0, y: 3)
                    }
                }
            }
        }
        .padding(20)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(24)
        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 4)
        .padding(.horizontal, 24)
    }
    
    private func handleRewardedAdButtonAction() {
        guard !premiumManager.isPremium && practiceManager.canClaimDailyComboReward else { return }
        
        AdManager.shared.showRewardedAd { sessionID in
            let granted = practiceManager.grantDailyComboReward(count: 5, sessionID: sessionID)
            if granted {
                withAnimation {
                    refreshData()
                }
            }
        } onDismissed: {
            // Dismissed without completing ad
        }
    }
    
    private var statsGrid: some View {
        DashboardStatsGrid(
            learnedWords: stats.learnedWords,
            totalWords: stats.totalWords,
            accuracy: stats.accuracy,
            studyStreak: streakManager.currentStreak
        )
    }
    
    private var actionSection: some View {
        VStack(spacing: 14) {
            if !premiumManager.isPremium {
                Button(action: { activeSheet = .paywall }) {
                    HStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(Color.orange.opacity(0.15))
                                .frame(width: 44, height: 44)
                            Image(systemName: "crown.fill")
                                .font(.system(size: 18))
                                .foregroundColor(.orange)
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("解鎖 Premium 尊榮會員")
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundColor(.primary)
                            Text("解鎖全 3,600 單字庫、每日無限練習與智慧複習")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.secondary)
                    }
                    .padding(16)
                    .background(
                        LinearGradient(
                            colors: [Color.purple.opacity(0.08), Color.blue.opacity(0.05)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(18)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(Color.purple.opacity(0.2), lineWidth: 1)
                    )
                }
                .buttonStyle(PlainButtonStyle())
            }
            
            // 1. Smart Review Center
            DashboardFeatureCard(
                title: "智慧複習中心",
                subtitle: reviewCount > 0 ? "\(reviewCount) 個單字待加強與複習" : "目前沒有待複習單字",
                iconName: "calendar.badge.clock",
                iconColor: reviewCount > 0 ? .orange : .green,
                countBadge: reviewCount > 0 ? reviewCount : nil,
                countBadgeColor: .orange,
                action: { activeSheet = .review }
            )
            
            // Phase 15 & 15.2: TOEIC Content Platform Version Indicator & Learning Center Entrance
            Button(action: { activeSheet = .toeicCenter }) {
                HStack {
                    TOEICVersionHeaderBadgeView(isCompact: true, showProPromise: false)
                    Spacer()
                    HStack(spacing: 4) {
                        Text("學習中心")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundColor(.purple)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3.5)
                    .background(Color.purple.opacity(0.08))
                    .cornerRadius(6)
                }
            }
            .buttonStyle(PlainButtonStyle())
            .padding(.horizontal, 4)
            .padding(.top, 4)
            
            // Announcement Center Entry Card (最新公告)
            DashboardAnnouncementCardView(
                manager: announcementManager,
                onOpenAnnouncementCenter: {
                    activeSheet = .announcementCenter
                }
            )
            
            // 2. TOEIC Listening Practice
            DashboardFeatureCard(
                title: "TOEIC 英文聽力",
                subtitle: "Part 1~4 精選聽力題目・多段變速與逐句精聽",
                iconName: "headphones",
                iconColor: .purple,
                iconGradient: [Color.purple.opacity(0.18), Color.indigo.opacity(0.18)],
                badgeText: "Part 1~4",
                badgeColor: .purple,
                action: { activeSheet = .toeicListening }
            )
            
            // 3. TOEIC Reading Practice
            if christmasTheme.isChristmasThemeActive {
                DashboardFeatureCard(
                    title: "TOEIC 英文閱讀測驗",
                    subtitle: "Part 5~7 擬真測驗・即時詳解破題",
                    iconName: "book.pages.fill",
                    iconColor: .indigo,
                    iconGradient: [Color.indigo.opacity(0.15), Color.blue.opacity(0.15)],
                    badgeText: ChristmasThemeManager.cardBadgeChristmas,
                    badgeBackgroundColor: Color(red: 0.86, green: 0.16, blue: 0.20),
                    badgeTextColor: .white,
                    action: { activeSheet = .toeicReading }
                )
            } else {
                DashboardFeatureCard(
                    title: "TOEIC 英文閱讀測驗",
                    subtitle: "Part 5~7 擬真測驗・即時詳解破題",
                    iconName: "book.pages.fill",
                    iconColor: .indigo,
                    iconGradient: [Color.indigo.opacity(0.15), Color.blue.opacity(0.15)],
                    badgeText: "Part 5~7",
                    badgeColor: .indigo,
                    action: { activeSheet = .toeicReading }
                )
            }
            
            // 4. 英文翻譯工具整合區 (English Translation Tools)
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .foregroundColor(.purple)
                        .font(.system(size: 15, weight: .bold))
                    Text("英文翻譯工具")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    Spacer()
                    Text("口說・截圖・例句")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.purple)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.purple.opacity(0.1))
                        .cornerRadius(8)
                }
                .padding(.horizontal, 4)
                .padding(.top, 6)
                
                // 4A. Photo & Screenshot Translation (首頁推薦卡片)
                DashboardFeatureCard(
                    title: "照片截圖即時翻譯",
                    subtitle: "拍照或匯入截圖，快速辨識英文內容並翻譯成繁體中文，還能將重要單字加入複習。",
                    iconName: "camera.viewfinder",
                    iconColor: .purple,
                    iconGradient: [Color.blue.opacity(0.15), Color.purple.opacity(0.15)],
                    badgeText: "推薦",
                    badgeColor: .purple,
                    action: { activeSheet = .photoTranslation }
                )
                
                // 4B. Bidirectional Voice Translation
                DashboardFeatureCard(
                    title: "雙向語音即時翻譯",
                    subtitle: "英文 ⇄ 繁體中文即時口說辨識、雙向翻譯與自然發音",
                    iconName: "waveform.and.mic",
                    iconColor: .indigo,
                    iconGradient: [Color.indigo.opacity(0.15), Color.purple.opacity(0.15)],
                    action: {
                        if let onNavigateToTranslation = onNavigateToTranslation {
                            onNavigateToTranslation()
                        } else {
                            activeSheet = .translation
                        }
                    }
                )
                
                // 4C. Word Example Translation & Practice
                DashboardFeatureCard(
                    title: "單字例句情境翻譯",
                    subtitle: "今日單字商務職場例句・情境翻譯與口說練習",
                    iconName: "text.bubble.fill",
                    iconColor: .teal,
                    iconGradient: [Color.teal.opacity(0.15), Color.blue.opacity(0.15)],
                    action: {
                        if let firstWord = todayWords.first {
                            selectedWordForPractice = firstWord
                        } else {
                            activeSheet = .learning
                        }
                    }
                )
            }
        }
        .padding(.horizontal, 24)
    }
    
    private var levelBinding: Binding<String> {
        Binding<String>(
            get: {
                ToeicTarget.from(rawString: userLevel).rawValue
            },
            set: { newLevel in
                let target = ToeicTarget.from(rawString: newLevel)
                if !premiumManager.isPremium && (target == .advanced || target == .gold) {
                    activeSheet = .paywall
                } else {
                    userLevel = target.rawValue
                    UserDefaults.standard.set(target.rawValue, forKey: "user_level")
                    
                    let prefs = PersonalizedOnboardingPreferences.shared
                    prefs.targetScore = target.targetScoreString
                    prefs.recommendedLevel = target.rawValue
                    
                    DatabaseManager.shared.clearTodayWordsCache()
                    refreshData()
                }
            }
        )
    }
    
    private func refreshData() {
        let saved = UserDefaults.standard.string(forKey: "user_level") ?? Word.kLevelBasic
        userLevel = ToeicTarget.from(rawString: saved).rawValue
        DailyPracticeManager.shared.checkAndResetDailyIfNeeded()
        VoiceTranslationUsageManager.shared.checkAndResetDailyIfNeeded()
        StudyStreakManager.shared.refreshStreak()
        todayWords = DatabaseManager.shared.getTodayWords(isPremium: premiumManager.isPremium)
        if DatabaseManager.shared.isTodayLearningCompleted() {
            DailyPracticeManager.shared.markAllDailyWordsCompleted()
        }
        stats = DatabaseManager.shared.getStatistics()
        reviewCount = DatabaseManager.shared.getReviewList().count
        if practiceManager.todayCompletedCount < practiceManager.premiumDailyTarget {
            hasAcknowledgedTargetToday = false
        }
    }
    
    private func getGreeting() -> String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "早安" }
        if hour < 18 { return "午安" }
        return "晚安"
    }
}
