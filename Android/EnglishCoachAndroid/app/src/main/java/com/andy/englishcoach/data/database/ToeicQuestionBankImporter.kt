package com.andy.englishcoach.data.database

import android.content.Context
import android.util.Log
import com.andy.englishcoach.data.database.entity.ToeicAudioMaterialEntity
import com.andy.englishcoach.data.database.entity.ToeicQuestionEntity
import org.json.JSONArray
import org.json.JSONObject
import java.io.InputStream

/**
 * Result data class for TOEIC question bank import operation.
 */
data class ToeicImportResult(
    val materialsImported: Int,
    val questionsImported: Int,
    val isSuccess: Boolean,
    val errorMessage: String? = null
)

/**
 * Importer for TOEIC Listening Part 1~4 simulation question bank (102 questions).
 * Guarantees idempotence, transaction atomicity, relational integrity for Part 3/4 question groups,
 * and preserves all user vocabulary and SM-2 learning progress.
 */
object ToeicQuestionBankImporter {

    private const val TAG = "ToeicImporter"
    const val ASSET_FILE_NAME = "toeic_listening_102.json"
    const val EXPECTED_QUESTION_COUNT = 102
    const val EXPECTED_MATERIAL_COUNT = 18

    /**
     * Initializes the TOEIC Listening question bank from assets if not already populated.
     * @param context Android Application Context
     * @param database Room EnglishCoachDatabase instance
     * @param forceUpdate If true, re-imports and upserts questions even if already populated
     * @return true if import was performed, false if skipped because already up-to-date
     */
    fun initializeIfNeeded(
        context: Context,
        database: EnglishCoachDatabase,
        forceUpdate: Boolean = false
    ): Boolean {
        val dao = database.toeicListeningDao()
        val currentCount = dao.countQuestions()

        if (!forceUpdate && currentCount >= EXPECTED_QUESTION_COUNT) {
            Log.d(TAG, "Question bank already populated with $currentCount questions. Skipping import.")
            return false
        }

        return try {
            context.assets.open(ASSET_FILE_NAME).use { stream ->
                val result = populateFromStream(database, stream)
                result.isSuccess
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to initialize TOEIC question bank from assets", e)
            false
        }
    }

    /**
     * Parses the JSON [inputStream] and inserts materials & questions within a single database transaction.
     * Idempotent: uses OnConflictStrategy.REPLACE to prevent duplicate items.
     * Atomic: rolls back completely if an error occurs.
     */
    fun populateFromStream(
        database: EnglishCoachDatabase,
        inputStream: InputStream
    ): ToeicImportResult {
        return try {
            val jsonText = inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() }
            val rootObj = JSONObject(jsonText)

            val materialsList = parseMaterials(rootObj.optJSONArray("materials"))
            val questionsList = parseQuestions(rootObj.optJSONArray("questions"))

            database.runInTransaction {
                val dao = database.toeicListeningDao()
                if (materialsList.isNotEmpty()) {
                    dao.insertMaterials(materialsList)
                }
                if (questionsList.isNotEmpty()) {
                    dao.insertQuestions(questionsList)
                }
            }

            Log.d(
                TAG,
                "Successfully imported ${materialsList.size} materials and ${questionsList.size} questions."
            )
            ToeicImportResult(
                materialsImported = materialsList.size,
                questionsImported = questionsList.size,
                isSuccess = true
            )
        } catch (e: Exception) {
            Log.e(TAG, "Error importing TOEIC question bank", e)
            ToeicImportResult(
                materialsImported = 0,
                questionsImported = 0,
                isSuccess = false,
                errorMessage = e.message
            )
        }
    }

    private fun parseMaterials(materialsArray: JSONArray?): List<ToeicAudioMaterialEntity> {
        if (materialsArray == null) return emptyList()
        val list = ArrayList<ToeicAudioMaterialEntity>(materialsArray.length())
        for (i in 0 until materialsArray.length()) {
            val obj = materialsArray.getJSONObject(i)
            list.add(
                ToeicAudioMaterialEntity(
                    id = obj.getString("id"),
                    part = obj.getString("part"),
                    title = obj.getString("title"),
                    contextDescription = obj.optString("contextDescription").takeIf { it.isNotBlank() },
                    audioScript = obj.getString("audioScript"),
                    scriptTranslation = obj.getString("scriptTranslation"),
                    audioFileName = obj.optString("audioFileName").takeIf { it.isNotBlank() }
                )
            )
        }
        return list
    }

    private fun parseQuestions(questionsArray: JSONArray?): List<ToeicQuestionEntity> {
        if (questionsArray == null) return emptyList()
        val list = ArrayList<ToeicQuestionEntity>(questionsArray.length())
        for (i in 0 until questionsArray.length()) {
            val obj = questionsArray.getJSONObject(i)
            list.add(
                ToeicQuestionEntity(
                    id = obj.getString("id"),
                    part = obj.getString("part"),
                    materialId = obj.optString("materialId").takeIf { it.isNotBlank() },
                    imageName = obj.optString("imageName").takeIf { it.isNotBlank() },
                    audioScript = obj.getString("audioScript"),
                    audioFileName = obj.optString("audioFileName").takeIf { it.isNotBlank() },
                    prompt = obj.getString("prompt"),
                    options = jsonArrayToStringList(obj.getJSONArray("options")),
                    correctAnswer = obj.getInt("correctAnswer"),
                    promptTranslation = obj.getString("promptTranslation"),
                    optionsTranslation = jsonArrayToStringList(obj.getJSONArray("optionsTranslation")),
                    scriptTranslation = obj.getString("scriptTranslation"),
                    keyClue = obj.getString("keyClue"),
                    optionExplanations = jsonArrayToStringList(obj.getJSONArray("optionExplanations")),
                    difficulty = obj.optInt("difficulty", 1),
                    tags = jsonArrayToStringList(obj.optJSONArray("tags")),
                    questionOrder = obj.optInt("questionOrder", 0),
                    version = obj.optInt("version", 1),
                    isEnabled = obj.optBoolean("isEnabled", true)
                )
            )
        }
        return list
    }

    private fun jsonArrayToStringList(jsonArray: JSONArray?): List<String> {
        if (jsonArray == null) return emptyList()
        val result = ArrayList<String>(jsonArray.length())
        for (i in 0 until jsonArray.length()) {
            result.add(jsonArray.getString(i))
        }
        return result
    }
}
