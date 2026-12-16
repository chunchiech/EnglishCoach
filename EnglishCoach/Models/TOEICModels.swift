import Foundation

// MARK: - TOEIC Part Definition

public enum TOEICPart: String, CaseIterable, Identifiable, Codable {
    case part1 = "part1"
    case part2 = "part2"
    case part3 = "part3"
    case part4 = "part4"
    
    public var id: String { rawValue }
    
    public var number: Int {
        switch self {
        case .part1: return 1
        case .part2: return 2
        case .part3: return 3
        case .part4: return 4
        }
    }
    
    public var title: String {
        switch self {
        case .part1: return "Part 1 照片描述"
        case .part2: return "Part 2 應答問題"
        case .part3: return "Part 3 簡短對話"
        case .part4: return "Part 4 簡短獨白"
        }
    }
    
    public var englishTitle: String {
        switch self {
        case .part1: return "Photographs"
        case .part2: return "Question-Response"
        case .part3: return "Conversations"
        case .part4: return "Talks"
        }
    }
    
    public var subtitle: String {
        switch self {
        case .part1: return "觀察題目圖片，選出最貼切的動作或場景描述"
        case .part2: return "聆聽英文問題，從三個應答中選出最合適的回覆"
        case .part3: return "聆聽多人簡短對話，掌握商務或日常對答重點"
        case .part4: return "聆聽廣播、演講或公告獨白，精準定位細節與意圖"
        }
    }
    
    public var systemIcon: String {
        switch self {
        case .part1: return "photo.on.rectangle.angled"
        case .part2: return "bubble.left.and.exclamationmark.bubble.right.fill"
        case .part3: return "person.2.wave.2.fill"
        case .part4: return "megaphone.fill"
        }
    }
    
    public var optionCount: Int {
        switch self {
        case .part2: return 3 // Part 2 only has A, B, C
        default: return 4    // Part 1, 3, 4 have A, B, C, D
        }
    }
}

// MARK: - Practice Mode

public enum TOEICPracticeMode: String, CaseIterable, Identifiable, Codable {
    case learning = "learning"
    case test = "test"
    
    public var id: String { rawValue }
    
    public var title: String {
        switch self {
        case .learning: return "學習模式"
        case .test: return "測驗模式"
        }
    }
    
    public var subtitle: String {
        switch self {
        case .learning: return "即作即答・立即解鎖翻譯與選項逐項解析"
        case .test: return "模擬考場・交卷後統計成績並複習完整詳解"
        }
    }
    
    public var systemIcon: String {
        switch self {
        case .learning: return "lightbulb.fill"
        case .test: return "timer"
        }
    }
}

// MARK: - Question Model

public struct TOEICQuestion: Identifiable, Codable, Equatable {
    public let id: String
    public let part: TOEICPart
    public let questionGroupId: String?
    
    /// Optional image identifier/asset name (Primarily for Part 1)
    public let imageName: String?
    
    /// The spoken dialogue, question, or options audio script
    public let audioScript: String
    
    /// Optional bundled audio file name (if present)
    public let audioFileName: String?
    
    /// Written question prompt (e.g. "What is the problem?", or placeholder for Part 1/2)
    public let prompt: String
    
    /// Answer choices (A, B, C, D or A, B, C for Part 2)
    public let options: [String]
    
    /// Zero-based index of correct option (0 = A, 1 = B, 2 = C, 3 = D)
    public let correctAnswer: Int
    
    /// Traditional Chinese translation of prompt
    public let promptTranslation: String
    
    /// Traditional Chinese translations for each option
    public let optionsTranslation: [String]
    
    /// Traditional Chinese translation of dialogue/talk/audio script
    public let scriptTranslation: String
    
    /// Key clues, core strategy, and reasoning explanation
    public let keyClue: String
    
    /// Detailed breakdown explaining why each option is correct or incorrect
    public let optionExplanations: [String]
    
    /// Difficulty rating: 1 = Basic (550+), 2 = Intermediate (750+), 3 = Advanced (860+)
    public let difficulty: Int
    
    /// Topic or situation tags (e.g. ["Office", "Travel", "Dining"])
    public let tags: [String]
    
    public init(
        id: String,
        part: TOEICPart,
        questionGroupId: String? = nil,
        imageName: String? = nil,
        audioScript: String,
        audioFileName: String? = nil,
        prompt: String,
        options: [String],
        correctAnswer: Int,
        promptTranslation: String,
        optionsTranslation: [String],
        scriptTranslation: String,
        keyClue: String,
        optionExplanations: [String],
        difficulty: Int = 1,
        tags: [String] = []
    ) {
        self.id = id
        self.part = part
        self.questionGroupId = questionGroupId
        self.imageName = imageName
        self.audioScript = audioScript
        self.audioFileName = audioFileName
        self.prompt = prompt
        self.options = options
        self.correctAnswer = correctAnswer
        self.promptTranslation = promptTranslation
        self.optionsTranslation = optionsTranslation
        self.scriptTranslation = scriptTranslation
        self.keyClue = keyClue
        self.optionExplanations = optionExplanations
        self.difficulty = difficulty
        self.tags = tags
    }
}

// MARK: - Question Group (For Part 3 & Part 4 Sets)

public struct TOEICQuestionGroup: Identifiable, Codable, Equatable {
    public let id: String
    public let part: TOEICPart
    public let title: String
    public let contextDescription: String?
    public let script: String
    public let scriptTranslation: String
    public let audioFileName: String?
    public let questions: [TOEICQuestion]
    
    public init(
        id: String,
        part: TOEICPart,
        title: String,
        contextDescription: String? = nil,
        script: String,
        scriptTranslation: String,
        audioFileName: String? = nil,
        questions: [TOEICQuestion]
    ) {
        self.id = id
        self.part = part
        self.title = title
        self.contextDescription = contextDescription
        self.script = script
        self.scriptTranslation = scriptTranslation
        self.audioFileName = audioFileName
        self.questions = questions
    }
}

// MARK: - Test Result / History Model

public struct TOEICTestResult: Identifiable, Codable, Equatable {
    public let id: UUID
    public let part: TOEICPart
    public let mode: TOEICPracticeMode
    public let totalCount: Int
    public let correctCount: Int
    public let timestamp: Date
    public let answers: [String: Int] // questionId -> selectedIndex
    
    public var scorePercentage: Int {
        guard totalCount > 0 else { return 0 }
        return Int((Double(correctCount) / Double(totalCount) * 100).rounded())
    }
    
    public init(
        id: UUID = UUID(),
        part: TOEICPart,
        mode: TOEICPracticeMode,
        totalCount: Int,
        correctCount: Int,
        timestamp: Date = Date(),
        answers: [String: Int] = [:]
    ) {
        self.id = id
        self.part = part
        self.mode = mode
        self.totalCount = totalCount
        self.correctCount = correctCount
        self.timestamp = timestamp
        self.answers = answers
    }
}
