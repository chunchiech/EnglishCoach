import Foundation

// MARK: - TOEIC Listening Material Repository (聽力教材資料庫)

public final class TOEICListeningBank {
    public static let shared = TOEICListeningBank()
    
    private var materials: [TOEICListeningMaterial] = []
    
    public init() {
        loadAllMaterials()
    }
    
    // MARK: - Public Accessors
    
    public func getMaterials(for part: TOEICListeningPart) -> [TOEICListeningMaterial] {
        return materials.filter { $0.part == part && $0.isActive }.sorted { $0.sortOrder < $1.sortOrder }
    }
    
    public func getMaterial(by id: String) -> TOEICListeningMaterial? {
        return materials.first { $0.id == id }
    }
    
    public func getAllMaterials() -> [TOEICListeningMaterial] {
        return materials.filter { $0.isActive }.sorted { $0.sortOrder < $1.sortOrder }
    }
    
    public var totalMaterialsCount: Int {
        materials.filter { $0.isActive }.count
    }
    
    public func count(for part: TOEICListeningPart) -> Int {
        materials.filter { $0.part == part && $0.isActive }.count
    }
    
    // MARK: - Material Loader
    
    private func loadAllMaterials() {
        var list: [TOEICListeningMaterial] = []
        var order = 1
        
        // --- 1. Load Part 1: Photographs (25 items) ---
        let p1Questions = TOEICPart1Data.loadQuestions()
        for (idx, q) in p1Questions.enumerated() {
            var sentences: [TOEICListeningSentence] = []
            for (sIdx, opt) in q.options.enumerated() {
                let trans = sIdx < q.optionsTranslation.count ? q.optionsTranslation[sIdx] : ""
                let speakerLabel: String
                switch sIdx {
                case 0: speakerLabel = "(A)"
                case 1: speakerLabel = "(B)"
                case 2: speakerLabel = "(C)"
                default: speakerLabel = "(D)"
                }
                sentences.append(
                    TOEICListeningSentence(
                        id: "\(q.id)_s\(sIdx)",
                        index: sIdx,
                        speaker: speakerLabel,
                        englishText: opt,
                        chineseTranslation: trans
                    )
                )
            }
            
            let topicTag = q.tags.first ?? "日常商務"
            let material = TOEICListeningMaterial(
                id: q.id,
                part: .part1,
                title: "照片描述 #\(idx + 1)・\(topicTag)",
                topic: topicTag,
                fullTranscript: q.audioScript,
                fullTranslation: q.scriptTranslation,
                audioIdentifier: "toeic_\(q.id)",
                audioGenerationStatus: .synthesized,
                imageName: q.imageName,
                sortOrder: order,
                isActive: true,
                sentences: sentences,
                keyClue: q.keyClue
            )
            list.append(material)
            order += 1
        }
        
        // --- 2. Load Part 2: Question and Response (25 items) ---
        let p2Questions = TOEICPart2Data.loadQuestions()
        for (idx, q) in p2Questions.enumerated() {
            var sentences: [TOEICListeningSentence] = []
            
            // Extract question prompt and responses
            let rawLines = q.audioScript.components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            let transLines = q.scriptTranslation.components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            
            for (sIdx, line) in rawLines.enumerated() {
                let trans = sIdx < transLines.count ? transLines[sIdx] : ""
                let speaker: String?
                if line.hasPrefix("Question:") {
                    speaker = "問句"
                } else if line.hasPrefix("(A)") {
                    speaker = "(A)"
                } else if line.hasPrefix("(B)") {
                    speaker = "(B)"
                } else if line.hasPrefix("(C)") {
                    speaker = "(C)"
                } else {
                    speaker = nil
                }
                
                sentences.append(
                    TOEICListeningSentence(
                        id: "\(q.id)_s\(sIdx)",
                        index: sIdx,
                        speaker: speaker,
                        englishText: line,
                        chineseTranslation: trans
                    )
                )
            }
            
            let topicTag = q.tags.first ?? "職場問答"
            let material = TOEICListeningMaterial(
                id: q.id,
                part: .part2,
                title: "應答問題 #\(idx + 1)・\(topicTag)",
                topic: topicTag,
                fullTranscript: q.audioScript,
                fullTranslation: q.scriptTranslation,
                audioIdentifier: "toeic_\(q.id)",
                audioGenerationStatus: .synthesized,
                imageName: nil,
                sortOrder: order,
                isActive: true,
                sentences: sentences,
                keyClue: q.keyClue
            )
            list.append(material)
            order += 1
        }
        
        // --- 3. Load Part 3: Conversations (9 dialogue groups) ---
        let p3Groups = TOEICPart3Data.loadGroups()
        for (idx, g) in p3Groups.enumerated() {
            let scriptLines = g.script.components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            let transLines = g.scriptTranslation.components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            
            var sentences: [TOEICListeningSentence] = []
            for (sIdx, line) in scriptLines.enumerated() {
                let trans = sIdx < transLines.count ? transLines[sIdx] : ""
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                let speaker: String?
                let contentText: String
                
                if trimmed.hasPrefix("Man:") {
                    speaker = "男聲"
                    contentText = String(trimmed.dropFirst(4)).trimmingCharacters(in: .whitespaces)
                } else if trimmed.hasPrefix("Woman:") {
                    speaker = "女聲"
                    contentText = String(trimmed.dropFirst(6)).trimmingCharacters(in: .whitespaces)
                } else {
                    speaker = nil
                    contentText = trimmed
                }
                
                sentences.append(
                    TOEICListeningSentence(
                        id: "\(g.id)_s\(sIdx)",
                        index: sIdx,
                        speaker: speaker,
                        englishText: contentText,
                        chineseTranslation: trans
                    )
                )
            }
            
            let material = TOEICListeningMaterial(
                id: g.id,
                part: .part3,
                title: "\(g.title)",
                topic: "商務對話 #\(idx + 1)",
                fullTranscript: g.script,
                fullTranslation: g.scriptTranslation,
                audioIdentifier: "toeic_\(g.id)",
                audioGenerationStatus: .synthesized,
                imageName: nil,
                sortOrder: order,
                isActive: true,
                sentences: sentences,
                keyClue: g.contextDescription
            )
            list.append(material)
            order += 1
        }
        
        // --- 4. Load Part 4: Talks (9 monologue groups) ---
        let p4Groups = TOEICPart4Data.loadGroups()
        for (idx, g) in p4Groups.enumerated() {
            // Split talk into sentences by period
            let scriptSentences = splitIntoSentences(g.script)
            let transSentences = splitIntoSentences(g.scriptTranslation)
            
            var sentences: [TOEICListeningSentence] = []
            for (sIdx, sent) in scriptSentences.enumerated() {
                let trans = sIdx < transSentences.count ? transSentences[sIdx] : ""
                sentences.append(
                    TOEICListeningSentence(
                        id: "\(g.id)_s\(sIdx)",
                        index: sIdx,
                        speaker: "講者",
                        englishText: sent,
                        chineseTranslation: trans
                    )
                )
            }
            
            let material = TOEICListeningMaterial(
                id: g.id,
                part: .part4,
                title: "\(g.title)",
                topic: "短篇獨白 #\(idx + 1)",
                fullTranscript: g.script,
                fullTranslation: g.scriptTranslation,
                audioIdentifier: "toeic_\(g.id)",
                audioGenerationStatus: .synthesized,
                imageName: nil,
                sortOrder: order,
                isActive: true,
                sentences: sentences,
                keyClue: g.contextDescription
            )
            list.append(material)
            order += 1
        }
        
        self.materials = list
    }
    
    private func splitIntoSentences(_ text: String) -> [String] {
        let clean = text.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespaces)
        guard !clean.isEmpty else { return [] }
        
        // Split on sentence-ending punctuation (., !, ?, 。, ！, ？)
        var result: [String] = []
        var current = ""
        for char in clean {
            current.append(char)
            if char == "." || char == "!" || char == "?" || char == "。" || char == "！" || char == "？" {
                let trimmed = current.trimmingCharacters(in: .whitespaces)
                if !trimmed.isEmpty {
                    result.append(trimmed)
                }
                current = ""
            }
        }
        let remaining = current.trimmingCharacters(in: .whitespaces)
        if !remaining.isEmpty {
            result.append(remaining)
        }
        return result
    }
}
