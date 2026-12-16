package com.andy.englishcoach

import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import android.widget.Toast
import androidx.compose.foundation.layout.fillMaxSize
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.lifecycleScope
import com.andy.englishcoach.ad.DefaultAdManager
import com.andy.englishcoach.announcement.Announcement
import com.andy.englishcoach.announcement.AnnouncementCtaDestination
import com.andy.englishcoach.announcement.AnnouncementCtaRouter
import com.andy.englishcoach.announcement.AnnouncementManager
import com.andy.englishcoach.audio.DefaultToeicAudioPlayer
import com.andy.englishcoach.billing.GooglePlayBillingRepository
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.VocabularyDatabaseInitializer
import com.andy.englishcoach.data.model.toeic.ToeicPart
import com.andy.englishcoach.data.preference.SharedPreferencesDailyLearningPreferences
import com.andy.englishcoach.data.preference.SharedPreferencesSettingsPreferences
import com.andy.englishcoach.data.preference.StudyStreakManager
import com.andy.englishcoach.data.repository.DailyLearningRepository
import com.andy.englishcoach.data.repository.QuizRepository
import com.andy.englishcoach.data.repository.ReviewRepository
import com.andy.englishcoach.data.repository.ToeicListeningRepository
import com.andy.englishcoach.onboarding.data.SharedPreferencesOnboardingPreferences
import com.andy.englishcoach.phototranslation.MlKitPhotoOcrService
import com.andy.englishcoach.phototranslation.PhotoTempFileManager
import com.andy.englishcoach.phototranslation.PhotoTranslationViewModel
import com.andy.englishcoach.phototranslation.SafePhotoImageLoader
import com.andy.englishcoach.phototranslation.SharedPreferencesPhotoTranslationHistoryStore
import com.andy.englishcoach.reading.AssetToeicReadingRepository
import com.andy.englishcoach.reading.SharedPreferencesToeicReadingRecordStore
import com.andy.englishcoach.reading.ToeicReadingViewModel
import com.andy.englishcoach.toeic.usage.ToeicUsageManager
import com.andy.englishcoach.translation.DailyContextTranslationPreferences
import com.andy.englishcoach.translation.engine.MlKitTranslationService
import com.andy.englishcoach.translation.speech.AndroidSpeechRecognizerManager
import com.andy.englishcoach.translation.usage.TranslationPrivacyManager
import com.andy.englishcoach.translation.usage.VoiceTranslationUsageManager
import com.andy.englishcoach.ui.announcement.AnnouncementCenterScreen
import com.andy.englishcoach.ui.announcement.AnnouncementDetailScreen
import com.andy.englishcoach.ui.celebration.ChristmasGiftUnlockSuccessScreen
import com.andy.englishcoach.ui.celebration.LessonCelebrationScreen
import com.andy.englishcoach.ui.dashboard.DashboardScreen
import com.andy.englishcoach.ui.dashboard.DashboardViewModel
import com.andy.englishcoach.ui.learning.DailyContextTranslationViewModel
import com.andy.englishcoach.ui.learning.DailyLearningScreen
import com.andy.englishcoach.ui.learning.DailyLearningViewModel
import com.andy.englishcoach.ui.learning.WordContextPracticeScreen
import com.andy.englishcoach.ui.onboarding.OnboardingScreen
import com.andy.englishcoach.ui.onboarding.OnboardingViewModel
import com.andy.englishcoach.ui.paywall.PaywallBottomSheet
import com.andy.englishcoach.ui.phototranslation.PhotoTranslationScreen
import com.andy.englishcoach.ui.quiz.QuizScreen
import com.andy.englishcoach.ui.quiz.QuizViewModel
import com.andy.englishcoach.ui.reading.ToeicReadingFlowScreen
import com.andy.englishcoach.ui.review.ReviewCenterScreen
import com.andy.englishcoach.ui.review.ReviewViewModel
import com.andy.englishcoach.ui.settings.SettingsScreen
import com.andy.englishcoach.ui.settings.SettingsViewModel
import com.andy.englishcoach.ui.theme.EnglishCoachAndroidTheme
import com.andy.englishcoach.ui.toeic.ToeicListeningHubScreen
import com.andy.englishcoach.ui.toeic.ToeicListeningHubViewModel
import com.andy.englishcoach.ui.toeic.ToeicPracticeScreen
import com.andy.englishcoach.ui.toeic.ToeicPracticeViewModel
import com.andy.englishcoach.ui.translation.TranslationPrivacyConsentDialog
import com.andy.englishcoach.ui.translation.VoiceTranslationScreen
import com.andy.englishcoach.ui.translation.VoiceTranslationViewModel
import com.andy.englishcoach.util.TtsManager
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/**
 * MainActivity serving as the application entry point and root host.
 * Initializes the database and routes between the Dashboard Home Hub and feature screens.
 */
class MainActivity : ComponentActivity() {

    private var ttsManager: TtsManager? = null
    private var billingRepository: GooglePlayBillingRepository? = null
    private var toeicAudioPlayer: DefaultToeicAudioPlayer? = null
    private var learningSpeechService: AndroidSpeechRecognizerManager? = null
    private var voiceSpeechService: AndroidSpeechRecognizerManager? = null
    private var photoOcrService: MlKitPhotoOcrService? = null
    private var photoTempFileManager: PhotoTempFileManager? = null
    private var sharedTranslationService: MlKitTranslationService? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.auto(
                android.graphics.Color.TRANSPARENT,
                android.graphics.Color.TRANSPARENT
            ),
            navigationBarStyle = SystemBarStyle.auto(
                android.graphics.Color.TRANSPARENT,
                android.graphics.Color.TRANSPARENT
            )
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            window.attributes.layoutInDisplayCutoutMode =
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            window.attributes.layoutInDisplayCutoutMode =
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }

        val database = EnglishCoachDatabase.getInstance(applicationContext)
        val preferences = SharedPreferencesDailyLearningPreferences.create(applicationContext)
        val settingsPreferences = SharedPreferencesSettingsPreferences.create(applicationContext)
        val onboardingPreferences = SharedPreferencesOnboardingPreferences.create(applicationContext)
        val billing = GooglePlayBillingRepository(
            context = applicationContext,
            activityProvider = { this@MainActivity }
        )
        billing.currentActivity = this
        billingRepository = billing
        ttsManager = TtsManager(applicationContext)
        val learningRepository = DailyLearningRepository(
            database = database,
            preferences = preferences,
            onboardingPreferences = onboardingPreferences
        )
        val quizRepository = QuizRepository(database, preferences, learningRepository)
        val reviewRepository = ReviewRepository(database, preferences)

        val versionName = try {
            val pInfo = applicationContext.packageManager.getPackageInfo(applicationContext.packageName, 0)
            "${pInfo.versionName} (${if (android.os.Build.VERSION.SDK_INT >= 28) pInfo.longVersionCode else @Suppress("DEPRECATION") pInfo.versionCode})"
        } catch (_: Exception) {
            "1.0 (1)"
        }

        val voiceTranslationUsageManager = VoiceTranslationUsageManager.create(
            context = applicationContext,
            isPremiumProvider = { billing.isPremium }
        )

        val studyStreakManager = StudyStreakManager.create(applicationContext)
        val christmasThemeManager = com.andy.englishcoach.christmas.ChristmasThemeManager.create(applicationContext)
        val savedWordsStore = com.andy.englishcoach.data.preference.SavedWordsStore.create(applicationContext)
        val listeningWrongStore = com.andy.englishcoach.toeic.usage.ToeicListeningWrongStore.create(applicationContext)
        val dashboardViewModel = DashboardViewModel(
            learningRepository = learningRepository,
            quizRepository = quizRepository,
            reviewRepository = reviewRepository,
            preferences = preferences,
            database = database,
            entitlementProvider = billing,
            settingsPreferences = settingsPreferences,
            voiceTranslationUsageManager = voiceTranslationUsageManager,
            studyStreakManager = studyStreakManager,
            christmasThemeManager = christmasThemeManager
        )
        val settingsViewModel = SettingsViewModel(
            settingsPreferences = settingsPreferences,
            learningPreferences = preferences,
            versionName = versionName,
            entitlementProvider = billing,
            onboardingPreferences = onboardingPreferences
        )
        val rewardQuotaManager = com.andy.englishcoach.ad.DailyRewardQuotaManager.getInstance(applicationContext)
        val translationService = MlKitTranslationService(applicationContext)
        sharedTranslationService = translationService
        val dailyLearningSpeech = AndroidSpeechRecognizerManager(applicationContext)
        learningSpeechService = dailyLearningSpeech
        val learningViewModel = DailyLearningViewModel(
            repository = learningRepository,
            ttsManager = ttsManager,
            settingsPreferences = settingsPreferences,
            entitlementProvider = billing,
            preferences = preferences,
            quotaManagerProvider = { rewardQuotaManager },
            speechService = dailyLearningSpeech,
            translationService = translationService
        )
        val quizViewModel = QuizViewModel(
            repository = quizRepository,
            ttsManager = ttsManager,
            settingsPreferences = settingsPreferences,
            entitlementProvider = billing,
            preferences = preferences,
            quotaManagerProvider = { rewardQuotaManager },
            studyStreakManager = studyStreakManager
        )
        val reviewViewModel = ReviewViewModel(
            reviewRepository = reviewRepository,
            ttsManager = ttsManager,
            entitlementProvider = billing,
            studyStreakManager = studyStreakManager
        )
        val onboardingViewModel = OnboardingViewModel(
            onboardingPreferences = onboardingPreferences,
            learningRepository = learningRepository,
            ttsManager = ttsManager
        )

        val adManager = DefaultAdManager(entitlementProvider = billing)
        adManager.initialize(applicationContext)

        val toeicRepository = ToeicListeningRepository(applicationContext, database)
        val toeicUsageManager = ToeicUsageManager.create(
            context = applicationContext,
            database = database,
            entitlementProvider = billing,
            adManager = adManager
        )
        val audioPlayer = DefaultToeicAudioPlayer(applicationContext, ttsManager)
        toeicAudioPlayer = audioPlayer

        val toeicHubViewModel = ToeicListeningHubViewModel(
            repository = toeicRepository,
            usageManager = toeicUsageManager,
            entitlementProvider = billing,
            adManager = adManager
        )
        val toeicPracticeViewModel = ToeicPracticeViewModel(
            repository = toeicRepository,
            usageManager = toeicUsageManager,
            entitlementProvider = billing,
            audioPlayer = audioPlayer,
            adManager = adManager,
            wrongStore = listeningWrongStore,
            studyStreakManager = studyStreakManager
        )

        val speechService = AndroidSpeechRecognizerManager(applicationContext)
        voiceSpeechService = speechService
        val voiceTranslationViewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = translationService,
            ttsManager = ttsManager ?: TtsManager(applicationContext),
            usageManager = voiceTranslationUsageManager,
            entitlementProvider = billing
        )
        val dailyContextViewModel = DailyContextTranslationViewModel(
            vocabularyDao = database.vocabularyDao(),
            wordProgressDao = database.wordProgressDao(),
            preferences = DailyContextTranslationPreferences.create(applicationContext),
            ttsManager = ttsManager,
            translationService = translationService,
            speechService = speechService,
            privacyManager = TranslationPrivacyManager.create(applicationContext)
        )
        val ocrService = MlKitPhotoOcrService(applicationContext)
        photoOcrService = ocrService
        val tempFileManager = PhotoTempFileManager(applicationContext)
        photoTempFileManager = tempFileManager
        val photoHistoryStore = SharedPreferencesPhotoTranslationHistoryStore.create(applicationContext)
        val photoPendingPrefs = applicationContext.getSharedPreferences("english_coach_photo_pending", MODE_PRIVATE)
        val photoUsageManager = com.andy.englishcoach.phototranslation.PhotoTranslationUsageManager.create(
            context = applicationContext,
            entitlementProvider = billing
        )
        val photoTranslationViewModel = ViewModelProvider(
            this,
            object : ViewModelProvider.Factory {
                @Suppress("UNCHECKED_CAST")
                override fun <T : ViewModel> create(modelClass: Class<T>): T {
                    return PhotoTranslationViewModel(
                        ocrService = ocrService,
                        translationService = translationService,
                        imageLoader = SafePhotoImageLoader(applicationContext),
                        tempFileStore = tempFileManager,
                        ttsManager = ttsManager,
                        historyStore = photoHistoryStore,
                        pendingCameraPrefs = photoPendingPrefs,
                        usageManager = photoUsageManager
                    ) as T
                }
            }
        )[PhotoTranslationViewModel::class.java]
        val readingRepository = AssetToeicReadingRepository(applicationContext)
        val readingRecordStore = SharedPreferencesToeicReadingRecordStore.create(applicationContext)
        // Retain ToeicReadingViewModel across configuration changes (e.g., rotation during Timed Exam)
        val readingViewModel = ViewModelProvider(
            this,
            object : ViewModelProvider.Factory {
                @Suppress("UNCHECKED_CAST")
                override fun <T : ViewModel> create(modelClass: Class<T>): T {
                    return ToeicReadingViewModel(
                        repository = readingRepository,
                        recordStore = readingRecordStore,
                        studyStreakManager = studyStreakManager
                    ) as T
                }
            }
        )[ToeicReadingViewModel::class.java]
        val announcementManager = AnnouncementManager.create(
            context = applicationContext,
            dataSource = com.andy.englishcoach.announcement.LocalAnnouncementProvider(
                includeChristmasEvent = christmasThemeManager.isChristmasSeason
            )
        )

        lifecycleScope.launch {
            withContext(Dispatchers.IO) {
                VocabularyDatabaseInitializer.initializeIfNeeded(applicationContext, database)
                toeicRepository.ensureQuestionBankLoaded()
            }
            dashboardViewModel.refresh()
            toeicHubViewModel.refresh()
            learningViewModel.loadTodayWords()
        }

        setContent {
            val sharedPrefs = remember {
                applicationContext.getSharedPreferences(
                    SharedPreferencesDailyLearningPreferences.PREFS_NAME,
                    MODE_PRIVATE
                )
            }
            var themeMode by remember { mutableStateOf(settingsPreferences.getThemeMode()) }
            DisposableEffect(sharedPrefs) {
                val listener = android.content.SharedPreferences.OnSharedPreferenceChangeListener { _, key ->
                    if (key == com.andy.englishcoach.data.preference.SharedPreferencesSettingsPreferences.KEY_THEME_MODE) {
                        themeMode = settingsPreferences.getThemeMode()
                    }
                }
                sharedPrefs.registerOnSharedPreferenceChangeListener(listener)
                onDispose { sharedPrefs.unregisterOnSharedPreferenceChangeListener(listener) }
            }
            val useDarkTheme = when (themeMode) {
                "dark" -> true
                "light" -> false
                else -> androidx.compose.foundation.isSystemInDarkTheme()
            }
            EnglishCoachAndroidTheme(darkTheme = useDarkTheme) {
                val catalogState by billing.catalogState.collectAsState()
                val currentEntitlement by billing.entitlement.collectAsState()
                val quizUiState by quizViewModel.uiState.collectAsState()
                val learningUiState by learningViewModel.uiState.collectAsState()
                val announcementUiState by announcementManager.uiState.collectAsState()
                val initialScreen = if (onboardingPreferences.isOnboardingCompleted()) "dashboard" else "onboarding"
                var currentScreen by rememberSaveable { mutableStateOf(initialScreen) }
                var selectedAnnouncement by remember { mutableStateOf<Announcement?>(null) }
                var showPaywall by rememberSaveable { mutableStateOf(false) }
                var paywallStatusMessage by remember { mutableStateOf<String?>(null) }
                var showChristmasShareDialog by remember { mutableStateOf(false) }

                // System back gesture: return to Dashboard from child screens (Onboarding has its own BackHandler)
                BackHandler(enabled = currentScreen != "dashboard" && currentScreen != "onboarding") {
                    when (currentScreen) {
                        "learning" -> {
                            ttsManager?.revokeDailyLearning()
                            learningViewModel.onScreenDisposed()
                            currentScreen = "dashboard"
                            dashboardViewModel.refresh()
                        }
                        "quiz" -> {
                            quizViewModel.revokeQuiz()
                            quizViewModel.stopPlayback()
                            currentScreen = "dashboard"
                            dashboardViewModel.refresh()
                        }
                        "review" -> {
                            reviewViewModel.revokeReview()
                            reviewViewModel.stopPlayback()
                            currentScreen = "dashboard"
                            dashboardViewModel.refresh()
                        }
                        "toeic_practice" -> {
                            toeicPracticeViewModel.revokeToeic()
                            toeicPracticeViewModel.stopAudio()
                            toeicHubViewModel.refresh()
                            currentScreen = "toeic_hub"
                        }
                        "announcement_detail" -> {
                            selectedAnnouncement = null
                            announcementManager.refreshActiveWindow()
                            currentScreen = "announcements"
                        }
                        "announcements" -> {
                            announcementManager.refreshActiveWindow()
                            currentScreen = "dashboard"
                            dashboardViewModel.refresh()
                        }
                        "photo_translation" -> {
                            photoTranslationViewModel.onScreenDisposed()
                            currentScreen = "dashboard"
                            dashboardViewModel.refresh()
                        }
                        "word_context" -> {
                            dailyContextViewModel.onScreenDisposed()
                            currentScreen = "dashboard"
                            dashboardViewModel.refresh()
                        }
                        "toeic_reading" -> {
                            readingViewModel.returnToDashboard()
                            currentScreen = "dashboard"
                            dashboardViewModel.refresh()
                        }
                        else -> {
                            currentScreen = "dashboard"
                            dashboardViewModel.refresh()
                        }
                    }
                }

                when (currentScreen) {
                    "onboarding" -> {
                        OnboardingScreen(
                            viewModel = onboardingViewModel,
                            onComplete = {
                                currentScreen = "dashboard"
                                dashboardViewModel.refresh()
                                settingsViewModel.refresh()
                                learningViewModel.loadTodayWords()
                            }
                        )
                    }
                    "dashboard" -> {
                        DashboardScreen(
                            viewModel = dashboardViewModel,
                            onStartLearning = {
                                // M10 P0: Authorize TTS before loading words and entering Daily Learning
                                ttsManager?.authorizeDailyLearning()
                                learningViewModel.loadTodayWords()
                                currentScreen = "learning"
                            },
                            onStartQuiz = {
                                currentScreen = "quiz"
                            },
                            onNavigateToReview = {
                                reviewViewModel.loadReviewWords()
                                currentScreen = "review"
                            },
                            onNavigateToSettings = {
                                settingsViewModel.refresh()
                                currentScreen = "settings"
                            },
                            onNavigateToPaywall = {
                                showPaywall = true
                            },
                            onNavigateToToeic = {
                                toeicHubViewModel.refresh()
                                currentScreen = "toeic_hub"
                            },
                            onNavigateToReading = {
                                readingViewModel.returnToDashboard()
                                currentScreen = "toeic_reading"
                            },
                            onNavigateToTranslation = {
                                currentScreen = "translation"
                            },
                            onNavigateToPhotoTranslation = {
                                currentScreen = "photo_translation"
                            },
                            onNavigateToWordContext = {
                                dailyContextViewModel.loadDailyWord()
                                currentScreen = "word_context"
                            },
                            onNavigateToCelebration = {
                                studyStreakManager.recordStudyActivity()
                                currentScreen = "celebration"
                            },
                            announcementUiState = announcementUiState,
                            onNavigateToAnnouncements = {
                                announcementManager.refreshActiveWindow()
                                currentScreen = "announcements"
                            },
                            onWatchRewardedComboAd = {
                                if (!adManager.isRewardedAdReady()) {
                                    Toast.makeText(applicationContext, "廣告正在載入中，請稍後再試", Toast.LENGTH_SHORT).show()
                                    adManager.loadRewardedAd(this@MainActivity)
                                } else {
                                    adManager.showRewardedAd(
                                        activity = this@MainActivity,
                                        onRewardEarned = {
                                            val session = java.util.UUID.randomUUID().toString()
                                            val granted = quizViewModel.grantRewardedQuiz(sessionId = session)
                                            if (granted) {
                                                learningViewModel.refreshAfterComboGrant()
                                                dashboardViewModel.refresh()
                                                Toast.makeText(
                                                    applicationContext,
                                                    "已成功解鎖額外 5 個單字＋5 題測驗！",
                                                    Toast.LENGTH_SHORT
                                                ).show()
                                            }
                                        },
                                        onAdDismissed = {
                                            adManager.loadRewardedAd(this@MainActivity)
                                        },
                                        onError = { errorMsg ->
                                            Toast.makeText(applicationContext, errorMsg, Toast.LENGTH_SHORT).show()
                                        }
                                    )
                                }
                            },
                            onNavigateToLibrary = { currentScreen = "library" },
                            onNavigateToSavedWords = { currentScreen = "saved_words" },
                            onNavigateToChristmasShare = { showChristmasShareDialog = true }
                        )
                    }
                    "learning" -> {
                        DailyLearningScreen(
                            viewModel = learningViewModel,
                            hasSeenLearningGuide = settingsPreferences.hasSeenLearningGuide(),
                            onMarkLearningGuideSeen = { settingsPreferences.setHasSeenLearningGuide(true) },
                            onComplete = {
                                // M10 P0: Revoke TTS authorization when leaving Daily Learning
                                ttsManager?.revokeDailyLearning()
                                currentScreen = "dashboard"
                                dashboardViewModel.refresh()
                            },
                            onStartQuiz = {
                                ttsManager?.revokeDailyLearning()
                                currentScreen = "quiz"
                            },
                            onNavigateToReview = {
                                ttsManager?.revokeDailyLearning()
                                reviewViewModel.loadReviewWords()
                                currentScreen = "review"
                            },
                            onWatchRewardedAd = {
                                if (!adManager.isRewardedAdReady()) {
                                    Toast.makeText(applicationContext, "廣告正在載入中，請稍後再試", Toast.LENGTH_SHORT).show()
                                    adManager.loadRewardedAd(this@MainActivity)
                                    return@DailyLearningScreen
                                }
                                adManager.showRewardedAd(
                                    activity = this@MainActivity,
                                    onRewardEarned = {
                                        val session = java.util.UUID.randomUUID().toString()
                                        val grantedWords = learningViewModel.grantRewardedWords(sessionId = session)
                                        if (grantedWords) {
                                            Toast.makeText(
                                                applicationContext,
                                                "已成功解鎖額外 5 個單字＋5 題測驗！",
                                                Toast.LENGTH_SHORT
                                            ).show()
                                        }
                                    },
                                    onAdDismissed = {},
                                    onError = { errorMsg ->
                                        Toast.makeText(applicationContext, errorMsg, Toast.LENGTH_SHORT).show()
                                    }
                                )
                            }
                        )
                    }
                    "quiz" -> {
                        QuizScreen(
                            viewModel = quizViewModel,
                            onComplete = {
                                quizViewModel.revokeQuiz()
                                currentScreen = "dashboard"
                                dashboardViewModel.refresh()
                            },
                            onNavigateToReview = {
                                quizViewModel.revokeQuiz()
                                reviewViewModel.loadReviewWords()
                                currentScreen = "review"
                            },
                            onNavigateToTranslation = {
                                quizViewModel.revokeQuiz()
                                currentScreen = "translation"
                            },
                            onStartExtraWords = {
                                quizViewModel.revokeQuiz()
                                ttsManager?.authorizeDailyLearning()
                                learningViewModel.loadTodayWords()
                                currentScreen = "learning"
                            },
                            onWatchRewardedAd = {
                                if (!adManager.isRewardedAdReady()) {
                                    Toast.makeText(applicationContext, "廣告正在載入中，請稍後再試", Toast.LENGTH_SHORT).show()
                                    adManager.loadRewardedAd(this@MainActivity)
                                    return@QuizScreen
                                }
                                adManager.showRewardedAd(
                                    activity = this@MainActivity,
                                    onRewardEarned = {
                                        val session = java.util.UUID.randomUUID().toString()
                                        val grantedQuiz = quizViewModel.grantRewardedQuiz(sessionId = session)
                                        if (grantedQuiz) {
                                            learningViewModel.refreshAfterComboGrant()
                                            Toast.makeText(
                                                applicationContext,
                                                "已成功解鎖額外 5 個單字＋5 題測驗！",
                                                Toast.LENGTH_SHORT
                                            ).show()
                                        }
                                    },
                                    onAdDismissed = {},
                                    onError = { errorMsg ->
                                        Toast.makeText(applicationContext, errorMsg, Toast.LENGTH_SHORT).show()
                                    }
                                )
                            },
                            onNavigateToCelebration = {
                                studyStreakManager.recordStudyActivity()
                                currentScreen = "celebration"
                            }
                        )
                    }
                    "review" -> {
                        val readingHubState by readingViewModel.hubState.collectAsState()
                        ReviewCenterScreen(
                            viewModel = reviewViewModel,
                            onNavigateBack = {
                                reviewViewModel.revokeReview()
                                currentScreen = "dashboard"
                                dashboardViewModel.refresh()
                            },
                            onOpenPaywall = {
                                showPaywall = true
                            },
                            readingWrongCount = readingHubState.stats?.wrongQuestionIds?.size ?: 0,
                            onNavigateToReadingWrongReview = {
                                if (readingViewModel.startWrongAnswerReview()) {
                                    currentScreen = "toeic_reading"
                                }
                            }
                        )
                    }
                    "settings" -> {
                        SettingsScreen(
                            viewModel = settingsViewModel,
                            onNavigateBack = {
                                currentScreen = "dashboard"
                                dashboardViewModel.refresh()
                            },
                            onOpenPaywall = {
                                showPaywall = true
                            },
                            onRestorePurchases = {
                                lifecycleScope.launch {
                                    val result = billing.restorePurchases()
                                    when (result) {
                                        is com.andy.englishcoach.billing.BillingResult.Success -> {
                                            dashboardViewModel.refresh()
                                            settingsViewModel.refresh()
                                            reviewViewModel.loadReviewWords()
                                            toeicHubViewModel.refresh()
                                            toeicPracticeViewModel.refreshEntitlementState()
                                            Toast.makeText(applicationContext, "已恢復您的會員資格", Toast.LENGTH_SHORT).show()
                                        }
                                        is com.andy.englishcoach.billing.BillingResult.Pending -> {
                                            Toast.makeText(applicationContext, result.message, Toast.LENGTH_SHORT).show()
                                        }
                                        is com.andy.englishcoach.billing.BillingResult.Cancelled -> {
                                            Toast.makeText(applicationContext, result.message, Toast.LENGTH_SHORT).show()
                                        }
                                        is com.andy.englishcoach.billing.BillingResult.Error -> {
                                            Toast.makeText(applicationContext, result.message, Toast.LENGTH_SHORT).show()
                                        }
                                    }
                                }
                            }
                        )
                    }
                    "toeic_hub" -> {
                        ToeicListeningHubScreen(
                            viewModel = toeicHubViewModel,
                            onNavigateBack = {
                                currentScreen = "dashboard"
                                dashboardViewModel.refresh()
                            },
                            onStartPractice = { part ->
                                toeicPracticeViewModel.loadPart(part, 0)
                                currentScreen = "toeic_practice"
                            },
                            onStartPracticeAt = { part, index ->
                                toeicPracticeViewModel.loadPart(part, index)
                                currentScreen = "toeic_practice"
                            },
                            onOpenPaywall = {
                                showPaywall = true
                            }
                        )
                    }
                    "toeic_practice" -> {
                        ToeicPracticeScreen(
                            viewModel = toeicPracticeViewModel,
                            onNavigateBack = {
                                toeicPracticeViewModel.revokeToeic()
                                toeicPracticeViewModel.stopAudio()
                                toeicHubViewModel.refresh()
                                currentScreen = "toeic_hub"
                            },
                            onOpenPaywall = {
                                showPaywall = true
                            }
                        )
                    }
                    "translation" -> {
                        VoiceTranslationScreen(
                            viewModel = voiceTranslationViewModel,
                            onNavigateBack = {
                                currentScreen = "dashboard"
                                dashboardViewModel.refresh()
                            },
                            onOpenPaywall = {
                                showPaywall = true
                            },
                            onWatchRewardedAd = {
                                if (voiceTranslationViewModel.isAdLoading.value) return@VoiceTranslationScreen
                                if (!adManager.isRewardedAdReady()) {
                                    Toast.makeText(applicationContext, "廣告正在載入中，請稍後再試", Toast.LENGTH_SHORT).show()
                                    voiceTranslationViewModel.setAdLoading(true)
                                    adManager.loadRewardedAd(this@MainActivity)
                                    lifecycleScope.launch {
                                        kotlinx.coroutines.delay(2000)
                                        voiceTranslationViewModel.setAdLoading(false)
                                    }
                                    return@VoiceTranslationScreen
                                }
                                voiceTranslationViewModel.setAdLoading(true)
                                var rewardGranted = false
                                adManager.showRewardedAd(
                                    activity = this@MainActivity,
                                    onRewardEarned = {
                                        if (!rewardGranted) {
                                            rewardGranted = true
                                            val session = java.util.UUID.randomUUID().toString()
                                            val granted = voiceTranslationUsageManager.grantRewardedTranslations(sessionId = session)
                                            if (granted) {
                                                voiceTranslationViewModel.showRewardedSuccessPrompt()
                                                Toast.makeText(
                                                    applicationContext,
                                                    "🎉 已解鎖額外 10 句翻譯！",
                                                    Toast.LENGTH_SHORT
                                                ).show()
                                            }
                                        }
                                    },
                                    onAdDismissed = {
                                        voiceTranslationViewModel.setAdLoading(false)
                                        adManager.loadRewardedAd(this@MainActivity)
                                    },
                                    onError = { errorMsg ->
                                        voiceTranslationViewModel.setAdLoading(false)
                                        Toast.makeText(applicationContext, errorMsg, Toast.LENGTH_SHORT).show()
                                    }
                                )
                            },
                            onNavigateToCelebration = {
                                studyStreakManager.recordStudyActivity()
                                currentScreen = "celebration"
                            }
                        )
                    }
                    "photo_translation" -> {
                        PhotoTranslationScreen(
                            viewModel = photoTranslationViewModel,
                            onNavigateBack = {
                                photoTranslationViewModel.onScreenDisposed()
                                currentScreen = "dashboard"
                                dashboardViewModel.refresh()
                            },
                            isPremium = currentEntitlement.isPremium,
                            onSaveWord = { wordText ->
                                savedWordsStore.saveWord(
                                    com.andy.englishcoach.data.preference.SavedWordItem(
                                        word = wordText,
                                        sourceSentence = photoTranslationViewModel.uiState.value.fullOriginalText
                                    )
                                )
                                Toast.makeText(applicationContext, "已將「$wordText」加入個人單字收藏", Toast.LENGTH_SHORT).show()
                            },
                            onWatchRewardedAd = { onGranted ->
                                if (!adManager.isRewardedAdReady()) {
                                    Toast.makeText(applicationContext, "廣告正在載入中，請稍後再試", Toast.LENGTH_SHORT).show()
                                    adManager.loadRewardedAd(this@MainActivity)
                                } else {
                                    adManager.showRewardedAd(
                                        activity = this@MainActivity,
                                        onRewardEarned = { onGranted() },
                                        onAdDismissed = { adManager.loadRewardedAd(this@MainActivity) },
                                        onError = { msg -> Toast.makeText(applicationContext, msg, Toast.LENGTH_SHORT).show() }
                                    )
                                }
                            },
                            onOpenPaywall = { showPaywall = true }
                        )
                    }
                    "word_context" -> {
                        val dailyWord by dailyContextViewModel.dailyWord.collectAsState()
                        val wordContextState by dailyContextViewModel.uiState.collectAsState()
                        val currentlySpeaking by dailyContextViewModel.currentlySpeakingText.collectAsState()
                        val showPrivacyDialog by dailyContextViewModel.showPrivacyConsentDialog.collectAsState()
                        val isLoadingDaily by dailyContextViewModel.isLoading.collectAsState()
                        val micPermissionLauncher = androidx.activity.compose.rememberLauncherForActivityResult(
                            contract = androidx.activity.result.contract.ActivityResultContracts.RequestPermission()
                        ) { granted ->
                            dailyContextViewModel.onMicPermissionResult(granted)
                        }
                        val hasMicPermission: () -> Boolean = {
                            androidx.core.content.ContextCompat.checkSelfPermission(
                                applicationContext,
                                android.Manifest.permission.RECORD_AUDIO
                            ) == android.content.pm.PackageManager.PERMISSION_GRANTED
                        }

                        androidx.compose.runtime.DisposableEffect(Unit) {
                            onDispose { dailyContextViewModel.onScreenDisposed() }
                        }

                        val activeWord = dailyWord
                        if (activeWord != null) {
                            WordContextPracticeScreen(
                                word = activeWord,
                                state = wordContextState,
                                currentlySpeakingText = currentlySpeaking,
                                onDone = {
                                    dailyContextViewModel.onScreenDisposed()
                                    currentScreen = "dashboard"
                                    dashboardViewModel.refresh()
                                },
                                onSpeakWord = { dailyContextViewModel.speakWord() },
                                onToggleDirection = { dailyContextViewModel.toggleDirection() },
                                onListenExample = { dailyContextViewModel.toggleSpeakExample() },
                                onStartSpeakingPractice = {
                                    dailyContextViewModel.handleSpeakingPracticeTap(
                                        hasMicPermission = hasMicPermission(),
                                        onRequestMicPermission = {
                                            micPermissionLauncher.launch(android.Manifest.permission.RECORD_AUDIO)
                                        }
                                    )
                                },
                                onTranslateSentence = { dailyContextViewModel.translateSentence() },
                                onToggleReviewWord = {
                                    dailyContextViewModel.onScreenDisposed()
                                    reviewViewModel.loadReviewWords()
                                    currentScreen = "review"
                                },
                                onNavigateToReview = null,
                                onClearSpeakingError = { dailyContextViewModel.clearSpeakingError() },
                                onCancelTranslation = { dailyContextViewModel.cancelTranslation() }
                            )
                        } else {
                            androidx.compose.foundation.layout.Box(
                                modifier = androidx.compose.ui.Modifier.fillMaxSize(),
                                contentAlignment = androidx.compose.ui.Alignment.Center
                            ) {
                                if (isLoadingDaily) {
                                    androidx.compose.material3.CircularProgressIndicator()
                                } else {
                                    androidx.compose.material3.Text("目前尚無可用的每日情境例句資料")
                                }
                            }
                        }

                        if (showPrivacyDialog) {
                            TranslationPrivacyConsentDialog(
                                onAccept = {
                                    dailyContextViewModel.onPrivacyConsentGranted(
                                        hasMicPermission = hasMicPermission(),
                                        onRequestMicPermission = {
                                            micPermissionLauncher.launch(android.Manifest.permission.RECORD_AUDIO)
                                        }
                                    )
                                },
                                onDecline = {
                                    dailyContextViewModel.onPrivacyConsentDeclined()
                                }
                            )
                        }
                    }
                    "toeic_reading" -> {
                        ToeicReadingFlowScreen(
                            viewModel = readingViewModel,
                            onNavigateBackToMain = {
                                readingViewModel.returnToDashboard()
                                currentScreen = "dashboard"
                                dashboardViewModel.refresh()
                            },
                            isPremium = currentEntitlement.isPremium,
                            isChristmasSeason = christmasThemeManager.isChristmasSeason,
                            isReadingUnlockedPermanently = christmasThemeManager.isReadingUnlockedPermanently(),
                            onOpenPaywall = { showPaywall = true },
                            onOpenChristmasShare = { showChristmasShareDialog = true }
                        )
                    }
                    "celebration" -> {
                        LessonCelebrationScreen(
                            onNavigateToTranslation = {
                                currentScreen = "translation"
                            },
                            onNavigateToReview = {
                                reviewViewModel.loadReviewWords()
                                currentScreen = "review"
                            },
                            onDismiss = {
                                currentScreen = "dashboard"
                                dashboardViewModel.refresh()
                            },
                            canClaimRewardedCombo = quizUiState.canClaimRewardedCombo,
                            hasClaimedRewardedCombo = quizUiState.hasClaimedRewardedCombo,
                            onWatchRewardedAd = {
                                if (!adManager.isRewardedAdReady()) {
                                    Toast.makeText(applicationContext, "廣告正在載入中，請稍後再試", Toast.LENGTH_SHORT).show()
                                    adManager.loadRewardedAd(this@MainActivity)
                                    return@LessonCelebrationScreen
                                }
                                adManager.showRewardedAd(
                                    activity = this@MainActivity,
                                    onRewardEarned = {
                                        val session = java.util.UUID.randomUUID().toString()
                                        val grantedQuiz = quizViewModel.grantRewardedQuiz(sessionId = session)
                                        if (grantedQuiz) {
                                            learningViewModel.refreshAfterComboGrant()
                                            Toast.makeText(
                                                applicationContext,
                                                "已成功解鎖額外 5 個單字＋5 題測驗！",
                                                Toast.LENGTH_SHORT
                                            ).show()
                                        }
                                    },
                                    onAdDismissed = {
                                        adManager.loadRewardedAd(this@MainActivity)
                                    },
                                    onError = { errorMsg ->
                                        Toast.makeText(applicationContext, errorMsg, Toast.LENGTH_SHORT).show()
                                    }
                                )
                            },
                            onStartExtraWords = {
                                learningViewModel.loadTodayWords()
                                currentScreen = "learning"
                            }
                        )
                    }
                    "christmas_unlock_success" -> {
                        ChristmasGiftUnlockSuccessScreen(
                            onContinuePractice = {
                                currentScreen = "dashboard"
                                dashboardViewModel.refresh()
                            },
                            onDismiss = {
                                currentScreen = "dashboard"
                                dashboardViewModel.refresh()
                            }
                        )
                    }
                    "library" -> {
                        com.andy.englishcoach.ui.library.LibraryScreen(
                            database = database,
                            isPremium = billing.isPremium,
                            ttsManager = ttsManager,
                            onBack = {
                                currentScreen = "dashboard"
                                dashboardViewModel.refresh()
                            },
                            onOpenPaywall = { showPaywall = true },
                            onSaveWord = { entity ->
                                savedWordsStore.saveWord(
                                    com.andy.englishcoach.data.preference.SavedWordItem(
                                        word = entity.word,
                                        phonetic = entity.phonetic,
                                        translation = entity.translation,
                                        example = entity.example,
                                        exampleTranslation = entity.exampleTranslation,
                                        isToeicWord = true
                                    )
                                )
                                Toast.makeText(applicationContext, "已加入個人單字收藏", Toast.LENGTH_SHORT).show()
                            }
                        )
                    }
                    "saved_words" -> {
                        com.andy.englishcoach.ui.savedwords.PersonalSavedWordsScreen(
                            store = savedWordsStore,
                            ttsManager = ttsManager,
                            onBack = {
                                currentScreen = "dashboard"
                                dashboardViewModel.refresh()
                            }
                        )
                    }
                    "announcements" -> {
                        AnnouncementCenterScreen(
                            uiState = announcementUiState,
                            onNavigateBack = {
                                announcementManager.refreshActiveWindow()
                                currentScreen = "dashboard"
                                dashboardViewModel.refresh()
                            },
                            onSelectAnnouncement = { announcement ->
                                selectedAnnouncement = announcement
                                currentScreen = "announcement_detail"
                            },
                            onMarkAllAsRead = {
                                announcementManager.markAllAsRead()
                            }
                        )
                    }
                    "announcement_detail" -> {
                        val activeDetail = selectedAnnouncement
                        if (activeDetail != null) {
                            AnnouncementDetailScreen(
                                announcement = activeDetail,
                                onNavigateBack = {
                                    selectedAnnouncement = null
                                    announcementManager.refreshActiveWindow()
                                    currentScreen = "announcements"
                                },
                                onMarkAsRead = { id ->
                                    announcementManager.markAsRead(id)
                                },
                                onNavigateCta = { destination ->
                                    selectedAnnouncement = null
                                    val route = AnnouncementCtaRouter.routeFor(destination)
                                    when (destination) {
                                        AnnouncementCtaDestination.TOEIC_LISTENING -> {
                                            toeicHubViewModel.refresh()
                                        }
                                        AnnouncementCtaDestination.TOEIC_READING -> {
                                            readingViewModel.returnToDashboard()
                                        }
                                        AnnouncementCtaDestination.DAILY_VOCABULARY -> {
                                            learningViewModel.loadTodayWords()
                                        }
                                        AnnouncementCtaDestination.SMART_REVIEW -> {
                                            reviewViewModel.loadReviewWords()
                                        }
                                        AnnouncementCtaDestination.PHOTO_TRANSLATION -> {
                                            // Ready to enter Photo Translation directly
                                        }
                                    }
                                    currentScreen = route
                                }
                            )
                        } else {
                            currentScreen = "announcements"
                        }
                    }
                }

                if (showChristmasShareDialog) {
                    com.andy.englishcoach.christmas.ChristmasShareUnlockDialog(
                        onDismiss = { showChristmasShareDialog = false },
                        onUnlockSuccess = {
                            showChristmasShareDialog = false
                            christmasThemeManager.unlockReadingViaShare()
                            dashboardViewModel.refresh()
                            currentScreen = "christmas_unlock_success"
                        },
                        onOpenPaywall = {
                            showChristmasShareDialog = false
                            showPaywall = true
                        }
                    )
                }

                if (showPaywall) {
                    PaywallBottomSheet(
                        currentEntitlement = currentEntitlement,
                        catalog = catalogState,
                        statusMessage = paywallStatusMessage,
                        onDismissRequest = {
                            showPaywall = false
                            paywallStatusMessage = null
                        },
                        onRetryLoadProducts = {
                            paywallStatusMessage = null
                            lifecycleScope.launch {
                                if (billing.connectionState.value is com.andy.englishcoach.billing.BillingConnectionState.Connected) {
                                    billing.refreshProductCatalog()
                                } else {
                                    billing.startConnection()
                                }
                            }
                        },
                        onPurchaseProduct = { product ->
                            lifecycleScope.launch {
                                val result = billing.purchase(this@MainActivity, product)
                                when (result) {
                                    is com.andy.englishcoach.billing.BillingResult.Success -> {
                                        showPaywall = false
                                        paywallStatusMessage = null
                                        dashboardViewModel.refresh()
                                        settingsViewModel.refresh()
                                        reviewViewModel.loadReviewWords()
                                        toeicHubViewModel.refresh()
                                        toeicPracticeViewModel.refreshEntitlementState()
                                    }
                                    is com.andy.englishcoach.billing.BillingResult.Pending -> {
                                        paywallStatusMessage = result.message
                                    }
                                    is com.andy.englishcoach.billing.BillingResult.Cancelled -> {
                                        paywallStatusMessage = result.message
                                    }
                                    is com.andy.englishcoach.billing.BillingResult.Error -> {
                                        paywallStatusMessage = result.message
                                    }
                                }
                            }
                        },
                        onRestorePurchases = {
                            lifecycleScope.launch {
                                val result = billing.restorePurchases()
                                when (result) {
                                    is com.andy.englishcoach.billing.BillingResult.Success -> {
                                        showPaywall = false
                                        paywallStatusMessage = null
                                        dashboardViewModel.refresh()
                                        settingsViewModel.refresh()
                                        reviewViewModel.loadReviewWords()
                                        toeicHubViewModel.refresh()
                                        toeicPracticeViewModel.refreshEntitlementState()
                                    }
                                    is com.andy.englishcoach.billing.BillingResult.Pending -> {
                                        paywallStatusMessage = result.message
                                    }
                                    is com.andy.englishcoach.billing.BillingResult.Cancelled -> {
                                        paywallStatusMessage = result.message
                                    }
                                    is com.andy.englishcoach.billing.BillingResult.Error -> {
                                        paywallStatusMessage = result.message
                                    }
                                }
                            }
                        }
                    )
                }
            }
        }
    }

    override fun onStop() {
        super.onStop()
        toeicAudioPlayer?.stop()
        ttsManager?.stop()
        learningSpeechService?.cancelListening()
        voiceSpeechService?.cancelListening()
    }

    override fun onDestroy() {
        super.onDestroy()
        photoTempFileManager?.clearAllTempFiles()
        photoTempFileManager = null
        photoOcrService?.close()
        photoOcrService = null
        sharedTranslationService?.close()
        sharedTranslationService = null
        learningSpeechService?.destroy()
        learningSpeechService = null
        voiceSpeechService?.destroy()
        voiceSpeechService = null
        toeicAudioPlayer?.release()
        toeicAudioPlayer = null
        ttsManager?.shutdown()
        ttsManager = null
        billingRepository?.currentActivity = null
        billingRepository?.destroy()
        billingRepository = null
    }
}