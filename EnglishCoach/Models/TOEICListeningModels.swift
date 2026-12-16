import Foundation

// MARK: - TOEIC Listening Part Definition

public enum TOEICListeningPart: String, CaseIterable, Identifiable, Codable {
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
    
    public var shortTitle: String {
        switch self {
        case .part1: return "Part 1"
        case .part2: return "Part 2"
        case .part3: return "Part 3"
        case .part4: return "Part 4"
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
        case .part1: return "聆聽四個描述句，掌握照片動作與場景細節"
        case .part2: return "聆聽英文問句，掌握自然對答與情境回應"
        case .part3: return "聆聽多人簡短商務對話，支援完整與逐句跟讀"
        case .part4: return "聆聽廣播、留言或演講，支援完整與逐句精聽"
        }
    }
    
    public var iconName: String {
        switch self {
        case .part1: return "photo.on.rectangle.angled"
        case .part2: return "bubble.left.and.exclamationmark.bubble.right.fill"
        case .part3: return "person.2.wave.2.fill"
        case .part4: return "megaphone.fill"
        }
    }
}

// MARK: - Audio Generation Status

public enum AudioGenerationStatus: String, Codable {
    case ready = "ready"               // Bundled or pre-rendered audio ready
    case synthesized = "synthesized"   // Local speech synthesis available
    case pending = "pending"           // Audio pending generation
    
    public var localizedDescription: String {
        switch self {
        case .ready: return "英文聽力"
        case .synthesized: return "英文聽力"
        case .pending: return "待生成"
        }
    }
}

// MARK: - Sentence Level Model (For Part 3 & 4 sentence-by-sentence learning)

public struct TOEICListeningSentence: Identifiable, Codable, Equatable {
    public let id: String
    public let index: Int
    public let speaker: String?          // e.g. "Man", "Woman", "(A)", "(B)", "Question"
    public let englishText: String       // e.g. "He is presenting data on a whiteboard."
    public let chineseTranslation: String // e.g. "他正在白板前展示數據資料。"
    
    public init(
        id: String = UUID().uuidString,
        index: Int,
        speaker: String? = nil,
        englishText: String,
        chineseTranslation: String
    ) {
        self.id = id
        self.index = index
        self.speaker = speaker
        self.englishText = englishText.trimmingCharacters(in: .whitespacesAndNewlines)
        self.chineseTranslation = chineseTranslation.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - Listening Material Model (純學習教材，非測驗模型)

public struct TOEICListeningMaterial: Identifiable, Codable, Equatable {
    public let id: String
    public let part: TOEICListeningPart
    public let title: String
    public let topic: String
    public let fullTranscript: String
    public let fullTranslation: String
    public let audioIdentifier: String
    public let audioGenerationStatus: AudioGenerationStatus
    public let imageName: String?
    public let sortOrder: Int
    public let isActive: Bool
    public let sentences: [TOEICListeningSentence]
    public let keyClue: String?
    
    public init(
        id: String,
        part: TOEICListeningPart,
        title: String,
        topic: String,
        fullTranscript: String,
        fullTranslation: String,
        audioIdentifier: String,
        audioGenerationStatus: AudioGenerationStatus = .synthesized,
        imageName: String? = nil,
        sortOrder: Int,
        isActive: Bool = true,
        sentences: [TOEICListeningSentence] = [],
        keyClue: String? = nil
    ) {
        self.id = id
        self.part = part
        self.title = title
        self.topic = topic
        self.fullTranscript = fullTranscript
        self.fullTranslation = fullTranslation
        self.audioIdentifier = audioIdentifier
        self.audioGenerationStatus = audioGenerationStatus
        self.imageName = imageName
        self.sortOrder = sortOrder
        self.isActive = isActive
        self.sentences = sentences
        self.keyClue = keyClue
    }
}
