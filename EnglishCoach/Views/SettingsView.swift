import SwiftUI
import UserNotifications
import UIKit

@MainActor
public struct SettingsView: View {
    public static let appStoreWriteReviewURLString: String = "https://apps.apple.com/app/id6800965329?action=write-review"
    public static let appStoreWriteReviewURL: URL = URL(string: "https://apps.apple.com/app/id6800965329?action=write-review")!
    public static let storeReviewButtonTitle: String = "留下商店評價"
    
    @Environment(\.openURL) private var openURL
    @StateObject private var notificationManager = NotificationManager.shared
    @StateObject private var premiumManager = PremiumManager.shared
    @StateObject private var practiceManager = DailyPracticeManager.shared
    @ObservedObject private var onboardingPrefs = PersonalizedOnboardingPreferences.shared
    @ObservedObject private var privacyManager = TranslationPrivacyManager.shared
    @ObservedObject private var christmasTheme = ChristmasThemeManager.shared
    @ObservedObject private var readingUsage = TOEICReadingUsageManager.shared
    @ObservedObject private var readingRecord = TOEICReadingRecordManager.shared
    
    @State private var showPaywall = false
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var showingEditProfileSheet = false
    @State private var showPrivacyConsentSheet = false
    @State private var showRevokeConsentAlert = false
    @State private var showFeedbackSheet = false
    
    @AppStorage("user_display_name") private var userDisplayName: String = "英語學習者"
    @AppStorage("user_avatar_emoji") private var userAvatarEmoji: String = "🐶"
    @AppStorage("haptic_feedback_enabled") private var hapticFeedbackEnabled: Bool = true
    
    public init() {}
    
    public var body: some View {
        NavigationView {
            Form {
                // Section 1: 一、會員
                membershipSection
                
                // Section 2: 二、學習
                learningSection
                
                // Section 3: 三、個人化
                personalizationSection
                
                // Section 4: 四、互動與支持
                interactionSection
                
                // Section 5: 五、社群
                socialSection
                
                // Section 6: 六、隱私與資料管理
                privacySection
                
                // Section 7: 七、關於
                aboutSection
                
                #if DEBUG
                debugChristmasSection
                #endif
            }
            .navigationTitle("設定")
            .sheet(isPresented: $showPaywall) {
                PremiumView()
            }
            .sheet(isPresented: $showingEditProfileSheet) {
                ProfileEditSheet(displayName: $userDisplayName, avatarEmoji: $userAvatarEmoji)
            }
            .sheet(isPresented: $showPrivacyConsentSheet) {
                TranslationPrivacyConsentSheet()
            }
            .sheet(isPresented: $showFeedbackSheet) {
                InAppFeedbackSheet()
            }
            .alert("提示", isPresented: $showingAlert) {
                Button("確定", role: .cancel) {
                    premiumManager.clearMessages()
                }
            } message: {
                Text(alertMessage)
            }
            .alert("撤回語音與翻譯隱私同意？", isPresented: $showRevokeConsentAlert) {
                Button("取消", role: .cancel) {}
                Button("確定撤回", role: .destructive) {
                    privacyManager.revokeConsent()
                }
            } message: {
                Text("撤回同意後，即時口語翻譯功能將暫停使用，下次使用時需重新授權。此操作完全不影響您的多益單字學習、SM-2 複習排程與測驗功能。")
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
            .task {
                await notificationManager.checkAuthorizationStatus()
                await premiumManager.refreshEntitlements()
            }
            .onAppear {
                Task {
                    await premiumManager.refreshEntitlements()
                }
            }
        }
    }
    
    // MARK: - Section 1: 一、會員
    private var membershipSection: some View {
        Section(header: Text("會員")) {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(premiumManager.isPremium ? Color.orange.opacity(0.15) : Color.purple.opacity(0.1))
                        .frame(width: 44, height: 44)
                    Image(systemName: premiumManager.isPremium ? "crown.fill" : "person.fill")
                        .font(.system(size: 20))
                        .foregroundColor(premiumManager.isPremium ? .orange : .purple)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(premiumManager.isPremium ? "Premium 尊榮會員" : "免費方案")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    Text(premiumManager.isPremium ? "自訂每日學習量・解鎖完整 3,600 單字庫與即時翻譯" : "每日最多學習 5 個單字・完成 10 題測驗")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                if !premiumManager.isPremium {
                    Button(action: { showPaywall = true }) {
                        Text("升級 Premium")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(
                                LinearGradient(colors: [.purple, .orange], startPoint: .leading, endPoint: .trailing)
                            )
                            .clipShape(Capsule())
                    }
                    .buttonStyle(BorderlessButtonStyle())
                } else {
                    Button(action: { showPaywall = true }) {
                        HStack(spacing: 4) {
                            Text("管理／變更方案")
                                .font(.system(size: 13, weight: .semibold))
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .semibold))
                        }
                        .foregroundColor(.purple)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.purple.opacity(0.1))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(BorderlessButtonStyle())
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                showPaywall = true
            }
            .padding(.vertical, 4)
            
            Button(action: {
                Task {
                    await premiumManager.restore()
                }
            }) {
                HStack {
                    Image(systemName: "arrow.clockwise.circle")
                        .foregroundColor(.purple)
                    Text("恢復購買 (Restore Purchases)")
                        .foregroundColor(.primary)
                    Spacer()
                    if premiumManager.isLoading {
                        ProgressView()
                    }
                }
            }
            .disabled(premiumManager.isLoading)
        }
    }
    
    // MARK: - Section 2: 二、學習
    private var learningSection: some View {
        Section(
            header: Text("學習"),
            footer: learningFooter
        ) {
            // 學習情境
            NavigationLink(destination: LearningScenariosSettingsView()) {
                HStack(spacing: 12) {
                    Image(systemName: "briefcase.fill")
                        .foregroundColor(.purple)
                        .font(.system(size: 18))
                    Text("學習情境")
                        .font(.system(size: 16, weight: .medium))
                    Spacer()
                    if let text = onboardingPrefs.getScenarioDisplayText() {
                        Text(text.replacingOccurrences(of: "🎯 學習情境：", with: ""))
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }
            }
            
            // 每日學習提醒
            Toggle(isOn: Binding(
                get: { notificationManager.isReminderEnabled },
                set: { newValue in
                    Task {
                        await notificationManager.toggleReminder(enabled: newValue)
                    }
                }
            )) {
                HStack(spacing: 12) {
                    Image(systemName: "bell.badge.fill")
                        .foregroundColor(.purple)
                        .font(.system(size: 18))
                    Text("每日學習提醒")
                        .font(.system(size: 16, weight: .medium))
                }
            }
            
            if notificationManager.isReminderEnabled {
                DatePicker(
                    "提醒時間",
                    selection: $notificationManager.reminderDate,
                    displayedComponents: .hourAndMinute
                )
            }
            
            if notificationManager.authorizationStatus == .denied {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.orange)
                        Text("通知權限已被關閉")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.orange)
                    }
                    Text("若要接收每日多益學習提醒，請前往 iOS「設定」允許 EnglishCoach 發送通知。")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    
                    Button(action: {
                        notificationManager.openSystemSettings()
                    }) {
                        Text("前往 iOS 設定開啟通知")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.purple)
                    }
                    .padding(.top, 2)
                }
                .padding(.vertical, 4)
            }
            
            // 每日學習目標
            HStack {
                HStack(spacing: 12) {
                    Image(systemName: "target")
                        .foregroundColor(.purple)
                        .font(.system(size: 18))
                    Text("每日學習目標")
                        .font(.system(size: 16, weight: .medium))
                }
                Spacer()
                if premiumManager.isPremium {
                    Text("\(practiceManager.premiumDailyTarget) 題")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.purple)
                } else {
                    Text("5 單字 / 10 題測驗")
                        .font(.system(size: 15))
                        .foregroundColor(.secondary)
                }
            }
            
            HStack {
                Text("今日完成進度")
                Spacer()
                if premiumManager.isPremium {
                    Text("\(practiceManager.displayedCompletedCount) / \(practiceManager.premiumDailyTarget) 題")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(practiceManager.isDailyLimitReached ? .orange : .purple)
                } else {
                    Text("\(practiceManager.displayedCompletedCount) / \(DailyPracticeManager.maxFreeDailyQuestions) 題")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(practiceManager.isDailyLimitReached ? .orange : .primary)
                }
            }
            
            if premiumManager.isPremium {
                Picker("調整每日目標", selection: Binding<Int>(
                    get: { practiceManager.premiumDailyTarget },
                    set: { newTarget in
                        practiceManager.setPremiumDailyTarget(newTarget)
                    }
                )) {
                    ForEach(DailyPracticeManager.premiumTargetOptions, id: \.self) { option in
                        Text("\(option) 題").tag(option)
                    }
                }
            } else {
                HStack {
                    Text("剩餘免費測驗額度")
                    Spacer()
                    Text("\(practiceManager.remainingFreeQuestions) 題")
                        .foregroundColor(.secondary)
                }
            }
        }
    }
    
    @ViewBuilder
    private var learningFooter: some View {
        if premiumManager.isPremium {
            Text("自訂學習情境將於下一次新單字選題時生效。Premium 尊榮會員可自由調整每日目標題數（5 / 10 / 20 / 30 / 50 / 100 題），修改後立即生效。")
                .font(.caption)
                .foregroundColor(.secondary)
        } else {
            Text("自訂學習情境將於下一次新單字選題時生效。免費版每日最多學習 5 個單字並享有 10 題測驗。升級 Premium 可自訂每日學習量（預設 10 題，最高 100 題）。")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
    
    // MARK: - Section 3: 三、個人化
    private var personalizationSection: some View {
        Section(header: Text("個人化")) {
            Button(action: { showingEditProfileSheet = true }) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.purple.opacity(0.12))
                            .frame(width: 30, height: 30)
                        Text(userAvatarEmoji)
                            .font(.system(size: 16))
                    }
                    Text("修改名稱＆大頭貼")
                        .foregroundColor(.primary)
                        .font(.system(size: 16))
                    Spacer()
                    Text(userDisplayName)
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }
            
            Button(action: {
                if let url = URL(string: UIApplication.openSettingsURLString), UIApplication.shared.canOpenURL(url) {
                    UIApplication.shared.open(url)
                }
            }) {
                HStack(spacing: 12) {
                    Image(systemName: "gearshape")
                        .foregroundColor(.purple)
                        .font(.system(size: 18))
                    Text("系統設定")
                        .foregroundColor(.primary)
                        .font(.system(size: 16))
                    Spacer()
                    Text("開啟 iOS 設定")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }
            
            Toggle(isOn: $hapticFeedbackEnabled) {
                HStack(spacing: 12) {
                    Image(systemName: "iphone.radiowaves.left.and.right")
                        .foregroundColor(.purple)
                        .font(.system(size: 18))
                    Text("手機震動")
                        .foregroundColor(.primary)
                        .font(.system(size: 16))
                }
            }
            .onChange(of: hapticFeedbackEnabled) { enabled in
                if enabled {
                    let impact = UIImpactFeedbackGenerator(style: .medium)
                    impact.impactOccurred()
                }
            }
            
            #if DEBUG
            Toggle(isOn: Binding<Bool>(
                get: { christmasTheme.isChristmasThemeActive },
                set: { christmasTheme.setChristmasThemeEnabled($0) }
            )) {
                HStack(spacing: 12) {
                    Text("🎄")
                        .font(.system(size: 18))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("聖誕節限定視覺")
                            .foregroundColor(.primary)
                            .font(.system(size: 16))
                        Text("享有聖誕免費閱讀通行證、波波鸚鵡節慶裝扮與限定視覺")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                }
            }
            #endif
        }
    }
    
    // MARK: - Section 4: 四、互動與支持
    private var interactionSection: some View {
        Section(header: Text("互動與支持")) {
            Button(action: {
                openURL(Self.appStoreWriteReviewURL)
            }) {
                HStack(spacing: 12) {
                    Image(systemName: "star.bubble.fill")
                        .foregroundColor(.orange)
                        .font(.system(size: 18))
                    Text(Self.storeReviewButtonTitle)
                        .foregroundColor(.primary)
                        .font(.system(size: 16))
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }
            
            Button(action: {
                showFeedbackSheet = true
            }) {
                HStack(spacing: 12) {
                    Image(systemName: "square.and.pencil")
                        .foregroundColor(.purple)
                        .font(.system(size: 18))
                    Text("意見回饋與建議")
                        .foregroundColor(.primary)
                        .font(.system(size: 16))
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }
            
            ShareLink(
                item: URL(string: "https://chunchiech.github.io/EnglishCoach/")!,
                subject: Text("推薦好用的英文學習 App：EnglishCoach"),
                message: Text("推薦你這款「EnglishCoach - 多益單字與口說教練」，每天練習高效累積多益核心單字！")
            ) {
                HStack(spacing: 12) {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundColor(.purple)
                        .font(.system(size: 18))
                    Text("分享 APP 給朋友")
                        .foregroundColor(.primary)
                        .font(.system(size: 16))
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }
        }
    }
    
    // MARK: - Section 5: 五、社群回饋
    private var socialSection: some View {
        Section(header: Text("社群回饋"), footer: Text("問題回報／功能許願")) {
            Button(action: {
                SocialLinks.openThreads()
            }) {
                HStack(spacing: 12) {
                    Image(systemName: "at.circle.fill")
                        .foregroundColor(.primary)
                        .font(.system(size: 20))
                    Text("Threads")
                        .foregroundColor(.primary)
                        .font(.system(size: 16))
                    Spacer()
                    Text("@\(SocialLinks.threadsHandle)")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }
            
            Button(action: {
                SocialLinks.openInstagram()
            }) {
                HStack(spacing: 12) {
                    Image(systemName: "camera.circle.fill")
                        .foregroundColor(.pink)
                        .font(.system(size: 20))
                    Text("Instagram")
                        .foregroundColor(.primary)
                        .font(.system(size: 16))
                    Spacer()
                    Text("@\(SocialLinks.instagramHandle)")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }
        }
    }
    
    // MARK: - Section 6: 六、隱私與資料管理
    private var privacySection: some View {
        Section(header: Text("隱私與資料管理")) {
            // 語音與即時翻譯隱私
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Label("語音辨識與即時翻譯", systemImage: "lock.shield.fill")
                        .foregroundColor(.primary)
                    Spacer()
                    if privacyManager.isConsentGranted {
                        Text("已同意授權")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.green)
                    } else {
                        Text("未同意 / 已撤回")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                    }
                }
                
                if privacyManager.isConsentGranted {
                    Text("同意時間：\(privacyManager.formattedConsentDateString)")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
            .padding(.vertical, 2)
            
            Button(action: {
                showPrivacyConsentSheet = true
            }) {
                HStack {
                    Text("查看語音與即時翻譯資料說明")
                        .foregroundColor(.purple)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }
            
            if privacyManager.isConsentGranted {
                Button(role: .destructive, action: {
                    showRevokeConsentAlert = true
                }) {
                    Text("撤回語音與即時翻譯同意")
                        .foregroundColor(.red)
                }
            }
            
            // Google AdMob 廣告隱私管理 (UMP)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Label("廣告隱私偏好 (Google UMP)", systemImage: "megaphone.fill")
                        .foregroundColor(.primary)
                    Spacer()
                }
                Text("EnglishCoach 僅提供激勵型廣告以解鎖額外單字與翻譯額度。本 App 未取得 ATT 跨 App 追蹤權限，以保護您的個人隱私。")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .lineSpacing(2)
            }
            .padding(.vertical, 2)
            
            Button(action: {
                AdManager.shared.presentPrivacyOptions { error in
                    if let error = error {
                        alertMessage = "廣告隱私設定：\(error.localizedDescription)"
                        showingAlert = true
                    }
                }
            }) {
                HStack {
                    Text("管理廣告同意設定")
                        .foregroundColor(.purple)
                    Spacer()
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }
            
            // 本機儲存保護說明
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Label("本機沙盒儲存 (SQLite)", systemImage: "internaldrive.fill")
                        .foregroundColor(.primary)
                    Spacer()
                    Text("100% 離線安全")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.purple)
                }
                Text("所有 TOEIC 3,600 單字庫、測驗記錄與 SM-2 排程均儲存於本機裝置沙盒中，無自建伺服器，絕無雲端外流。")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 2)
        }
    }
    
    // MARK: - Section 7: 七、關於
    private var aboutSection: some View {
        Section(header: Text("關於")) {
            HStack {
                Text("App 名稱")
                Spacer()
                Text("EnglishCoach")
                    .foregroundColor(.secondary)
            }
            
            HStack {
                Text("副標題")
                Spacer()
                Text("多益單字與口說教練")
                    .foregroundColor(.secondary)
            }
            
            HStack {
                Text("版本資訊")
                Spacer()
                Text("\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.1.2") (\(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "9"))")
                    .foregroundColor(.secondary)
            }
            
            Link(destination: URL(string: "https://chunchiech.github.io/EnglishCoach/privacy-policy.html") ?? URL(string: "https://apple.com")!) {
                HStack {
                    Text("隱私權政策 (Privacy Policy)")
                        .foregroundColor(.primary)
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }
            
            Link(destination: URL(string: "https://chunchiech.github.io/EnglishCoach/terms-of-service.html") ?? URL(string: "https://apple.com")!) {
                HStack {
                    Text("使用條款 (Terms of Service)")
                        .foregroundColor(.primary)
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }
        }
    }
    
    private func openInstagram() {
        SocialLinks.openInstagram()
    }
    
    private func openThreads() {
        SocialLinks.openThreads()
    }
    
    #if DEBUG
    private var debugChristmasSection: some View {
        Section(header: Text("🎄 聖誕主題與閱讀彈窗測試 (DEBUG 專用)")) {
            Picker("聖誕主題模式", selection: Binding(
                get: { christmasTheme.debugOverrideMode },
                set: { christmasTheme.debugOverrideMode = $0 }
            )) {
                ForEach(ChristmasThemeManager.DebugOverrideMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("當前聖誕狀態")
                    Spacer()
                    Text(christmasTheme.isChristmasThemeActive ? "🎄 啟用中" : "⚪️ 一般主題 (未啟用)")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(christmasTheme.isChristmasThemeActive ? .red : .secondary)
                }
                
                HStack {
                    Text("台北時間 (Asia/Taipei)")
                    Spacer()
                    Text(christmasTheme.formattedCurrentTaipeiDate())
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    Text("PRO 會員資格")
                    Spacer()
                    Text(premiumManager.isPremium ? "👑 PRO 會員" : "免費會員")
                        .font(.system(size: 12))
                        .foregroundColor(premiumManager.isPremium ? .purple : .secondary)
                }
                
                HStack {
                    Text("閱讀題庫永久解鎖")
                    Spacer()
                    Text(readingUsage.isReadingUnlockedPermanently ? "🔓 已解鎖" : "🔒 未解鎖 (需分享)")
                        .font(.system(size: 12))
                        .foregroundColor(readingUsage.isReadingUnlockedPermanently ? .green : .orange)
                }
                
                HStack {
                    Text("首題彈窗已顯示旗標")
                    Spacer()
                    Text(readingUsage.hasSeenFirstQuestionSharePrompt ? "已標記 (不再彈窗)" : "未標記 (允許彈窗)")
                        .font(.system(size: 12))
                        .foregroundColor(readingUsage.hasSeenFirstQuestionSharePrompt ? .secondary : .blue)
                }
                
                HStack {
                    Text("Part 5 已完成題數")
                    Spacer()
                    Text("\(readingRecord.completedCount(for: .part5)) 題")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }
            .padding(.vertical, 4)
            
            if let diag = readingUsage.lastDiagnostic {
                VStack(alignment: .leading, spacing: 4) {
                    Text("最近一次作答診斷：")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.primary)
                    Text(diag.statusSummary)
                        .font(.system(size: 11))
                        .foregroundColor(diag.shouldTrigger ? .green : .red)
                }
                .padding(.vertical, 2)
            }
            
            Button("重設首題彈窗旗標 (允許再次彈窗)") {
                readingUsage.resetFirstQuestionSharePromptForTesting()
            }
            .foregroundColor(.blue)
            
            Button("重設為全新免費用戶 (未解鎖且未看過)") {
                readingUsage.resetFirstQuestionSharePromptForTesting()
                readingUsage.resetForTesting(isUnlockedViaShare: false)
                readingRecord.resetRecord(for: .part5)
            }
            .foregroundColor(.orange)
        }
    }
    #endif
}

// MARK: - Profile Edit Sheet
struct ProfileEditSheet: View {
    @Binding var displayName: String
    @Binding var avatarEmoji: String
    @Environment(\.dismiss) private var dismiss
    
    @State private var tempName: String = ""
    @State private var tempEmoji: String = ""
    
    private let availableEmojis = ["🐶", "🍞", "🎓", "🌟", "🦁", "🐱", "🐻", "🦊", "🐨", "🚀", "💡", "🎯"]
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("選擇大頭貼")) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 14) {
                        ForEach(availableEmojis, id: \.self) { emoji in
                            ZStack {
                                Circle()
                                    .fill(tempEmoji == emoji ? Color.purple.opacity(0.18) : Color.gray.opacity(0.1))
                                    .frame(width: 44, height: 44)
                                    .overlay(
                                        Circle()
                                            .stroke(tempEmoji == emoji ? Color.purple : Color.clear, lineWidth: 2)
                                    )
                                Text(emoji)
                                    .font(.system(size: 22))
                            }
                            .onTapGesture {
                                tempEmoji = emoji
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
                
                Section(header: Text("學習者暱稱")) {
                    TextField("請輸入您的名稱", text: $tempName)
                }
            }
            .navigationTitle("個人資料")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存") {
                        let trimmed = tempName.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !trimmed.isEmpty {
                            displayName = trimmed
                        }
                        avatarEmoji = tempEmoji
                        dismiss()
                    }
                }
            }
            .onAppear {
                tempName = displayName
                tempEmoji = avatarEmoji
            }
        }
    }
}
