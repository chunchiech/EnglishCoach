import Foundation

// MARK: - Cross-Platform TOEIC Reading Bank JSON Loader & Validator (M8-A)

public struct TOEICReadingBankJSONPayload: Codable {
    public let schemaVersion: Int
    public let contentNotice: String
    public let part5Questions: [TOEICReadingQuestionJSON]
    public let part6Units: [TOEICReadingUnitJSON]
    public let part7Units: [TOEICReadingUnitJSON]
}

public struct TOEICReadingPassageJSON: Codable {
    public let id: String
    public let type: String
    public let title: String
    public let body: String
    public let translationZh: String
    public let difficulty: Int?
}

public struct TOEICReadingQuestionJSON: Codable {
    public let id: String
    public let part: String
    public let category: String
    public let passageGroupId: String?
    public let questionNumber: Int?
    public let prompt: String
    public let options: [String]
    public let correctAnswer: Int
    public let promptTranslation: String
    public let optionsTranslation: [String]
    public let explanation: String
    public let optionExplanations: [String]
    public let difficulty: Int?
    public let tags: [String]?
    public let isSentenceInsertion: Bool?
}

public struct TOEICReadingUnitJSON: Codable {
    public let id: String
    public let part: String
    public let title: String?
    public let passageKind: String
    public let passages: [TOEICReadingPassageJSON]
    public let questions: [TOEICReadingQuestionJSON]
}

public struct LoadedTOEICReadingBank {
    public let schemaVersion: Int
    public let contentNotice: String
    public let part5Questions: [TOEICReadingQuestion]
    public let part6Units: [TOEICReadingUnit]
    public let part7Units: [TOEICReadingUnit]
    
    public var allQuestions: [TOEICReadingQuestion] {
        part5Questions + part6Units.flatMap { $0.questions } + part7Units.flatMap { $0.questions }
    }
}

public struct TOEICReadingBankValidationResult {
    public let isValid: Bool
    public let errors: [String]
}

public enum TOEICReadingBankJSONLoader {
    public static let defaultResourceName = "toeic_reading_bank"
    
    public static func loadFromBundle(_ bundle: Bundle = .main) -> LoadedTOEICReadingBank? {
        let candidateBundles: [Bundle] = [bundle, Bundle(for: TOEICReadingBank.self)]
        var data: Data? = nil
        
        for b in candidateBundles {
            if let url = b.url(forResource: defaultResourceName, withExtension: "json"),
               let loaded = try? Data(contentsOf: url) {
                data = loaded
                break
            }
        }
        
        guard let jsonData = data else { return nil }
        return try? decode(from: jsonData)
    }
    
    public static func decode(from data: Data) throws -> LoadedTOEICReadingBank {
        let payload = try JSONDecoder().decode(TOEICReadingBankJSONPayload.self, from: data)
        
        let p5 = payload.part5Questions.map { mapQuestion($0, fallbackPart: .part5) }
        let p6 = payload.part6Units.map { mapUnit($0, fallbackPart: .part6) }
        let p7 = payload.part7Units.map { mapUnit($0, fallbackPart: .part7) }
        
        return LoadedTOEICReadingBank(
            schemaVersion: payload.schemaVersion,
            contentNotice: payload.contentNotice,
            part5Questions: p5,
            part6Units: p6,
            part7Units: p7
        )
    }
    
    private static func mapQuestion(_ dto: TOEICReadingQuestionJSON, fallbackPart: TOEICReadingPart) -> TOEICReadingQuestion {
        let part = TOEICReadingPart(rawValue: dto.part) ?? fallbackPart
        let category = TOEICReadingCategory(rawValue: dto.category) ?? .businessVocabulary
        return TOEICReadingQuestion(
            id: dto.id,
            part: part,
            category: category,
            passageGroupId: dto.passageGroupId,
            questionNumber: dto.questionNumber,
            prompt: dto.prompt,
            options: dto.options,
            correctAnswer: dto.correctAnswer,
            promptTranslation: dto.promptTranslation,
            optionsTranslation: dto.optionsTranslation,
            explanation: dto.explanation,
            optionExplanations: dto.optionExplanations,
            difficulty: dto.difficulty ?? 1,
            tags: dto.tags ?? [],
            isSentenceInsertion: dto.isSentenceInsertion ?? false
        )
    }
    
    private static func mapUnit(_ dto: TOEICReadingUnitJSON, fallbackPart: TOEICReadingPart) -> TOEICReadingUnit {
        let part = TOEICReadingPart(rawValue: dto.part) ?? fallbackPart
        let setType = ReadingPassageSetType(rawValue: dto.passageKind) ?? .single
        let passages = dto.passages.map { p in
            ReadingPassageItem(
                id: p.id,
                passageGroupId: dto.id,
                type: ReadingPassageType(rawValue: p.type) ?? .notice,
                title: p.title,
                body: p.body,
                translationZh: p.translationZh,
                difficulty: p.difficulty ?? 1
            )
        }
        let questions = dto.questions.map { mapQuestion($0, fallbackPart: part) }
        return TOEICReadingUnit(
            id: dto.id,
            part: part,
            title: dto.title,
            passageSetType: setType,
            passages: passages,
            questions: questions
        )
    }
}

public enum TOEICReadingBankValidator {
    private static func normalize(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }
    
    public static func validate(
        part5Questions: [TOEICReadingQuestion],
        part6Units: [TOEICReadingUnit],
        part7Units: [TOEICReadingUnit]
    ) -> TOEICReadingBankValidationResult {
        var errors: [String] = []
        var seenQuestionIDs = Set<String>()
        var seenUnitIDs = Set<String>()
        var seenPassageIDs = Set<String>()
        var seenPart5Prompts = Set<String>()
        var seenPassageBodies = Set<String>()
        
        func validateQuestion(_ q: TOEICReadingQuestion, scope: String) {
            if q.id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                errors.append("\(scope): blank question ID")
            } else if !seenQuestionIDs.insert(q.id).inserted {
                errors.append("\(scope): duplicate question ID '\(q.id)'")
            }
            if q.prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                errors.append("\(scope) (\(q.id)): blank prompt")
            }
            if q.options.count != 4 {
                errors.append("\(scope) (\(q.id)): expected 4 options, found \(q.options.count)")
            } else {
                let normalizedOpts = q.options.map { normalize($0) }
                if normalizedOpts.contains(where: { $0.isEmpty }) {
                    errors.append("\(scope) (\(q.id)): blank option text")
                }
                if Set(normalizedOpts).count != 4 {
                    errors.append("\(scope) (\(q.id)): duplicate option text")
                }
            }
            if !(0...3).contains(q.correctAnswer) {
                errors.append("\(scope) (\(q.id)): invalid correctAnswer \(q.correctAnswer)")
            }
            if q.promptTranslation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                errors.append("\(scope) (\(q.id)): missing promptTranslation")
            }
            if q.explanation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                errors.append("\(scope) (\(q.id)): missing explanation")
            }
            if q.optionExplanations.count != 4 || q.optionExplanations.contains(where: { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                errors.append("\(scope) (\(q.id)): optionExplanations must contain 4 non-blank entries")
            } else if (0...3).contains(q.correctAnswer) {
                if !q.optionExplanations[q.correctAnswer].contains("正確") {
                    errors.append("\(scope) (\(q.id)): optionExplanations[\(q.correctAnswer)] contradicts correctAnswer")
                }
            }
            if q.optionsTranslation.count != 4 || q.optionsTranslation.contains(where: { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                errors.append("\(scope) (\(q.id)): optionsTranslation must contain 4 non-blank entries")
            }
        }
        
        // Part 5
        for q in part5Questions {
            if q.part != .part5 {
                errors.append("Part5 (\(q.id)): mismatched part \(q.part.rawValue)")
            }
            validateQuestion(q, scope: "Part5")
            let normPrompt = normalize(q.prompt)
            if !normPrompt.isEmpty && !seenPart5Prompts.insert(normPrompt).inserted {
                errors.append("Part5 (\(q.id)): duplicate prompt text")
            }
        }
        
        // Part 6
        for unit in part6Units {
            if !seenUnitIDs.insert(unit.id).inserted {
                errors.append("Part6: duplicate unit ID '\(unit.id)'")
            }
            if unit.passages.count != 1 {
                errors.append("Part6 (\(unit.id)): expected 1 passage, found \(unit.passages.count)")
            }
            if let passage = unit.passages.first {
                if !seenPassageIDs.insert(passage.id).inserted {
                    errors.append("Part6: duplicate passage ID '\(passage.id)'")
                }
                if passage.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                    (passage.translationZh?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true) {
                    errors.append("Part6 (\(unit.id)): passage body or translation is blank")
                } else if !seenPassageBodies.insert(normalize(passage.body)).inserted {
                    errors.append("Part6 (\(unit.id)/\(passage.id)): duplicate passage body")
                }
                for q in unit.questions {
                    if let qNum = q.questionNumber, !passage.body.contains("[\(qNum)]") {
                        errors.append("Part6 (\(unit.id)/\(q.id)): blank marker [\(qNum)] missing in body")
                    }
                }
            }
            if unit.questions.count != 4 {
                errors.append("Part6 (\(unit.id)): expected 4 questions, found \(unit.questions.count)")
            }
            for q in unit.questions {
                if q.part != .part6 {
                    errors.append("Part6 (\(q.id)): mismatched part \(q.part.rawValue)")
                }
                validateQuestion(q, scope: "Part6/\(unit.id)")
            }
        }
        
        // Part 7
        for unit in part7Units {
            if !seenUnitIDs.insert(unit.id).inserted {
                errors.append("Part7: duplicate unit ID '\(unit.id)'")
            }
            let expectedPassages: Int
            switch unit.resolvedSetType {
            case .single: expectedPassages = 1
            case .double: expectedPassages = 2
            case .triple: expectedPassages = 3
            }
            if unit.passages.count != expectedPassages {
                errors.append("Part7 (\(unit.id)): expected \(expectedPassages) passages for \(unit.resolvedSetType.rawValue), found \(unit.passages.count)")
            }
            for p in unit.passages {
                if !seenPassageIDs.insert(p.id).inserted {
                    errors.append("Part7: duplicate passage ID '\(p.id)'")
                }
                if p.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                    (p.translationZh?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true) {
                    errors.append("Part7 (\(unit.id)/\(p.id)): passage body or translation is blank")
                } else if !seenPassageBodies.insert(normalize(p.body)).inserted {
                    errors.append("Part7 (\(unit.id)/\(p.id)): duplicate passage body")
                }
            }
            if unit.questions.isEmpty {
                errors.append("Part7 (\(unit.id)): unit has no questions")
            }
            for q in unit.questions {
                if q.part != .part7 {
                    errors.append("Part7 (\(q.id)): mismatched part \(q.part.rawValue)")
                }
                validateQuestion(q, scope: "Part7/\(unit.id)")
            }
            if unit.resolvedSetType != .single && !unit.questions.contains(where: { $0.category == .crossTextConnection }) {
                errors.append("Part7 (\(unit.id)): \(unit.resolvedSetType.rawValue) unit missing cross_text question")
            }
        }
        
        return TOEICReadingBankValidationResult(isValid: errors.isEmpty, errors: errors)
    }
}
