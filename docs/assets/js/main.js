(function () {
  "use strict";

  var PAGE_META = {
    home: {
      "zh-Hant": {
        title: "EnglishCoach 多益 TOEIC 單字學習｜3600 字智慧複習・英文翻譯 App",
        desc: "EnglishCoach 是一款專為多益考生打造的免費英文學習 App，內建 TOEIC 3600 單字與 SM-2 智慧複習、聽力 Part 1–4、閱讀 Part 5–7 零廣告練習、口說雙向語音翻譯與拍照 OCR 翻譯，立即下載 iOS / Android 版！"
      },
      en: {
        title: "EnglishCoach — TOEIC Vocabulary, Listening & Reading App | Official Website",
        desc: "Official website of EnglishCoach. Master TOEIC with 3,600 core words + SM-2 spaced repetition, free ad-free TOEIC Reading Part 5–7, Listening Part 1–4, and two-way voice translation."
      }
    },
    download: {
      "zh-Hant": {
        title: "下載 EnglishCoach（iOS / Android）｜多益單字、聽力與閱讀免費英文學習 App",
        desc: "免費下載 EnglishCoach iPhone 與 Android 官方版！支援自動裝置偵測，立即前往 App Store 或 Google Play 開始 TOEIC 3600 單字、Part 5 文法閱讀、聽力與語音翻譯練習。"
      },
      en: {
        title: "Download EnglishCoach (iOS & Android) — Free TOEIC Study App",
        desc: "Download EnglishCoach for iOS and Android. Build your TOEIC score with 3,600 core words + SM-2 spaced repetition, free ad-free TOEIC Reading Part 5–7, Listening Part 1–4, and two-way voice translation."
      }
    },
    "watch-ads": {
      "zh-Hant": {
        title: "App 內獎勵廣告與免費學習機制說明｜EnglishCoach 官方網站",
        desc: "了解 EnglishCoach App 內的溫和廣告設計：TOEIC 閱讀 Part 5–7 全程零廣告，每日免費額度用盡後可於 App 內自願觀看獎勵廣告解鎖額外練習次數，本網頁不顯示干擾式網頁廣告。"
      },
      en: {
        title: "In-App Rewarded Ads & Free Study Quotas — EnglishCoach Official Website",
        desc: "Learn how EnglishCoach's gentle in-app ad model works: zero ads during TOEIC Reading Part 5–7, daily free quotas, optional in-app rewarded ads for extra quota, and PRO ad-free upgrade."
      }
    }
  };

  var TRANSLATIONS = {
    "zh-Hant": {
      skipToContent: "跳至主要內容",
      navHome: "首頁",
      navDownload: "立即下載",
      navDownloadMenu: "下載 App",
      navWatchAds: "觀看廣告說明",
      navSupport: "支援",
      heroBadge: "iOS & Android 雙平台上線｜TOEIC 多益學習",
      heroTitle: "準備 TOEIC 多益，<br>從單字、聽力到閱讀全面提升",
      heroSubtitle: "3,600 個 TOEIC 核心單字，搭配 SM-2 智慧複習、聽力與閱讀訓練，建立有系統的多益學習節奏。",
      iosLabel: "前往下載",
      androidLabel: "立即取得",
      heroHighlight: "TOEIC 閱讀 Part 5–7 免費練習，學習過程零廣告。",
      heroDownloadBtn: "前往官方下載頁",
      heroWatchAdsBtn: "了解 Watch Ads 免費機制",
      mascotCaption: "EnglishCoach 官方紫色貓頭鷹",
      featuresTitle: "專為 TOEIC 多益打造的四大核心功能",
      featuresSubtitle: "結合科學間隔重複與多益題型訓練，讓每天的英文學習都有明確進度",
      feat1Title: "3,600 TOEIC 核心單字＋SM-2 智慧複習",
      feat1Desc: "收錄 550+ 基礎、750+ 進階與 860+ 金證分級字庫，搭配 SM-2 記憶曲線演算法自動排程複習。",
      feat2Title: "TOEIC 閱讀 Part 5–7",
      feat2Desc: "涵蓋句子填空、段落填空與文章閱讀理解。TOEIC 閱讀免費練習，學習過程零廣告。",
      feat3Title: "TOEIC 聽力 Part 1–4",
      feat3Desc: "完整收錄照片描述、應答問題、簡短對話與簡短獨白四大題型，支援逐句對照反覆精聽。",
      feat4Title: "雙向語音即時翻譯",
      feat4Desc: "支援英文與繁體中文雙向語音辨識及即時翻譯，隨時查詢例句與商務英文表達。",
      screenshotsTitle: "實際 App 學習畫面一覽",
      screenshotsSubtitle: "真實介面截圖：從每日單字進度、多益聽力訓練到雙向語音翻譯",
      screen1Cap: "3,600 TOEIC 單字分級與每日練習儀表板",
      screen2Cap: "TOEIC 聽力 Part 1–4 專屬學習庫",
      screen3Cap: "英文 ⇄ 繁體中文雙向語音即時翻譯",
      ctaTitle: "立即下載，建立你的 TOEIC 多益學習節奏",
      ctaDesc: "支援 iOS 與 Android 裝置，開始練習 3,600 個核心單字與多益聽讀訓練。",
      faqTitle: "常見問題",
      faq1Q: "TOEIC 閱讀與其他功能是否免費？會有廣告嗎？",
      faq1A: "TOEIC 閱讀 Part 5–7 免費練習，學習過程零廣告。每日單字學習、TOEIC 聽力 Part 1–4 與雙向語音翻譯亦提供每日免費額度，您也可自願觀看獎勵廣告解鎖額外額度，或依需求升級 PRO。",
      faq2Q: "3,600 個 TOEIC 單字如何搭配 SM-2 智慧複習？",
      faq2A: "單字庫依多益目標分數分為 550+ 基礎、750+ 進階與 860+ 金證三個等級；測驗錯題與待加強單字會自動進入 SM-2 智慧複習中心，依記憶曲線安排最佳複習時機。",
      faq3Q: "支援哪些裝置平台？",
      faq3A: "EnglishCoach 同時提供 iOS（App Store）與 Android（Google Play）官方版本，學習記錄儲存於本機裝置中。",
      pricingTitle: "免費開始，需要時再升級",
      pricingSubtitle: "先用免費額度練習，想要無限練習與無廣告體驗時，再升級 EnglishCoach PRO（App Store 顯示為 Premium）",
      priceFreeTitle: "免費使用",
      priceFreeDesc: "TOEIC 閱讀 Part 5–7 免費練習，學習過程零廣告。每日單字、聽力與語音翻譯提供每日免費額度，可自願觀看獎勵廣告獲得額外額度，或升級 PRO。",
      priceMonthTitle: "PRO 月訂閱",
      priceMonthAmount: "NT$99／月",
      priceMonthDesc: "按月訂閱，可隨時取消。",
      priceYearTitle: "PRO 年訂閱",
      priceYearAmount: "NT$490／年",
      priceYearDesc: "按年訂閱，可隨時取消。",
      pricingNoteIos: "iPhone 訂閱透過 Apple ID 收費，可隨時在 iPhone「設定」> 你的名字 >「訂閱項目」取消。",
      pricingNoteAndroid: "Google Play 訂閱請在 Play 商店 >「付款和訂閱」管理。",
      faq4Q: "PRO 多少錢？",
      faq4A: "PRO 月訂閱為 NT$99／月，年訂閱為 NT$490／年，皆於 App 內以 App 內購買方式訂閱。",
      faq5Q: "怎麼取消訂閱？",
      faq5A: "iPhone 訂閱透過 Apple ID 收費，請前往 iPhone「設定」> 你的名字 >「訂閱項目」，選擇 EnglishCoach 後取消訂閱。",
      faq6Q: "換手機後怎麼恢復？",
      faq6A: "請使用原本購買時的 Apple ID，在新手機安裝 EnglishCoach 後，於 App 內「設定」或 EnglishCoach PRO 方案頁點選「恢復購買 (Restore Purchases)」。",
      supportTitle: "支援與隱私保護",
      supportSubtitle: "零個人資料收集設計，學習紀錄保留於您的裝置本機",
      supportCardTitle: "聯絡支援團隊",
      supportCardDesc: "如果您在使用 EnglishCoach 時遇到任何問題、功能建議或帳單疑問，歡迎隨時透過電子郵件與我們聯絡。",
      privacyCardTitle: "隱私權與使用條款",
      privacyCardDesc: "EnglishCoach 採「零個人資料收集」設計，不要求建立帳號，亦不收集個人識別資訊。",
      linkPrivacy: "隱私權政策 (Privacy Policy)",
      linkTerms: "使用條款 (Terms of Service)",
      linkAppAds: "app-ads.txt 驗證檔案",
      footerCopy: "© 2026 EnglishCoach. All rights reserved.",
      hintIos: "偵測到 iOS 裝置，推薦使用 App Store 下載。",
      hintAndroid: "偵測到 Android 裝置，推薦使用 Google Play 下載。",
      hintDesktop: "支援 iPhone、iPad 與 Android 手機下載。",
      // Watch Ads page
      adsHeroBadge: "Watch Ads｜溫和廣告與免費學習機制",
      adsHeroTitle: "專注學習零干擾，<br>自願觀看廣告解鎖更多額度",
      adsHeroSubtitle: "EnglishCoach 堅持不打斷您的學習節奏。TOEIC 閱讀 Part 5–7 全程零廣告；當每日免費額度用完時，您可自由選擇觀看獎勵廣告繼續練習，或升級 PRO 享受完整無廣告體驗。",
      adsPrinciplesTitle: "EnglishCoach 廣告與免費使用原則",
      adsPrinciplesSubtitle: "透明、克制、以學習體驗為優先的設計理念",
      adsCard1Badge: "零廣告承諾",
      adsCard1Title: "TOEIC 閱讀 Part 5–7 學習過程零廣告",
      adsCard1Desc: "在閱讀文章與作答期間不插入干擾式廣告，讓您能專心訓練長篇閱讀理解與解題速度。",
      adsCard2Badge: "自願獎勵機制",
      adsCard2Title: "觀看獎勵廣告，免費延長每日額度",
      adsCard2Desc: "每日單字、聽力 Part 1–4 與雙向語音翻譯皆提供每日免費額度；額度用盡後，可在 App 內自願點擊觀看獎勵廣告獲得額外練習次數。",
      adsCard3Badge: "PRO 無廣告方案",
      adsCard3Title: "升級 PRO 解鎖完整題庫與純淨體驗",
      adsCard3Desc: "若您希望無限次練習所有進階題庫並完全移除獎勵廣告提示，可於 App 內隨時升級 EnglishCoach PRO。",
      adsHowTitle: "如何在 App 內使用 Watch Ads 獎勵額度？",
      adsHowSubtitle: "三步驟即可免費解鎖額外學習次數，無須註冊帳號",
      adsStep1Title: "下載並開啟 EnglishCoach App",
      adsStep1Desc: "前往 App Store 或 Google Play 安裝官方最新版本，立即開始每日免費學習。",
      adsStep2Title: "當每日免費額度用盡時選擇「觀看廣告」",
      adsStep2Desc: "系統僅在您主動點擊獎勵廣告按鈕時播放廣告，絕不強制彈出打斷作答。",
      adsStep3Title: "看完立即獲得額外練習額度",
      adsStep3Desc: "獎勵廣告播放完成後，額外練習額度將即時入帳於本機裝置，馬上繼續準備多益。",
      adsTransparencyTitle: "廣告透明度與 app-ads.txt 驗證",
      adsTransparencyDesc: "EnglishCoach 遵守 Google AdMob 與 IAB app-ads.txt 規範，維護乾淨、可驗證的廣告生態。您可直接檢視本站官方驗證檔案：",
      adsCtaTitle: "立即下載 App，體驗零干擾多益學習",
      adsCtaDesc: "iOS 與 Android 雙平台免費下載，立即開始 TOEIC 閱讀零廣告練習。"
    },
    en: {
      skipToContent: "Skip to main content",
      navHome: "Home",
      navDownload: "Download",
      navDownloadMenu: "Download",
      navWatchAds: "Watch Ads",
      navSupport: "Support",
      heroBadge: "iOS & Android｜TOEIC Study App",
      heroTitle: "Master TOEIC:<br>Vocabulary, Listening & Reading",
      heroSubtitle: "3,600 core TOEIC words paired with SM-2 spaced repetition, listening Part 1–4, and reading Part 5–7 to build a structured study routine.",
      iosLabel: "Download on the",
      androidLabel: "GET IT ON",
      heroHighlight: "Free TOEIC Reading Part 5–7 practice with zero ads while studying.",
      heroDownloadBtn: "Go to Download Page",
      heroWatchAdsBtn: "How Watch Ads Works",
      mascotCaption: "Official EnglishCoach Purple Owl",
      featuresTitle: "Four Core Modules Built for TOEIC",
      featuresSubtitle: "Combine spaced repetition with official TOEIC question formats for measurable daily progress",
      feat1Title: "3,600 TOEIC Words + SM-2 Review",
      feat1Desc: "Organized into 550+, 750+, and 860+ score tiers with SM-2 spaced repetition scheduling for long-term retention.",
      feat2Title: "TOEIC Reading Part 5–7",
      feat2Desc: "Practice incomplete sentences, text completion, and reading comprehension—free and ad-free during study.",
      feat3Title: "TOEIC Listening Part 1–4",
      feat3Desc: "Covers Photographs, Question-Response, Conversations, and Talks with line-by-line transcript support.",
      feat4Title: "Two-Way Voice Translation",
      feat4Desc: "Real-time English and Traditional Chinese speech recognition and translation for practical business expressions.",
      screenshotsTitle: "Inside the EnglishCoach App",
      screenshotsSubtitle: "Real app screenshots: daily TOEIC dashboard, listening library, and two-way voice translation",
      screen1Cap: "3,600 TOEIC Words & Daily Progress Dashboard",
      screen2Cap: "TOEIC Listening Part 1–4 Library",
      screen3Cap: "English ⇄ Traditional Chinese Voice Translation",
      ctaTitle: "Download Now and Build Your TOEIC Routine",
      ctaDesc: "Available on iOS and Android—start practicing 3,600 core words, listening, and reading today.",
      faqTitle: "Frequently Asked Questions",
      faq1Q: "Is TOEIC Reading free and ad-free? What about other features?",
      faq1A: "TOEIC Reading Part 5–7 is free to practice with zero ads during study. Daily vocabulary, TOEIC Listening Part 1–4, and two-way voice translation include free daily quotas, with optional rewarded ads for extra quota or PRO upgrades for full access.",
      faq2Q: "How does SM-2 spaced repetition work with the 3,600 TOEIC words?",
      faq2A: "Words are grouped into 550+, 750+, and 860+ score levels. Missed quiz items are automatically queued in the SM-2 review center at optimal intervals.",
      faq3Q: "Which platforms are supported?",
      faq3A: "EnglishCoach is officially available on iOS (App Store) and Android (Google Play), with study progress stored locally on your device.",
      pricingTitle: "Start Free, Upgrade When You Need To",
      pricingSubtitle: "Practice with the free daily allowance first, and upgrade to EnglishCoach PRO (shown as Premium on the App Store) for unlimited practice and an ad-free experience",
      priceFreeTitle: "Free",
      priceFreeDesc: "TOEIC Reading Part 5–7 is free with zero ads while studying. Daily vocabulary, listening, and voice translation include a daily free allowance; earn extra allowance with optional rewarded ads, or upgrade to PRO.",
      priceMonthTitle: "PRO Monthly",
      priceMonthAmount: "NT$99 / month",
      priceMonthDesc: "Billed monthly. Cancel any time.",
      priceYearTitle: "PRO Yearly",
      priceYearAmount: "NT$490 / year",
      priceYearDesc: "Billed yearly. Cancel any time.",
      pricingNoteIos: "iPhone subscriptions are charged to your Apple ID and can be cancelled any time in iPhone Settings > your name > Subscriptions.",
      pricingNoteAndroid: "Manage Google Play subscriptions in Play Store > Payments & subscriptions.",
      faq4Q: "How much does PRO cost?",
      faq4A: "PRO costs NT$99 per month or NT$490 per year, as an in-app purchase.",
      faq5Q: "How do I cancel my subscription?",
      faq5A: "iPhone subscriptions are charged to your Apple ID. Go to iPhone Settings > your name > Subscriptions, choose EnglishCoach, and cancel the subscription.",
      faq6Q: "How do I restore my purchase on a new phone?",
      faq6A: "Sign in with the same Apple ID you used to buy, install EnglishCoach on the new phone, then tap \"恢復購買 (Restore Purchases)\" in the app's Settings or on the EnglishCoach PRO plan page.",
      supportTitle: "Support & Privacy",
      supportSubtitle: "Zero personal data collection — your study progress stays on your device",
      supportCardTitle: "Contact Support",
      supportCardDesc: "Have questions, feedback, or need help with EnglishCoach? Reach out to our support team by email anytime.",
      privacyCardTitle: "Privacy & Terms",
      privacyCardDesc: "EnglishCoach is designed with zero personal data collection. No account registration is required.",
      linkPrivacy: "Privacy Policy",
      linkTerms: "Terms of Service",
      linkAppAds: "app-ads.txt Verification",
      footerCopy: "© 2026 EnglishCoach. All rights reserved.",
      hintIos: "iOS device detected — App Store is highlighted for you.",
      hintAndroid: "Android device detected — Google Play is highlighted for you.",
      hintDesktop: "Available for iPhone, iPad, and Android devices.",
      // Watch Ads page
      adsHeroBadge: "Watch Ads｜Gentle Ads & Free Study Quotas",
      adsHeroTitle: "Distraction-Free Study,<br>Opt-In Rewarded Ads for Extra Quota",
      adsHeroSubtitle: "EnglishCoach never interrupts your focus. TOEIC Reading Part 5–7 is 100% ad-free while studying. When your daily free quota runs out, you can choose to watch a rewarded ad in-app or upgrade to PRO.",
      adsPrinciplesTitle: "Our Gentle Monetization Principles",
      adsPrinciplesSubtitle: "Transparent, respectful, and designed around uninterrupted learning",
      adsCard1Badge: "Zero-Ad Promise",
      adsCard1Title: "Zero Ads During TOEIC Reading Part 5–7",
      adsCard1Desc: "No intrusive interstitials while reading passages or answering questions, so you can build real test stamina.",
      adsCard2Badge: "Opt-In Rewards",
      adsCard2Title: "Watch Rewarded Ads for Extra Daily Quota",
      adsCard2Desc: "Vocabulary, Listening Part 1–4, and Voice Translation all include daily free quotas. Tap Watch Ad in-app only when you want extra practice.",
      adsCard3Badge: "PRO Ad-Free",
      adsCard3Title: "Upgrade to PRO for Unlimited Access",
      adsCard3Desc: "Unlock all advanced TOEIC banks and remove rewarded ad prompts anytime inside the app.",
      adsHowTitle: "How Watch Ads Works Inside the App",
      adsHowSubtitle: "Three simple steps to earn extra daily practice — no account needed",
      adsStep1Title: "Install & Open EnglishCoach",
      adsStep1Desc: "Download the official app from the App Store or Google Play and start with your daily free quota.",
      adsStep2Title: "Choose 'Watch Ad' When Quota Runs Out",
      adsStep2Desc: "Rewarded ads only play when you explicitly tap the button — never forced mid-question.",
      adsStep3Title: "Get Instant Extra Practice Quota",
      adsStep3Desc: "Once the rewarded ad finishes, your bonus quota is credited locally on your device right away.",
      adsTransparencyTitle: "Ad Transparency & app-ads.txt",
      adsTransparencyDesc: "EnglishCoach complies with Google AdMob and IAB app-ads.txt standards for authorized ad inventory. View our official verification file:",
      adsCtaTitle: "Download EnglishCoach & Start Practicing",
      adsCtaDesc: "Free to download on iOS and Android with ad-free TOEIC Reading Part 5–7."
    }
  };

  function detectPlatform() {
    var params = new URLSearchParams(window.location.search);
    var override = params.get("platform");
    if (override === "ios" || override === "android" || override === "desktop") {
      return override;
    }
    var ua = navigator.userAgent || "";
    if (/iPad|iPhone|iPod/i.test(ua)) {
      return "ios";
    }
    if (/Android/i.test(ua)) {
      return "android";
    }
    return "desktop";
  }

  function getInitialLang() {
    var params = new URLSearchParams(window.location.search);
    var urlLang = params.get("lang");
    if (urlLang === "en") {
      return "en";
    }
    if (urlLang === "zh" || urlLang === "zh-Hant") {
      return "zh-Hant";
    }
    try {
      var saved = window.localStorage.getItem("englishcoach_lang");
      if (saved === "en" || saved === "zh-Hant") {
        return saved;
      }
    } catch (e) {
      // Ignore storage access errors
    }
    return "zh-Hant";
  }

  function updatePlatformHint(lang, platform) {
    var hintEl = document.getElementById("device-hint");
    var dict = TRANSLATIONS[lang];
    if (hintEl && dict) {
      if (platform === "ios") {
        hintEl.textContent = dict.hintIos;
      } else if (platform === "android") {
        hintEl.textContent = dict.hintAndroid;
      } else {
        hintEl.textContent = dict.hintDesktop;
      }
    }

    var buttons = document.querySelectorAll(".store-btn[data-platform]");
    buttons.forEach(function (btn) {
      var isMatch = btn.getAttribute("data-platform") === platform;
      btn.classList.toggle("is-recommended", isMatch);
    });
  }

  function applyLanguage(lang, platform) {
    var dict = TRANSLATIONS[lang] || TRANSLATIONS["zh-Hant"];
    var pageKey = (document.body && document.body.getAttribute("data-page")) || "home";
    var meta = (PAGE_META[pageKey] && PAGE_META[pageKey][lang]) || PAGE_META.home["zh-Hant"];

    document.documentElement.lang = lang;
    document.title = meta.title;

    var metaDesc = document.querySelector('meta[name="description"]');
    if (metaDesc) {
      metaDesc.setAttribute("content", meta.desc);
    }

    var nodes = document.querySelectorAll("[data-i18n]");
    nodes.forEach(function (el) {
      var key = el.getAttribute("data-i18n");
      if (dict[key] === undefined) {
        return;
      }
      if (key === "heroTitle" || key === "adsHeroTitle") {
        el.innerHTML = dict[key];
      } else {
        el.textContent = dict[key];
      }
    });

    var labels = document.querySelectorAll("[data-lang-label]");
    labels.forEach(function (el) {
      el.classList.toggle("is-active", el.getAttribute("data-lang-label") === lang);
    });

    updatePlatformHint(lang, platform);

    try {
      window.localStorage.setItem("englishcoach_lang", lang);
    } catch (e) {
      // Ignore storage access errors
    }
  }

  document.addEventListener("DOMContentLoaded", function () {
    var currentLang = getInitialLang();
    var platform = detectPlatform();

    applyLanguage(currentLang, platform);

    var toggleBtn = document.getElementById("lang-toggle");
    if (toggleBtn) {
      toggleBtn.addEventListener("click", function () {
        currentLang = currentLang === "zh-Hant" ? "en" : "zh-Hant";
        applyLanguage(currentLang, platform);
      });
    }
  });
})();
