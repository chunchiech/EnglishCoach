package com.andy.englishcoach.reading

/**
 * TOEIC-style Reading Parts (Part 5, Part 6, Part 7).
 */
enum class ToeicReadingPart(
    val id: String,
    val shortTitle: String,
    val title: String,
    val englishTitle: String,
    val subtitle: String
) {
    PART5(
        id = "part5",
        shortTitle = "Part 5",
        title = "Part 5 句子填空",
        englishTitle = "Incomplete Sentences",
        subtitle = "文法、詞性、時態、語態、介連詞與商務字彙"
    ),
    PART6(
        id = "part6",
        shortTitle = "Part 6",
        title = "Part 6 段落填空",
        englishTitle = "Text Completion",
        subtitle = "商務短文克漏字、上下文連貫與句子插入題"
    ),
    PART7(
        id = "part7",
        shortTitle = "Part 7",
        title = "Part 7 閱讀理解",
        englishTitle = "Reading Comprehension",
        subtitle = "單篇、雙篇與三篇商務文件整合閱讀"
    );

    companion object {
        fun fromId(id: String): ToeicReadingPart {
            return entries.firstOrNull { it.id.equals(id, ignoreCase = true) } ?: PART5
        }
    }
}

/**
 * Grammar, vocabulary, and comprehension categories for weakness tracking.
 */
enum class ToeicReadingCategory(
    val id: String,
    val displayName: String
) {
    PART_OF_SPEECH("part_of_speech", "詞性與比較級"),
    VERB_TENSE_VOICE("verb_tense_voice", "時態・語態・假設・分詞"),
    SUBJECT_VERB_AGREEMENT("subject_verb_agreement", "主詞與動詞一致"),
    PRONOUNS("pronouns", "代名詞・限定詞・關代"),
    PREP_CONJ("prep_conj", "介系詞與連接詞"),
    BUSINESS_VOCAB("business_vocab", "商務字彙與搭配詞"),
    SENTENCE_INSERTION("sentence_insertion", "句子插入題"),
    TEXT_COMPLETION("text_completion", "段落克漏字"),
    MAIN_IDEA("main_idea", "主旨大意"),
    SPECIFIC_INFO("specific_info", "細節資訊"),
    INFERENCE("inference", "推論判斷"),
    VOCAB_IN_CONTEXT("vocab_in_context", "語境詞義"),
    PURPOSE("purpose", "文章目的"),
    NEGATIVE_FACT("negative_fact", "排除／否定細節"),
    REFERENCE("reference", "指代關係"),
    CROSS_TEXT("cross_text", "跨文件資訊整合"),
    SINGLE_PASSAGE("single_passage", "單篇閱讀"),
    MULTIPLE_PASSAGES("multiple_passages", "多篇閱讀");

    companion object {
        fun fromId(id: String): ToeicReadingCategory {
            return entries.firstOrNull { it.id.equals(id, ignoreCase = true) } ?: BUSINESS_VOCAB
        }
    }
}

enum class ReadingPassageKind(
    val id: String,
    val displayLabel: String
) {
    SINGLE("single", "單篇閱讀"),
    DOUBLE("double", "雙篇閱讀"),
    TRIPLE("triple", "三篇閱讀");

    companion object {
        fun fromId(id: String): ReadingPassageKind {
            return entries.firstOrNull { it.id.equals(id, ignoreCase = true) } ?: SINGLE
        }
    }
}

data class ReadingPassage(
    val id: String,
    val type: String,
    val title: String,
    val body: String,
    val translationZh: String,
    val difficulty: Int = 1
) {
    val typeDisplayName: String
        get() = when (type.lowercase()) {
            "email" -> "商務 Email"
            "memo" -> "內部備忘錄"
            "notice" -> "公告通知"
            "letter" -> "商務信件"
            "advertisement" -> "廣告"
            "article" -> "新聞報導"
            "chat" -> "即時通訊"
            "schedule" -> "行程表"
            "invoice" -> "發票／單據"
            "form" -> "表單"
            "review" -> "客戶評論"
            "instructions" -> "操作說明"
            "announcement" -> "公司公告"
            "proposal" -> "商務提案"
            "report" -> "商務報告"
            "survey" -> "回饋問卷"
            "bio" -> "講者簡介"
            "activity_notice" -> "活動通知"
            "meeting_minutes" -> "會議紀錄"
            "purchase_order" -> "採購單"
            else -> "商務文件"
        }
}

data class ReadingQuestion(
    val id: String,
    val part: ToeicReadingPart,
    val category: ToeicReadingCategory,
    val passageGroupId: String? = null,
    val questionNumber: Int? = null,
    val prompt: String,
    val options: List<String>,
    val correctAnswer: Int,
    val promptTranslation: String,
    val optionsTranslation: List<String>,
    val explanation: String,
    val optionExplanations: List<String>,
    val difficulty: Int = 1,
    val tags: List<String> = emptyList(),
    val isSentenceInsertion: Boolean = false
) {
    fun isCorrectSelection(selectedOption: Int): Boolean = selectedOption == correctAnswer

    val difficultyLabel: String
        get() = when (difficulty) {
            1 -> "基礎 550+"
            2 -> "進階 750+"
            else -> "金證 860+"
        }
}

data class ReadingUnit(
    val id: String,
    val part: ToeicReadingPart,
    val title: String,
    val passageKind: ReadingPassageKind,
    val passages: List<ReadingPassage>,
    val questions: List<ReadingQuestion>
)

data class ToeicReadingBank(
    val schemaVersion: Int = 1,
    val contentNotice: String = "TOEIC 風格原創閱讀練習題，非 ETS 官方考題。",
    val part5Questions: List<ReadingQuestion> = emptyList(),
    val part6Units: List<ReadingUnit> = emptyList(),
    val part7Units: List<ReadingUnit> = emptyList()
) {
    val allQuestions: List<ReadingQuestion>
        get() = part5Questions + part6Units.flatMap { it.questions } + part7Units.flatMap { it.questions }

    val isEmpty: Boolean
        get() = part5Questions.isEmpty() && part6Units.isEmpty() && part7Units.isEmpty()
}

data class ReadingQuestionAttempt(
    val questionId: String,
    val part: ToeicReadingPart,
    val category: ToeicReadingCategory,
    val unitId: String? = null,
    val selectedOption: Int,
    val isCorrect: Boolean,
    val timestampMs: Long,
    val attemptCount: Int = 1,
    val wrongCount: Int = if (isCorrect) 0 else 1
)

data class ReadingSessionRecord(
    val sessionId: String,
    val part: ToeicReadingPart,
    val unitId: String? = null,
    val unitTitle: String,
    val totalCount: Int,
    val correctCount: Int,
    val timestampMs: Long,
    val mode: String = MODE_PRACTICE
) {
    companion object {
        const val MODE_PRACTICE = "practice"
        const val MODE_EXAM = "exam"
        const val MODE_WRONG_REVIEW = "wrong_review"
    }

    val accuracyPercentage: Int
        get() = if (totalCount <= 0) 0 else ((correctCount.toDouble() / totalCount) * 100.0).toInt()

    val modeDisplayLabel: String
        get() = when (mode) {
            MODE_EXAM -> "限時測驗"
            MODE_WRONG_REVIEW -> "錯題複習"
            else -> "練習模式"
        }
}

data class ReadingWeakCategoryStat(
    val category: ToeicReadingCategory,
    val wrongCount: Int,
    val totalAttempts: Int
) {
    val accuracyPercentage: Int
        get() = if (totalAttempts <= 0) {
            0
        } else {
            (((totalAttempts - wrongCount).coerceAtLeast(0).toDouble() / totalAttempts) * 100.0).toInt()
        }
}

data class ReadingPart7SetStat(
    val kind: ReadingPassageKind,
    val practicedCount: Int,
    val totalCount: Int,
    val correctCount: Int,
    val accuracyPercentage: Int
)

data class ReadingPartStats(
    val part: ToeicReadingPart,
    val practicedQuestionCount: Int,
    val completedUnitCount: Int,
    val totalQuestionCount: Int,
    val totalUnitCount: Int,
    val correctCount: Int,
    val accuracyPercentage: Int
)

data class ReadingDashboardStats(
    val part5Stats: ReadingPartStats,
    val part6Stats: ReadingPartStats,
    val part7Stats: ReadingPartStats,
    val totalAnsweredCount: Int,
    val totalCorrectCount: Int,
    val overallAccuracyPercentage: Int,
    val wrongQuestionIds: List<String>,
    val weakCategories: List<ReadingWeakCategoryStat>,
    val recentSessions: List<ReadingSessionRecord>,
    val part7SetStats: List<ReadingPart7SetStat> = emptyList()
)
