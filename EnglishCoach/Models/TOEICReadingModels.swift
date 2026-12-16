import Foundation

// MARK: - TOEIC Reading Part Definition

public enum TOEICReadingPart: String, CaseIterable, Identifiable, Codable {
    case part5 = "part5"
    case part6 = "part6"
    case part7 = "part7"
    
    public var id: String { rawValue }
    
    public var number: Int {
        switch self {
        case .part5: return 5
        case .part6: return 6
        case .part7: return 7
        }
    }
    
    public var title: String {
        switch self {
        case .part5: return "Part 5 單句填空"
        case .part6: return "Part 6 短文填空"
        case .part7: return "Part 7 閱讀理解"
        }
    }
    
    public var shortTitle: String {
        switch self {
        case .part5: return "Part 5"
        case .part6: return "Part 6"
        case .part7: return "Part 7"
        }
    }
    
    public var englishTitle: String {
        switch self {
        case .part5: return "Incomplete Sentences"
        case .part6: return "Text Completion"
        case .part7: return "Reading Comprehension"
        }
    }
    
    public var subtitle: String {
        switch self {
        case .part5: return "單句文法、詞性、時態與商務詞彙精準填空"
        case .part6: return "段落上下文連貫、詞彙克漏字與句子插入題"
        case .part7: return "單篇、雙篇與三篇商務文件綜合閱讀理解"
        }
    }
    
    public var systemIcon: String {
        switch self {
        case .part5: return "text.cursor"
        case .part6: return "doc.text.fill"
        case .part7: return "newspaper.fill"
        }
    }
    
    public var questionCount: Int {
        return TOEICReadingBank.shared.count(for: self)
    }
    
    public var isAvailable: Bool {
        switch self {
        case .part5, .part6, .part7: return true
        }
    }
    
    public var statusBadgeText: String {
        isAvailable ? "開放學習" : "即將推出"
    }
    
    public var isComingSoon: Bool {
        !isAvailable
    }
}

// MARK: - TOEIC Reading Knowledge Category

public enum TOEICReadingCategory: String, CaseIterable, Identifiable, Codable {
    case partOfSpeech = "part_of_speech"                 // 詞性判斷
    case verbTenseVoice = "verb_tense_voice"             // 動詞時態與語態
    case subjectVerbAgreement = "subject_verb_agreement" // 主謂一致
    case pronouns = "pronouns"                           // 代名詞
    case prepositionsConjunctions = "prep_conj"          // 介系詞與連接詞
    case businessVocabulary = "business_vocab"           // 商務字彙與慣用語
    case sentenceInsertion = "sentence_insertion"        // 完整句子插入題 (Part 6 核心題型)
    case textCompletion = "text_completion"              // 短文克漏字 (Part 6 未來擴充)
    case singlePassage = "single_passage"                // 單篇閱讀
    case multiplePassages = "multiple_passages"          // 多篇閱讀
    
    // Part 7 Reading Comprehension Specific Categories
    case mainIdea = "main_idea"                          // 主旨大意
    case specificInformation = "specific_info"          // 細節資訊
    case inference = "inference"                        // 推論判斷
    case vocabularyInContext = "vocab_in_context"       // 語境字彙
    case purpose = "purpose"                            // 目的主旨
    case negativeFact = "negative_fact"                  // 排除題 (NOT / EXCEPT)
    case reference = "reference"                        // 代名詞指涉
    case crossTextConnection = "cross_text"             // 跨篇資訊整合
    
    public var id: String { rawValue }
    
    public var displayName: String {
        switch self {
        case .partOfSpeech: return "詞性判斷"
        case .verbTenseVoice: return "動詞時態與語態"
        case .subjectVerbAgreement: return "主謂一致"
        case .pronouns: return "代名詞"
        case .prepositionsConjunctions: return "介系詞與連接詞"
        case .businessVocabulary: return "商務字彙與慣用語"
        case .sentenceInsertion: return "句子插入題"
        case .textCompletion: return "短文克漏字"
        case .singlePassage: return "單篇閱讀"
        case .multiplePassages: return "多篇閱讀"
        case .mainIdea: return "主旨大意"
        case .specificInformation: return "細節資訊"
        case .inference: return "推論判斷"
        case .vocabularyInContext: return "語境字彙"
        case .purpose: return "目的主旨"
        case .negativeFact: return "否定/排除題"
        case .reference: return "代名詞指涉"
        case .crossTextConnection: return "跨篇資訊整合"
        }
    }
    
    public var title: String {
        displayName
    }
    
    public static var partsOfSpeech: TOEICReadingCategory {
        .partOfSpeech
    }
    
    public var badge: String {
        switch self {
        case .partOfSpeech: return "詞性"
        case .verbTenseVoice: return "時態"
        case .subjectVerbAgreement: return "主謂"
        case .pronouns: return "代名"
        case .prepositionsConjunctions: return "介連"
        case .businessVocabulary: return "字彙"
        case .sentenceInsertion: return "句插"
        case .textCompletion: return "克漏"
        case .singlePassage: return "單篇"
        case .multiplePassages: return "多篇"
        case .mainIdea: return "主旨"
        case .specificInformation: return "細節"
        case .inference: return "推論"
        case .vocabularyInContext: return "語境"
        case .purpose: return "目的"
        case .negativeFact: return "排除"
        case .reference: return "指涉"
        case .crossTextConnection: return "跨篇"
        }
    }
    
    public var systemIcon: String {
        switch self {
        case .partOfSpeech: return "character.cursor.ibeam"
        case .verbTenseVoice: return "clock.arrow.2.circlepath"
        case .subjectVerbAgreement: return "equal.circle"
        case .pronouns: return "person.crop.circle"
        case .prepositionsConjunctions: return "link"
        case .businessVocabulary: return "briefcase.fill"
        case .sentenceInsertion: return "arrow.right.doc.on.clipboard"
        case .textCompletion: return "doc.text"
        case .singlePassage: return "newspaper"
        case .multiplePassages: return "books.vertical"
        case .mainIdea: return "target"
        case .specificInformation: return "magnifyingglass"
        case .inference: return "lightbulb.fill"
        case .vocabularyInContext: return "textformat"
        case .purpose: return "questionmark.circle.fill"
        case .negativeFact: return "xmark.octagon.fill"
        case .reference: return "arrow.uturn.left"
        case .crossTextConnection: return "point.3.connected.trianglepath.dotted"
        }
    }
}

// MARK: - TOEIC Reading Question Model

public struct TOEICReadingQuestion: Identifiable, Codable, Equatable {
    public let id: String
    public let part: TOEICReadingPart
    public let category: TOEICReadingCategory
    
    /// Optional passage or group identifier (for Part 6 and Part 7)
    public let passageGroupId: String?
    
    /// The English sentence prompt (with blank `______` for Part 5/6)
    public let prompt: String
    
    /// Exactly 4 English options (A, B, C, D)
    public let options: [String]
    
    /// Zero-based index of the correct option (0 = A, 1 = B, 2 = C, 3 = D)
    public let correctAnswer: Int
    
    /// Traditional Chinese translation of the full prompt
    public let promptTranslation: String
    
    /// Traditional Chinese translations for each option
    public let optionsTranslation: [String]
    
    /// Comprehensive Chinese explanation of the grammatical rule, clue, or context
    public let explanation: String
    
    /// Individual itemized explanations for each option (why A/B/C/D is right or wrong)
    public let optionExplanations: [String]
    
    /// Difficulty rating: 1 = Basic (550+), 2 = Intermediate (750+), 3 = Advanced (860+)
    public let difficulty: Int
    
    /// Topical tags (e.g. ["HR", "Office", "Finance"])
    public let tags: [String]
    
    /// Whether this question is a full-sentence insertion question (Part 6/7)
    public let isSentenceInsertion: Bool
    
    /// Optional question number (e.g. 101 to 200)
    public let questionNumber: Int?
    
    public var correctIndex: Int {
        correctAnswer
    }
    
    public var correctAnswerText: String {
        guard correctAnswer >= 0 && correctAnswer < options.count else { return "" }
        return options[correctAnswer]
    }
    
    public var translationZh: String {
        promptTranslation
    }
    
    public var optionTranslationsZh: [String] {
        optionsTranslation
    }
    
    public var explanationZh: String {
        explanation
    }
    
    public var optionExplanationsZh: [String] {
        optionExplanations
    }
    
    public var displayQuestionNumber: Int {
        if let qn = questionNumber { return qn }
        return 0
    }
    
    public func isCorrect(selectedOptionIndex: Int) -> Bool {
        return selectedOptionIndex == correctAnswer
    }
    
    public init(
        id: String,
        part: TOEICReadingPart = .part5,
        category: TOEICReadingCategory,
        passageGroupId: String? = nil,
        questionNumber: Int? = nil,
        prompt: String,
        options: [String],
        correctAnswer: Int,
        promptTranslation: String,
        optionsTranslation: [String] = [],
        explanation: String,
        optionExplanations: [String],
        difficulty: Int = 1,
        tags: [String] = [],
        isSentenceInsertion: Bool = false
    ) {
        self.id = id
        self.part = part
        self.category = category
        self.passageGroupId = passageGroupId
        self.questionNumber = questionNumber
        self.prompt = prompt
        self.options = options
        self.correctAnswer = correctAnswer
        self.promptTranslation = promptTranslation
        self.optionsTranslation = optionsTranslation
        self.explanation = explanation
        self.optionExplanations = optionExplanations
        self.difficulty = difficulty
        self.tags = tags
        self.isSentenceInsertion = isSentenceInsertion
    }
}

// MARK: - Answer Record Models

public struct TOEICReadingQuestionAttempt: Identifiable, Codable, Equatable {
    public var id: String { questionId }
    public let questionId: String
    public let selectedOption: Int
    public let isCorrect: Bool
    public let timestamp: Date
    
    public var selectedIndex: Int { selectedOption }
    
    public init(
        questionId: String,
        selectedOption: Int,
        isCorrect: Bool,
        timestamp: Date = Date()
    ) {
        self.questionId = questionId
        self.selectedOption = selectedOption
        self.isCorrect = isCorrect
        self.timestamp = timestamp
    }
}

public struct TOEICReadingPartRecord: Identifiable, Codable, Equatable {
    public var id: String { part.rawValue }
    public let part: TOEICReadingPart
    public var attempts: [String: TOEICReadingQuestionAttempt] // questionId -> attempt
    public var completedQuestionIDs: Set<String>
    public var lastUpdated: Date
    
    public var answeredCount: Int {
        attempts.count
    }
    
    public var correctCount: Int {
        attempts.values.filter { $0.isCorrect }.count
    }
    
    public var accuracyPercentage: Double {
        guard !attempts.isEmpty else { return 0.0 }
        return (Double(correctCount) / Double(attempts.count)) * 100.0
    }
    
    public init(
        part: TOEICReadingPart,
        attempts: [String: TOEICReadingQuestionAttempt] = [:],
        completedQuestionIDs: Set<String> = [],
        lastUpdated: Date = Date()
    ) {
        self.part = part
        self.attempts = attempts
        self.completedQuestionIDs = completedQuestionIDs
        self.lastUpdated = lastUpdated
    }
}

// MARK: - Reading Passage Set Type (Part 7 篇章組合分類)

public enum ReadingPassageSetType: String, Codable, CaseIterable {
    case single = "single"
    case double = "double"
    case triple = "triple"
    
    public var title: String {
        switch self {
        case .single: return "單篇閱讀"
        case .double: return "雙篇閱讀"
        case .triple: return "三篇閱讀"
        }
    }
    
    public var englishTitle: String {
        switch self {
        case .single: return "Single Passage"
        case .double: return "Double Passages"
        case .triple: return "Triple Passages"
        }
    }
    
    public var badge: String {
        switch self {
        case .single: return "單篇"
        case .double: return "雙篇"
        case .triple: return "三篇"
        }
    }
    
    public var icon: String {
        switch self {
        case .single: return "doc.text"
        case .double: return "doc.on.doc"
        case .triple: return "square.stack.3d.down.right"
        }
    }
}

// MARK: - Future Extension: Reading Passage Models for Part 6 & 7

public enum ReadingPassageType: String, Codable {
    case email = "email"
    case memo = "memo"
    case advertisement = "advertisement"
    case article = "article"
    case notice = "notice"
    case letter = "letter"
    case schedule = "schedule"
    case invoice = "invoice"
    case chat = "chat"
    case review = "review"
    case instructions = "instructions"
    case announcement = "announcement"
    case form = "form"
    case report = "report"
    case activityNotice = "activity_notice"
    case meetingMinutes = "meeting_minutes"
    case purchaseOrder = "purchase_order"
    
    public var title: String {
        switch self {
        case .email: return "商務電子郵件 (Email)"
        case .memo: return "內部備忘錄 (Memo)"
        case .advertisement: return "商務廣告 (Advertisement)"
        case .article: return "專題文章 (Article)"
        case .notice: return "活動與商務公告 (Notice)"
        case .letter: return "客戶服務溝通 (Customer Letter)"
        case .schedule: return "行程與活動日程 (Schedule)"
        case .invoice: return "商務帳單明細 (Invoice)"
        case .chat: return "線上即時對話 (Online Chat)"
        case .review: return "顧客評價與回饋 (Customer Review)"
        case .instructions: return "操作指南與規章 (Instructions)"
        case .announcement: return "公司正式公告 (Announcement)"
        case .form: return "商務表單 (Form)"
        case .report: return "商務報告 (Report)"
        case .activityNotice: return "活動通知 (Activity Notice)"
        case .meetingMinutes: return "會議紀錄 (Meeting Minutes)"
        case .purchaseOrder: return "採購單 (Purchase Order)"
        }
    }
    
    public var badge: String {
        switch self {
        case .email: return "Email"
        case .memo: return "備忘錄"
        case .advertisement: return "廣告"
        case .article: return "文章"
        case .notice: return "公告"
        case .letter: return "信件"
        case .schedule: return "日程"
        case .invoice: return "帳單"
        case .chat: return "對話"
        case .review: return "評價"
        case .instructions: return "指引"
        case .announcement: return "公告"
        case .form: return "表單"
        case .report: return "報告"
        case .activityNotice: return "活動"
        case .meetingMinutes: return "會議紀錄"
        case .purchaseOrder: return "採購單"
        }
    }
    
    public var systemIcon: String {
        switch self {
        case .email: return "envelope.fill"
        case .memo: return "doc.text.fill"
        case .advertisement: return "megaphone.fill"
        case .article: return "newspaper.fill"
        case .notice: return "bell.badge.fill"
        case .letter: return "person.crop.circle.badge.checkmark"
        case .schedule: return "calendar"
        case .invoice: return "chart.bar.doc.horizontal.fill"
        case .chat: return "bubble.left.and.bubble.right.fill"
        case .review: return "star.bubble.fill"
        case .instructions: return "list.bullet.clipboard.fill"
        case .announcement: return "megaphone.circle.fill"
        case .form: return "doc.plaintext.fill"
        case .report: return "chart.line.uptrend.xyaxis"
        case .activityNotice: return "calendar.badge.exclamationmark"
        case .meetingMinutes: return "person.3.fill"
        case .purchaseOrder: return "shippingbox.fill"
        }
    }
}

public struct ReadingPassageItem: Identifiable, Codable, Equatable {
    public let id: String
    public let passageGroupId: String?
    public let type: ReadingPassageType
    public let title: String
    public let body: String
    public let translationZh: String?
    public let difficulty: Int
    public let wordCount: Int
    
    public init(
        id: String,
        passageGroupId: String? = nil,
        type: ReadingPassageType,
        title: String,
        body: String,
        translationZh: String? = nil,
        difficulty: Int = 1,
        wordCount: Int = 0
    ) {
        self.id = id
        self.passageGroupId = passageGroupId
        self.type = type
        self.title = title
        self.body = body
        self.translationZh = translationZh
        self.difficulty = difficulty
        self.wordCount = wordCount > 0 ? wordCount : body.split(whereSeparator: { $0.isWhitespace || $0.isNewline }).count
    }
}

public struct TOEICReadingUnit: Identifiable, Codable {
    public let id: String
    public let part: TOEICReadingPart
    public let title: String?
    public let passageSetType: ReadingPassageSetType?
    public let passages: [ReadingPassageItem]
    public let questions: [TOEICReadingQuestion]
    
    public var resolvedSetType: ReadingPassageSetType {
        if let st = passageSetType { return st }
        if passages.count == 2 { return .double }
        if passages.count >= 3 { return .triple }
        return .single
    }
    
    public var displayTitle: String {
        if let t = title, !t.isEmpty { return t }
        return passages.first?.title ?? id
    }
    
    public init(
        id: String,
        part: TOEICReadingPart,
        title: String? = nil,
        passageSetType: ReadingPassageSetType? = nil,
        passages: [ReadingPassageItem] = [],
        questions: [TOEICReadingQuestion]
    ) {
        self.id = id
        self.part = part
        self.title = title
        self.passageSetType = passageSetType
        self.passages = passages
        self.questions = questions
    }
}

// MARK: - Reading Session History & Analytics Models (M8-B & M8-C)

public struct TOEICReadingSessionRecord: Identifiable, Codable, Equatable {
    public let id: String
    public let part: TOEICReadingPart
    public let unitId: String?
    public let unitTitle: String
    public let mode: String // "learn", "test", "wrong_review"
    public let totalCount: Int
    public let correctCount: Int
    public let timestamp: Date
    
    public var accuracyPercentage: Int {
        guard totalCount > 0 else { return 0 }
        return Int((Double(correctCount) / Double(totalCount)) * 100.0)
    }
    
    public init(
        id: String = UUID().uuidString,
        part: TOEICReadingPart,
        unitId: String? = nil,
        unitTitle: String,
        mode: String = "learn",
        totalCount: Int,
        correctCount: Int,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.part = part
        self.unitId = unitId
        self.unitTitle = unitTitle
        self.mode = mode
        self.totalCount = max(0, totalCount)
        self.correctCount = min(max(0, correctCount), max(0, totalCount))
        self.timestamp = timestamp
    }
}

public struct TOEICReadingCategoryStat: Identifiable, Codable, Equatable {
    public var id: String { category.rawValue }
    public let category: TOEICReadingCategory
    public let wrongCount: Int
    public let totalAttempts: Int
    
    public var accuracyPercentage: Int {
        guard totalAttempts > 0 else { return 0 }
        let correct = max(0, totalAttempts - wrongCount)
        return Int((Double(correct) / Double(totalAttempts)) * 100.0)
    }
    
    public init(category: TOEICReadingCategory, wrongCount: Int, totalAttempts: Int) {
        self.category = category
        self.wrongCount = wrongCount
        self.totalAttempts = totalAttempts
    }
}

public struct TOEICReadingPart7SetStat: Identifiable, Equatable {
    public var id: String { setType.rawValue }
    public let setType: ReadingPassageSetType
    public let answeredCount: Int
    public let correctCount: Int
    public let totalQuestionCount: Int
    
    public var accuracyPercentage: Int {
        guard answeredCount > 0 else { return 0 }
        return Int((Double(correctCount) / Double(answeredCount)) * 100.0)
    }
}

public struct TOEICReadingPartSummary: Identifiable, Equatable {
    public var id: String { part.rawValue }
    public let part: TOEICReadingPart
    public let answeredCount: Int
    public let correctCount: Int
    public let totalQuestionCount: Int
    public let completedUnitsCount: Int
    public let totalUnitsCount: Int
    
    public var accuracyPercentage: Int {
        guard answeredCount > 0 else { return 0 }
        return Int((Double(correctCount) / Double(answeredCount)) * 100.0)
    }
}

public struct TOEICReadingStatisticsSummary: Equatable {
    public let totalAnsweredCount: Int
    public let totalCorrectCount: Int
    public let totalAvailableQuestions: Int
    public let overallAccuracyPercentage: Int
    public let part5Summary: TOEICReadingPartSummary
    public let part6Summary: TOEICReadingPartSummary
    public let part7Summary: TOEICReadingPartSummary
    public let part7Breakdown: [TOEICReadingPart7SetStat]
    public let weakCategories: [TOEICReadingCategoryStat]
    public let recentSessions: [TOEICReadingSessionRecord]
    public let pendingWrongQuestionIDs: [String]
    
    public var pendingWrongCount: Int { pendingWrongQuestionIDs.count }
    public var hasAnyData: Bool { totalAnsweredCount > 0 || !recentSessions.isEmpty }
}
