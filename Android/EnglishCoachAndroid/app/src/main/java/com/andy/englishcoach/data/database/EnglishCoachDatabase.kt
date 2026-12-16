package com.andy.englishcoach.data.database

import android.content.Context
import androidx.room.Database
import androidx.room.Room
import androidx.room.RoomDatabase
import androidx.room.TypeConverters
import androidx.room.migration.Migration
import androidx.sqlite.db.SupportSQLiteDatabase
import com.andy.englishcoach.data.database.converter.ToeicTypeConverters
import com.andy.englishcoach.data.database.dao.QuizSessionDao
import com.andy.englishcoach.data.database.dao.ToeicListeningDao
import com.andy.englishcoach.data.database.dao.VocabularyDao
import com.andy.englishcoach.data.database.dao.WordProgressDao
import com.andy.englishcoach.data.database.entity.QuizSessionEntity
import com.andy.englishcoach.data.database.entity.ToeicAudioMaterialEntity
import com.andy.englishcoach.data.database.entity.ToeicQuestionEntity
import com.andy.englishcoach.data.database.entity.ToeicTestResultEntity
import com.andy.englishcoach.data.database.entity.ToeicUnlockedQuestionEntity
import com.andy.englishcoach.data.database.entity.VocabularyEntity
import com.andy.englishcoach.data.database.entity.WordProgressEntity

/**
 * Main Room Database for EnglishCoach Android.
 * Version 1: VocabularyEntity
 * Version 2: Added WordProgressEntity for learning progress and SM-2 spaced repetition
 * Version 3: Added ToeicAudioMaterialEntity, ToeicQuestionEntity, ToeicTestResultEntity for TOEIC Listening Part 1~4
 * Version 4: Added ToeicUnlockedQuestionEntity for permanent question unlocks
 * Version 5: Added QuizSessionEntity for official quiz history & accuracy decoupling
 * Version 6: Added level_id to QuizSessionEntity for level-scoped official quiz accuracy
 */
@Database(
    entities = [
        VocabularyEntity::class,
        WordProgressEntity::class,
        ToeicAudioMaterialEntity::class,
        ToeicQuestionEntity::class,
        ToeicTestResultEntity::class,
        ToeicUnlockedQuestionEntity::class,
        QuizSessionEntity::class
    ],
    version = 6,
    exportSchema = false
)
@TypeConverters(ToeicTypeConverters::class)
abstract class EnglishCoachDatabase : RoomDatabase() {

    abstract fun vocabularyDao(): VocabularyDao
    abstract fun wordProgressDao(): WordProgressDao
    abstract fun toeicListeningDao(): ToeicListeningDao
    abstract fun quizSessionDao(): QuizSessionDao

    companion object {
        const val DATABASE_NAME = "english_coach.db"

        /**
         * Migration from version 1 to 2: introduces word_progress table.
         */
        val MIGRATION_1_2 = object : Migration(1, 2) {
            override fun migrate(db: SupportSQLiteDatabase) {
                db.execSQL(
                    """
                    CREATE TABLE IF NOT EXISTS `word_progress` (
                        `word` TEXT NOT NULL,
                        `learned` INTEGER NOT NULL DEFAULT 0,
                        `learned_date` TEXT,
                        `correct_count` INTEGER NOT NULL DEFAULT 0,
                        `wrong_count` INTEGER NOT NULL DEFAULT 0,
                        `easiness_factor` REAL NOT NULL DEFAULT 2.5,
                        `interval_days` INTEGER NOT NULL DEFAULT 0,
                        `repetition_count` INTEGER NOT NULL DEFAULT 0,
                        `next_review_date` TEXT,
                        PRIMARY KEY(`word`),
                        FOREIGN KEY(`word`) REFERENCES `words`(`word`) ON UPDATE NO ACTION ON DELETE CASCADE
                    )
                    """.trimIndent()
                )
                db.execSQL("CREATE UNIQUE INDEX IF NOT EXISTS `index_word_progress_word` ON `word_progress` (`word`)")
                db.execSQL("CREATE INDEX IF NOT EXISTS `index_word_progress_next_review_date` ON `word_progress` (`next_review_date`)")
                db.execSQL("CREATE INDEX IF NOT EXISTS `index_word_progress_learned` ON `word_progress` (`learned`)")
            }
        }

        /**
         * Migration from version 2 to 3: introduces TOEIC listening tables.
         * Creates: toeic_audio_materials, toeic_questions, and toeic_test_results.
         * Existing vocabulary words and learning progress tables remain 100% intact.
         */
        val MIGRATION_2_3 = object : Migration(2, 3) {
            override fun migrate(db: SupportSQLiteDatabase) {
                db.execSQL(
                    """
                    CREATE TABLE IF NOT EXISTS `toeic_audio_materials` (
                        `id` TEXT NOT NULL,
                        `part` TEXT NOT NULL,
                        `title` TEXT NOT NULL,
                        `context_description` TEXT,
                        `audio_script` TEXT NOT NULL,
                        `script_translation` TEXT NOT NULL,
                        `audio_file_name` TEXT,
                        `audio_duration_ms` INTEGER NOT NULL DEFAULT 0,
                        `created_at` INTEGER NOT NULL DEFAULT 0,
                        PRIMARY KEY(`id`)
                    )
                    """.trimIndent()
                )
                db.execSQL("CREATE INDEX IF NOT EXISTS `index_toeic_audio_materials_part` ON `toeic_audio_materials` (`part`)")

                db.execSQL(
                    """
                    CREATE TABLE IF NOT EXISTS `toeic_questions` (
                        `id` TEXT NOT NULL,
                        `part` TEXT NOT NULL,
                        `material_id` TEXT,
                        `image_name` TEXT,
                        `audio_script` TEXT NOT NULL,
                        `audio_file_name` TEXT,
                        `prompt` TEXT NOT NULL,
                        `options` TEXT NOT NULL,
                        `correct_answer` INTEGER NOT NULL,
                        `prompt_translation` TEXT NOT NULL,
                        `options_translation` TEXT NOT NULL,
                        `script_translation` TEXT NOT NULL,
                        `key_clue` TEXT NOT NULL,
                        `option_explanations` TEXT NOT NULL,
                        `difficulty` INTEGER NOT NULL DEFAULT 1,
                        `tags` TEXT NOT NULL,
                        `question_order` INTEGER NOT NULL DEFAULT 0,
                        `version` INTEGER NOT NULL DEFAULT 1,
                        `is_enabled` INTEGER NOT NULL DEFAULT 1,
                        PRIMARY KEY(`id`),
                        FOREIGN KEY(`material_id`) REFERENCES `toeic_audio_materials`(`id`) ON UPDATE NO ACTION ON DELETE SET NULL
                    )
                    """.trimIndent()
                )
                db.execSQL("CREATE INDEX IF NOT EXISTS `index_toeic_questions_part` ON `toeic_questions` (`part`)")
                db.execSQL("CREATE INDEX IF NOT EXISTS `index_toeic_questions_material_id` ON `toeic_questions` (`material_id`)")

                db.execSQL(
                    """
                    CREATE TABLE IF NOT EXISTS `toeic_test_results` (
                        `id` TEXT NOT NULL,
                        `part` TEXT NOT NULL,
                        `mode` TEXT NOT NULL,
                        `total_count` INTEGER NOT NULL,
                        `correct_count` INTEGER NOT NULL,
                        `timestamp_ms` INTEGER NOT NULL,
                        `answers_json` TEXT NOT NULL,
                        PRIMARY KEY(`id`)
                    )
                    """.trimIndent()
                )
                db.execSQL("CREATE INDEX IF NOT EXISTS `index_toeic_test_results_part` ON `toeic_test_results` (`part`)")
                db.execSQL("CREATE INDEX IF NOT EXISTS `index_toeic_test_results_timestamp_ms` ON `toeic_test_results` (`timestamp_ms`)")
            }
        }

        /**
         * Migration from version 3 to 4: introduces toeic_unlocked_questions table.
         * Stores permanently unlocked TOEIC questions.
         * Existing vocabulary, word_progress, materials, questions, and test results remain 100% intact.
         */
        val MIGRATION_3_4 = object : Migration(3, 4) {
            override fun migrate(db: SupportSQLiteDatabase) {
                db.execSQL(
                    """
                    CREATE TABLE IF NOT EXISTS `toeic_unlocked_questions` (
                        `question_id` TEXT NOT NULL,
                        `part` TEXT NOT NULL,
                        `unlocked_at_ms` INTEGER NOT NULL DEFAULT 0,
                        PRIMARY KEY(`question_id`),
                        FOREIGN KEY(`question_id`) REFERENCES `toeic_questions`(`id`) ON UPDATE NO ACTION ON DELETE CASCADE
                    )
                    """.trimIndent()
                )
                db.execSQL("CREATE INDEX IF NOT EXISTS `index_toeic_unlocked_questions_part` ON `toeic_unlocked_questions` (`part`)")
                db.execSQL("CREATE INDEX IF NOT EXISTS `index_toeic_unlocked_questions_unlocked_at_ms` ON `toeic_unlocked_questions` (`unlocked_at_ms`)")
            }
        }

        /**
         * Migration from version 4 to 5: introduces quiz_sessions table for official quiz history.
         * Creates: quiz_sessions table and its indices.
         * Backward compatibility:
         * - If existing word_progress table has accumulated official quiz results,
         *   synthesizes a legacy migration session ('legacy_session_v4') to preserve existing user accuracy.
         * - If word_progress has zero attempts or is empty, zero rows are inserted.
         * Existing vocabulary, word_progress, materials, questions, test results, and unlocked questions remain 100% intact.
         */
        val MIGRATION_4_5 = object : Migration(4, 5) {
            override fun migrate(db: SupportSQLiteDatabase) {
                db.execSQL(
                    """
                    CREATE TABLE IF NOT EXISTS `quiz_sessions` (
                        `id` TEXT NOT NULL,
                        `quiz_type` TEXT NOT NULL,
                        `timestamp_ms` INTEGER NOT NULL,
                        `date` TEXT NOT NULL,
                        `correct_count` INTEGER NOT NULL,
                        `wrong_count` INTEGER NOT NULL,
                        `total_count` INTEGER NOT NULL,
                        PRIMARY KEY(`id`)
                    )
                    """.trimIndent()
                )
                db.execSQL("CREATE INDEX IF NOT EXISTS `index_quiz_sessions_quiz_type` ON `quiz_sessions` (`quiz_type`)")
                db.execSQL("CREATE INDEX IF NOT EXISTS `index_quiz_sessions_date` ON `quiz_sessions` (`date`)")
                db.execSQL("CREATE INDEX IF NOT EXISTS `index_quiz_sessions_timestamp_ms` ON `quiz_sessions` (`timestamp_ms`)")

                // Synthesize legacy official quiz history from existing word_progress if any valid quiz attempts exist
                db.execSQL(
                    """
                    INSERT OR IGNORE INTO `quiz_sessions` (`id`, `quiz_type`, `timestamp_ms`, `date`, `correct_count`, `wrong_count`, `total_count`)
                    SELECT 'legacy_session_v4', 'LEGACY_MIGRATION', 0, 'legacy',
                           SUM(correct_count),
                           SUM(wrong_count),
                           (SUM(correct_count) + SUM(wrong_count))
                    FROM word_progress
                    GROUP BY 'legacy_group'
                    HAVING (SUM(correct_count) + SUM(wrong_count)) > 0
                    """.trimIndent()
                )
            }
        }

        /**
         * Migration from version 5 to 6: adds level_id column and indices to quiz_sessions
         * for strict TOEIC level isolation in official quiz accuracy calculations.
         * Existing quiz_sessions records (including legacy_session_v4) maintain level_id = NULL,
         * ensuring legacy summaries remain separated and do not pollute per-level official metrics.
         */
        val MIGRATION_5_6 = object : Migration(5, 6) {
            override fun migrate(db: SupportSQLiteDatabase) {
                db.execSQL("ALTER TABLE `quiz_sessions` ADD COLUMN `level_id` TEXT")
                db.execSQL("CREATE INDEX IF NOT EXISTS `index_quiz_sessions_level_id` ON `quiz_sessions` (`level_id`)")
                db.execSQL("CREATE INDEX IF NOT EXISTS `index_quiz_sessions_level_id_quiz_type` ON `quiz_sessions` (`level_id`, `quiz_type`)")
            }
        }

        /**
         * List of all active migrations.
         */
        val ALL_MIGRATIONS: Array<Migration> = arrayOf(MIGRATION_1_2, MIGRATION_2_3, MIGRATION_3_4, MIGRATION_4_5, MIGRATION_5_6)

        @Volatile
        private var INSTANCE: EnglishCoachDatabase? = null

        fun getInstance(context: Context): EnglishCoachDatabase {
            return INSTANCE ?: synchronized(this) {
                INSTANCE ?: buildDatabase(context).also { INSTANCE = it }
            }
        }

        fun buildDatabase(context: Context): EnglishCoachDatabase {
            return Room.databaseBuilder(
                context.applicationContext,
                EnglishCoachDatabase::class.java,
                DATABASE_NAME
            )
                .addMigrations(*ALL_MIGRATIONS)
                .build()
        }

        fun buildInMemoryDatabase(context: Context): EnglishCoachDatabase {
            return Room.inMemoryDatabaseBuilder(
                context.applicationContext,
                EnglishCoachDatabase::class.java
            )
                .allowMainThreadQueries()
                .build()
        }
    }
}
