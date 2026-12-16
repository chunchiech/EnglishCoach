import Foundation

// MARK: - TOEIC Question Bank (Simulation Questions / 模擬題庫)

public final class TOEICQuestionBank {
    public static let shared = TOEICQuestionBank()
    
    private var allQuestions: [TOEICQuestion] = []
    private var allGroups: [TOEICQuestionGroup] = []
    
    private init() {
        loadDefaultBank()
    }
    
    // MARK: - Public Queries
    
    public func getQuestions(for part: TOEICPart) -> [TOEICQuestion] {
        return allQuestions.filter { $0.part == part }
    }
    
    public func getQuestion(by id: String) -> TOEICQuestion? {
        return allQuestions.first { $0.id == id }
    }
    
    public func getGroups(for part: TOEICPart) -> [TOEICQuestionGroup] {
        return allGroups.filter { $0.part == part }
    }
    
    public func getAllQuestions() -> [TOEICQuestion] {
        return allQuestions
    }
    
    // MARK: - Extensible Import
    
    public func registerQuestions(_ questions: [TOEICQuestion]) {
        for q in questions {
            if let index = allQuestions.firstIndex(where: { $0.id == q.id }) {
                allQuestions[index] = q
            } else {
                allQuestions.append(q)
            }
        }
    }
    
    public func registerGroups(_ groups: [TOEICQuestionGroup]) {
        for g in groups {
            if let index = allGroups.firstIndex(where: { $0.id == g.id }) {
                allGroups[index] = g
            } else {
                allGroups.append(g)
            }
            registerQuestions(g.questions)
        }
    }
    
    // MARK: - Default Curated Simulation Question Bank
    
    private func loadDefaultBank() {
        var questions: [TOEICQuestion] = []
        var groups: [TOEICQuestionGroup] = []
        
        // Load Part 1: Photographs (25 items)
        let part1Questions = TOEICPart1Data.loadQuestions()
        questions.append(contentsOf: part1Questions)
        
        // Load Part 2: Question-Response (25 items)
        let part2Questions = TOEICPart2Data.loadQuestions()
        questions.append(contentsOf: part2Questions)
        
        // Load Part 3: Conversations (9 groups, 26 items)
        let part3Groups = TOEICPart3Data.loadGroups()
        groups.append(contentsOf: part3Groups)
        for group in part3Groups {
            questions.append(contentsOf: group.questions)
        }
        
        // Load Part 4: Talks / Announcements (9 groups, 26 items)
        let part4Groups = TOEICPart4Data.loadGroups()
        groups.append(contentsOf: part4Groups)
        for group in part4Groups {
            questions.append(contentsOf: group.questions)
        }
        
        self.allQuestions = questions
        self.allGroups = groups
    }
}
