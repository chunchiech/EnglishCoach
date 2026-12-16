package com.andy.englishcoach.data.model.toeic

/**
 * Definition of TOEIC Listening Parts (Part 1 ~ Part 4).
 * Aligned with iOS TOEICPart model.
 */
enum class ToeicPart(
    val id: String,
    val number: Int,
    val title: String,
    val englishTitle: String,
    val subtitle: String,
    val optionCount: Int
) {
    PART1(
        id = "part1",
        number = 1,
        title = "Part 1 照片描述",
        englishTitle = "Photographs",
        subtitle = "觀察題目圖片，選出最貼切的動作或場景描述",
        optionCount = 4
    ),
    PART2(
        id = "part2",
        number = 2,
        title = "Part 2 應答問題",
        englishTitle = "Question-Response",
        subtitle = "聆聽英文問題，從三個應答中選出最合適的回覆",
        optionCount = 3
    ),
    PART3(
        id = "part3",
        number = 3,
        title = "Part 3 簡短對話",
        englishTitle = "Conversations",
        subtitle = "聆聽多人簡短對話，掌握商務或日常對答重點",
        optionCount = 4
    ),
    PART4(
        id = "part4",
        number = 4,
        title = "Part 4 簡短獨白",
        englishTitle = "Talks",
        subtitle = "聆聽廣播、演講或公告獨白，精準定位細節與意圖",
        optionCount = 4
    );

    companion object {
        fun fromId(id: String): ToeicPart =
            entries.firstOrNull { it.id.equals(id, ignoreCase = true) } ?: PART1
    }
}

/**
 * Practice modes for TOEIC Listening.
 * Aligned with iOS TOEICPracticeMode.
 */
enum class ToeicPracticeMode(
    val id: String,
    val title: String,
    val subtitle: String
) {
    LEARNING(
        id = "learning",
        title = "學習模式",
        subtitle = "即作即答・立即解鎖翻譯與選項逐項解析"
    ),
    TEST(
        id = "test",
        title = "測驗模式",
        subtitle = "模擬考場・交卷後統計成績並複習完整詳解"
    );

    companion object {
        fun fromId(id: String): ToeicPracticeMode =
            entries.firstOrNull { it.id.equals(id, ignoreCase = true) } ?: LEARNING
    }
}
