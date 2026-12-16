package com.andy.englishcoach.reading

data class ReadingBankValidationResult(
    val isValid: Boolean,
    val errors: List<String>
)

/**
 * Integrity validator for TOEIC Reading Part 5–7 question banks.
 * Ensures unique IDs, complete 4-option sets, valid answer indices,
 * non-empty translations/explanations, answer-explanation consistency,
 * Part 6 blank marker alignment, and Part 7 passage/question references.
 */
object ToeicReadingBankValidator {

    private val whitespaceRegex = Regex("\\s+")

    private fun normalize(text: String): String = text.trim().lowercase().replace(whitespaceRegex, " ")

    fun validate(bank: ToeicReadingBank): ReadingBankValidationResult {
        val errors = mutableListOf<String>()
        val seenQuestionIds = mutableSetOf<String>()
        val seenUnitIds = mutableSetOf<String>()
        val seenPassageIds = mutableSetOf<String>()
        val seenPart5Prompts = mutableSetOf<String>()
        val seenPassageBodies = mutableSetOf<String>()

        fun validateQuestion(q: ReadingQuestion, scope: String) {
            if (q.id.isBlank()) {
                errors.add("$scope: blank question ID")
            } else if (!seenQuestionIds.add(q.id)) {
                errors.add("$scope: duplicate question ID '${q.id}'")
            }
            if (q.prompt.isBlank()) {
                errors.add("$scope (${q.id}): blank prompt")
            }
            if (q.options.size != 4) {
                errors.add("$scope (${q.id}): expected 4 options, found ${q.options.size}")
            } else {
                val trimmed = q.options.map { it.trim() }
                if (trimmed.any { it.isBlank() }) {
                    errors.add("$scope (${q.id}): blank option text")
                }
                if (trimmed.map { it.lowercase() }.distinct().size != 4) {
                    errors.add("$scope (${q.id}): duplicate option text")
                }
            }
            if (q.correctAnswer !in 0..3) {
                errors.add("$scope (${q.id}): invalid correctAnswer ${q.correctAnswer}")
            }
            if (q.promptTranslation.isBlank()) {
                errors.add("$scope (${q.id}): missing promptTranslation")
            }
            if (q.explanation.isBlank()) {
                errors.add("$scope (${q.id}): missing explanation")
            }
            if (q.optionExplanations.size != 4 || q.optionExplanations.any { it.isBlank() }) {
                errors.add("$scope (${q.id}): optionExplanations must contain 4 non-blank entries")
            } else if (q.correctAnswer in 0..3) {
                val correctExp = q.optionExplanations[q.correctAnswer]
                if (!correctExp.contains("正確")) {
                    errors.add("$scope (${q.id}): optionExplanations[${q.correctAnswer}] contradicts correctAnswer")
                }
            }
        }

        // Part 5
        bank.part5Questions.forEach { q ->
            if (q.part != ToeicReadingPart.PART5) {
                errors.add("Part5 (${q.id}): mismatched part ${q.part}")
            }
            validateQuestion(q, "Part5")
            if (q.prompt.isNotBlank() && !seenPart5Prompts.add(normalize(q.prompt))) {
                errors.add("Part5 (${q.id}): duplicate prompt text")
            }
        }

        // Part 6
        bank.part6Units.forEach { unit ->
            if (!seenUnitIds.add(unit.id)) {
                errors.add("Part6: duplicate unit ID '${unit.id}'")
            }
            if (unit.passages.size != 1) {
                errors.add("Part6 (${unit.id}): expected 1 passage, found ${unit.passages.size}")
            }
            val passage = unit.passages.firstOrNull()
            if (passage != null) {
                if (!seenPassageIds.add(passage.id)) {
                    errors.add("Part6: duplicate passage ID '${passage.id}'")
                }
                if (passage.body.isBlank() || passage.translationZh.isBlank()) {
                    errors.add("Part6 (${unit.id}): passage body or translation is blank")
                } else if (!seenPassageBodies.add(normalize(passage.body))) {
                    errors.add("Part6 (${unit.id}/${passage.id}): duplicate passage body")
                }
            }
            if (unit.questions.size != 4) {
                errors.add("Part6 (${unit.id}): expected 4 questions, found ${unit.questions.size}")
            }
            unit.questions.forEach { q ->
                if (q.part != ToeicReadingPart.PART6) {
                    errors.add("Part6 (${q.id}): mismatched part ${q.part}")
                }
                validateQuestion(q, "Part6/${unit.id}")
                val blankNo = q.questionNumber
                if (passage != null && blankNo != null && !passage.body.contains("[$blankNo]")) {
                    errors.add("Part6 (${unit.id}/${q.id}): blank marker [$blankNo] not found in passage body")
                }
            }
        }

        // Part 7
        bank.part7Units.forEach { unit ->
            if (!seenUnitIds.add(unit.id)) {
                errors.add("Part7: duplicate unit ID '${unit.id}'")
            }
            val expectedPassageCount = when (unit.passageKind) {
                ReadingPassageKind.SINGLE -> 1
                ReadingPassageKind.DOUBLE -> 2
                ReadingPassageKind.TRIPLE -> 3
            }
            if (unit.passages.size != expectedPassageCount) {
                errors.add("Part7 (${unit.id}): passageKind=${unit.passageKind} expects $expectedPassageCount passages, found ${unit.passages.size}")
            }
            unit.passages.forEach { p ->
                if (!seenPassageIds.add(p.id)) {
                    errors.add("Part7: duplicate passage ID '${p.id}'")
                }
                if (p.body.isBlank() || p.translationZh.isBlank()) {
                    errors.add("Part7 (${unit.id}/${p.id}): passage body or translation is blank")
                } else if (!seenPassageBodies.add(normalize(p.body))) {
                    errors.add("Part7 (${unit.id}/${p.id}): duplicate passage body")
                }
            }
            if (unit.questions.isEmpty()) {
                errors.add("Part7 (${unit.id}): unit has no questions")
            }
            unit.questions.forEach { q ->
                if (q.part != ToeicReadingPart.PART7) {
                    errors.add("Part7 (${q.id}): mismatched part ${q.part}")
                }
                validateQuestion(q, "Part7/${unit.id}")
            }
            if (unit.passageKind != ReadingPassageKind.SINGLE &&
                unit.questions.none { it.category == ToeicReadingCategory.CROSS_TEXT }
            ) {
                errors.add("Part7 (${unit.id}): ${unit.passageKind} unit must include at least one cross_text question")
            }
        }

        return ReadingBankValidationResult(
            isValid = errors.isEmpty(),
            errors = errors
        )
    }
}
