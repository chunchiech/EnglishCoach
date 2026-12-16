import Foundation

// MARK: - TOEIC Reading Bank (中央閱讀題庫管理器)

public final class TOEICReadingBank {
    public static let shared = TOEICReadingBank()
    
    private var questionsByPart: [TOEICReadingPart: [TOEICReadingQuestion]] = [:]
    private var unitsByPart: [TOEICReadingPart: [TOEICReadingUnit]] = [:]
    public private(set) var contentNotice: String = "Original TOEIC-style practice items authored for EnglishCoach. Not official ETS exam questions."
    public private(set) var isLoadedFromJSON: Bool = false
    
    public init(bundle: Bundle = .main) {
        loadAllQuestions(bundle: bundle)
    }
    
    // MARK: - Public Accessors
    
    public func getQuestions(for part: TOEICReadingPart) -> [TOEICReadingQuestion] {
        return questionsByPart[part] ?? []
    }
    
    public func getUnits(for part: TOEICReadingPart) -> [TOEICReadingUnit] {
        return unitsByPart[part] ?? []
    }
    
    public func getUnit(by id: String) -> TOEICReadingUnit? {
        for list in unitsByPart.values {
            if let u = list.first(where: { $0.id == id }) {
                return u
            }
        }
        return nil
    }
    
    public func getPassage(by id: String) -> ReadingPassageItem? {
        for list in unitsByPart.values {
            for unit in list {
                if let p = unit.passages.first(where: { $0.id == id }) {
                    return p
                }
            }
        }
        return nil
    }
    
    public func getQuestion(by id: String) -> TOEICReadingQuestion? {
        for list in questionsByPart.values {
            if let q = list.first(where: { $0.id == id }) {
                return q
            }
        }
        return nil
    }
    
    public func getUnit(containingQuestionId questionId: String) -> TOEICReadingUnit? {
        for list in unitsByPart.values {
            if let unit = list.first(where: { u in u.questions.contains(where: { $0.id == questionId }) }) {
                return unit
            }
        }
        return nil
    }
    
    public func getPassages(forQuestionId questionId: String) -> [ReadingPassageItem] {
        return getUnit(containingQuestionId: questionId)?.passages ?? []
    }
    
    public func getPart(forQuestionId questionId: String) -> TOEICReadingPart? {
        return getQuestion(by: questionId)?.part
    }
    
    public func validateCurrentBank() -> TOEICReadingBankValidationResult {
        return TOEICReadingBankValidator.validate(
            part5Questions: getQuestions(for: .part5),
            part6Units: getUnits(for: .part6),
            part7Units: getUnits(for: .part7)
        )
    }
    
    public func getQuestions(for category: TOEICReadingCategory) -> [TOEICReadingQuestion] {
        return getAllQuestions().filter { $0.category == category }
    }
    
    public func getQuestions(for part: TOEICReadingPart, category: TOEICReadingCategory) -> [TOEICReadingQuestion] {
        return getQuestions(for: part).filter { $0.category == category }
    }
    
    public func getAllQuestions() -> [TOEICReadingQuestion] {
        return TOEICReadingPart.allCases.flatMap { questionsByPart[$0] ?? [] }
    }
    
    public var totalQuestionsCount: Int {
        return getAllQuestions().count
    }
    
    public func count(for part: TOEICReadingPart) -> Int {
        return questionsByPart[part]?.count ?? 0
    }
    
    // MARK: - Internal Loader
    
    private func loadAllQuestions(bundle: Bundle = .main) {
        if let loaded = TOEICReadingBankJSONLoader.loadFromBundle(bundle),
           !loaded.part5Questions.isEmpty,
           !loaded.part6Units.isEmpty,
           !loaded.part7Units.isEmpty {
            contentNotice = loaded.contentNotice
            questionsByPart[.part5] = loaded.part5Questions
            unitsByPart[.part5] = []
            
            unitsByPart[.part6] = loaded.part6Units
            questionsByPart[.part6] = loaded.part6Units.flatMap { $0.questions }
            
            unitsByPart[.part7] = loaded.part7Units
            questionsByPart[.part7] = loaded.part7Units.flatMap { $0.questions }
            isLoadedFromJSON = true
            return
        }
        
        // Safe fallback to legacy built-in Swift arrays if JSON bundle resource is absent
        let part5Questions = TOEICPart5Data.loadQuestions()
        questionsByPart[.part5] = part5Questions
        unitsByPart[.part5] = []
        
        let part6Units = TOEICPart6Data.loadUnits()
        unitsByPart[.part6] = part6Units
        questionsByPart[.part6] = part6Units.flatMap { $0.questions }
        
        let part7Units = TOEICPart7Data.loadUnits()
        unitsByPart[.part7] = part7Units
        questionsByPart[.part7] = part7Units.flatMap { $0.questions }
        isLoadedFromJSON = false
    }
    
    // MARK: - Dynamic Registration (For testing or future extension)
    
    public func registerQuestions(_ questions: [TOEICReadingQuestion], for part: TOEICReadingPart) {
        var existing = questionsByPart[part] ?? []
        for q in questions {
            if let idx = existing.firstIndex(where: { $0.id == q.id }) {
                existing[idx] = q
            } else {
                existing.append(q)
            }
        }
        questionsByPart[part] = existing
    }
}
