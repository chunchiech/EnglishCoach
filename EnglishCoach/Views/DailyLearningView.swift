import SwiftUI

public struct DailyLearningView: View {
    @Environment(\.dismiss) private var dismiss
    
    @State private var words: [Word] = []
    @State private var currentIndex = 0
    @State private var isCardFlipped = false
    @State private var showCompletionView = false
    @State private var showPaywall = false
    @State private var isLoading = true
    @State private var isTierCompleted = false
    @State private var errorMessage: String? = nil
    @AppStorage("hasSeenLearningGuide") private var hasSeenLearningGuide = false
    @State private var showLearningGuide = false
    @State private var autoSpokenSentenceForIndex = -1
    
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var practiceManager = DailyPracticeManager.shared
    @ObservedObject private var onboardingPrefs = PersonalizedOnboardingPreferences.shared
    
    private var scenarioDisplayText: String? {
        onboardingPrefs.getScenarioDisplayText()
    }
    
    private var toeicTargetDisplayText: String {
        let rawLvl = UserDefaults.standard.string(forKey: "user_level") ?? onboardingPrefs.recommendedLevel
        let target = ToeicTarget.from(rawString: rawLvl)
        return "🎯 \(target.displayName)"
    }
    
    public var onComplete: () -> Void
    public var onStartQuiz: (() -> Void)?
    public var initialIndex: Int?
    
    public init(onComplete: @escaping () -> Void = {}, onStartQuiz: (() -> Void)? = nil, initialIndex: Int? = nil) {
        self.onComplete = onComplete
        self.onStartQuiz = onStartQuiz
        self.initialIndex = initialIndex
    }
    
    public var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                if isLoading {
                    VStack {
                        ProgressView()
                            .scaleEffect(1.5)
                        Text("載入今日單字中...")
                            .font(.system(size: 16, weight: .medium, design: .rounded))
                            .foregroundColor(.secondary)
                            .padding(.top, 16)
                    }
                } else if !hasSeenLearningGuide {
                    learningGuideScreen
                } else if isTierCompleted {
                    tierCompletedScreen
                } else if let error = errorMessage, words.isEmpty {
                    retryScreen(message: error)
                } else if words.isEmpty {
                    retryScreen(message: "暫無可學習的單字，請重試")
                } else if showCompletionView {
                    completionScreen
                } else {
                    VStack(spacing: 20) {
                        // Progress Header
                        VStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 4) {
                                if let scenarioText = scenarioDisplayText {
                                    HStack(spacing: 4) {
                                        Text(scenarioText)
                                            .font(.system(size: 12, weight: .medium, design: .rounded))
                                            .foregroundColor(.secondary)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.85)
                                        Spacer()
                                    }
                                }
                                
                                HStack(spacing: 4) {
                                    Text(toeicTargetDisplayText)
                                        .font(.system(size: 12, weight: .medium, design: .rounded))
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.85)
                                    Spacer()
                                }
                            }
                            .padding(.bottom, 2)
                            
                            HStack {
                                Text("卡片 \(currentIndex + 1) / \(words.count)")
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundColor(.purple)
                                Spacer()
                                Text("已完成 \(Int((Double(currentIndex) / Double(words.count)) * 100))%")
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    .foregroundColor(.secondary)
                            }
                            
                            // Custom Progress Bar
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Color(.systemGray5))
                                        .frame(height: 6)
                                    
                                    Capsule()
                                        .fill(
                                            LinearGradient(
                                                colors: [.purple, .blue],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                        .frame(width: geo.size.width * CGFloat(Double(currentIndex + 1) / Double(words.count)), height: 6)
                                }
                            }
                            .frame(height: 6)
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, 10)
                        
                        Spacer()
                        
                        // Word Card
                        WordCardView(word: words[currentIndex], isFlipped: $isCardFlipped)
                            .id(words[currentIndex].id) // Re-instantiate card when index changes
                        
                        Spacer()
                        
                        // Control Buttons
                        HStack(spacing: 16) {
                            // Back Button
                            Button(action: {
                                SoundPlayer.shared.stopSpeaking(reason: "Back button tapped")
                                if currentIndex > 0 {
                                    withAnimation(.easeInOut) {
                                        currentIndex -= 1
                                        isCardFlipped = false
                                    }
                                    speakCurrentWord()
                                }
                            }) {
                                HStack {
                                    Image(systemName: "chevron.left")
                                    Text("上一個")
                                }
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .foregroundColor(currentIndex > 0 ? .purple : .secondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(currentIndex > 0 ? Color.purple.opacity(0.1) : Color(.systemGray5))
                                )
                            }
                            .disabled(currentIndex == 0)
                            
                            // Primary Action: View Chinese Meaning first, then Next
                            if !isCardFlipped {
                                Button(action: {
                                    withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) {
                                        isCardFlipped = true
                                    }
                                }) {
                                    HStack(spacing: 6) {
                                        Text("查看中文意思")
                                        Text("👆")
                                    }
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 16)
                                    .background(
                                        LinearGradient(
                                            colors: [.purple, .indigo],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .cornerRadius(16)
                                    .shadow(color: Color.purple.opacity(0.3), radius: 8, x: 0, y: 4)
                                }
                            } else {
                                Button(action: {
                                    handleNext()
                                }) {
                                    HStack {
                                        Text(currentIndex == words.count - 1 ? "完成" : "下一題 →")
                                        if currentIndex == words.count - 1 {
                                            Image(systemName: "checkmark.circle.fill")
                                        }
                                    }
                                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 16)
                                    .background(
                                        LinearGradient(
                                            colors: [.purple, .blue],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .cornerRadius(16)
                                    .shadow(color: Color.purple.opacity(0.3), radius: 8, x: 0, y: 4)
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 20)
                    }
                }
            }
            .navigationTitle("今日單字")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("離開") {
                        SoundPlayer.shared.stopSpeaking(reason: "Leave button tapped")
                        onComplete()
                        dismiss()
                    }
                    .foregroundColor(.purple)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        showLearningGuide = true
                    }) {
                        Image(systemName: "questionmark.circle")
                            .font(.system(size: 16))
                            .foregroundColor(.purple)
                    }
                }
            }
            .onAppear {
                UserDefaults.standard.set(true, forKey: "isDailyLearningActive")
                loadWords()
            }
            .onDisappear {
                UserDefaults.standard.set(false, forKey: "isDailyLearningActive")
                SoundPlayer.shared.stopSpeaking(reason: "DailyLearningView onDisappear")
            }
            .sheet(isPresented: $showLearningGuide) {
                learningGuideSheet
            }
            .sheet(isPresented: $showPaywall) {
                PremiumView()
            }
            .onChange(of: premiumManager.isPremium) { isPrem in
                if isPrem {
                    reloadWordsAfterPremiumUpgrade()
                }
            }
            .onChange(of: isCardFlipped) { flipped in
                if flipped {
                    speakCurrentExampleIfNeeded()
                } else {
                    SoundPlayer.shared.stopSpeaking(onlyIfKind: .example, reason: "Card flipped back to front")
                }
            }
        }
    }
    
    private func loadWords() {
        isLoading = true
        errorMessage = nil
        practiceManager.checkAndResetDailyIfNeeded()
        
        let rawLvl = UserDefaults.standard.string(forKey: "user_level") ?? onboardingPrefs.recommendedLevel
        let targetLevel = ToeicTarget.from(rawString: rawLvl).rawValue
        
        let isCompleted = DatabaseManager.shared.isTierCompleted(level: targetLevel)
        self.isTierCompleted = isCompleted
        
        var fetchedWords = DatabaseManager.shared.getTodayWords(isPremium: premiumManager.isPremium)
        if fetchedWords.isEmpty && !isCompleted {
            // Unlearned words remain in this level, but cache was empty or invalid: clear cache and retry
            DatabaseManager.shared.clearTodayWordsCache(for: targetLevel)
            fetchedWords = DatabaseManager.shared.getTodayWords(isPremium: premiumManager.isPremium)
        }
        
        words = fetchedWords
        
        if fetchedWords.isEmpty && !isCompleted {
            errorMessage = "今日單字載入失敗，請點擊重試"
        }
        
        if DatabaseManager.shared.isTodayLearningCompleted() {
            practiceManager.markAllDailyWordsCompleted()
        }
        if let initIdx = initialIndex, initIdx >= 0, initIdx < words.count {
            currentIndex = initIdx
        } else {
            currentIndex = min(practiceManager.todayCompletedWordsCount, max(0, words.count - 1))
        }
        isLoading = false
        if hasSeenLearningGuide && !words.isEmpty && !showCompletionView {
            speakCurrentWord()
        }
    }
    
    @ViewBuilder
    private func retryScreen(message: String) -> some View {
        VStack(spacing: 24) {
            Spacer()
            
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.12))
                    .frame(width: 100, height: 100)
                
                Image(systemName: "arrow.clockwise.circle.fill")
                    .font(.system(size: 54))
                    .foregroundColor(.orange)
            }
            
            VStack(spacing: 12) {
                Text("單字載入未完成")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                
                Text(message)
                    .font(.system(size: 15))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            
            Spacer()
            
            VStack(spacing: 12) {
                Button(action: {
                    loadWords()
                }) {
                    Text("重新載入單字 ➜")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            LinearGradient(
                                colors: [.purple, .blue],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(16)
                        .shadow(color: Color.purple.opacity(0.3), radius: 8, x: 0, y: 4)
                }
                
                Button(action: {
                    dismiss()
                }) {
                    Text("返回首頁")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(.secondary)
                        .padding(.vertical, 8)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
    }
    
    private func reloadWordsAfterPremiumUpgrade() {
        let previousCount = words.count
        let updatedWords = DatabaseManager.shared.getTodayWords(isPremium: true)
        words = updatedWords
        if updatedWords.count > previousCount {
            // Reset today's learning completed flag so the user can continue learning words 6-10
            UserDefaults.standard.removeObject(forKey: "today_learning_completed_date")
            showCompletionView = false
            isCardFlipped = false
            currentIndex = min(previousCount, updatedWords.count - 1)
            speakCurrentWord()
        }
    }
    
    @ViewBuilder
    private var tierCompletedScreen: some View {
        VStack(spacing: 24) {
            Spacer()
            
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.12))
                    .frame(width: 120, height: 120)
                
                Image(systemName: "trophy.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.orange, .yellow],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            
            VStack(spacing: 12) {
                Text("🎉 本目標等級單字已全部學完！")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                
                let currentTarget = ToeicTarget.from(rawString: UserDefaults.standard.string(forKey: "user_level") ?? onboardingPrefs.recommendedLevel)
                Text("恭喜您！\(currentTarget.displayName) 的單字已全部學習完畢。\n建議前往「智慧複習中心」鞏固記憶，或切換至其他目標等級繼續挑戰！")
                    .font(.system(size: 15, design: .rounded))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(6)
                    .padding(.horizontal, 32)
            }
            
            Spacer()
            
            VStack(spacing: 12) {
                if DatabaseManager.shared.getReviewList().count > 0 {
                    Button(action: {
                        dismiss()
                        onComplete()
                    }) {
                        Text("前往智慧複習中心 ➜")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                LinearGradient(
                                    colors: [.purple, .blue],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(16)
                    }
                }
                
                Button(action: {
                    dismiss()
                }) {
                    Text("返回首頁")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundColor(.purple)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.purple.opacity(0.1))
                        .cornerRadius(16)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
    }
    
    private func speakCurrentWord() {
        guard !words.isEmpty, currentIndex >= 0, currentIndex < words.count else { return }
        autoSpokenSentenceForIndex = -1
        let currentWord = words[currentIndex]
        SoundPlayer.shared.speakCurrentWord(currentWord.word, wordId: String(currentWord.id))
    }
    
    private func speakCurrentExampleIfNeeded() {
        guard !words.isEmpty, currentIndex >= 0, currentIndex < words.count else { return }
        guard autoSpokenSentenceForIndex != currentIndex else { return }
        autoSpokenSentenceForIndex = currentIndex
        let currentWord = words[currentIndex]
        let example = currentWord.example.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        guard !example.isEmpty else { return }
        SoundPlayer.shared.speakCurrentExample(example, wordId: String(currentWord.id))
    }
    
    private func handleNext() {
        guard currentIndex < words.count else { return }
        
        SoundPlayer.shared.stopSpeaking(reason: "Navigating to next card")
        practiceManager.recordCompletedWordCard(index: currentIndex)
        
        if currentIndex < words.count - 1 {
            withAnimation(.easeInOut) {
                currentIndex += 1
                isCardFlipped = false
            }
            speakCurrentWord()
        } else {
            // Completed viewing all cards for today
            practiceManager.markAllDailyWordsCompleted()
            SoundPlayer.shared.stopSpeaking(reason: "All cards completed")
            DatabaseManager.shared.markTodayLearningCompleted()
            withAnimation(.spring()) {
                showCompletionView = true
            }
        }
    }
    
    @ViewBuilder
    private var completionScreen: some View {
        let isExtraWordsCompleted = practiceManager.todayRewardedWordGrantsCount > 0
        
        VStack(spacing: 24) {
            Spacer()
            
            // Celebration Icon
            ZStack {
                Circle()
                    .fill(Color.purple.opacity(0.1))
                    .frame(width: 120, height: 120)
                
                Image(systemName: isExtraWordsCompleted ? "sparkles" : "crown.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.purple, .orange],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            
            VStack(spacing: 12) {
                Text(isExtraWordsCompleted ? "太棒了！額外單字已學完 🎉" : "太棒了！")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                
                if isExtraWordsCompleted {
                    Text("恭喜完成今日解鎖的額外 5 個單字卡！立即進行額外 5 題單字測驗正式驗收成果！")
                        .font(.system(size: 15))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
                } else if premiumManager.isPremium {
                    Text("你已完成今日單字學習。立即進行單字測驗以正式驗收成果！")
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                } else {
                    Text("你已完成今日免費 10 個單字卡學習！立即進行今日單字測驗（10 題）驗收成果！")
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
                }
            }
            
            Spacer()
            
            VStack(spacing: 12) {
                Button(action: {
                    dismiss()
                    onStartQuiz?()
                }) {
                    Text(isExtraWordsCompleted ? "開始額外 5 題測驗 ➜" : "開始今日單字測驗 (10 題) ➜")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            LinearGradient(
                                colors: [.purple, .blue],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(16)
                        .shadow(color: Color.purple.opacity(0.3), radius: 8, x: 0, y: 4)
                }
                
                Button(action: {
                    onComplete()
                    dismiss()
                }) {
                    Text("返回首頁")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
    }
    
    @ViewBuilder
    private var learningGuideScreen: some View {
        ScrollView {
            learningGuideContent(isSheet: false)
        }
    }
    
    @ViewBuilder
    private var learningGuideSheet: some View {
        ScrollView {
            learningGuideContent(isSheet: true)
        }
    }
    
    @ViewBuilder
    private func learningGuideContent(isSheet: Bool) -> some View {
        VStack(spacing: 24) {
            VStack(spacing: 8) {
                Image(systemName: "lightbulb.fill")
                    .font(.system(size: 42))
                    .foregroundColor(.orange)
                    .padding(.top, isSheet ? 28 : 16)
                
                Text("EnglishCoach 學習指引")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                
                Text("4 步掌握高效率商務英文自律學習法")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
            
            VStack(alignment: .leading, spacing: 18) {
                guideItem(
                    icon: "calendar.badge.clock",
                    color: .blue,
                    title: "每日精選核心單字",
                    description: "免費體驗每日 5 個單字（升級預設 10 個並可自訂），搭配每日 10 題測驗打造高頻進步節奏。"
                )
                
                guideItem(
                    icon: "hand.tap.fill",
                    color: .purple,
                    title: "點擊卡片查看中文與例句",
                    description: "輕觸單字卡正面即可翻面，查看繁體中文釋義、音標與商務例句。"
                )
                
                guideItem(
                    icon: "brain.head.profile",
                    color: .orange,
                    title: "測驗錯題進入智慧複習",
                    description: "測驗中答錯或需強化的單字，自動歸入智慧複習中心，依科學間隔複習。"
                )
                
                guideItem(
                    icon: "target",
                    color: .green,
                    title: "個人化情境優先推薦",
                    description: "系統會依據你選擇的職場情境（如職場商務、會議談判）提高抽題機率。"
                )
            }
            .padding(.horizontal, 24)
            
            Spacer(minLength: 20)
            
            Button(action: {
                withAnimation(.easeInOut) {
                    hasSeenLearningGuide = true
                }
                if isSheet {
                    showLearningGuide = false
                } else {
                    speakCurrentWord()
                }
            }) {
                Text(isSheet ? "關閉指引 ✕" : "開始今天的學習 ➜")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        LinearGradient(
                            colors: [.purple, .blue],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(16)
                    .shadow(color: Color.purple.opacity(0.3), radius: 8, x: 0, y: 4)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
    }
    
    @ViewBuilder
    private func guideItem(icon: String, color: Color, title: String, description: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.12))
                    .frame(width: 36, height: 36)
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(color)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                Text(description)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
