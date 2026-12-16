package com.andy.englishcoach.reading

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.io.InputStream

/**
 * Parses toeic_reading_bank.json into strongly typed domain models.
 */
object ToeicReadingBankParser {

    fun parseJson(jsonText: String): ToeicReadingBank {
        if (jsonText.isBlank()) return ToeicReadingBank()
        val root = JSONObject(jsonText)
        val schemaVersion = root.optInt("schemaVersion", 1)
        val contentNotice = root.optString(
            "contentNotice",
            "TOEIC 風格原創閱讀練習題，非 ETS 官方考題。"
        )
        val part5 = parseQuestionsArray(root.optJSONArray("part5Questions"), ToeicReadingPart.PART5)
        val part6 = parseUnitsArray(root.optJSONArray("part6Units"), ToeicReadingPart.PART6)
        val part7 = parseUnitsArray(root.optJSONArray("part7Units"), ToeicReadingPart.PART7)
        return ToeicReadingBank(
            schemaVersion = schemaVersion,
            contentNotice = contentNotice,
            part5Questions = part5,
            part6Units = part6,
            part7Units = part7
        )
    }

    fun parseStream(inputStream: InputStream): ToeicReadingBank {
        val text = inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() }
        return parseJson(text)
    }

    private fun parseUnitsArray(array: JSONArray?, defaultPart: ToeicReadingPart): List<ReadingUnit> {
        if (array == null) return emptyList()
        val result = mutableListOf<ReadingUnit>()
        for (i in 0 until array.length()) {
            val obj = array.optJSONObject(i) ?: continue
            val passages = parsePassagesArray(obj.optJSONArray("passages"))
            val questions = parseQuestionsArray(obj.optJSONArray("questions"), defaultPart)
            val kindRaw = obj.optString(
                "passageKind",
                when (passages.size) {
                    2 -> "double"
                    3 -> "triple"
                    else -> "single"
                }
            )
            result.add(
                ReadingUnit(
                    id = obj.optString("id"),
                    part = ToeicReadingPart.fromId(obj.optString("part", defaultPart.id)),
                    title = obj.optString("title"),
                    passageKind = ReadingPassageKind.fromId(kindRaw),
                    passages = passages,
                    questions = questions
                )
            )
        }
        return result
    }

    private fun parsePassagesArray(array: JSONArray?): List<ReadingPassage> {
        if (array == null) return emptyList()
        val result = mutableListOf<ReadingPassage>()
        for (i in 0 until array.length()) {
            val obj = array.optJSONObject(i) ?: continue
            result.add(
                ReadingPassage(
                    id = obj.optString("id"),
                    type = obj.optString("type", "notice"),
                    title = obj.optString("title"),
                    body = obj.optString("body"),
                    translationZh = obj.optString("translationZh"),
                    difficulty = obj.optInt("difficulty", 1)
                )
            )
        }
        return result
    }

    private fun parseQuestionsArray(array: JSONArray?, defaultPart: ToeicReadingPart): List<ReadingQuestion> {
        if (array == null) return emptyList()
        val result = mutableListOf<ReadingQuestion>()
        for (i in 0 until array.length()) {
            val obj = array.optJSONObject(i) ?: continue
            val qNumber = if (obj.isNull("questionNumber")) null else obj.optInt("questionNumber")
            val groupId = if (obj.isNull("passageGroupId")) null else obj.optString("passageGroupId").takeIf { it.isNotBlank() }
            result.add(
                ReadingQuestion(
                    id = obj.optString("id"),
                    part = ToeicReadingPart.fromId(obj.optString("part", defaultPart.id)),
                    category = ToeicReadingCategory.fromId(obj.optString("category", "business_vocab")),
                    passageGroupId = groupId,
                    questionNumber = qNumber,
                    prompt = obj.optString("prompt"),
                    options = jsonArrayToStrings(obj.optJSONArray("options")),
                    correctAnswer = obj.optInt("correctAnswer", 0),
                    promptTranslation = obj.optString("promptTranslation"),
                    optionsTranslation = jsonArrayToStrings(obj.optJSONArray("optionsTranslation")),
                    explanation = obj.optString("explanation"),
                    optionExplanations = jsonArrayToStrings(obj.optJSONArray("optionExplanations")),
                    difficulty = obj.optInt("difficulty", 1),
                    tags = jsonArrayToStrings(obj.optJSONArray("tags")),
                    isSentenceInsertion = obj.optBoolean("isSentenceInsertion", false)
                )
            )
        }
        return result
    }

    private fun jsonArrayToStrings(array: JSONArray?): List<String> {
        if (array == null) return emptyList()
        val list = ArrayList<String>(array.length())
        for (i in 0 until array.length()) {
            list.add(array.optString(i, ""))
        }
        return list
    }
}

/**
 * Abstraction for TOEIC Reading Part 5–7 content bank loading.
 * Decoupled from Room Database Schema v6 to guarantee zero migration risk.
 */
interface ToeicReadingRepository {
    fun loadBank(): Result<ToeicReadingBank>
    fun getPart5Questions(): List<ReadingQuestion>
    fun getPart6Units(): List<ReadingUnit>
    fun getPart7Units(): List<ReadingUnit>
    fun findQuestionById(questionId: String): ReadingQuestion?
    fun findUnitForQuestion(questionId: String): ReadingUnit?
}

class AssetToeicReadingRepository(
    private val context: Context,
    private val assetFileName: String = DEFAULT_ASSET_FILE
) : ToeicReadingRepository {

    companion object {
        const val DEFAULT_ASSET_FILE = "toeic_reading_bank.json"
    }

    private val lock = Any()
    private var cachedBank: ToeicReadingBank? = null

    override fun loadBank(): Result<ToeicReadingBank> {
        synchronized(lock) {
            cachedBank?.let { return Result.success(it) }
            return try {
                val bank = context.assets.open(assetFileName).use { stream ->
                    ToeicReadingBankParser.parseStream(stream)
                }
                cachedBank = bank
                Result.success(bank)
            } catch (e: Exception) {
                Result.failure(e)
            }
        }
    }

    override fun getPart5Questions(): List<ReadingQuestion> {
        return loadBank().getOrNull()?.part5Questions.orEmpty()
    }

    override fun getPart6Units(): List<ReadingUnit> {
        return loadBank().getOrNull()?.part6Units.orEmpty()
    }

    override fun getPart7Units(): List<ReadingUnit> {
        return loadBank().getOrNull()?.part7Units.orEmpty()
    }

    override fun findQuestionById(questionId: String): ReadingQuestion? {
        val bank = loadBank().getOrNull() ?: return null
        return bank.allQuestions.firstOrNull { it.id == questionId }
    }

    override fun findUnitForQuestion(questionId: String): ReadingUnit? {
        val bank = loadBank().getOrNull() ?: return null
        return (bank.part6Units + bank.part7Units).firstOrNull { unit ->
            unit.questions.any { it.id == questionId }
        }
    }
}

class InMemoryToeicReadingRepository(
    private val bankResult: Result<ToeicReadingBank>
) : ToeicReadingRepository {
    constructor(bank: ToeicReadingBank) : this(Result.success(bank))

    override fun loadBank(): Result<ToeicReadingBank> = bankResult

    override fun getPart5Questions(): List<ReadingQuestion> = bankResult.getOrNull()?.part5Questions.orEmpty()
    override fun getPart6Units(): List<ReadingUnit> = bankResult.getOrNull()?.part6Units.orEmpty()
    override fun getPart7Units(): List<ReadingUnit> = bankResult.getOrNull()?.part7Units.orEmpty()
    override fun findQuestionById(questionId: String): ReadingQuestion? =
        bankResult.getOrNull()?.allQuestions?.firstOrNull { it.id == questionId }

    override fun findUnitForQuestion(questionId: String): ReadingUnit? {
        val bank = bankResult.getOrNull() ?: return null
        return (bank.part6Units + bank.part7Units).firstOrNull { u ->
            u.questions.any { it.id == questionId }
        }
    }
}
