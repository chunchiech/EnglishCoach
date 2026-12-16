import Foundation

// MARK: - TOEIC Part 6 Data: Text Completion (短文填空原創題庫)

public enum TOEICPart6Data {
    
    public static func loadUnits() -> [TOEICReadingUnit] {
        return [
            unit01_itSecurityEmail,
            unit02_hrPerformanceReviewMemo,
            unit03_logisticsCenterNotice,
            unit04_cloudMaintenanceCustomerLetter
        ]
    }
    
    public static func loadQuestions() -> [TOEICReadingQuestion] {
        return loadUnits().flatMap { $0.questions }
    }
    
    // MARK: - Unit 1: 商務電子郵件 (Business Email)
    // 情境：IT 部門發送全體員工通知，說明遠端連線安全升級與雙重驗證 (MFA) 規範
    
    private static var unit01_itSecurityEmail: TOEICReadingUnit {
        let passage = ReadingPassageItem(
            id: "p6_p01",
            type: .email,
            title: "Subject: Implementation of Multi-Factor Authentication (MFA)",
            body: """
To: All Staff <all-staff@apexfin.com>
From: IT Security Support <support@apexfin.com>
Date: March 14
Subject: Implementation of Multi-Factor Authentication (MFA)

Dear Colleagues,

As part of our continuous commitment to protecting sensitive corporate information and client data, Apex Financial [131] ______ a mandatory multi-factor authentication (MFA) protocol for all employee accounts beginning next month.

Under this updated system, logging into company networks from remote locations will require both your standard credentials and a one-time verification passcode. All staff members are requested to configure the corporate authenticator app on their mobile devices to ensure uninterrupted [132] ______ to internal servers and cloud drives. 

[133] ______ Detailed step-by-step installation instructions have been published on the employee intranet.

Should you encounter any technical difficulties during setup, please do not hesitate to contact the IT Help Desk [134] ______ technical assistance. Thank you for your cooperation in maintaining the integrity of our digital infrastructure.

Sincerely,
Marcus Reynolds
Chief Information Security Officer
Apex Financial Group
""",
            translationZh: """
收件者：全體員工 <all-staff@apexfin.com>
寄件者：資訊安全支援小組 <support@apexfin.com>
日期：3月14日
主旨：導入多因素驗證 (MFA) 機制

親愛的同仁：

作為我們持續保護公司機密資訊與客戶資料承諾的一部分，Apex Financial 將於下個月開始對所有員工帳戶實施強制性多因素驗證 (MFA) 規範。

在此更新的系統下，從遠端登入公司網路時，將需要您的標準登入憑證以及一次性驗證碼。請所有員工於行動裝置上配置企業專屬驗證器應用程式，以確保能不中斷地存取內部伺服器與雲端硬碟。

未能在3月25日前完成此步驟將導致內部網路權限遭到暫時停用。詳細的逐步安裝說明已發布於內部員工網站。

若您在設定過程中遇到任何技術困難，請隨時聯繫 IT 服務台以尋求技術協助。感謝各位在維護我們數位基礎設施完整性上的配合。

資訊安全長
馬可斯・雷諾斯 (Marcus Reynolds)
Apex 金融集團 敬上
"""
        )
        
        let q1 = TOEICReadingQuestion(
            id: "p6_01",
            part: .part6,
            category: .verbTenseVoice,
            passageGroupId: "p6_p01",
            prompt: "Apex Financial [131] ______ a mandatory multi-factor authentication (MFA) protocol for all employee accounts beginning next month.",
            options: [
                "implemented",
                "will implement",
                "has implemented",
                "implementing"
            ],
            correctAnswer: 1,
            promptTranslation: "Apex Financial 將於下個月開始對所有員工帳戶 [131] ______ 強制性多因素驗證 (MFA) 規範。",
            optionsTranslation: [
                "已實施（過去式）",
                "將實施（未來式）",
                "已經實施（現在完成式）",
                "實施中（現在分詞/動名詞）"
            ],
            explanation: "【時態判定】句末有明確的未來時間副詞片語「beginning next month（自下個月開始）」，表示即將在未來發生的公司政策，主詞 Apex Financial 為單數主體，因此空格需填入未來式動詞「will implement」。",
            optionExplanations: [
                "(A) implemented 為過去式，與未來的時間副詞 next month 矛盾。",
                "(B) will implement 正確，符合下個月即將執行的未來時態語境。",
                "(C) has implemented 為現在完成式，表示已經完成的動作，與句意未來規劃不符。",
                "(D) implementing 為現在分詞或動名詞，缺少助動詞無法單獨作為句子的主要動詞。"
            ],
            difficulty: 1,
            tags: ["IT", "Tense", "Part6"],
            isSentenceInsertion: false
        )
        
        let q2 = TOEICReadingQuestion(
            id: "p6_02",
            part: .part6,
            category: .businessVocabulary,
            passageGroupId: "p6_p01",
            prompt: "All staff members are requested to configure the corporate authenticator app on their mobile devices to ensure uninterrupted [132] ______ to internal servers and cloud drives.",
            options: [
                "access",
                "accessibly",
                "excessive",
                "admission"
            ],
            correctAnswer: 0,
            promptTranslation: "請所有員工於行動裝置上配置企業專屬驗證器應用程式，以確保能不中斷地 [132] ______ 內部伺服器與雲端硬碟。",
            optionsTranslation: [
                "存取 / 進入權限（不可數名詞）",
                "易接近地 / 可達地（副詞）",
                "過度的 / 極度的（形容詞）",
                "入場許可 / 准許入場（名詞）"
            ],
            explanation: "【字彙與搭配詞】形容詞 uninterrupted（不中斷的）後方需要名詞作為 ensure 的受詞。「access to + 名詞」為商務與資訊英文中的核心搭配詞，意指「存取/使用……的權限」。",
            optionExplanations: [
                "(A) access 正確，名詞，搭配介系詞 to 表示對伺服器的存取或連線使用權。",
                "(B) accessibly 為副詞，不可接在形容詞 uninterrupted 之後當名詞受詞。",
                "(C) excessive 為形容詞（過度的），詞性與語意皆不合。",
                "(D) admission 多指實體場館的「入場費」或機構的「入學/錄取許可」，不用於網路伺服器連線。"
            ],
            difficulty: 1,
            tags: ["IT", "Vocabulary", "Part6"],
            isSentenceInsertion: false
        )
        
        let q3 = TOEICReadingQuestion(
            id: "p6_03",
            part: .part6,
            category: .sentenceInsertion,
            passageGroupId: "p6_p01",
            prompt: "[133] ______ Detailed step-by-step installation instructions have been published on the employee intranet.",
            options: [
                "Failure to complete this step by March 25 will result in temporary suspension of network privileges.",
                "Our annual shareholder meeting will be held in the executive conference auditorium.",
                "Previous operating system versions are no longer covered by third-party warranties.",
                "The corporate cafeteria on the second floor will undergo renovation throughout next week."
            ],
            correctAnswer: 0,
            promptTranslation: "[133] ______ 詳細的逐步安裝說明已發布於內部員工網站。",
            optionsTranslation: [
                "未能在3月25日前完成此步驟將導致內部網路權限遭到暫時停用。",
                "我們的年度股東大會將於高階主管會議廳舉行。",
                "先前的作業系統版本已不再享有第三方保固範圍。",
                "位於二樓的員工餐廳將於下週整週進行重新裝修。"
            ],
            explanation: "【完整句子插入題】前文提到所有員工需配置驗證器以確保連線順暢，後文緊接著提到「已發布詳細安裝步驟」。選項 (A)「Failure to complete this step...」承接前句的設置步驟，明確指出截止期限與未完成的後果，具有高度的上下文連貫性；其餘選項均與 IT 帳號升級無關。",
            optionExplanations: [
                "(A) 正確，承接前述配置要求，明確提出截止日與網路停權警示，邏輯完全連貫。",
                "(B) 討論股東大會地點，與 IT 安全通知主題完全脫節。",
                "(C) 討論第三方硬體/系統保固，非本段通知員工帳號操作的主旨。",
                "(D) 討論員工餐廳裝修，完全為無關干擾項。"
            ],
            difficulty: 2,
            tags: ["IT", "SentenceInsertion", "Part6"],
            isSentenceInsertion: true
        )
        
        let q4 = TOEICReadingQuestion(
            id: "p6_04",
            part: .part6,
            category: .prepositionsConjunctions,
            passageGroupId: "p6_p01",
            prompt: "Should you encounter any technical difficulties during setup, please do not hesitate to contact the IT Help Desk [134] ______ technical assistance.",
            options: [
                "for",
                "during",
                "among",
                "against"
            ],
            correctAnswer: 0,
            promptTranslation: "若您在設定過程中遇到任何技術困難，請隨時聯繫 IT 服務台以 [134] ______ 技術協助。",
            optionsTranslation: [
                "為了 / 以獲得（介系詞）",
                "在……期間（介系詞）",
                "在……之中（三者以上介系詞）",
                "反對 / 倚靠（介系詞）"
            ],
            explanation: "【介系詞慣用語】「contact someone for assistance（為了尋求協助而聯繫某人）」是商務通信的標準慣用句型，介系詞 for 表目的。",
            optionExplanations: [
                "(A) for 正確，表尋求協助的目的（contact ... for assistance）。",
                "(B) during 表時間區段（在……期間），語意不通順。",
                "(C) among 用於三者以上的群體之中，不能連接抽象名詞 assistance。",
                "(D) against 表反對、抵擋或碰撞，不合文意。"
            ],
            difficulty: 1,
            tags: ["IT", "Preposition", "Part6"],
            isSentenceInsertion: false
        )
        
        return TOEICReadingUnit(
            id: "p6_unit_01",
            part: .part6,
            passages: [passage],
            questions: [q1, q2, q3, q4]
        )
    }
    
    // MARK: - Unit 2: 公司內部備忘錄 (Internal Memo)
    // 情境：人資長發布年中績效考核評估時程與主管面談規範
    
    private static var unit02_hrPerformanceReviewMemo: TOEICReadingUnit {
        let passage = ReadingPassageItem(
            id: "p6_p02",
            type: .memo,
            title: "Memorandum: Mid-Year Performance Evaluation Cycle",
            body: """
To: All Department Supervisors and Team Leads
From: Brenda Vance, Director of Human Resources
Date: June 5
Subject: Mid-Year Performance Evaluation Cycle

The mid-year performance review cycle will officially commence on Monday, June 9. It is vital that managers evaluate their direct reports [135] ______ and provide objective assessments based on previously agreed milestones.

Constructive dialogue remains the cornerstone of our professional development framework. Managers should highlight exceptional contributions while offering [136] ______ guidance on areas requiring improvement. 

[137] ______ This practice ensures that employees have an opportunity to clarify expectations and voice career aspirations.

All completed appraisal dossiers must be formally submitted to the HR digital portal no later than 5:00 PM on Friday, June 27. The executive board [138] ______ these submissions during the upcoming budget review to determine annual promotional considerations.

Thank you for your leadership and dedication to team growth.
""",
            translationZh: """
收件者：全體部門主管與團隊組長
寄件者：人力資源部總監 布蘭達・凡斯 (Brenda Vance)
日期：6月5日
主旨：年中績效考核週期

年中績效評估週期將於6月9日（週一）正式展開。各級主管務必徹徹底底地 [135] ______ 評估直屬員工，並根據先前共同議定的工作里程碑提供客觀評量。

建設性的對話是我們專業發展體系的基石。主管應肯定同仁的卓越貢獻，同時針對需要改進之處提供具體明確的 [136] ______ 指引。

強烈建議主管在送出最終評分前，與每位員工安排一對一討論會議。[137] ______ 這樣的做法可確保員工有機會釐清工作期望，並表達職涯抱負。

所有填寫完畢的評估檔案，最晚必須在6月27日（週五）下午5點前正式上傳至人資數位入口網站。執行董事會將在即將到來的預算審查會議中 [138] ______ 這些審查資料，以決定年度晉升名單。

感謝各位在帶領團隊成長上的卓越領導力與付出。
"""
        )
        
        let q5 = TOEICReadingQuestion(
            id: "p6_05",
            part: .part6,
            category: .partOfSpeech,
            passageGroupId: "p6_p02",
            prompt: "It is vital that managers evaluate their direct reports [135] ______ and provide objective assessments based on previously agreed milestones.",
            options: [
                "thorough",
                "thoroughly",
                "thoroughness",
                "more thorough"
            ],
            correctAnswer: 1,
            promptTranslation: "各級主管務必 [135] ______ 評估直屬員工，並根據先前共同議定的工作里程碑提供客觀評量。",
            optionsTranslation: [
                "徹底的（形容詞原級）",
                "徹底地 / 周詳地（副詞）",
                "徹底 / 周密（名詞）",
                "更徹底的（形容詞比較級）"
            ],
            explanation: "【詞性判定】此處空格修飾動詞 evaluate（評估），且後方以對等連接詞 and 連接另一個副詞 constructively（建設性地，或省略的平行結構），因此空格必須填入副詞 thoroughly。",
            optionExplanations: [
                "(A) thorough 為形容詞，不可修飾動詞 evaluate。",
                "(B) thoroughly 正確，副詞修飾主要動詞 evaluate。",
                "(C) thoroughness 為名詞，受詞已有 their direct reports，句中無其位置。",
                "(D) more thorough 為形容詞比較級，缺乏副詞結尾且無比較對象。"
            ],
            difficulty: 1,
            tags: ["HR", "PartOfSpeech", "Part6"],
            isSentenceInsertion: false
        )
        
        let q6 = TOEICReadingQuestion(
            id: "p6_06",
            part: .part6,
            category: .businessVocabulary,
            passageGroupId: "p6_p02",
            prompt: "Managers should highlight exceptional contributions while offering [136] ______ guidance on areas requiring improvement.",
            options: [
                "specific",
                "hesitant",
                "reluctant",
                "casual"
            ],
            correctAnswer: 0,
            promptTranslation: "主管應肯定同仁的卓越貢獻，同時針對需要改進之處提供 [136] ______ 的指引。",
            optionsTranslation: [
                "具體明確的（形容詞）",
                "猶豫遲疑的（形容詞）",
                "不情願的（形容詞）",
                "隨便的 / 非正式的（形容詞）"
            ],
            explanation: "【字彙情境理解】在職場考核情境中，指導員工改善工作缺點必須提供「具體明確的指引（specific guidance）」，符合商務溝通原則。",
            optionExplanations: [
                "(A) specific 正確，形容詞「具體的、明確的」，與 guidance 搭配符合人資績效管理意涵。",
                "(B) hesitant 表「猶豫不決的」，不符合專業主管考核語境。",
                "(C) reluctant 表「不情願的、勉強的」，不合句意。",
                "(D) casual 表「隨便的、非正式的」，與正式評估流程衝突。"
            ],
            difficulty: 1,
            tags: ["HR", "Vocabulary", "Part6"],
            isSentenceInsertion: false
        )
        
        let q7 = TOEICReadingQuestion(
            id: "p6_07",
            part: .part6,
            category: .sentenceInsertion,
            passageGroupId: "p6_p02",
            prompt: "[137] ______ This practice ensures that employees have an opportunity to clarify expectations and voice career aspirations.",
            options: [
                "Supervisors are strongly advised to schedule in-person discussion sessions before finalizing any rating.",
                "Parking permits for the underground garage will expire at the end of the current quarter.",
                "The travel expense reimbursement policy was recently amended by the finance committee.",
                "Overtime compensation will be credited directly to individual payroll bank accounts."
            ],
            correctAnswer: 0,
            promptTranslation: "[137] ______ 這樣的做法可確保員工有機會釐清工作期望，並表達職涯抱負。",
            optionsTranslation: [
                "強烈建議主管在敲定任何評分之前，先與員工安排面對面會談。",
                "地下停車場的停車證將於本季末到期失效。",
                "差旅費報銷政策近期已經由財務委員會修訂完畢。",
                "加班津貼將於次月直接匯入個別薪資銀行帳戶。"
            ],
            explanation: "【完整句子插入題】後文緊接著說「This practice ensures that employees have an opportunity to clarify expectations...（這樣的做法確保員工有機會釐清期望）」，表示前文必定提到某種具體做法（practice）。選項 (A) 提到安排面對面討論會議，與後文的 This practice 形成完美指涉。",
            optionExplanations: [
                "(A) 正確，提出主管應與員工親自排定面談（in-person discussion sessions），後文以 This practice 呼應承接。",
                "(B) 提及停車證，與考核面談毫無關聯。",
                "(C) 討論差旅報銷政策，偏離績效考核主題。",
                "(D) 討論加班費發放，屬薪資帳務細節，非本段對話指引。"
            ],
            difficulty: 2,
            tags: ["HR", "SentenceInsertion", "Part6"],
            isSentenceInsertion: true
        )
        
        let q8 = TOEICReadingQuestion(
            id: "p6_08",
            part: .part6,
            category: .verbTenseVoice,
            passageGroupId: "p6_p02",
            prompt: "The executive board [138] ______ these submissions during the upcoming budget review to determine annual promotional considerations.",
            options: [
                "will examine",
                "examined",
                "has examined",
                "was examining"
            ],
            correctAnswer: 0,
            promptTranslation: "執行董事會將在即將到來的預算審查會議中 [138] ______ 這些審查資料，以決定年度晉升名單。",
            optionsTranslation: [
                "將審查（未來式）",
                "審查了（過去式）",
                "已經審查（現在完成式）",
                "當時正在審查（過去進行式）"
            ],
            explanation: "【時態判斷】句中含有「during the upcoming budget review（在即將到來的預算審查期間）」，明確指示未來的事件。主詞 The executive board 將在未來執行 examine 動作，故選未來式 will examine。",
            optionExplanations: [
                "(A) will examine 正確，符合未來的時間狀語 the upcoming budget review。",
                "(B) examined 為過去式，與 upcoming（即將到來的）語意相悖。",
                "(C) has examined 為現在完成式，表示已經審查完成，不合邏輯。",
                "(D) was examining 為過去進行式，時態錯誤。"
            ],
            difficulty: 1,
            tags: ["HR", "Tense", "Part6"],
            isSentenceInsertion: false
        )
        
        return TOEICReadingUnit(
            id: "p6_unit_02",
            part: .part6,
            passages: [passage],
            questions: [q5, q6, q7, q8]
        )
    }
    
    // MARK: - Unit 3: 商務通知與活動安排 (Business Notice / Event Arrangement)
    // 情境：先鋒物流宣布全新自動化物流中心開幕典禮與合作夥伴參訪邀請
    
    private static var unit03_logisticsCenterNotice: TOEICReadingUnit {
        let passage = ReadingPassageItem(
            id: "p6_p03",
            type: .notice,
            title: "Public Notice: Vanguard Logistics Unveils Automated Hub",
            body: """
FOR IMMEDIATE RELEASE
Seattle, WA — Vanguard Logistics is proud to announce the grand opening of its newest distribution facility, strategically [139] ______ adjacent to Port Metro. 

[140] ______ Equipped with autonomous sorting robotics and temperature-controlled storage chambers, the center represents a transformative investment in supply chain modernization.

The ceremonial ribbon-cutting will take place on Thursday, October 16, at 10:00 AM, [141] ______ a VIP tour and an executive networking luncheon. Regional trade partners, municipal officials, and logistics analysts are cordially invited to attend.

Due to strict capacity regulations within the active operational areas, prospective attendees must confirm [142] ______ reservations by October 8 through the official event registration portal.

Media Contact:
Elena Rostova, Corporate Communications
media@vanguardlogistics.com
""",
            translationZh: """
即時發布新聞稿
華盛頓州西雅圖 — 先鋒物流 (Vanguard Logistics) 榮耀宣布其最新物流配送中心即將盛大開幕，該中心地理位置優越，[139] ______ 緊鄰大都會港口。

該中心預計將大幅縮短整個西北太平洋地區貨物抵達客戶的配送時間。[140] ______ 中心內部配備了自主分揀機器人與溫控倉儲空間，代表了我們在供應鏈現代化方面的關鍵投資。

正式的剪綵典禮將於10月16日（週四）上午10點舉行，[141] ______ 緊接著是貴賓專屬導覽與高階主管交流午宴。我們誠摯邀請區域貿易夥伴、市府官員及物流產業分析師蒞臨共襄盛舉。

由於作業運轉區域受到嚴格的容納人數法規限制，有意參加的貴賓必須在10月8日之前透過官方活動登記網站確認 [142] ______ 預約席位。

媒體聯絡人：
艾蓮娜・羅斯托娃 (Elena Rostova)，企業傳播部
media@vanguardlogistics.com
"""
        )
        
        let q9 = TOEICReadingQuestion(
            id: "p6_09",
            part: .part6,
            category: .businessVocabulary,
            passageGroupId: "p6_p03",
            prompt: "Vanguard Logistics is proud to announce the grand opening of its newest distribution facility, strategically [139] ______ adjacent to Port Metro.",
            options: [
                "located",
                "vacant",
                "postponed",
                "terminated"
            ],
            correctAnswer: 0,
            promptTranslation: "先鋒物流榮耀宣布其最新物流配送中心即將盛大開幕，該中心地理位置優越，[139] ______ 緊鄰大都會港口。",
            optionsTranslation: [
                "坐落於 / 位於（形容詞/過去分詞）",
                "空置的 / 未被佔用的（形容詞）",
                "延期的（形容詞/過去分詞）",
                "終止的 / 解僱的（形容詞/過去分詞）"
            ],
            explanation: "【商務搭配詞】「strategically located（地理位置優越地坐落於……）」是商務房地產與物流英文極高頻的固定慣用語，分詞片語修飾前面的 distribution facility。",
            optionExplanations: [
                "(A) located 正確，strategically located 表「位居戰略要地、地理位置極佳」。",
                "(B) vacant 表「空著的、無人的」，與全新盛大開幕的物流中心矛盾。",
                "(C) postponed 表「延期的」，不合文意。",
                "(D) terminated 表「終止的、契約結束的」，語意錯誤。"
            ],
            difficulty: 1,
            tags: ["Logistics", "Vocabulary", "Part6"],
            isSentenceInsertion: false
        )
        
        let q10 = TOEICReadingQuestion(
            id: "p6_10",
            part: .part6,
            category: .sentenceInsertion,
            passageGroupId: "p6_p03",
            prompt: "[140] ______ Equipped with autonomous sorting robotics and temperature-controlled storage chambers, the center represents a transformative investment in supply chain modernization.",
            options: [
                "The facility is expected to dramatically reduce shipment transit durations across the Pacific Rim.",
                "Severe rainstorms forced airport authorities to redirect inbound cargo flights.",
                "Workers must submit their overtime claims to the accounting office every Friday.",
                "Our previous shipping partner filed for restructuring under bankruptcy regulations."
            ],
            correctAnswer: 0,
            promptTranslation: "[140] ______ 中心內部配備了自主分揀機器人與溫控倉儲空間，代表了我們在供應鏈現代化方面的關鍵投資。",
            optionsTranslation: [
                "該設施預計將大幅縮短整個太平洋沿岸地區的貨物運輸時間。",
                "猛烈的暴風雨迫使機場當局將入境貨運航班改道。",
                "員工必須在每週五之前將加班申請單提交給會計辦公室。",
                "我們之前的航運合作夥伴根據破產法規申請了組織重組。"
            ],
            explanation: "【完整句子插入題】本段討論全新自動化物流中心的強大優勢。選項 (A) 指出該設施預計能「顯著縮短貨物運送時間（reduce shipment transit durations）」，與後句「配備自主分揀機器人，代表供應鏈現代化投資」在商業效益與技術規格上完美呼應。",
            optionExplanations: [
                "(A) 正確，說明新設施帶來的運送效率提升，與後文配備先進機器人的語境相得益彰。",
                "(B) 講暴風雨導致班機改道，屬突發天災新聞，與慶祝新中心落成無關。",
                "(C) 討論內部員工加班費請領，屬內部會計細節。",
                "(D) 提及過去夥伴破產，屬負面商業訊息，與新設施開幕的新聞稿調性不符。"
            ],
            difficulty: 2,
            tags: ["Logistics", "SentenceInsertion", "Part6"],
            isSentenceInsertion: true
        )
        
        let q11 = TOEICReadingQuestion(
            id: "p6_11",
            part: .part6,
            category: .prepositionsConjunctions,
            passageGroupId: "p6_p03",
            prompt: "The ceremonial ribbon-cutting will take place on Thursday, October 16, at 10:00 AM, [141] ______ a VIP tour and an executive networking luncheon.",
            options: [
                "followed by",
                "instead of",
                "in spite of",
                "on behalf of"
            ],
            correctAnswer: 0,
            promptTranslation: "正式的剪綵典禮將於10月16日（週四）上午10點舉行，[141] ______ 貴賓專屬導覽與高階主管交流午宴。",
            optionsTranslation: [
                "隨後進行 / 緊接著（分詞片語介系詞）",
                "而不是 / 代替（介系詞片語）",
                "儘管 / 雖然（介系詞片語）",
                "代表 / 作為……的代表（介系詞片語）"
            ],
            explanation: "【活動流程連接詞】在活動日程與公關邀請函中，「event A, followed by event B」是表達「A活動結束後緊接著進行B活動」的標準高頻用法。",
            optionExplanations: [
                "(A) followed by 正確，表示剪綵儀式結束後接著進行貴賓參訪與午餐會。",
                "(B) instead of 表示「取而代之、而不是」，語意不通。",
                "(C) in spite of 表示轉折「儘管、雖然」，前後並無對立衝突語境。",
                "(D) on behalf of 表示「代表某人」，後方連接名詞應為人或團體，不可接活動名詞。"
            ],
            difficulty: 1,
            tags: ["Event", "Preposition", "Part6"],
            isSentenceInsertion: false
        )
        
        let q12 = TOEICReadingQuestion(
            id: "p6_12",
            part: .part6,
            category: .pronouns,
            passageGroupId: "p6_p03",
            prompt: "Due to strict capacity regulations within the active operational areas, prospective attendees must confirm [142] ______ reservations by October 8 through the official event registration portal.",
            options: [
                "their",
                "theirs",
                "them",
                "they"
            ],
            correctAnswer: 0,
            promptTranslation: "由於作業運轉區域受到嚴格的容納人數法規限制，有意參加的貴賓必須在10月8日之前確認 [142] ______ 預約席位。",
            optionsTranslation: [
                "他們的（所有格形容詞）",
                "他們的（所有格代名詞）",
                "他們（受格代名詞）",
                "他們（主格代名詞）"
            ],
            explanation: "【代名詞格位判定】空格後方有名詞「reservations（預約席位）」，需要所有格形容詞修飾名詞。前面主詞為複數名詞「prospective attendees（預期參加者）」，因此選用複數所有格「their」。",
            optionExplanations: [
                "(A) their 正確，所有格形容詞修飾後方名詞 reservations。",
                "(B) theirs 為所有格代名詞（相當於 their + 名詞），後方不可再接受格名詞。",
                "(C) them 為受格代名詞，不可置於名詞前作修飾語。",
                "(D) they 為主格代名詞，在此不可修飾名詞。"
            ],
            difficulty: 1,
            tags: ["Event", "Pronoun", "Part6"],
            isSentenceInsertion: false
        )
        
        return TOEICReadingUnit(
            id: "p6_unit_03",
            part: .part6,
            passages: [passage],
            questions: [q9, q10, q11, q12]
        )
    }
    
    // MARK: - Unit 4: 商業服務與客戶溝通 (Customer Communication / Commercial Service)
    // 情境：雲端服務商向企業客戶說明週末伺服器排程維護升級與安全保證
    
    private static var unit04_cloudMaintenanceCustomerLetter: TOEICReadingUnit {
        let passage = ReadingPassageItem(
            id: "p6_p04",
            type: .letter,
            title: "Customer Advisory: Scheduled Server Infrastructure Upgrade",
            body: """
Stratus Cloud Enterprise Solutions
1200 Innovation Parkway, Suite 400
Austin, TX 78759

September 22

Dear Valued Business Client,

At Stratus Cloud, we continuously invest in state-of-the-art server hardware to guarantee the highest standards of reliability. In order to optimize database response times, scheduled infrastructure maintenance [143] ______ on our North American clusters this coming Sunday, September 28, between 2:00 AM and 5:00 AM Central Standard Time.

[144] ______ this scheduled maintenance window, access to the administrative dashboard may experience brief, intermittent interruptions. 

[145] ______ Automated backup redundancies will remain active continuously throughout the procedure.

We appreciate your patience as we continue to [146] ______ the performance and dependability of our enterprise cloud services. Should your technical team require further clarification, our account engineering group is on standby around the clock.

Warm regards,
David Sterling
Vice President of Client Operations
Stratus Cloud Solutions
""",
            translationZh: """
Stratus 企業雲端解決方案
奧斯汀市創新大道1200號400室
德州 78759

9月22日

親貴的企業客戶您好：

在 Stratus Cloud，我們持續投資最頂尖的伺服器硬體設備，以確保最高水準的系統可靠度。為了優化資料庫回應速度，我們將於本週日（9月28日）中部標準時間凌晨2:00至5:00期間，對北美伺服器集群 [143] ______ 例行基礎設施維護。

在 [144] ______ 這次預定的維護期間，管理後台儀表板的連線存取可能會遭遇短暫的間歇性中斷。

請放心，您儲存的所有資料均安全無虞，完全不受任何影響。[145] ______ 在整個維護程序中，自動備份備援機制將保持全天候持續運轉。

我們非常感謝您的耐心與理解，我們將持續致力於 [146] ______ 企業雲端服務的效能與穩定度。若貴公司的技術團隊需要進一步諮詢，我們的專案工程小組將隨時全天候待命提供支援。

客戶營運副總裁
大衛・史特林 (David Sterling) 敬上
Stratus 雲端解決方案
"""
        )
        
        let q13 = TOEICReadingQuestion(
            id: "p6_13",
            part: .part6,
            category: .verbTenseVoice,
            passageGroupId: "p6_p04",
            prompt: "In order to optimize database response times, scheduled infrastructure maintenance [143] ______ on our North American clusters this coming Sunday, September 28, between 2:00 AM and 5:00 AM Central Standard Time.",
            options: [
                "will be performed",
                "performed",
                "was performing",
                "has performed"
            ],
            correctAnswer: 0,
            promptTranslation: "為了優化資料庫回應速度，例行基礎設施維護將於本週日（9月28日）[143] ______ 在我們的北美伺服器集群上進行。",
            optionsTranslation: [
                "將被執行（未來被動態）",
                "執行了（過去主動/被動不完整）",
                "當時正在執行（過去進行主動）",
                "已經執行（現在完成主動）"
            ],
            explanation: "【時態與語態判定】主詞為「scheduled infrastructure maintenance（排定的維護工程）」，它是「被執行（be performed）」，必須用被動語態；時間狀語為「this coming Sunday（即將到來的本週日）」，屬於未來時間，因此需使用未來被動態「will be performed」。",
            optionExplanations: [
                "(A) will be performed 正確，未來被動態，符合事物主詞與未來維護時間。",
                "(B) performed 為過去主動式或缺少助動詞的被動式，時態不符。",
                "(C) was performing 為過去進行式主動語態，維護工程不能自己執行動作。",
                "(D) has performed 為現在完成式主動語態，語態與時態皆錯。"
            ],
            difficulty: 1,
            tags: ["CustomerService", "Voice", "Part6"],
            isSentenceInsertion: false
        )
        
        let q14 = TOEICReadingQuestion(
            id: "p6_14",
            part: .part6,
            category: .prepositionsConjunctions,
            passageGroupId: "p6_p04",
            prompt: "[144] ______ this scheduled maintenance window, access to the administrative dashboard may experience brief, intermittent interruptions.",
            options: [
                "During",
                "While",
                "Whereas",
                "Unless"
            ],
            correctAnswer: 0,
            promptTranslation: "在 [144] ______ 這次預定的維護期間，管理後台儀表板的連線存取可能會遭遇短暫的間歇性中斷。",
            optionsTranslation: [
                "在……期間（介系詞）",
                "當……的時候（連接詞，後接子句）",
                "然而 / 儘管（連接詞，後接子句）",
                "除非（連接詞，後接子句）"
            ],
            explanation: "【介系詞 vs 連接詞】空格後方「this scheduled maintenance window（這次排定的維護時段）」是名詞片語，並非含有動詞的完整子句，因此必須選用介系詞「During」。",
            optionExplanations: [
                "(A) During 正確，介系詞，後接名詞片語表時間段落（During this scheduled maintenance window）。",
                "(B) While 為從屬連接詞，後方必須接完整子句（S + V），不可直接接名詞片語。",
                "(C) Whereas 為連接詞，表對比「然而」，後接子句。",
                "(D) Unless 為連接詞，表「除非」，後接子句。"
            ],
            difficulty: 1,
            tags: ["CustomerService", "Preposition", "Part6"],
            isSentenceInsertion: false
        )
        
        let q15 = TOEICReadingQuestion(
            id: "p6_15",
            part: .part6,
            category: .sentenceInsertion,
            passageGroupId: "p6_p04",
            prompt: "[145] ______ Automated backup redundancies will remain active continuously throughout the procedure.",
            options: [
                "Rest assured that all customer data will remain completely secure and intact during the upgrade.",
                "Invoices for monthly subscription plans are delivered via electronic postal service.",
                "Applicants seeking engineering positions must provide accredited professional credentials.",
                "The corporate retreat received positive feedback from forty participating executives."
            ],
            correctAnswer: 0,
            promptTranslation: "[145] ______ 在整個維護程序中，自動備份備援機制將保持全天候持續運轉。",
            optionsTranslation: [
                "請放心，所有客戶資料在升級期間均將保持絕對安全且完整無損。",
                "每月訂閱方案的發票將透過電子郵寄方式送達。",
                "申請工程職位的應徵者必須檢附經認證之專業證照。",
                "本次企業員工靜修活動獲得了四十位參與主管的高度肯定。"
            ],
            explanation: "【完整句子插入題】前文提到後台可能會有短暫連線中斷，後文緊接著指出「自動備份備援將全程保持運作」。選項 (A)「Rest assured that all customer data will remain completely secure...（請客戶安心，所有資料保證安全無虞）」安撫客戶對斷線的疑慮，前後語氣與邏輯一氣呵成。",
            optionExplanations: [
                "(A) 正確，向客戶承諾資料安全性，完美銜接前後文對系統維護與備份的說明。",
                "(B) 提及月費發票郵寄方式，與維護公告無關。",
                "(C) 討論應徵工程師條件，屬人資招募主題。",
                "(D) 討論員工靜修活動反饋，偏離客戶系統維護主旨。"
            ],
            difficulty: 2,
            tags: ["CustomerService", "SentenceInsertion", "Part6"],
            isSentenceInsertion: true
        )
        
        let q16 = TOEICReadingQuestion(
            id: "p6_16",
            part: .part6,
            category: .businessVocabulary,
            passageGroupId: "p6_p04",
            prompt: "We appreciate your patience as we continue to [146] ______ the performance and dependability of our enterprise cloud services.",
            options: [
                "enhance",
                "deteriorate",
                "terminate",
                "hesitate"
            ],
            correctAnswer: 0,
            promptTranslation: "我們非常感謝您的耐心與理解，我們將持續致力於 [146] ______ 企業雲端服務的效能與穩定度。",
            optionsTranslation: [
                "提升 / 增強（及物動詞）",
                "惡化 / 墮落（不及物動詞）",
                "終止 / 結束（及物動詞）",
                "猶豫 / 遲疑（不及物動詞）"
            ],
            explanation: "【商務核心字彙】「continue to enhance the performance and dependability（持續提升效能與穩定度）」是商務通信表達追求卓越與服務品質提升的正向搭配詞。",
            optionExplanations: [
                "(A) enhance 正確，表「增強、提升（效能、品質）」，與 performance and dependability 搭配恰當。",
                "(B) deteriorate 表「使惡化、衰退」，語意負面相悖。",
                "(C) terminate 表「終止、結束」，服務商不會主動終止自身效能。",
                "(D) hesitate 表「猶豫不決」，不及物動詞且文意不通。"
            ],
            difficulty: 1,
            tags: ["CustomerService", "Vocabulary", "Part6"],
            isSentenceInsertion: false
        )
        
        return TOEICReadingUnit(
            id: "p6_unit_04",
            part: .part6,
            passages: [passage],
            questions: [q13, q14, q15, q16]
        )
    }
}
