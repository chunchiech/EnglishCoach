package com.andy.englishcoach.reading

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject
import java.util.UUID

/**
 * Persistence store for TOEIC Reading Part 5–7 attempts, wrong-answer queue,
 * session history, and weakness analytics.
 *
 * Uses dedicated SharedPreferences JSON persistence so Room Schema v6,
 * the 3,600-word vocabulary bank, and SM-2 vocabulary records remain 100% untouched.
 */
interface ToeicReadingRecordStore {
    fun recordQuestionAttempt(
        question: ReadingQuestion,
        selectedOption: Int,
        unitId: String? = question.passageGroupId,
        timestampMs: Long = System.currentTimeMillis()
    ): ReadingQuestionAttempt

    fun recordCompletedSession(
        part: ToeicReadingPart,
        unitId: String?,
        unitTitle: String,
        totalCount: Int,
        correctCount: Int,
        timestampMs: Long = System.currentTimeMillis(),
        mode: String = ReadingSessionRecord.MODE_PRACTICE
    ): ReadingSessionRecord

    fun getAttempt(questionId: String): ReadingQuestionAttempt?
    fun getAllAttempts(): List<ReadingQuestionAttempt>
    fun getWrongQuestionIds(): List<String>
    fun markWrongQuestionManually(question: ReadingQuestion, unitId: String? = question.passageGroupId)
    fun getRecentSessions(limit: Int = 20): List<ReadingSessionRecord>
    fun computeDashboardStats(bank: ToeicReadingBank): ReadingDashboardStats
    fun clearAll()
}

abstract class BaseToeicReadingRecordStore : ToeicReadingRecordStore {

    protected val attemptsMap = LinkedHashMap<String, ReadingQuestionAttempt>()
    protected val wrongIdsSet = LinkedHashSet<String>()
    protected val sessionsList = mutableListOf<ReadingSessionRecord>()

    protected abstract fun persistState()

    @Synchronized
    override fun recordQuestionAttempt(
        question: ReadingQuestion,
        selectedOption: Int,
        unitId: String?,
        timestampMs: Long
    ): ReadingQuestionAttempt {
        val isCorrect = question.isCorrectSelection(selectedOption)
        val existing = attemptsMap[question.id]
        val updated = ReadingQuestionAttempt(
            questionId = question.id,
            part = question.part,
            category = question.category,
            unitId = unitId ?: existing?.unitId,
            selectedOption = selectedOption,
            isCorrect = isCorrect,
            timestampMs = timestampMs,
            attemptCount = (existing?.attemptCount ?: 0) + 1,
            wrongCount = (existing?.wrongCount ?: 0) + if (isCorrect) 0 else 1
        )
        attemptsMap[question.id] = updated

        // Deduplicated wrong-answer tracking: wrong adds once, correct resolves from pending review
        if (isCorrect) {
            wrongIdsSet.remove(question.id)
        } else {
            wrongIdsSet.add(question.id)
        }

        persistState()
        return updated
    }

    @Synchronized
    override fun markWrongQuestionManually(question: ReadingQuestion, unitId: String?) {
        wrongIdsSet.add(question.id)
        persistState()
    }

    @Synchronized
    override fun recordCompletedSession(
        part: ToeicReadingPart,
        unitId: String?,
        unitTitle: String,
        totalCount: Int,
        correctCount: Int,
        timestampMs: Long,
        mode: String
    ): ReadingSessionRecord {
        val record = ReadingSessionRecord(
            sessionId = UUID.randomUUID().toString(),
            part = part,
            unitId = unitId,
            unitTitle = unitTitle,
            totalCount = totalCount.coerceAtLeast(0),
            correctCount = correctCount.coerceIn(0, totalCount.coerceAtLeast(0)),
            timestampMs = timestampMs,
            mode = mode
        )
        sessionsList.add(0, record)
        if (sessionsList.size > MAX_STORED_SESSIONS) {
            sessionsList.subList(MAX_STORED_SESSIONS, sessionsList.size).clear()
        }
        persistState()
        return record
    }

    @Synchronized
    override fun getAttempt(questionId: String): ReadingQuestionAttempt? = attemptsMap[questionId]

    @Synchronized
    override fun getAllAttempts(): List<ReadingQuestionAttempt> = attemptsMap.values.toList()

    @Synchronized
    override fun getWrongQuestionIds(): List<String> = wrongIdsSet.toList()

    @Synchronized
    override fun getRecentSessions(limit: Int): List<ReadingSessionRecord> = sessionsList.take(limit)

    @Synchronized
    override fun computeDashboardStats(bank: ToeicReadingBank): ReadingDashboardStats {
        val attempts = attemptsMap.values.toList()

        fun buildPartStats(
            part: ToeicReadingPart,
            totalQuestions: Int,
            units: List<ReadingUnit>
        ): ReadingPartStats {
            val partAttempts = attempts.filter { it.part == part }
            val practiced = partAttempts.size
            val correct = partAttempts.count { it.isCorrect }
            val accuracy = if (practiced == 0) 0 else ((correct.toDouble() / practiced) * 100.0).toInt()
            val completedUnits = units.count { unit ->
                unit.questions.isNotEmpty() && unit.questions.all { q -> attemptsMap.containsKey(q.id) }
            }
            return ReadingPartStats(
                part = part,
                practicedQuestionCount = practiced,
                completedUnitCount = completedUnits,
                totalQuestionCount = totalQuestions,
                totalUnitCount = units.size,
                correctCount = correct,
                accuracyPercentage = accuracy
            )
        }

        val p5 = buildPartStats(ToeicReadingPart.PART5, bank.part5Questions.size, emptyList())
        val p6 = buildPartStats(
            ToeicReadingPart.PART6,
            bank.part6Units.sumOf { it.questions.size },
            bank.part6Units
        )
        val p7 = buildPartStats(
            ToeicReadingPart.PART7,
            bank.part7Units.sumOf { it.questions.size },
            bank.part7Units
        )

        val totalAnswered = attempts.size
        val totalCorrect = attempts.count { it.isCorrect }
        val overallAcc = if (totalAnswered == 0) 0 else ((totalCorrect.toDouble() / totalAnswered) * 100.0).toInt()

        val weakCategories = attempts
            .groupBy { it.category }
            .map { (cat, list) ->
                ReadingWeakCategoryStat(
                    category = cat,
                    wrongCount = list.sumOf { it.wrongCount },
                    totalAttempts = list.sumOf { it.attemptCount }
                )
            }
            .filter { it.wrongCount > 0 }
            .sortedWith(compareByDescending<ReadingWeakCategoryStat> { it.wrongCount }.thenByDescending { it.totalAttempts })
            .take(8)

        val part7SetStats = listOf(
            ReadingPassageKind.SINGLE,
            ReadingPassageKind.DOUBLE,
            ReadingPassageKind.TRIPLE
        ).map { kind ->
            val kindQuestions = bank.part7Units
                .filter { it.passageKind == kind }
                .flatMap { it.questions }
            val kindQuestionIds = kindQuestions.map { it.id }.toSet()
            val kindAttempts = attempts.filter { it.questionId in kindQuestionIds }
            val practiced = kindAttempts.size
            val correct = kindAttempts.count { it.isCorrect }
            val acc = if (practiced == 0) 0 else ((correct.toDouble() / practiced) * 100.0).toInt()
            ReadingPart7SetStat(
                kind = kind,
                practicedCount = practiced,
                totalCount = kindQuestions.size,
                correctCount = correct,
                accuracyPercentage = acc
            )
        }

        val validQuestionIds = bank.allQuestions.map { it.id }.toSet()
        val activeWrongIds = wrongIdsSet.filter { it in validQuestionIds }

        return ReadingDashboardStats(
            part5Stats = p5,
            part6Stats = p6,
            part7Stats = p7,
            totalAnsweredCount = totalAnswered,
            totalCorrectCount = totalCorrect,
            overallAccuracyPercentage = overallAcc,
            wrongQuestionIds = activeWrongIds,
            weakCategories = weakCategories,
            recentSessions = sessionsList.take(15),
            part7SetStats = part7SetStats
        )
    }

    @Synchronized
    override fun clearAll() {
        attemptsMap.clear()
        wrongIdsSet.clear()
        sessionsList.clear()
        persistState()
    }

    companion object {
        private const val MAX_STORED_SESSIONS = 50
    }
}

class InMemoryToeicReadingRecordStore : BaseToeicReadingRecordStore() {
    override fun persistState() {
        // In-memory only for unit testing
    }
}

class SharedPreferencesToeicReadingRecordStore(
    private val preferences: SharedPreferences
) : BaseToeicReadingRecordStore() {

    companion object {
        private const val PREFS_NAME = "english_coach_toeic_reading_records"
        private const val KEY_ATTEMPTS = "attempts_json"
        private const val KEY_WRONG_IDS = "wrong_ids_json"
        private const val KEY_SESSIONS = "sessions_json"

        fun create(context: Context): SharedPreferencesToeicReadingRecordStore {
            val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            return SharedPreferencesToeicReadingRecordStore(prefs)
        }
    }

    init {
        loadFromPrefs()
    }

    private fun loadFromPrefs() {
        try {
            val attemptsRaw = preferences.getString(KEY_ATTEMPTS, null)
            if (!attemptsRaw.isNullOrBlank()) {
                val arr = JSONArray(attemptsRaw)
                for (i in 0 until arr.length()) {
                    val o = arr.optJSONObject(i) ?: continue
                    val qid = o.optString("questionId")
                    if (qid.isBlank()) continue
                    attemptsMap[qid] = ReadingQuestionAttempt(
                        questionId = qid,
                        part = ToeicReadingPart.fromId(o.optString("part", "part5")),
                        category = ToeicReadingCategory.fromId(o.optString("category", "business_vocab")),
                        unitId = if (o.isNull("unitId")) null else o.optString("unitId"),
                        selectedOption = o.optInt("selectedOption", 0),
                        isCorrect = o.optBoolean("isCorrect", false),
                        timestampMs = o.optLong("timestampMs", 0L),
                        attemptCount = o.optInt("attemptCount", 1),
                        wrongCount = o.optInt("wrongCount", 0)
                    )
                }
            }

            val wrongRaw = preferences.getString(KEY_WRONG_IDS, null)
            if (!wrongRaw.isNullOrBlank()) {
                val arr = JSONArray(wrongRaw)
                for (i in 0 until arr.length()) {
                    val id = arr.optString(i)
                    if (id.isNotBlank()) wrongIdsSet.add(id)
                }
            }

            val sessionsRaw = preferences.getString(KEY_SESSIONS, null)
            if (!sessionsRaw.isNullOrBlank()) {
                val arr = JSONArray(sessionsRaw)
                for (i in 0 until arr.length()) {
                    val o = arr.optJSONObject(i) ?: continue
                    sessionsList.add(
                        ReadingSessionRecord(
                            sessionId = o.optString("sessionId"),
                            part = ToeicReadingPart.fromId(o.optString("part", "part5")),
                            unitId = if (o.isNull("unitId")) null else o.optString("unitId"),
                            unitTitle = o.optString("unitTitle"),
                            totalCount = o.optInt("totalCount", 0),
                            correctCount = o.optInt("correctCount", 0),
                            timestampMs = o.optLong("timestampMs", 0L),
                            mode = o.optString("mode", ReadingSessionRecord.MODE_PRACTICE)
                                .ifBlank { ReadingSessionRecord.MODE_PRACTICE }
                        )
                    )
                }
            }
        } catch (_: Exception) {
            // Corrupt cache fallback: stay resilient without crashing app startup
        }
    }

    override fun persistState() {
        val attemptsArr = JSONArray()
        attemptsMap.values.forEach { a ->
            attemptsArr.put(
                JSONObject().apply {
                    put("questionId", a.questionId)
                    put("part", a.part.id)
                    put("category", a.category.id)
                    put("unitId", a.unitId ?: JSONObject.NULL)
                    put("selectedOption", a.selectedOption)
                    put("isCorrect", a.isCorrect)
                    put("timestampMs", a.timestampMs)
                    put("attemptCount", a.attemptCount)
                    put("wrongCount", a.wrongCount)
                }
            )
        }

        val wrongArr = JSONArray()
        wrongIdsSet.forEach { wrongArr.put(it) }

        val sessionsArr = JSONArray()
        sessionsList.forEach { s ->
            sessionsArr.put(
                JSONObject().apply {
                    put("sessionId", s.sessionId)
                    put("part", s.part.id)
                    put("unitId", s.unitId ?: JSONObject.NULL)
                    put("unitTitle", s.unitTitle)
                    put("totalCount", s.totalCount)
                    put("correctCount", s.correctCount)
                    put("timestampMs", s.timestampMs)
                    put("mode", s.mode)
                }
            )
        }

        preferences.edit()
            .putString(KEY_ATTEMPTS, attemptsArr.toString())
            .putString(KEY_WRONG_IDS, wrongArr.toString())
            .putString(KEY_SESSIONS, sessionsArr.toString())
            .apply()
    }
}
