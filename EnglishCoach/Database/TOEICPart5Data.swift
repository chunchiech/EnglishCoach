import Foundation

// MARK: - TOEIC Part 5 Incomplete Sentences Original Question Bank (30 Questions)

public struct TOEICPart5Data {
    public static func loadQuestions() -> [TOEICReadingQuestion] {
        return [
            // ==========================================
            // Category 1: 詞性判斷 (Parts of Speech) - 6 題
            // ==========================================
            TOEICReadingQuestion(
                id: "p5_01",
                part: .part5,
                category: .partOfSpeech,
                prompt: "The marketing director presented a ______ comprehensive overview of the new branding strategy during yesterday's meeting.",
                options: [
                    "(A) remarkable",
                    "(B) remarkably",
                    "(C) remark",
                    "(D) remarking"
                ],
                correctAnswer: 1,
                promptTranslation: "行銷總監在昨天的會議中，對全新品牌策略進行了極其全面的概述。",
                optionsTranslation: [
                    "(A) 顯著的 (形容詞)",
                    "(B) 顯著地、極其 (副詞)",
                    "(C) 評論、談及 (動詞/名詞)",
                    "(D) 評論 (現在分詞)"
                ],
                explanation: "【詞性判斷題】空格後方為形容詞「comprehensive」（全面的），修飾形容詞必須使用副詞。remarkably 為副詞，意為「極其、顯著地」，修飾 comprehensive overview 符合文法結構。",
                optionExplanations: [
                    "(A) 錯誤：形容詞不能直接修飾另一個形容詞 comprehensive。",
                    "(B) 正確：副詞修飾後方形容詞 comprehensive，構成語法完整之名詞片語。",
                    "(C) 錯誤：動詞原形或名詞，在此處無法修飾形容詞。",
                    "(D) 錯誤：現在分詞在此處詞性與語意不符。"
                ],
                difficulty: 1,
                tags: ["Grammar", "Parts of Speech", "Adverb"]
            ),
            TOEICReadingQuestion(
                id: "p5_02",
                part: .part5,
                category: .partOfSpeech,
                prompt: "Employees seeking ______ for travel expenses must submit their receipts to the accounting office within thirty days.",
                options: [
                    "(A) reimburse",
                    "(B) reimbursing",
                    "(C) reimbursement",
                    "(D) reimbursed"
                ],
                correctAnswer: 2,
                promptTranslation: "尋求出差費用核銷的員工，必須在三十天內將收據提交給會計部。",
                optionsTranslation: [
                    "(A) 核銷、償還 (動詞原形)",
                    "(B) 核銷中 (動名詞/現在分詞)",
                    "(C) 費用核銷、補償 (名詞)",
                    "(D) 已核銷 (過去分詞)"
                ],
                explanation: "【名詞受詞題】現在分詞 seeking（尋求）為及物動詞衍生，後方需接名詞作為受詞。reimbursement 為不可數名詞，表示「費用核銷、代墊款償還」，符合商務語境。",
                optionExplanations: [
                    "(A) 錯誤：動詞原形不能作為 seeking 的受詞。",
                    "(B) 錯誤：動名詞在此處不如標準商務具體名詞 reimbursement 適當。",
                    "(C) 正確：不可數名詞作為 seeking 的受詞，表示差旅費用核銷。",
                    "(D) 錯誤：過去分詞不能作受詞名詞。"
                ],
                difficulty: 1,
                tags: ["Grammar", "Parts of Speech", "Noun"]
            ),
            TOEICReadingQuestion(
                id: "p5_03",
                part: .part5,
                category: .partOfSpeech,
                prompt: "The newly installed ventilation system operates ______ and consumes twenty percent less electricity than the older model.",
                options: [
                    "(A) silent",
                    "(B) silence",
                    "(C) silently",
                    "(D) silenced"
                ],
                correctAnswer: 2,
                promptTranslation: "新安裝的通風系統運轉極為安靜，且比舊機型少消耗百分之二十的電力。",
                optionsTranslation: [
                    "(A) 安靜的 (形容詞)",
                    "(B) 寂靜、沉默 (名詞)",
                    "(C) 安靜地 (副詞)",
                    "(D) 使沉默 (過去分詞)"
                ],
                explanation: "【修飾動詞副詞題】動詞 operates（運轉）為不及物動詞，修飾一般不及物動詞需使用副詞。silently（安靜地）作為修飾語，說明機械運轉之狀態。",
                optionExplanations: [
                    "(A) 錯誤：形容詞不能修飾不及物動作動詞 operates。",
                    "(B) 錯誤：名詞無法修飾動詞。",
                    "(C) 正確：副詞修飾動詞 operates，意為安靜平穩地運轉。",
                    "(D) 錯誤：分詞無法作修飾動詞之狀語。"
                ],
                difficulty: 1,
                tags: ["Grammar", "Parts of Speech", "Adverb"]
            ),
            TOEICReadingQuestion(
                id: "p5_04",
                part: .part5,
                category: .partOfSpeech,
                prompt: "Mr. Henderson demonstrated exceptional ______ when resolving the dispute between the two key supplier contractors.",
                options: [
                    "(A) competent",
                    "(B) competence",
                    "(C) competently",
                    "(D) competing"
                ],
                correctAnswer: 1,
                promptTranslation: "Henderson 先生在解決兩家主要供應商承包商之間的糾紛時，展現了卓越的專業能力。",
                optionsTranslation: [
                    "(A) 能幹的、勝任的 (形容詞)",
                    "(B) 能力、勝任資格 (名詞)",
                    "(C) 勝任地 (副詞)",
                    "(D) 競爭的 (現在分詞/形容詞)"
                ],
                explanation: "【形容詞後接受詞題】形容詞 exceptional（卓越的）後方必須接名詞，且該名詞作為及物動詞 demonstrated（展現）的受詞。competence 為名詞，意為「專業勝任能力」。",
                optionExplanations: [
                    "(A) 錯誤：形容詞不能直接作另一個形容詞修飾之受詞。",
                    "(B) 正確：不可數名詞作為 demonstrated 的受詞，接受形容詞 exceptional 修飾。",
                    "(C) 錯誤：副詞不能作動詞受詞。",
                    "(D) 錯誤：語意不合且詞性非名詞。"
                ],
                difficulty: 2,
                tags: ["Grammar", "Parts of Speech", "Noun"]
            ),
            TOEICReadingQuestion(
                id: "p5_05",
                part: .part5,
                category: .partOfSpeech,
                prompt: "Due to unpredictable shipping delays, it is ______ that all delivery deadlines for the third quarter will be postponed.",
                options: [
                    "(A) likely",
                    "(B) likeness",
                    "(C) liken",
                    "(D) likewise"
                ],
                correctAnswer: 0,
                promptTranslation: "由於不可預期的航運延誤，第三季的所有交付截止日期很可能會延後。",
                optionsTranslation: [
                    "(A) 可能的 (形容詞)",
                    "(B) 相似、相似性 (名詞)",
                    "(C) 比擬、比作 (動詞)",
                    "(D) 同樣地 (副詞)"
                ],
                explanation: "【虛主詞句型形容詞題】句型 \"It is + adj. + that 子句\"，空格處需填入形容詞作表語。likely 是少數以 -ly 結尾之常用形容詞，表示「很可能的」，符合文意。",
                optionExplanations: [
                    "(A) 正確：形容詞作表語，構成 \"It is likely that...\"（很有可能...）之高頻句型。",
                    "(B) 錯誤：名詞表示相似度，語意不通。",
                    "(C) 錯誤：及物動詞原形，文法錯誤。",
                    "(D) 錯誤：轉折副詞，不能置於 be 動詞後作主詞補語。"
                ],
                difficulty: 2,
                tags: ["Grammar", "Parts of Speech", "Adjective"]
            ),
            TOEICReadingQuestion(
                id: "p5_06",
                part: .part5,
                category: .partOfSpeech,
                prompt: "The executive committee will review the proposal thoroughly before making a ______ decision on the proposed merger.",
                options: [
                    "(A) finality",
                    "(B) finalize",
                    "(C) finally",
                    "(D) final"
                ],
                correctAnswer: 3,
                promptTranslation: "執行委員會將徹底審查該提案，然後再對擬議的合併案做出最終決定。",
                optionsTranslation: [
                    "(A) 定局、終局 (名詞)",
                    "(B) 定稿、使結束 (動詞)",
                    "(C) 終於、最後地 (副詞)",
                    "(D) 最終的、決定性的 (形容詞)"
                ],
                explanation: "【修飾名詞形容詞題】空格位於不定冠詞 a 與名詞 decision 之間，需填入形容詞修飾 decision。final decision 為商務標準搭配，表示「最終決定」。",
                optionExplanations: [
                    "(A) 錯誤：名詞不能直接修飾另一個名詞 decision。",
                    "(B) 錯誤：動詞原形不能置於冠詞與名詞之間。",
                    "(C) 錯誤：副詞不能修飾名詞 decision。",
                    "(D) 正確：形容詞修飾名詞 decision，組成 \"a final decision\"。"
                ],
                difficulty: 1,
                tags: ["Grammar", "Parts of Speech", "Adjective"]
            ),

            // ==========================================
            // Category 2: 動詞時態與語態 (Verb Tense & Voice) - 6 題
            // ==========================================
            TOEICReadingQuestion(
                id: "p5_07",
                part: .part5,
                category: .verbTenseVoice,
                prompt: "By the time the new regional headquarters opens next October, the construction crew ______ on the facility for over eighteen months.",
                options: [
                    "(A) will have worked",
                    "(B) has worked",
                    "(C) works",
                    "(D) had worked"
                ],
                correctAnswer: 0,
                promptTranslation: "等到明年十月新區域總部啟用時，施工團隊將已經在該設施上工作超過十八個月了。",
                optionsTranslation: [
                    "(A) 將已經工作 (未來完成式)",
                    "(B) 已經工作 (現在完成式)",
                    "(C) 工作 (現在簡單式)",
                    "(D) 曾已經工作 (過去完成式)"
                ],
                explanation: "【未來完成式核心考點】句首有時間子句 \"By the time ... opens next October\"（表未來時間點），主要子句表示「持續到未來某特定時刻前已累積的一段時間」，文法必須使用未來完成式 \"will have + 過去分詞\"。",
                optionExplanations: [
                    "(A) 正確：未來完成式 will have worked，精準對應未來截止時間前持續 18 個月的動作。",
                    "(B) 錯誤：現在完成式不能用於表達未來時間點累積之動作。",
                    "(C) 錯誤：現在簡單式無法呈現累積長達 18 個月的完成概念。",
                    "(D) 錯誤：過去完成式用於過去某一動作之前，與未來時間不符。"
                ],
                difficulty: 3,
                tags: ["Grammar", "Verb Tense", "Future Perfect"]
            ),
            TOEICReadingQuestion(
                id: "p5_08",
                part: .part5,
                category: .verbTenseVoice,
                prompt: "All sensitive financial documents must ______ inside the fireproof cabinet at the end of each working day.",
                options: [
                    "(A) store",
                    "(B) be stored",
                    "(C) have stored",
                    "(D) storing"
                ],
                correctAnswer: 1,
                promptTranslation: "所有敏感財務文件在每個工作日結束時，都必須存放在防火保險櫃內。",
                optionsTranslation: [
                    "(A) 存放 (主動原形)",
                    "(B) 被存放 (被動原形)",
                    "(C) 已經存放 (主動完成式)",
                    "(D) 存放中 (現在分詞)"
                ],
                explanation: "【情態助動詞被動語態】主詞 \"financial documents\"（文件）本身無生命，與動詞 store（存放）為被動關係。情態助動詞 must 後方接被動語態時，結構為 \"must be + 過去分詞\"。",
                optionExplanations: [
                    "(A) 錯誤：主動原形，文件無法自己存放物品。",
                    "(B) 正確：情態助動詞被動結構 \"must be stored\"，語態與文法完全正確。",
                    "(C) 錯誤：完成式主動語態，語意不通。",
                    "(D) 錯誤：助動詞後方不可接現在分詞。"
                ],
                difficulty: 1,
                tags: ["Grammar", "Voice", "Passive"]
            ),
            TOEICReadingQuestion(
                id: "p5_09",
                part: .part5,
                category: .verbTenseVoice,
                prompt: "Last Friday, the client liaison ______ several revisions to the initial architectural blueprint.",
                options: [
                    "(A) requested",
                    "(B) requests",
                    "(C) will request",
                    "(D) is requesting"
                ],
                correctAnswer: 0,
                promptTranslation: "上週五，客戶聯絡人對最初的建築藍圖提出了幾項修改要求。",
                optionsTranslation: [
                    "(A) 提出了要求 (過去簡單式)",
                    "(B) 提出要求 (現在簡單式單數)",
                    "(C) 將提出要求 (未來簡單式)",
                    "(D) 正在提出要求 (現在進行式)"
                ],
                explanation: "【過去簡單式時間指示題】句首的時間副詞 \"Last Friday\"（上週五）為明確之過去時間點，句子主要動詞必須使用過去簡單式 requested。",
                optionExplanations: [
                    "(A) 正確：過去簡單式動詞 requested，呼應明確過去時間 Last Friday。",
                    "(B) 錯誤：現在簡單式與過去時間標記衝突。",
                    "(C) 錯誤：未來式與過去時間衝突。",
                    "(D) 錯誤：現在進行式時態錯誤。"
                ],
                difficulty: 1,
                tags: ["Grammar", "Verb Tense", "Past Simple"]
            ),
            TOEICReadingQuestion(
                id: "p5_10",
                part: .part5,
                category: .verbTenseVoice,
                prompt: "Over the past five years, Vertex Logistics ______ its domestic distribution network to include seven automated sorting hubs.",
                options: [
                    "(A) expands",
                    "(B) has expanded",
                    "(C) expanded",
                    "(D) will expand"
                ],
                correctAnswer: 1,
                promptTranslation: "在過去的五年裡，Vertex Logistics 已擴展其國內配送網路，納入了七座自動化分揀樞紐。",
                optionsTranslation: [
                    "(A) 擴展 (現在簡單式)",
                    "(B) 已經擴展 (現在完成式)",
                    "(C) 曾擴展 (過去簡單式)",
                    "(D) 將擴展 (未來簡單式)"
                ],
                explanation: "【現在完成式時間標誌】\"Over the past five years\"（在過去五年期間）表示從過去一段時間持續至今的時間區間，為現在完成式之高頻標誌，主詞為單數公司名稱，動詞需為 has expanded。",
                optionExplanations: [
                    "(A) 錯誤：現在簡單式無法表示過去至今的持續與成果。",
                    "(B) 正確：現在完成式 has expanded 完美搭配 \"Over the past + 時間段\"。",
                    "(C) 錯誤：過去簡單式僅指過去某單一時間，無法表達持續性累積。",
                    "(D) 錯誤：未來式時態錯誤。"
                ],
                difficulty: 2,
                tags: ["Grammar", "Verb Tense", "Present Perfect"]
            ),
            TOEICReadingQuestion(
                id: "p5_11",
                part: .part5,
                category: .verbTenseVoice,
                prompt: "The lead software engineer discovered the memory leak while she ______ stress tests on the database server.",
                options: [
                    "(A) conducts",
                    "(B) was conducting",
                    "(C) has conducted",
                    "(D) will conduct"
                ],
                correctAnswer: 1,
                promptTranslation: "首席軟體工程師在對資料庫伺服器進行壓力測試時，發現了記憶體流失問題。",
                optionsTranslation: [
                    "(A) 進行 (現在簡單式)",
                    "(B) 正在進行 (過去進行式)",
                    "(C) 已經進行 (現在完成式)",
                    "(D) 將進行 (未來簡單式)"
                ],
                explanation: "【過去進行式與 while 子句】主句動詞 discovered 為過去發生之單次動作，while 連接詞引導之從屬子句表示當時正在持續進行的背景動作，故需使用過去進行式 was conducting。",
                optionExplanations: [
                    "(A) 錯誤：現在簡單式與主句過去式 discovered 產生時態矛盾。",
                    "(B) 正確：過去進行式 was conducting 表示過去某時刻正持續進行之測試活動。",
                    "(C) 錯誤：現在完成式不能在過去時間背景下由 while 引導。",
                    "(D) 錯誤：未來式時態錯誤。"
                ],
                difficulty: 2,
                tags: ["Grammar", "Verb Tense", "Past Continuous"]
            ),
            TOEICReadingQuestion(
                id: "p5_12",
                part: .part5,
                category: .verbTenseVoice,
                prompt: "Notice of the mandatory corporate compliance seminar ______ to all department heads yesterday morning.",
                options: [
                    "(A) dispatched",
                    "(B) was dispatched",
                    "(C) dispatching",
                    "(D) is dispatched"
                ],
                correctAnswer: 1,
                promptTranslation: "關於強制性企業法規遵循研討會的通知，已於昨天上午寄發給所有部門主管。",
                optionsTranslation: [
                    "(A) 發出 (主動過去式)",
                    "(B) 被發出 (過去被動式)",
                    "(C) 寄發中 (現在分詞)",
                    "(D) 被發出 (現在被動式)"
                ],
                explanation: "【過去時間被動態題】主詞 Notice（通知）為單數且被寄發，時間標記 \"yesterday morning\"（昨天上午）為明確過去時間，因此動詞需用單數過去被動式 was dispatched。",
                optionExplanations: [
                    "(A) 錯誤：主動過去式，通知不能主動派送別人。",
                    "(B) 正確：單數過去被動式 was dispatched，主謂單複數與時態皆正確。",
                    "(C) 錯誤：分詞非完整限定動詞，句中缺乏主要動詞。",
                    "(D) 錯誤：現在被動式與過去時間副詞 yesterday morning 衝突。"
                ],
                difficulty: 2,
                tags: ["Grammar", "Voice", "Past Passive"]
            ),

            // ==========================================
            // Category 3: 主謂一致 (Subject-Verb Agreement) - 4 題
            // ==========================================
            TOEICReadingQuestion(
                id: "p5_13",
                part: .part5,
                category: .subjectVerbAgreement,
                prompt: "Neither the procurement manager nor the warehouse supervisors ______ in favor of altering the existing supplier agreement.",
                options: [
                    "(A) is",
                    "(B) are",
                    "(C) was",
                    "(D) being"
                ],
                correctAnswer: 1,
                promptTranslation: "採購經理與倉庫主管們都不贊成變更現有的供應商協議。",
                optionsTranslation: [
                    "(A) 是 (單數現在式)",
                    "(B) 是 (複數現在式)",
                    "(C) 是 (單數過去式)",
                    "(D) 存在 (現在分詞)"
                ],
                explanation: "【Neither A nor B 就近一致原則】當對等連接詞 \"neither A nor B\" 連接兩個不同數的主詞時，主要動詞的單複數需由最靠近動詞的主詞 B 決定。鄰近主詞 the warehouse supervisors 為複數名詞，故動詞需採用複數 are。",
                optionExplanations: [
                    "(A) 錯誤：單數動詞，違反就近一致原則。",
                    "(B) 正確：就近搭配複數主詞 the warehouse supervisors，使用複數動詞 are。",
                    "(C) 錯誤：單數動詞且時態為過去式，不符合就近一致與常態事實語境。",
                    "(D) 錯誤：分詞形式無法單獨充當句子的主要限定動詞。"
                ],
                difficulty: 2,
                tags: ["Grammar", "Subject-Verb Agreement", "Neither-Nor"]
            ),
            TOEICReadingQuestion(
                id: "p5_14",
                part: .part5,
                category: .subjectVerbAgreement,
                prompt: "The installation of modern solar panels on the manufacturing plant roofs ______ expected to reduce utility expenses considerably.",
                options: [
                    "(A) is",
                    "(B) are",
                    "(C) were",
                    "(D) have been"
                ],
                correctAnswer: 0,
                promptTranslation: "在製造工廠屋頂安裝現代太陽能板，預計將大幅降低公用事業費用。",
                optionsTranslation: [
                    "(A) 是 (單數現在式)",
                    "(B) 是 (複數現在式)",
                    "(C) 是 (複數過去式)",
                    "(D) 已經是 (複數完成式)"
                ],
                explanation: "【長主詞核心名詞一致性】本句主詞為 \"The installation of modern solar panels on the manufacturing plant roofs\"，核心名詞為單數名詞 \"installation\"，後續介系詞片語皆為修飾語，動詞必須與單數核心名詞一致，使用單數 is。",
                optionExplanations: [
                    "(A) 正確：單數動詞 is 與核心主詞 The installation 保持一致。",
                    "(B) 錯誤：複數動詞，誤將介系詞受詞 panels 或 roofs 視為主詞。",
                    "(C) 錯誤：複數過去式，數與時態皆錯誤。",
                    "(D) 錯誤：複數完成式動詞，主謂數不一致。"
                ],
                difficulty: 2,
                tags: ["Grammar", "Subject-Verb Agreement", "Prepositional Phrase"]
            ),
            TOEICReadingQuestion(
                id: "p5_15",
                part: .part5,
                category: .subjectVerbAgreement,
                prompt: "Every candidate applying for the senior financial analyst position ______ required to possess at least five years of audit experience.",
                options: [
                    "(A) is",
                    "(B) are",
                    "(C) have",
                    "(D) were"
                ],
                correctAnswer: 0,
                promptTranslation: "每位申請資深財務分析師職位的候選人，都必須具備至少五年的審計經驗。",
                optionsTranslation: [
                    "(A) 是 (單數現在式)",
                    "(B) 是 (複數現在式)",
                    "(C) 有 (原形/複數)",
                    "(D) 是 (複數過去式)"
                ],
                explanation: "【Every + 單數名詞主謂一致】\"Every + 單數可數名詞\" 作為主詞時，在英文文法中視為第三人稱單數，分詞片語 applying for... 為修飾語，動詞需採用單數 is required。",
                optionExplanations: [
                    "(A) 正確：單數動詞 is 與 Every candidate 搭配，構成被動要求語態。",
                    "(B) 錯誤：複數動詞 are，違反 Every 後接單數之規則。",
                    "(C) 錯誤：have required 為主動完成式且為複數，語態與主謂數皆錯。",
                    "(D) 錯誤：複數過去式，數不一致。"
                ],
                difficulty: 1,
                tags: ["Grammar", "Subject-Verb Agreement", "Every"]
            ),
            TOEICReadingQuestion(
                id: "p5_16",
                part: .part5,
                category: .subjectVerbAgreement,
                prompt: "A series of comprehensive workplace safety seminars ______ scheduled for the upcoming maintenance division retreat.",
                options: [
                    "(A) has been",
                    "(B) have been",
                    "(C) are",
                    "(D) were"
                ],
                correctAnswer: 0,
                promptTranslation: "一系列全面的工作場所安全研討會，已排定於即將舉行的維護部門員工進修會中進行。",
                optionsTranslation: [
                    "(A) 已經被 (單數完成式被動)",
                    "(B) 已經被 (複數完成式被動)",
                    "(C) 是 (複數現在式)",
                    "(D) 是 (複數過去式)"
                ],
                explanation: "【集合量詞 A series of 主謂一致】\"A series of + 複數名詞\" 作為主詞時，核心主詞為冠詞 a 限定的單數名詞 \"series\"（一系列），在標準 TOEIC 商業美語中文法視為單數，動詞需使用單數 has been scheduled。",
                optionExplanations: [
                    "(A) 正確：單數動詞 has been 與 A series 保持主謂一致。",
                    "(B) 錯誤：複數動詞，誤受名詞 seminars 影響。",
                    "(C) 錯誤：複數現在式，主謂數不一致。",
                    "(D) 錯誤：複數過去式，主謂數不一致。"
                ],
                difficulty: 3,
                tags: ["Grammar", "Subject-Verb Agreement", "Collective Noun"]
            ),

            // ==========================================
            // Category 4: 代名詞 (Pronouns) - 3 題
            // ==========================================
            TOEICReadingQuestion(
                id: "p5_17",
                part: .part5,
                category: .pronouns,
                prompt: "Because Ms. Vance prepared the statistical projections ______, she was able to answer all inquiries during the board presentation.",
                options: [
                    "(A) her",
                    "(B) hers",
                    "(C) herself",
                    "(D) she"
                ],
                correctAnswer: 2,
                promptTranslation: "由於 Vance 女士親自準備了統計預測數據，她在董事會簡報期間能夠回答所有詢問。",
                optionsTranslation: [
                    "(A) 她、她的 (受格/所有格)",
                    "(B) 她的東西 (所有格代名詞)",
                    "(C) 她自己、親自 (反身代名詞)",
                    "(D) 她 (主格代名詞)"
                ],
                explanation: "【反身代名詞同位語強調用法】子句已有完整主詞 Ms. Vance、動詞 prepared、受詞 the statistical projections，句末空格需填入反身代名詞 herself，作為主詞同位語強調「親自、本人親手」完成該事。",
                optionExplanations: [
                    "(A) 錯誤：受格或所有格代名詞，在此處無文法功能。",
                    "(B) 錯誤：所有格代名詞表示「她的所有物」，語意與結構不符。",
                    "(C) 正確：反身代名詞 herself 作同位語加強語氣，表示親自準備。",
                    "(D) 錯誤：主格代名詞不能置於受詞後方。"
                ],
                difficulty: 1,
                tags: ["Grammar", "Pronouns", "Reflexive"]
            ),
            TOEICReadingQuestion(
                id: "p5_18",
                part: .part5,
                category: .pronouns,
                prompt: "The customer service department reminded the international travelers to keep ______ boarding passes and passports accessible at all times.",
                options: [
                    "(A) their",
                    "(B) them",
                    "(C) theirs",
                    "(D) they"
                ],
                correctAnswer: 0,
                promptTranslation: "客服部提醒國際旅客，應隨時將登機證和護照置於隨手可取之處。",
                optionsTranslation: [
                    "(A) 他們的 (所有格形容詞)",
                    "(B) 他們 (受格代名詞)",
                    "(C) 他們的東西 (所有格代名詞)",
                    "(D) 他們 (主格代名詞)"
                ],
                explanation: "【名詞所有格代名詞題】空格後方為名詞片語 \"boarding passes and passports\"，需使用第三人稱複數所有格代名詞 their 來修飾該名詞片語，代指先行詞 the international travelers。",
                optionExplanations: [
                    "(A) 正確：所有格代名詞 their 修飾後方的名詞。",
                    "(B) 錯誤：受格代名詞 them 不能直接修飾名詞。",
                    "(C) 錯誤：所有格代名詞已包含名詞意涵，不可再接名詞。",
                    "(D) 錯誤：主格代名詞不能修飾名詞。"
                ],
                difficulty: 1,
                tags: ["Grammar", "Pronouns", "Possessive"]
            ),
            TOEICReadingQuestion(
                id: "p5_19",
                part: .part5,
                category: .pronouns,
                prompt: "The software development firm decided to upgrade ______ internal cybersecurity protocols following the annual server audit.",
                options: [
                    "(A) its",
                    "(B) it's",
                    "(C) their",
                    "(D) itself"
                ],
                correctAnswer: 0,
                promptTranslation: "該軟體開發公司在年度伺服器審計之後，決定升級其內部網路安全防護協定。",
                optionsTranslation: [
                    "(A) 它的 (單數中性所有格)",
                    "(B) 它是 (it is / it has 縮寫)",
                    "(C) 他們的 (複數所有格)",
                    "(D) 它自己 (反身代名詞)"
                ],
                explanation: "【機構所有格單數代名詞】先行詞 \"The software development firm\"（軟體公司）為單數無生命機構名詞，修飾 internal cybersecurity protocols 必須使用單數所有格代名詞 its。注意不要與縮寫 it's 混淆。",
                optionExplanations: [
                    "(A) 正確：單數中性所有格 its 修飾名詞片語。",
                    "(B) 錯誤：it's 是 it is 或 it has 的縮寫，並非所有格代名詞。",
                    "(C) 錯誤：their 為複數所有格，與單數主詞 firm 單複數不一致。",
                    "(D) 錯誤：反身代名詞不能直接修飾名詞。"
                ],
                difficulty: 2,
                tags: ["Grammar", "Pronouns", "Possessive"]
            ),

            // ==========================================
            // Category 5: 介系詞與連接詞 (Prepositions & Conjunctions) - 5 題
            // ==========================================
            TOEICReadingQuestion(
                id: "p5_20",
                part: .part5,
                category: .prepositionsConjunctions,
                prompt: "______ the severe snowstorm grounded multiple domestic flights, the delegates managed to attend the symposium via video link.",
                options: [
                    "(A) Although",
                    "(B) Despite",
                    "(C) In spite of",
                    "(D) Because of"
                ],
                correctAnswer: 0,
                promptTranslation: "雖然嚴重的暴風雪導致多班國內航班停飛，但代表們仍設法透過視訊連結參加了研討會。",
                optionsTranslation: [
                    "(A) 雖然 (從屬連接詞)",
                    "(B) 儘管 (介系詞)",
                    "(C) 儘管 (介系詞片語)",
                    "(D) 因為 (介系詞片語)"
                ],
                explanation: "【從屬連接詞 vs 介系詞考點】空格後方為包含主詞（the severe snowstorm）與及物動詞（grounded）的完整獨立子句，表達轉折讓步關係必須使用從屬連接詞 Although。Despite 與 In spite of 為介系詞，後方只能接名詞或動名詞，不能接子句。",
                optionExplanations: [
                    "(A) 正確：從屬連接詞 Although 引導讓步副詞子句，結構與語意皆吻合。",
                    "(B) 錯誤：介系詞 Despite 後方不能接完整的主謂子句。",
                    "(C) 錯誤：介系詞片語 In spite of 後方不能接子句。",
                    "(D) 錯誤：介系詞片語且語意為因果關係，前後邏輯相反。"
                ],
                difficulty: 2,
                tags: ["Grammar", "Conjunctions", "Subordinating Conjunction"]
            ),
            TOEICReadingQuestion(
                id: "p5_21",
                part: .part5,
                category: .prepositionsConjunctions,
                prompt: "The warehouse manager instructed the logistics drivers not to leave the loading dock ______ all customs inspection documents had been signed.",
                options: [
                    "(A) until",
                    "(B) during",
                    "(C) throughout",
                    "(D) between"
                ],
                correctAnswer: 0,
                promptTranslation: "倉庫主管指示物流司機在所有海關檢查文件簽署完畢之前，不得離開裝卸碼頭。",
                optionsTranslation: [
                    "(A) 直到...為止 (連接詞/介系詞)",
                    "(B) 在...期間 (介系詞)",
                    "(C) 貫穿、遍及 (介系詞)",
                    "(D) 在...之間 (介系詞)"
                ],
                explanation: "【not ... until 句型與時間連接詞】\"not ... until\" 為 TOEIC 極高頻結構，表示「直到...才」。空格後為子句 \"all customs inspection documents had been signed\"，until 作為從屬連接詞引導時間子句符合文法。",
                optionExplanations: [
                    "(A) 正確：連接詞 until 引導時間副詞子句，與 not 形成「在文件簽妥前不得離開」之語意。",
                    "(B) 錯誤：介系詞 during 後方只能接表示時期的名詞，不能接主謂子句。",
                    "(C) 錯誤：介系詞 throughout 後接名詞，不能接子句。",
                    "(D) 錯誤：介系詞 between 通常搭配 and，不接子句。"
                ],
                difficulty: 2,
                tags: ["Grammar", "Conjunctions", "Time Clause"]
            ),
            TOEICReadingQuestion(
                id: "p5_22",
                part: .part5,
                category: .prepositionsConjunctions,
                prompt: "Please ensure that your travel expense claims are filed ______ Friday at 5:00 P.M. to guarantee reimbursement in next week's payroll.",
                options: [
                    "(A) by",
                    "(B) until",
                    "(C) for",
                    "(D) in"
                ],
                correctAnswer: 0,
                promptTranslation: "請務必在週五下午五點之前提交您的差旅費用申請，以確保在下週的薪資中如期核銷。",
                optionsTranslation: [
                    "(A) 在...之前 (截止時間介系詞)",
                    "(B) 直到... (持續時間介系詞)",
                    "(C) 歷時... (時間段介系詞)",
                    "(D) 在...之內 (時間介系詞)"
                ],
                explanation: "【by vs until 截止期限辨析】by 表示「在某特定時間點之前（動作完成之截止期限）」，修飾一次性動作 filed（提交）；until 則表示某狀態或動作持續進行直到某時。提交申請為單次動作，需使用 by Friday at 5:00 P.M.。",
                optionExplanations: [
                    "(A) 正確：介系詞 by 表示動作的截止時間，符合商務期限要求。",
                    "(B) 錯誤：until 表示狀態持續，提交動作不能持續到週五下午才結束。",
                    "(C) 錯誤：for 用於表示持續時間長度（如 for three days），不接時間點。",
                    "(D) 錯誤：in 用於某段時間之後（如 in two days）或月份年份，不直接接 Friday at 5:00 P.M.。"
                ],
                difficulty: 1,
                tags: ["Grammar", "Prepositions", "Deadline"]
            ),
            TOEICReadingQuestion(
                id: "p5_23",
                part: .part5,
                category: .prepositionsConjunctions,
                prompt: "The board approved the budget increase ______ the high return on investment projected by the market research team.",
                options: [
                    "(A) because of",
                    "(B) although",
                    "(C) even though",
                    "(D) as though"
                ],
                correctAnswer: 0,
                promptTranslation: "董事會核准了增加預算，因為市場研究團隊預測了高投資報酬率。",
                optionsTranslation: [
                    "(A) 因為、由於 (介系詞片語)",
                    "(B) 雖然 (從屬連接詞)",
                    "(C) 即使 (從屬連接詞)",
                    "(D) 彷彿、好像 (從屬連接詞)"
                ],
                explanation: "【介系詞片語表示因果關係】空格後為名詞片語 \"the high return on investment projected by the market research team\"（無限定動詞），需使用介系詞片語 because of 引導原因；although 與 even though 為連接詞，後方必須接完整子句。",
                optionExplanations: [
                    "(A) 正確：介系詞片語 because of 後方接名詞片語，且因果語意完全符合。",
                    "(B) 錯誤：連接詞後方必須接主謂子句，且讓步轉折語意與句意矛盾。",
                    "(C) 錯誤：連接詞後方需接子句。",
                    "(D) 錯誤：連接詞意為「彷彿」，語法與語意皆錯誤。"
                ],
                difficulty: 2,
                tags: ["Grammar", "Prepositions", "Cause and Effect"]
            ),
            TOEICReadingQuestion(
                id: "p5_24",
                part: .part5,
                category: .prepositionsConjunctions,
                prompt: "The laboratory technician calibrated the digital scale carefully ______ the test results would meet international pharmaceutical standards.",
                options: [
                    "(A) so that",
                    "(B) in order to",
                    "(C) as well as",
                    "(D) in case of"
                ],
                correctAnswer: 0,
                promptTranslation: "實驗室技術員仔細校準了數位磅秤，以便測試結果能夠符合國際藥品標準。",
                optionsTranslation: [
                    "(A) 以便、為了 (目的連接詞片語)",
                    "(B) 為了 (不定詞片語)",
                    "(C) 以及 (對等連接片語)",
                    "(D) 萬一、如果發生 (介系詞片語)"
                ],
                explanation: "【目的子句連接詞 so that】空格後方為目的子句 \"the test results would meet international pharmaceutical standards\"，需使用連接詞片語 so that 引導目的狀語子句，句中常伴隨 would / could / can 等情態助動詞。",
                optionExplanations: [
                    "(A) 正確：so that 引導完整目的子句，搭配情態助動詞 would。",
                    "(B) 錯誤：in order to 後方只能接原形動詞（如 in order to meet），不能接完整子句。",
                    "(C) 錯誤：as well as 意為「以及」，無法引導目的子句。",
                    "(D) 錯誤：in case of 為介系詞片語，後接名詞，意為「萬一發生...時」。"
                ],
                difficulty: 2,
                tags: ["Grammar", "Conjunctions", "Purpose Clause"]
            ),

            // ==========================================
            // Category 6: 商務字彙與慣用語 (Business Vocabulary & Collocations) - 6 題
            // ==========================================
            TOEICReadingQuestion(
                id: "p5_25",
                part: .part5,
                category: .businessVocabulary,
                prompt: "All manufacturing contractors are strictly required to ______ with the environmental emission guidelines set by the government.",
                options: [
                    "(A) comply",
                    "(B) observe",
                    "(C) follow",
                    "(D) fulfill"
                ],
                correctAnswer: 0,
                promptTranslation: "所有製造業承包商都被嚴格要求遵守政府制定的環境排放標準指南。",
                optionsTranslation: [
                    "(A) 遵守 (與 with 搭配)",
                    "(B) 觀察、遵守 (及物動詞)",
                    "(C) 跟隨、遵循 (及物動詞)",
                    "(D) 履行、實現 (及物動詞)"
                ],
                explanation: "【商務固定搭配 comply with】空格後方為介系詞 with，在四個選項中，只有不及物動詞 comply 能與 with 搭配組成 \"comply with\"（遵守法規、標準）。observe、follow、fulfill 均為及物動詞，直接接受詞，不與 with 連用。",
                optionExplanations: [
                    "(A) 正確：comply with 為商務法規最高頻片語，意為「遵守、服從」。",
                    "(B) 錯誤：observe 為及物動詞，直接接 the guidelines，不可加 with。",
                    "(C) 錯誤：follow 為及物動詞，不可加 with。",
                    "(D) 錯誤：fulfill 為及物動詞，直接接 the requirements / obligations。"
                ],
                difficulty: 2,
                tags: ["Vocabulary", "Collocation", "Compliance"]
            ),
            TOEICReadingQuestion(
                id: "p5_26",
                part: .part5,
                category: .businessVocabulary,
                prompt: "The final acquisition of the regional telecommunications provider is ______ upon regulatory approval from the trade commission.",
                options: [
                    "(A) contingent",
                    "(B) adjacent",
                    "(C) redundant",
                    "(D) prominent"
                ],
                correctAnswer: 0,
                promptTranslation: "對該區域電信服務商的最終收購案，取決於貿易委員會的監管批准。",
                optionsTranslation: [
                    "(A) 取決於、視...而定的 (形容詞)",
                    "(B) 鄰近的 (形容詞)",
                    "(C) 多餘的、過剩的 (形容詞)",
                    "(D) 著名的、突出的 (形容詞)"
                ],
                explanation: "【商務合約高頻慣用語 contingent upon】\"be contingent upon/on\" 為 TOEIC 860+ 金證級商務必考片語，意為「取決於...、以...為先決條件」，後接政府機關或監管單位的核准條件。",
                optionExplanations: [
                    "(A) 正確：contingent upon 為固定搭配，表示收購交割取決於官方批准。",
                    "(B) 錯誤：adjacent 通常搭配 to，意為「鄰近的」，語意不符。",
                    "(C) 錯誤：redundant 意為「多餘的、被裁撤的」，語意不通。",
                    "(D) 錯誤：prominent 意為「顯著的、傑出的」，語意不符。"
                ],
                difficulty: 3,
                tags: ["Vocabulary", "Collocation", "Corporate Law"]
            ),
            TOEICReadingQuestion(
                id: "p5_27",
                part: .part5,
                category: .businessVocabulary,
                prompt: "The keynote speaker offered valuable ______ into emerging market trends during the opening session of the global commerce forum.",
                options: [
                    "(A) insights",
                    "(B) sights",
                    "(C) versions",
                    "(D) outlines"
                ],
                correctAnswer: 0,
                promptTranslation: "專題演講人在全球商務論壇的開幕環節中，對新興市場趨勢提供了寶貴的深刻見解。",
                optionsTranslation: [
                    "(A) 深刻見解、洞察力 (複數名詞)",
                    "(B) 景象、名勝 (複數名詞)",
                    "(C) 版本 (複數名詞)",
                    "(D) 大綱、輪廓 (複數名詞)"
                ],
                explanation: "【商務搭配 insights into】\"provide/offer insights into...\" 為商務演講與市場分析中的標準搭配，表示「對...提供深入見解、洞察」。sights 通常指景點景象，不與 into 搭配表示分析見解。",
                optionExplanations: [
                    "(A) 正確：insights into 為固定搭配，意為對市場趨勢的洞察與深刻分析。",
                    "(B) 錯誤：sights 意為「景點、視野」，語意不合。",
                    "(C) 錯誤：versions 意為「版本」，不能搭配 into 表達洞察。",
                    "(D) 錯誤：outlines 意為「大綱」，通常搭配 of。"
                ],
                difficulty: 2,
                tags: ["Vocabulary", "Collocation", "Conference"]
            ),
            TOEICReadingQuestion(
                id: "p5_28",
                part: .part5,
                category: .businessVocabulary,
                prompt: "The human resources director announced that the company will ______ a new hybrid working policy beginning next month.",
                options: [
                    "(A) implement",
                    "(B) terminate",
                    "(C) neglect",
                    "(D) resign"
                ],
                correctAnswer: 0,
                promptTranslation: "人力資源總監宣布，公司將從下個月開始實施一項新的混合辦公政策。",
                optionsTranslation: [
                    "(A) 實施、推行 (及物動詞)",
                    "(B) 終止、結束 (及物動詞)",
                    "(C) 忽視、疏忽 (及物動詞)",
                    "(D) 辭職 (不及物動詞)"
                ],
                explanation: "【動賓搭配 implement a policy】動詞 implement（實施、執行）與 policy（政策）為極度高頻的商務動名搭配。後文提到 \"beginning next month\"（自下個月開始），表示即將推行新政策，而非終止。",
                optionExplanations: [
                    "(A) 正確：implement 與 policy 構成完美商務動賓搭配，意為實行新制度。",
                    "(B) 錯誤：terminate 意為終止，與 beginning next month（下月開始）邏輯矛盾。",
                    "(C) 錯誤：neglect 意為忽視疏忽，語意不合。",
                    "(D) 錯誤：resign 為不及物動詞「辭職」，不可直接接 policy 為受詞。"
                ],
                difficulty: 1,
                tags: ["Vocabulary", "Collocation", "HR"]
            ),
            TOEICReadingQuestion(
                id: "p5_29",
                part: .part5,
                category: .businessVocabulary,
                prompt: "The hotel offers complimentary shuttle bus service to the international airport as a ______ for all registered guests.",
                options: [
                    "(A) courtesy",
                    "(B) restriction",
                    "(C) hesitation",
                    "(D) reluctance"
                ],
                correctAnswer: 0,
                promptTranslation: "飯店為所有登記入住的房客提供前往國際機場的免費接駁車服務，以此作為一項禮遇。",
                optionsTranslation: [
                    "(A) 禮遇、客氣 (名詞)",
                    "(B) 限制、拘束 (名詞)",
                    "(C) 猶豫、躊躇 (名詞)",
                    "(D) 不情願、勉強 (名詞)"
                ],
                explanation: "【商務服務用語 as a courtesy】\"as a courtesy (to/for)\" 為飯店與航空公司常見之客戶服務用語，意為「出於好意、作為對客人的禮遇/優待」，呼應句首的 complimentary（免費贈送的）。",
                optionExplanations: [
                    "(A) 正確：as a courtesy 意為作為優待與禮遇，完全符合商務接待情境。",
                    "(B) 錯誤：restriction 意為限制，與免費接駁服務矛盾。",
                    "(C) 錯誤：hesitation 意為猶豫，語意不通。",
                    "(D) 錯誤：reluctance 意為勉強不情願，不合語意。"
                ],
                difficulty: 2,
                tags: ["Vocabulary", "Collocation", "Hospitality"]
            ),
            TOEICReadingQuestion(
                id: "p5_30",
                part: .part5,
                category: .businessVocabulary,
                prompt: "Because the quarterly financial figures were calculated ______, the external auditors approved the annual tax filing without any reservations.",
                options: [
                    "(A) meticulously",
                    "(B) scarcely",
                    "(C) reluctantly",
                    "(D) vaguely"
                ],
                correctAnswer: 0,
                promptTranslation: "由於季度財務數字計算得極其嚴謹細緻，外部審計師毫不保留地核准了年度稅務申報。",
                optionsTranslation: [
                    "(A) 細緻地、一絲不苟地 (副詞)",
                    "(B) 幾乎不、勉強 (副詞)",
                    "(C) 不情願地 (副詞)",
                    "(D) 模糊地、含糊地 (副詞)"
                ],
                explanation: "【副詞語意邏輯判斷】後文提到 \"approved ... without any reservations\"（毫無保留地予以核准），前文原因狀語需表達「數字計算得極其精確細緻」。meticulously 為金證級副詞，意為「細緻地、一絲不苟地」，因果邏輯嚴密吻合。",
                optionExplanations: [
                    "(A) 正確：meticulously 表示極度嚴謹細緻，完美解釋審計師毫無保留核准之原因。",
                    "(B) 錯誤：scarcely 意為「幾乎沒有」，邏輯矛盾。",
                    "(C) 錯誤：reluctantly 意為「勉強地」，語意不符。",
                    "(D) 錯誤：vaguely 意為「含糊地」，若計算含糊不可能獲得審計師無保留核准。"
                ],
                difficulty: 3,
                tags: ["Vocabulary", "Adverb", "Finance"]
            )
        ]
    }
}
