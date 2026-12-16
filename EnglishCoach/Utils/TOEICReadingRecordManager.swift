import Foundation
import Combine

// MARK: - TOEIC Reading Record Manager (閱讀答題紀錄、跨 Part 錯題佇列與統計管理器)

@MainActor
public final class TOEICReadingRecordManager: ObservableObject {
    public static let shared = TOEICReadingRecordManager()
    
    private let userDefaults: UserDefaults
    private let kPrefix = "toeic_reading_records_"
    private let kWrongQueueKey = "toeic_reading_wrong_queue_v1"
    private let kCategoryStatsKey = "toeic_reading_category_stats_v1"
    private let kSessionHistoryKey = "toeic_reading_session_history_v1"
    private static let maxStoredSessions = 50
    
    private struct CategoryCounter: Codable {
        var wrongCount: Int
        var totalAttempts: Int
    }
    
    @Published public private(set) var records: [TOEICReadingPart: TOEICReadingPartRecord] = [:]
    @Published public private(set) var wrongQuestionIDs: [String] = []
    @Published public private(set) var sessionHistory: [TOEICReadingSessionRecord] = []
    private var categoryCounters: [String: CategoryCounter] = [:]
    
    public init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        loadAllRecords()
    }
    
    // MARK: - State Accessors
    
    public func getPartRecord(for part: TOEICReadingPart) -> TOEICReadingPartRecord {
        return records[part] ?? TOEICReadingPartRecord(part: part)
    }
    
    public func getRecord(for part: TOEICReadingPart) -> TOEICReadingPartRecord {
        return getPartRecord(for: part)
    }
    
    public func getAttempt(questionId: String, for part: TOEICReadingPart = .part5) -> TOEICReadingQuestionAttempt? {
        return records[part]?.attempts[questionId]
    }
    
    public func getAttempt(questionId: String, in part: TOEICReadingPart) -> TOEICReadingQuestionAttempt? {
        return getAttempt(questionId: questionId, for: part)
    }
    
    public func isCompleted(questionId: String, for part: TOEICReadingPart = .part5) -> Bool {
        return records[part]?.completedQuestionIDs.contains(questionId) ?? false
    }
    
    public func isQuestionAnswered(questionId: String, in part: TOEICReadingPart) -> Bool {
        return isCompleted(questionId: questionId, for: part)
    }
    
    public func completedCount(for part: TOEICReadingPart) -> Int {
        return records[part]?.completedQuestionIDs.count ?? 0
    }
    
    public func correctCount(for part: TOEICReadingPart) -> Int {
        return records[part]?.correctCount ?? 0
    }
    
    public func accuracy(for part: TOEICReadingPart) -> Double {
        return records[part]?.accuracyPercentage ?? 0.0
    }
    
    public func getAccuracy(for part: TOEICReadingPart) -> Double {
        let rec = getPartRecord(for: part)
        guard rec.answeredCount > 0 else { return 0.0 }
        return Double(rec.correctCount) / Double(rec.answeredCount)
    }
    
    // MARK: - Cross-Part Wrong Answer Queue (M8-B)
    
    public func getWrongQuestionIDs(for part: TOEICReadingPart? = nil, bank: TOEICReadingBank = .shared) -> [String] {
        let validIDs = Set(bank.getAllQuestions().map { $0.id })
        let active = wrongQuestionIDs.filter { validIDs.contains($0) }
        guard let filterPart = part else { return active }
        return active.filter { bank.getPart(forQuestionId: $0) == filterPart }
    }
    
    public func getWrongQuestions(for part: TOEICReadingPart? = nil, bank: TOEICReadingBank = .shared) -> [TOEICReadingQuestion] {
        return getWrongQuestionIDs(for: part, bank: bank).compactMap { bank.getQuestion(by: $0) }
    }
    
    public func pendingWrongCount(for part: TOEICReadingPart? = nil, bank: TOEICReadingBank = .shared) -> Int {
        return getWrongQuestionIDs(for: part, bank: bank).count
    }
    
    public func isInWrongQueue(questionId: String) -> Bool {
        return wrongQuestionIDs.contains(questionId)
    }
    
    // MARK: - Record Mutation
    
    @discardableResult
    public func recordAttempt(
        questionId: String,
        selectedOption: Int,
        isCorrect: Bool,
        for part: TOEICReadingPart = .part5,
        category: TOEICReadingCategory? = nil,
        timestamp: Date = Date()
    ) -> TOEICReadingQuestionAttempt {
        var currentRecord = getPartRecord(for: part)
        
        let attempt = TOEICReadingQuestionAttempt(
            questionId: questionId,
            selectedOption: selectedOption,
            isCorrect: isCorrect,
            timestamp: timestamp
        )
        
        currentRecord.attempts[questionId] = attempt
        currentRecord.completedQuestionIDs.insert(questionId)
        currentRecord.lastUpdated = timestamp
        
        records[part] = currentRecord
        persist(record: currentRecord)
        
        // Deduplicated cross-part wrong-answer queue: wrong adds once, correct removes automatically
        if isCorrect {
            wrongQuestionIDs.removeAll { $0 == questionId }
        } else if !wrongQuestionIDs.contains(questionId) {
            wrongQuestionIDs.append(questionId)
        }
        persistWrongQueue()
        
        // Category-level attempt & error counter for weakness ranking
        if let resolvedCategory = category ?? TOEICReadingBank.shared.getQuestion(by: questionId)?.category {
            var counter = categoryCounters[resolvedCategory.rawValue] ?? CategoryCounter(wrongCount: 0, totalAttempts: 0)
            counter.totalAttempts += 1
            if !isCorrect {
                counter.wrongCount += 1
            }
            categoryCounters[resolvedCategory.rawValue] = counter
            persistCategoryStats()
        }
        
        objectWillChange.send()
        return attempt
    }
    
    @discardableResult
    public func recordAttempt(
        questionId: String,
        part: TOEICReadingPart,
        selectedIndex: Int,
        isCorrect: Bool
    ) -> TOEICReadingQuestionAttempt {
        return recordAttempt(
            questionId: questionId,
            selectedOption: selectedIndex,
            isCorrect: isCorrect,
            for: part
        )
    }
    
    @discardableResult
    public func recordCompletedSession(
        part: TOEICReadingPart,
        unitId: String? = nil,
        unitTitle: String,
        mode: String = "learn",
        totalCount: Int,
        correctCount: Int,
        timestamp: Date = Date()
    ) -> TOEICReadingSessionRecord? {
        // Never record incomplete / zero-question sessions
        guard totalCount > 0 else { return nil }
        let record = TOEICReadingSessionRecord(
            part: part,
            unitId: unitId,
            unitTitle: unitTitle,
            mode: mode,
            totalCount: totalCount,
            correctCount: correctCount,
            timestamp: timestamp
        )
        sessionHistory.insert(record, at: 0)
        if sessionHistory.count > Self.maxStoredSessions {
            sessionHistory = Array(sessionHistory.prefix(Self.maxStoredSessions))
        }
        persistSessionHistory()
        objectWillChange.send()
        return record
    }
    
    // MARK: - Reading Analytics & Weakness Summary (M8-C)
    
    public func computeStatisticsSummary(bank: TOEICReadingBank = .shared) -> TOEICReadingStatisticsSummary {
        func buildPartSummary(_ part: TOEICReadingPart) -> TOEICReadingPartSummary {
            let rec = getPartRecord(for: part)
            let partQuestions = bank.getQuestions(for: part)
            let partUnits = bank.getUnits(for: part)
            let completedUnits = partUnits.filter { unit in
                !unit.questions.isEmpty && unit.questions.allSatisfy { rec.attempts[$0.id] != nil }
            }.count
            return TOEICReadingPartSummary(
                part: part,
                answeredCount: rec.answeredCount,
                correctCount: rec.correctCount,
                totalQuestionCount: partQuestions.count,
                completedUnitsCount: completedUnits,
                totalUnitsCount: partUnits.count
            )
        }
        
        let p5 = buildPartSummary(.part5)
        let p6 = buildPartSummary(.part6)
        let p7 = buildPartSummary(.part7)
        
        let totalAnswered = p5.answeredCount + p6.answeredCount + p7.answeredCount
        let totalCorrect = p5.correctCount + p6.correctCount + p7.correctCount
        let totalAvailable = p5.totalQuestionCount + p6.totalQuestionCount + p7.totalQuestionCount
        let overallAcc = totalAnswered > 0 ? Int((Double(totalCorrect) / Double(totalAnswered)) * 100.0) : 0
        
        // Part 7 Single / Double / Triple accuracy breakdown
        let p7Record = getPartRecord(for: .part7)
        let p7Units = bank.getUnits(for: .part7)
        let part7Breakdown: [TOEICReadingPart7SetStat] = ReadingPassageSetType.allCases.map { setType in
            let setQuestions = p7Units.filter { $0.resolvedSetType == setType }.flatMap { $0.questions }
            let setAttempts = setQuestions.compactMap { p7Record.attempts[$0.id] }
            let correct = setAttempts.filter { $0.isCorrect }.count
            return TOEICReadingPart7SetStat(
                setType: setType,
                answeredCount: setAttempts.count,
                correctCount: correct,
                totalQuestionCount: setQuestions.count
            )
        }
        
        // Weak category ranking (prefer recorded categoryCounters; fallback to current wrong attempts if counters empty)
        var weakList: [TOEICReadingCategoryStat] = []
        if !categoryCounters.isEmpty {
            for (rawCat, counter) in categoryCounters where counter.wrongCount > 0 {
                if let cat = TOEICReadingCategory(rawValue: rawCat) {
                    weakList.append(TOEICReadingCategoryStat(
                        category: cat,
                        wrongCount: counter.wrongCount,
                        totalAttempts: counter.totalAttempts
                    ))
                }
            }
        } else {
            var derived: [TOEICReadingCategory: (wrong: Int, total: Int)] = [:]
            for part in TOEICReadingPart.allCases {
                for (qid, attempt) in getPartRecord(for: part).attempts {
                    if let cat = bank.getQuestion(by: qid)?.category {
                        var entry = derived[cat] ?? (0, 0)
                        entry.total += 1
                        if !attempt.isCorrect { entry.wrong += 1 }
                        derived[cat] = entry
                    }
                }
            }
            weakList = derived.compactMap { cat, val in
                val.wrong > 0 ? TOEICReadingCategoryStat(category: cat, wrongCount: val.wrong, totalAttempts: val.total) : nil
            }
        }
        weakList.sort { lhs, rhs in
            if lhs.wrongCount != rhs.wrongCount { return lhs.wrongCount > rhs.wrongCount }
            return lhs.totalAttempts > rhs.totalAttempts
        }
        
        let pendingWrong = getWrongQuestionIDs(for: nil, bank: bank)
        
        return TOEICReadingStatisticsSummary(
            totalAnsweredCount: totalAnswered,
            totalCorrectCount: totalCorrect,
            totalAvailableQuestions: totalAvailable,
            overallAccuracyPercentage: overallAcc,
            part5Summary: p5,
            part6Summary: p6,
            part7Summary: p7,
            part7Breakdown: part7Breakdown,
            weakCategories: Array(weakList.prefix(8)),
            recentSessions: Array(sessionHistory.prefix(15)),
            pendingWrongQuestionIDs: pendingWrong
        )
    }
    
    public func resetRecord(for part: TOEICReadingPart) {
        let existingIDs = Set(records[part]?.attempts.keys.map { $0 } ?? [])
        let emptyRecord = TOEICReadingPartRecord(part: part)
        records[part] = emptyRecord
        userDefaults.removeObject(forKey: key(for: part))
        
        if !existingIDs.isEmpty {
            wrongQuestionIDs.removeAll { existingIDs.contains($0) }
            persistWrongQueue()
        }
        sessionHistory.removeAll { $0.part == part }
        persistSessionHistory()
        
        objectWillChange.send()
    }
    
    public func resetRecords(for part: TOEICReadingPart) {
        resetRecord(for: part)
    }
    
    public func resetAllForTesting() {
        for part in TOEICReadingPart.allCases {
            let emptyRecord = TOEICReadingPartRecord(part: part)
            records[part] = emptyRecord
            userDefaults.removeObject(forKey: key(for: part))
        }
        wrongQuestionIDs = []
        categoryCounters = [:]
        sessionHistory = []
        userDefaults.removeObject(forKey: kWrongQueueKey)
        userDefaults.removeObject(forKey: kCategoryStatsKey)
        userDefaults.removeObject(forKey: kSessionHistoryKey)
        records = [:]
        objectWillChange.send()
    }
    
    // MARK: - Persistence
    
    private func key(for part: TOEICReadingPart) -> String {
        return "\(kPrefix)\(part.rawValue)"
    }
    
    private func persist(record: TOEICReadingPartRecord) {
        if let data = try? JSONEncoder().encode(record) {
            userDefaults.set(data, forKey: key(for: record.part))
        }
    }
    
    private func persistWrongQueue() {
        if let data = try? JSONEncoder().encode(wrongQuestionIDs) {
            userDefaults.set(data, forKey: kWrongQueueKey)
        }
    }
    
    private func persistCategoryStats() {
        if let data = try? JSONEncoder().encode(categoryCounters) {
            userDefaults.set(data, forKey: kCategoryStatsKey)
        }
    }
    
    private func persistSessionHistory() {
        if let data = try? JSONEncoder().encode(sessionHistory) {
            userDefaults.set(data, forKey: kSessionHistoryKey)
        }
    }
    
    private func loadAllRecords() {
        for part in TOEICReadingPart.allCases {
            if let data = userDefaults.data(forKey: key(for: part)),
               let decoded = try? JSONDecoder().decode(TOEICReadingPartRecord.self, from: data) {
                records[part] = decoded
            } else {
                records[part] = TOEICReadingPartRecord(part: part)
            }
        }
        
        if let data = userDefaults.data(forKey: kWrongQueueKey),
           let decoded = try? JSONDecoder().decode([String].self, from: data) {
            // Deduplicate while preserving insertion order
            var seen = Set<String>()
            wrongQuestionIDs = decoded.filter { seen.insert($0).inserted }
        } else {
            // Backward-compatible hydration from existing persisted wrong attempts
            var backfilled: [String] = []
            var seen = Set<String>()
            for part in TOEICReadingPart.allCases {
                let rec = getPartRecord(for: part)
                let sortedAttempts = rec.attempts.values.sorted { $0.timestamp < $1.timestamp }
                for att in sortedAttempts where !att.isCorrect {
                    if seen.insert(att.questionId).inserted {
                        backfilled.append(att.questionId)
                    }
                }
            }
            wrongQuestionIDs = backfilled
        }
        
        if let data = userDefaults.data(forKey: kCategoryStatsKey),
           let decoded = try? JSONDecoder().decode([String: CategoryCounter].self, from: data) {
            categoryCounters = decoded
        } else {
            categoryCounters = [:]
        }
        
        if let data = userDefaults.data(forKey: kSessionHistoryKey),
           let decoded = try? JSONDecoder().decode([TOEICReadingSessionRecord].self, from: data) {
            sessionHistory = decoded
        } else {
            sessionHistory = []
        }
    }
}
