import Foundation

// MARK: - TOEIC Part 7 Question Bank Data (54 原創題目與文章)
// 包含 Single Passages (29 題), Double Passages (10 題), Triple Passages (15 題)
// 題號精確對應正式多益 147 至 200 題

public struct TOEICPart7Data {
    
    public static func loadUnits() -> [TOEICReadingUnit] {
        return [
            // ==========================================
            // A. Single Passages: Units 1 - 11 (29 題, 147-175)
            // ==========================================
            loadUnit01(), // Q147-148 (2題, Email)
            loadUnit02(), // Q149-150 (2題, Memo)
            loadUnit03(), // Q151-152 (2題, Advertisement)
            loadUnit04(), // Q153-154 (2題, Online Chat)
            loadUnit05(), // Q155-157 (3題, Business Letter)
            loadUnit06(), // Q158-160 (3題, Schedule)
            loadUnit07(), // Q161-163 (3題, Customer Review)
            loadUnit08(), // Q164-166 (3題, News Article)
            loadUnit09(), // Q167-169 (3題, Instructions)
            loadUnit10(), // Q170-172 (3題, Company Announcement)
            loadUnit11(), // Q173-175 (3題, Invoice)
            
            // ==========================================
            // B. Double Passages: Units 12 - 13 (10 題, 176-185)
            // ==========================================
            loadUnit12(), // Q176-180 (5題, Email + Proposal)
            loadUnit13(), // Q181-185 (5題, Recall Notice + Warranty Letter)
            
            // ==========================================
            // C. Triple Passages: Units 14 - 16 (15 題, 186-200)
            // ==========================================
            loadUnit14(), // Q186-190 (5題, Job Ad + Cover Letter + Interview Email)
            loadUnit15(), // Q191-195 (5題, Order Invoice + Delay Notice + Resolution Email)
            loadUnit16()  // Q196-200 (5題, Conference Notice + Speaker Bio + Feedback Survey)
        ]
    }
    
    // MARK: - Unit 1: Single Passage (Email) - Q147-148 (2 題)
    private static func loadUnit01() -> TOEICReadingUnit {
        let passage = ReadingPassageItem(
            id: "p7_p01",
            passageGroupId: "p7_unit_01",
            type: .email,
            title: "Mandatory Multi-Factor Authentication (MFA) Setup",
            body: """
To: All Staff <allstaff@nexastech.com>
From: IT Security Team <it-security@nexastech.com>
Date: March 14, 2026
Subject: Action Required: Mandatory Multi-Factor Authentication Setup

Dear Colleagues,

In accordance with our updated enterprise cybersecurity policy, all employees must activate Multi-Factor Authentication (MFA) on their corporate accounts by Friday, March 20, at 5:00 P.M.

This security protocol requires you to download the "NexaAuth" application onto your smartphone and register your employee identification number. After the deadline, system access will be restricted for unverified accounts, preventing logins to company email, client databases, and internal servers.

Should you encounter difficulties during the installation, please submit an urgent ticket through the internal IT portal or contact the Help Desk directly at extension 4022. Our technicians are available Monday through Friday from 8:00 A.M. to 6:00 P.M.

Sincerely,
IT Security Operations Team
Nexa Technologies
""",
            translationZh: """
收件者：全體同仁 <allstaff@nexastech.com>
寄件者：資訊安全小組 <it-security@nexastech.com>
日期：2026年3月14日
主旨：必須配合事項：強制啟用多因素身分驗證 (MFA)

親愛的同仁：

依照本公司最新修訂之企業資訊安全政策，所有員工必須於3月20日（星期五）下午5:00前，在其企業帳號上完成多因素身分驗證 (MFA) 的啟用手續。

此安全協議要求您在智慧型手機上下載「NexaAuth」應用程式，並註冊您的員工編號。截止時間過後，尚未通過驗證的帳號將被限制系統存取權限，屆時將無法登入公司電子郵件、客戶資料庫及內部伺服器。

若您在安裝過程中遇到困難，請透過內部 IT 入口網站提交緊急支援單，或直接撥打分機 4022 聯繫服務台。我們的工程師於週一至週五上午 8:00 至下午 6:00 提供技術諮詢服務。

資訊安全維運小組 敬上
Nexa 科技
""",
            difficulty: 1,
            wordCount: 145
        )
        
        let q147 = TOEICReadingQuestion(
            id: "p7_01",
            part: .part7,
            category: .purpose,
            passageGroupId: "p7_unit_01",
            questionNumber: 147,
            prompt: "What is the main purpose of the e-mail?",
            options: [
                "To introduce a new member of the IT department",
                "To instruct employees on a mandatory security requirement",
                "To announce a scheduled maintenance shutdown of email servers",
                "To promote a newly developed smartphone model"
            ],
            correctAnswer: 1,
            promptTranslation: "這封電子郵件的主要目的是什麼？",
            optionsTranslation: [
                "介紹 IT 部門的新成員",
                "指示員工遵守強制性的資訊安全要求",
                "宣布電子郵件伺服器的定期維護停機",
                "宣傳一款新開發的智慧型手機"
            ],
            explanation: "信件開頭明確指出所有員工必須在3月20日前完成多因素驗證 (MFA) 啟用，未完成者將被限制存取，因此主要目的是指示全體員工履行強制性的資安要求。",
            optionExplanations: [
                "(A) 錯誤：信件並未介紹新進員工。",
                "(B) 正確：符合信件核心旨趣（通知並要求員工完成 MFA 設定）。",
                "(C) 錯誤：信件並未宣布伺服器定期停機，而是限制未驗證帳號的存取。",
                "(D) 錯誤：NexaAuth 是驗證 App，而非推廣新款手機。"
            ],
            difficulty: 1,
            tags: ["IT", "Security", "Email"]
        )
        
        let q148 = TOEICReadingQuestion(
            id: "p7_02",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "p7_unit_01",
            questionNumber: 148,
            prompt: "What should employees do if they need assistance with the installation?",
            options: [
                "Visit the IT office on the weekend",
                "Purchase a new smartphone from human resources",
                "Call the Help Desk at extension 4022",
                "Reset their corporate email password immediately"
            ],
            correctAnswer: 2,
            promptTranslation: "若員工在安裝時需要協助，他們應該怎麼做？",
            optionsTranslation: [
                "在週末前往 IT 辦公室",
                "向人力資源部購買新手機",
                "撥打分機 4022 聯繫服務台",
                "立即重設其企業電子郵件密碼"
            ],
            explanation: "第三段明確提到：'Should you encounter difficulties during the installation, please... contact the Help Desk directly at extension 4022.'，故正確答案為撥打分機 4022。",
            optionExplanations: [
                "(A) 錯誤：技術人員服務時間為週一至週五，週末未開放。",
                "(B) 錯誤：信件未提及向人資部購機。",
                "(C) 正確：第三段明確指示可致電分機 4022 尋求協助。",
                "(D) 錯誤：信件並未要求重設密碼以解決安裝問題。"
            ],
            difficulty: 1,
            tags: ["IT", "SpecificInfo"]
        )
        
        return TOEICReadingUnit(
            id: "p7_unit_01",
            part: .part7,
            passageSetType: .single,
            passages: [passage],
            questions: [q147, q148]
        )
    }
    
    // MARK: - Unit 2: Single Passage (Office Memo) - Q149-150 (2 題)
    private static func loadUnit02() -> TOEICReadingUnit {
        let passage = ReadingPassageItem(
            id: "p7_p02",
            passageGroupId: "p7_unit_02",
            type: .memo,
            title: "Temporary Relocation During 4th Floor Renovation",
            body: """
MEMORANDUM

To: All Fourth Floor Personnel
From: Rachel Green, Director of Facilities Management
Date: April 8, 2026
Subject: Workspace Relocation for Scheduled Renovation

Please be advised that comprehensive renovation of the fourth floor will commence on Monday, April 20, and continue through Friday, May 1. This project involves the installation of energy-efficient LED lighting, soundproof meeting pods, and upgraded network cabling.

During this two-week period, the entire fourth floor will be inaccessible. Staff members currently situated on this floor are requested to temporarily relocate to the flexible hot-desking stations on the second floor or coordinate with their department heads for approved remote work arrangements.

All personal belongings, documents, and portable electronics must be cleared from your desks by 5:00 P.M. on Friday, April 17. Labeled storage boxes are available in the fourth-floor copy room for your convenience.

Thank you for your cooperation as we modernize our work environment.
""",
            translationZh: """
內部備忘錄

收件者：四樓全體同仁
寄件者：設施管理部總監 瑞秋·格林 (Rachel Green)
日期：2026年4月8日
主旨：配合定期整修之辦公座位臨時搬遷事宜

請注意，四樓全面的整修工程將於4月20日（星期一）展開，並持續進行至5月1日（星期五）。本次工程包含安裝節能 LED 照明系統、隔音會議艙以及全面升級網路線路。

在此為期兩週的施工期間，整個四樓將暫停開放。目前在該樓層辦公的同仁，請暫時遷至二樓的彈性共享座位區，或與部門主管協調獲准遠端居家辦公。

所有個人私人物品、文件與攜帶型電子產品，必須於4月17日（星期五）下午5:00前清理完畢。四樓影印室內備有已貼標籤的收納箱，歡迎同仁取用。

感謝大家在我們打造現代化工作環境期間的配合與體諒。
""",
            difficulty: 1,
            wordCount: 152
        )
        
        let q149 = TOEICReadingQuestion(
            id: "p7_03",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "p7_unit_02",
            questionNumber: 149,
            prompt: "What will happen on the fourth floor starting April 20?",
            options: [
                "A fire evacuation drill will be held",
                "Facility renovation and upgrades will take place",
                "New employees will move into private offices",
                "Departmental quarterly budget reviews will occur"
            ],
            correctAnswer: 1,
            promptTranslation: "從4月20日開始，四樓將發生什麼事？",
            optionsTranslation: [
                "將舉行火災逃生演習",
                "將進行設施整修與升級工程",
                "新進員工將遷入獨立辦公室",
                "將召開部門季度預算審查會議"
            ],
            explanation: "第一段明確指出：'renovation of the fourth floor will commence on Monday, April 20... involves the installation of energy-efficient LED lighting... and upgraded network cabling'，即展開整修升級工程。",
            optionExplanations: [
                "(A) 錯誤：文中未提及火警逃生演習。",
                "(B) 正確：符合第一段所述之裝修升級工程 (renovation and upgrades)。",
                "(C) 錯誤：文中無新員工搬入獨立辦公室之情事。",
                "(D) 錯誤：文中未涉及預算審核會議。"
            ],
            difficulty: 1,
            tags: ["Facilities", "Memo"]
        )
        
        let q150 = TOEICReadingQuestion(
            id: "p7_04",
            part: .part7,
            category: .inference,
            passageGroupId: "p7_unit_02",
            questionNumber: 150,
            prompt: "What are fourth-floor employees advised to do before April 17 at 5:00 P.M.?",
            options: [
                "Return their company laptops to the IT center",
                "Sign a new remote work contract with Human Resources",
                "Clear their desks of personal belongings and documents",
                "Submit architectural feedback for the new meeting pods"
            ],
            correctAnswer: 2,
            promptTranslation: "四樓員工被建議在4月17日下午5:00前做什麼？",
            optionsTranslation: [
                "將公司筆記型電腦繳回資訊中心",
                "與人資部簽署新的遠端工作合約",
                "將辦公桌上的個人物品與文件收拾清理乾淨",
                "針對新會議艙提出建築回饋意見"
            ],
            explanation: "第三段明確載明：'All personal belongings, documents, and portable electronics must be cleared from your desks by 5:00 P.M. on Friday, April 17.'，故正確選項為收拾私人物品與文件。",
            optionExplanations: [
                "(A) 錯誤：備忘錄並未要求繳回筆記型電腦。",
                "(B) 錯誤：僅需與主管協商遠端辦公，未要求與人資重簽合約。",
                "(C) 正確：完全吻合第三段所述之要求清理桌面物品。",
                "(D) 錯誤：文中未邀請員工提供設計意見。"
            ],
            difficulty: 1,
            tags: ["Facilities", "Inference"]
        )
        
        return TOEICReadingUnit(
            id: "p7_unit_02",
            part: .part7,
            passageSetType: .single,
            passages: [passage],
            questions: [q149, q150]
        )
    }
    
    // MARK: - Unit 3: Single Passage (Advertisement) - Q151-152 (2 題)
    private static func loadUnit03() -> TOEICReadingUnit {
        let passage = ReadingPassageItem(
            id: "p7_p03",
            passageGroupId: "p7_unit_03",
            type: .advertisement,
            title: "SavoryBites Corporate Catering Services",
            body: """
Elevate Your Corporate Dining with SavoryBites Catering!

Whether you are hosting an executive board meeting, an annual shareholder conference, or a client celebration, SavoryBites delivers restaurant-grade cuisine directly to your venue across the metropolitan area.

Why Leading Companies Choose SavoryBites:
• Gourmet Boxed Meals: Fresh, chef-curated sandwiches, grain bowls, and hot entrée sets.
• Full Dietary Accommodations: Delicious vegetarian, vegan, gluten-free, and nut-safe selections clearly labeled.
• Punctual White-Glove Delivery: Temperature-controlled transport ensuring meals arrive hot and ready to serve.
• Eco-Friendly Packaging: 100% biodegradable utensils and compostable containers.

Special Introductory Offer:
Place your first order before May 31 with a minimum subtotal of $300, and receive 15% off your entire invoice! Enter promo code "CORP15" during checkout.

Visit www.savorybites-catering.com to view our seasonal catering menus and request a customized quote today.
""",
            translationZh: """
讓 SavoryBites 餐飲外燴升級您的企業宴會體驗！

無論您是舉辦高階主管董事會議、年度股東大會還是客戶答謝宴，SavoryBites 都能將餐廳級的頂級佳餚直接送達大都會區的各個活動場地。

頂尖企業選擇 SavoryBites 的原因：
• 主廚精緻餐盒：新鮮、主廚親選的精緻三明治、健康穀物碗與熱食主餐套餐。
• 完整特殊飲食對應：提供標示清楚的蛋奶素、純素、無麩質與無堅果過敏安全餐點。
• 準時尊榮配送：溫控物流車輛，確保餐點抵達時熱騰騰隨時可享用。
• 環保包材：100% 可生物分解餐具與可堆肥容器。

開幕特惠活動：
凡於5月31日前首次訂餐且消費滿300美元以上，即可享有全單85折（15% off）優惠！結帳時請輸入折扣碼「CORP15」。

請即刻造訪 www.savorybites-catering.com 查看本季外燴菜單並索取專屬客製化報價單。
""",
            difficulty: 1,
            wordCount: 147
        )
        
        let q151 = TOEICReadingQuestion(
            id: "p7_05",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "p7_unit_03",
            questionNumber: 151,
            prompt: "What discount does SavoryBites offer to new corporate clients?",
            options: [
                "10% off any order over $150",
                "15% off orders exceeding $300 placed by May 31",
                "A free dessert tray with every morning meeting order",
                "Complimentary beverage service for orders placed on weekends"
            ],
            correctAnswer: 1,
            promptTranslation: "SavoryBites 為新的企業客戶提供什麼折扣？",
            optionsTranslation: [
                "任何滿150美元的訂單享9折",
                "5月31日前滿300美元之訂單享85折（15% off）",
                "每份早會訂單免費贈送點心拼盤",
                "週末下單享有免費飲料服務"
            ],
            explanation: "廣告末段優惠說明：'Place your first order before May 31 with a minimum subtotal of $300, and receive 15% off your entire invoice!'，因此是5月31日前滿300美元享15%折扣。",
            optionExplanations: [
                "(A) 錯誤：文中折扣為15%，門檻為$300。",
                "(B) 正確：符合廣告中首購滿$300享15%折扣之規定。",
                "(C) 錯誤：文中未提及贈送點心盤。",
                "(D) 錯誤：文中未提及週末免費飲料服務。"
            ],
            difficulty: 1,
            tags: ["Advertisement", "SpecificInfo"]
        )
        
        let q152 = TOEICReadingQuestion(
            id: "p7_06",
            part: .part7,
            category: .negativeFact,
            passageGroupId: "p7_unit_03",
            questionNumber: 152,
            prompt: "What service is NOT mentioned as a feature of SavoryBites Catering?",
            options: [
                "Dietary accommodations for vegetarians and vegans",
                "Eco-friendly, biodegradable packaging",
                "On-site live cooking stations with private chefs",
                "Punctual delivery in temperature-controlled vehicles"
            ],
            correctAnswer: 2,
            promptTranslation: "下列哪項服務未在廣告中被提及為 SavoryBites 的特色？",
            optionsTranslation: [
                "為蛋奶素與純素食者提供特殊飲食餐點",
                "環保、可生物分解之包裝材料",
                "由私人主廚現場料理之攤位服務",
                "溫控車輛準時配送"
            ],
            explanation: "文中特色項目條列了精緻餐盒、飲食需求對應、溫控準時配送、環保包材，但完全未提及提供私人主廚現場即席烹調 (live cooking stations)。",
            optionExplanations: [
                "(A) 錯誤：第二點明確列出素食與純素對應。",
                "(B) 錯誤：第四點明確列出 100% 可生物分解包裝。",
                "(C) 正確：此項目未在文中出現，為正解（NOT題）。",
                "(D) 錯誤：第三點明確列出溫控準時配送。"
            ],
            difficulty: 2,
            tags: ["Advertisement", "NegativeFact"]
        )
        
        return TOEICReadingUnit(
            id: "p7_unit_03",
            part: .part7,
            passageSetType: .single,
            passages: [passage],
            questions: [q151, q152]
        )
    }
    
    // MARK: - Unit 4: Single Passage (Online Chat) - Q153-154 (2 題)
    private static func loadUnit04() -> TOEICReadingUnit {
        let passage = ReadingPassageItem(
            id: "p7_p04",
            passageGroupId: "p7_unit_04",
            type: .chat,
            title: "Logistics Coordination Instant Chat",
            body: """
[10:10 A.M.] Marcus Vance:
Hi Kelly, David. Has the freight carrier provided any update regarding container shipment #CN-884 from Busan? The warehouse in Oakland was expecting it at dock 4 by noon today.

[10:12 A.M.] Kelly Lin:
I just spoke with the port authority dispatcher. The vessel docked late last night, but there is an unexpected crane maintenance shutdown at terminal 7. Offloading has been delayed by at least four hours.

[10:13 A.M.] Marcus Vance:
That is problematic. We have retail distributors scheduled to collect their wholesale electronics orders starting at 2:00 P.M.

[10:14 A.M.] David Zhao:
I will take care of it. I will contact the fleet supervisor to reroute our secondary carrier trucks directly to terminal 7 as soon as the gates reopen, and I'll send an advisory to our distributors rescheduling pickups to tomorrow morning.

[10:15 A.M.] Marcus Vance:
Great initiative, David. Kelly, please monitor the port portal and keep us posted as soon as the container clears customs.
""",
            translationZh: """
[上午 10:10] 馬庫斯·范斯 (Marcus Vance):
嗨 Kelly、David。貨運承運商有提供關於來自釜山的 #CN-884 貨櫃貨運最新消息嗎？奧克蘭倉庫原本預計今天中午在4號碼頭收貨。

[上午 10:12] 凱莉·林 (Kelly Lin):
我剛跟港務調度員通完電話。船隻昨晚很晚才靠港，但7號碼頭發生了意料之外的起重機維修停機。卸貨時間至少被延誤了4個小時。

[上午 10:13] 馬庫斯·范斯 (Marcus Vance):
這很麻煩。我們排定零售經銷商從今天下午2:00開始提領他們的批發電子產品訂單。

[上午 10:14] 大衛·趙 (David Zhao):
我來處理。我會聯繫車隊主管，一旦碼頭大門重新開放，就將我們的二線貨車直接調度到7號碼頭，同時我會向經銷商發布通知，將取貨時間改至明天上午。

[上午 10:15] 馬庫斯·范斯 (Marcus Vance):
太主動積極了，David。Kelly，請持續監控港口入口網站，一旦貨櫃通關完成請立即通知我們。
""",
            difficulty: 2,
            wordCount: 168
        )
        
        let q153 = TOEICReadingQuestion(
            id: "p7_07",
            part: .part7,
            category: .purpose,
            passageGroupId: "p7_unit_04",
            questionNumber: 153,
            prompt: "Why was the delivery of container shipment #CN-884 delayed?",
            options: [
                "Severe coastal fog prevented the ship from docking",
                "Equipment maintenance at the terminal caused an unloading delay",
                "The warehouse dock workers went on a sudden strike",
                "The customs documentation contained missing serial numbers"
            ],
            correctAnswer: 1,
            promptTranslation: "為什麼貨櫃貨件 #CN-884 的配送被延誤了？",
            optionsTranslation: [
                "沿海濃霧導致船隻無法靠港",
                "碼頭設備維修導致卸貨延誤",
                "倉庫碼頭工人發動突發罷工",
                "海關文件遺漏了產品序號"
            ],
            explanation: "Kelly 在 10:12 指出：'there is an unexpected crane maintenance shutdown at terminal 7. Offloading has been delayed by at least four hours.'，說明是起重機維護停機導致卸貨延誤。",
            optionExplanations: [
                "(A) 錯誤：船隻昨晚已順利靠港，並非濃霧阻礙。",
                "(B) 正確：符合 Kelly 所述之起重機設備維護延誤。",
                "(C) 錯誤：文中未提及罷工。",
                "(D) 錯誤：海關文件未出現錯誤。"
            ],
            difficulty: 1,
            tags: ["Logistics", "Chat"]
        )
        
        let q154 = TOEICReadingQuestion(
            id: "p7_08",
            part: .part7,
            category: .inference,
            passageGroupId: "p7_unit_04",
            questionNumber: 154,
            prompt: "At 10:14 A.M., what does David Zhao mean when he says, \"I will take care of it\"?",
            options: [
                "He will physically repair the faulty dock crane himself",
                "He will coordinate truck logistics and notify affected distributors",
                "He will travel to Busan to inspect the manufacturing facility",
                "He will cancel the wholesale contracts with retail clients"
            ],
            correctAnswer: 1,
            promptTranslation: "在上午 10:14，大衛·趙說「我來處理」的意思是什麼？",
            optionsTranslation: [
                "他將親自去維修故障的碼頭起重機",
                "他將協調貨車物流並通知受影響的經銷商",
                "他將前往釜山視察製造工廠",
                "他將取消與零售客戶的批發合約"
            ],
            explanation: "David Zhao 說完這句話後緊接著說明行動方案：調派貨車並向經銷商通知改期，因此該句話的意思是他將負責調度卡車並通知受影響的客戶。",
            optionExplanations: [
                "(A) 錯誤：他是物流主管，不是起重機技工。",
                "(B) 正確：符合緊接著說明的調度卡車與重新安排取貨時間。",
                "(C) 錯誤：文中未提及前往釜山。",
                "(D) 錯誤：他只是延期取貨，並非取消合約。"
            ],
            difficulty: 2,
            tags: ["Logistics", "Inference"]
        )
        
        return TOEICReadingUnit(
            id: "p7_unit_04",
            part: .part7,
            passageSetType: .single,
            passages: [passage],
            questions: [q153, q154]
        )
    }
    
    // MARK: - Unit 5: Single Passage (Business Letter) - Q155-157 (3 題)
    private static func loadUnit05() -> TOEICReadingUnit {
        let passage = ReadingPassageItem(
            id: "p7_p05",
            passageGroupId: "p7_unit_05",
            type: .letter,
            title: "Digital Advertising Partnership Renewal Proposal",
            body: """
HORIZON MEDIA GROUP
450 Lexington Avenue, Suite 1800
New York, NY 10017

May 19, 2026

Mr. Bradley Cooper
Chief Marketing Officer
Apex Consumer Electronics
88 Innovation Boulevard
San Jose, CA 95134

Dear Mr. Cooper,

On behalf of the entire team at Horizon Media Group, I would like to express our appreciation for our fruitful marketing partnership over the past three years. As our existing annual digital advertising agreement is set to conclude on June 30, we have prepared a revised renewal proposal designed to maximize Apex's brand visibility throughout the upcoming fiscal year.

Over the past twelve months, our targeted campaign strategies boosted your online customer engagement by 38% and yielded an estimated return on advertising spend (ROAS) of 4.2 to 1. To sustain this upward momentum, our renewal package introduces an automated real-time analytics dashboard at no supplementary charge. This platform will empower your internal team to monitor campaign conversion metrics and visitor demographic data 24 hours a day.

Furthermore, in recognition of our long-standing collaboration, we have agreed to retain our agency service fees at the current 2025 rate for another full calendar year, effectively waiving our standard 7% inflationary fee adjustment.

Enclosed with this letter is the complete contractual schedule detailing projected monthly impressions, target market breakdowns, and service level assurances. Please review the document and return an executed copy by June 12 to ensure seamless continuity of your marketing campaigns.

Sincerely,

Gregory Thornton
Senior Vice President of Client Partnerships
Horizon Media Group
""",
            translationZh: """
地平線媒體集團 (HORIZON MEDIA GROUP)
紐約市萊辛頓大道450號1800室，郵遞區號 10017

2026年5月19日

布萊德利·庫珀 (Bradley Cooper) 先生
行銷長
頂點消費電子 (Apex Consumer Electronics)
加州聖荷西創新大道88號，郵遞區號 95134

親愛的庫珀先生：

我謹代表地平線媒體集團全體團隊，對過去三年來我們豐碩的行銷合作成果致上誠摯謝意。由於我們現行的年度數位廣告合約將於6月30日屆滿，我們已備妥一份修訂後的續約企劃書，旨在於即將到來的會計年度進一步擴大 Apex 的品牌知名度。

在過去十二個月中，我們的精準廣告策略使貴公司的線上顧客互動率提升了 38%，並創造了約 4.2 比 1 的廣告投資報酬率 (ROAS)。為維持此強勁成長勢頭，我們的續約方案免費提供了一套自動化即時分析儀表板。此平台將使貴公司內部團隊能夠全天候 24 小時監控行銷轉換指標與訪客客群輪廓數據。

此外，為感謝我們長期的合作夥伴關係，我們同意在接下來的一整年中，將本機構的服務費用維持在目前的 2025 年費率水準，實質上免除了我們標準的 7% 通膨費率調漲。

隨信附上完整的合約附表，詳列預計每月曝光次數、目標市場細分及服務層級保證。請審閱該文件並於6月12日前將簽署副本寄回，以確保您的行銷活動無縫延續。

客戶合夥事務資深副總裁
格雷戈里·桑頓 (Gregory Thornton) 敬上
地平線媒體集團
""",
            difficulty: 2,
            wordCount: 226
        )
        
        let q155 = TOEICReadingQuestion(
            id: "p7_09",
            part: .part7,
            category: .purpose,
            passageGroupId: "p7_unit_05",
            questionNumber: 155,
            prompt: "What is the primary purpose of Mr. Thornton's letter?",
            options: [
                "To propose terms for renewing a digital marketing contract",
                "To notify a supplier about defective advertising banners",
                "To request an emergency meeting regarding a budget reduction",
                "To solicit job applications for an open marketing position"
            ],
            correctAnswer: 0,
            promptTranslation: "桑頓先生寫這封信的主要目的是什麼？",
            optionsTranslation: [
                "提出數位行銷合約續約條款與方案",
                "通知供應商廣告布條有瑕疵",
                "要求召開關於預算縮減的緊急會議",
                "為開放的行銷職缺徵求應徵者"
            ],
            explanation: "第一段明確提到：現行合約將於6月30日到期，他們準備了修訂後的續約企劃案 (renewal proposal)，故主要目的是提出行銷合約續約方案。",
            optionExplanations: [
                "(A) 正確：信件旨在提出合約續約方案與優惠條款。",
                "(B) 錯誤：信件非投訴廣告瑕疵。",
                "(C) 錯誤：信件未要求召開預算縮減會議。",
                "(D) 錯誤：信件非徵才求職信。"
            ],
            difficulty: 1,
            tags: ["BusinessLetter", "Purpose"]
        )
        
        let q156 = TOEICReadingQuestion(
            id: "p7_10",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "p7_unit_05",
            questionNumber: 156,
            prompt: "What new benefit will Horizon Media Group provide without extra charge?",
            options: [
                "A complimentary corporate photoshoot in San Jose",
                "An automated real-time analytics dashboard",
                "Free televised commercial broadcasting during primetime",
                "Personalized product packaging design for retail stores"
            ],
            correctAnswer: 1,
            promptTranslation: "地平線媒體集團將免費提供什麼新福利？",
            optionsTranslation: [
                "在聖荷西進行免費企業形象拍攝",
                "自動化即時數據分析儀表板",
                "黃金時段免費電視廣告播送",
                "為零售店面提供專屬客製化包裝設計"
            ],
            explanation: "第二段中明確寫道：'our renewal package introduces an automated real-time analytics dashboard at no supplementary charge.'，即免費提供即時數據分析儀表板。",
            optionExplanations: [
                "(A) 錯誤：未提及免費拍照。",
                "(B) 正確：完全符合第二段所述之 real-time analytics dashboard at no supplementary charge。",
                "(C) 錯誤：未提及免費電視廣告。",
                "(D) 錯誤：未提及包裝設計服務。"
            ],
            difficulty: 1,
            tags: ["BusinessLetter", "SpecificInfo"]
        )
        
        let q157 = TOEICReadingQuestion(
            id: "p7_11",
            part: .part7,
            category: .vocabularyInContext,
            passageGroupId: "p7_unit_05",
            questionNumber: 157,
            prompt: "In paragraph 3, line 2, the word \"retain\" is closest in meaning to",
            options: [
                "keep",
                "remember",
                "hire",
                "collect"
            ],
            correctAnswer: 0,
            promptTranslation: "在第三段第二行中，單字「retain」的意思最接近於：",
            optionsTranslation: [
                "保持 / 維持 (keep)",
                "記得 (remember)",
                "雇用 (hire)",
                "收集 (collect)"
            ],
            explanation: "第三段文意為：'we have agreed to retain our agency service fees at the current 2025 rate'，意指「維持、保持費率不變」，故最接近 keep。",
            optionExplanations: [
                "(A) 正確：retain 在此處表示維持價格不變，與 keep 同義。",
                "(B) 錯誤：remember 為記憶，語義不合。",
                "(C) 錯誤：hire 為雇傭，語義不合。",
                "(D) 錯誤：collect 為蒐集，語義不合。"
            ],
            difficulty: 2,
            tags: ["VocabularyInContext"]
        )
        
        return TOEICReadingUnit(
            id: "p7_unit_05",
            part: .part7,
            passageSetType: .single,
            passages: [passage],
            questions: [q155, q156, q157]
        )
    }
    
    // MARK: - Unit 6: Single Passage (Schedule) - Q158-160 (3 題)
    private static func loadUnit06() -> TOEICReadingUnit {
        let passage = ReadingPassageItem(
            id: "p7_p06",
            passageGroupId: "p7_unit_06",
            type: .schedule,
            title: "Pacific Rim FinTech Symposium 2026 Agenda",
            body: """
Pacific Rim FinTech Symposium 2026
Friday, July 17 | Grand Hyatt Convention Center, Hall B

AGENDA

08:30 A.M. – 09:15 A.M.
Registration and Continental Breakfast (Main Foyer)

09:15 A.M. – 10:30 A.M.
Keynote Address: "The Evolution of Cross-Border Digital Payments"
Speaker: Dr. Kenneth Tanaka, Chief Economist, Global Monetary Institute (Grand Ballroom)

10:30 A.M. – 10:45 A.M.
Morning Coffee and Refreshment Break (Exhibition Gallery)

10:45 A.M. – 12:00 P.M.
Concurrent Breakout Sessions:
• Session 1A: Regulatory Compliance in Decentralized Finance (Room 201)
  Presenter: Allison Vance, Partner at Vance & Sterling Legal
• Session 1B: Artificial Intelligence in Commercial Underwriting (Room 204)
  Presenter: Marcus Bell, Head of Data Engineering, CrediSphere

12:00 P.M. – 01:30 P.M.
Networking Luncheon (Harbor Terrace Dining Room)
*Special remarks by Symposium Chairperson Evelyn Diaz at 01:00 P.M.

01:30 P.M. – 03:00 P.M.
Executive Panel Discussion: "Cybersecurity Resilience for Banking Infrastructure"
Panelists: Chief Information Security Officers from top regional financial institutions (Grand Ballroom)

03:00 P.M. – 03:30 P.M.
Closing Remarks and Distribution of Certificate of Attendance (Main Foyer)
""",
            translationZh: """
2026 太平洋周邊金融科技高峰論壇日程表
7月17日（星期五）| 君悅會議展覽中心 B廳

論壇議程

上午 08:30 – 09:15
報到入場與歐式早餐（大廳迎賓廳）

上午 09:15 – 10:30
主題演講：「跨境數位支付之演進」
演講者：田中健（Kenneth Tanaka）博士，全球貨幣研究所首席經濟學家（大宴會廳）

上午 10:30 – 10:45
早間咖啡與茶點休息（展覽藝廊）

上午 10:45 – 中午 12:00
分組平行研討會：
• 場次 1A：去中心化金融之法規遵循（201會議室）
  主講人：艾莉森·范斯 (Allison Vance)，Vance & Sterling 法律事務所資深合夥人
• 場次 1B：人工智慧在商業核貸中的應用（204會議室）
  主講人：馬庫斯·貝爾 (Marcus Bell)，CrediSphere 數據工程部門主管

中午 12:00 – 下午 01:30
商務交流午宴（港灣海景露台餐廳）
*高峰會主席伊芙琳·迪亞茲 (Evelyn Diaz) 將於下午 1:00 發表特別致詞

下午 01:30 – 03:00
高階主管專家論壇：「銀行基礎設施之資安韌性」
與會專家：主要區域金融機構之資訊安全長 (CISO)（大宴會廳）

下午 03:00 – 03:30
閉幕致詞與頒發參會結業證書（大廳迎賓廳）
""",
            difficulty: 2,
            wordCount: 172
        )
        
        let q158 = TOEICReadingQuestion(
            id: "p7_12",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "p7_unit_06",
            questionNumber: 158,
            prompt: "What session is scheduled to begin at 10:45 A.M. in Room 204?",
            options: [
                "A keynote speech on cross-border payments",
                "A presentation about artificial intelligence in commercial underwriting",
                "A discussion on legal compliance in decentralized finance",
                "A demonstration of biometric cybersecurity tools"
            ],
            correctAnswer: 1,
            promptTranslation: "上午 10:45 在 204 會議室排定的議程是什麼？",
            optionsTranslation: [
                "關於跨境支付的主題演講",
                "關於人工智慧在商業核貸中應用的簡報",
                "關於去中心化金融法規遵循的討論",
                "生物辨識資安工具的展示說明"
            ],
            explanation: "議程表清楚標示：上午 10:45 – 12:00 在 Room 204 舉辦的是 Session 1B: Artificial Intelligence in Commercial Underwriting，由 Marcus Bell 主講。",
            optionExplanations: [
                "(A) 錯誤：主題演講在 09:15 於 Grand Ballroom 舉行。",
                "(B) 正確：符合 10:45 在 204 會議室之議程內容。",
                "(C) 錯誤：去中心化金融場次在 201 會議室舉行。",
                "(D) 錯誤：文中未安排生物辨識工具展示。"
            ],
            difficulty: 1,
            tags: ["Schedule", "SpecificInfo"]
        )
        
        let q159 = TOEICReadingQuestion(
            id: "p7_13",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "p7_unit_06",
            questionNumber: 159,
            prompt: "Where will the networking luncheon take place?",
            options: [
                "In Room 201",
                "In the Main Foyer",
                "In the Harbor Terrace Dining Room",
                "In the Grand Ballroom"
            ],
            correctAnswer: 2,
            promptTranslation: "商務交流午宴將在哪裡舉行？",
            optionsTranslation: [
                "201 會議室",
                "大廳迎賓廳",
                "港灣海景露台餐廳 (Harbor Terrace Dining Room)",
                "大宴會廳"
            ],
            explanation: "日程表標示 12:00 P.M. – 01:30 P.M. 的 Networking Luncheon 地點為 Harbor Terrace Dining Room。",
            optionExplanations: [
                "(A) 錯誤：201 會議室為分組場次 1A 地點。",
                "(B) 錯誤：大廳迎賓廳為報到處與證書發放處。",
                "(C) 正確：明確寫明為 Harbor Terrace Dining Room。",
                "(D) 錯誤：大宴會廳為主題演講與專家論壇地點。"
            ],
            difficulty: 1,
            tags: ["Schedule", "SpecificInfo"]
        )
        
        let q160 = TOEICReadingQuestion(
            id: "p7_14",
            part: .part7,
            category: .inference,
            passageGroupId: "p7_unit_06",
            questionNumber: 160,
            prompt: "What will happen at 1:00 P.M. during the symposium?",
            options: [
                "Certificates of attendance will be handed out",
                "Chairperson Evelyn Diaz will deliver special remarks",
                "Participants will split into afternoon workshop rooms",
                "The afternoon coffee break will begin"
            ],
            correctAnswer: 1,
            promptTranslation: "論壇期間下午 1:00 將會發生什麼事？",
            optionsTranslation: [
                "發放參會結業證書",
                "高峰會主席伊芙琳·迪亞茲將發表特別致詞",
                "與會者將分批進入下午工作坊會議室",
                "下午咖啡休息時間開始"
            ],
            explanation: "在午宴項目備註中寫道：'*Special remarks by Symposium Chairperson Evelyn Diaz at 01:00 P.M.'，故下午1:00是主席發表致詞。",
            optionExplanations: [
                "(A) 錯誤：證書於 03:00 閉幕時發放。",
                "(B) 正確：星號備註明確記載主席於 01:00 P.M. 致詞。",
                "(C) 錯誤：文中下午未設平行工作坊。",
                "(D) 錯誤：上午 10:30 為咖啡時間，下午未安排。"
            ],
            difficulty: 2,
            tags: ["Schedule", "Inference"]
        )
        
        return TOEICReadingUnit(
            id: "p7_unit_06",
            part: .part7,
            passageSetType: .single,
            passages: [passage],
            questions: [q158, q159, q160]
        )
    }
    
    // MARK: - Unit 7: Single Passage (Customer Review) - Q161-163 (3 題)
    private static func loadUnit07() -> TOEICReadingUnit {
        let passage = ReadingPassageItem(
            id: "p7_p07",
            passageGroupId: "p7_unit_07",
            type: .review,
            title: "Client Feedback: Grandview Executive Conference Center",
            body: """
Customer Review
Rating: ★★★★★ (5 out of 5 stars)
Reviewer: Patricia Walsh, Lead Event Coordinator, Meridian Logistics
Event: Annual Regional Sales Conference (3 days, 140 attendees)
Date of Review: August 22, 2026

I recently coordinated our company's three-day regional leadership conference at the Grandview Executive Conference Center, and the experience exceeded our expectations in every regard.

From our initial booking six months ago, the dedicated events manager, Mr. Darren Cole, provided outstanding guidance. He promptly accommodated our shifting seating arrangements and arranged specialized dietary options for twenty of our attendees without any surcharge.

The audio-visual infrastructure in the Evergreen Auditorium was top-tier. Dual high-definition laser projectors and crystal-clear lavalier microphones operated without a single glitch throughout fifteen distinct presentations. On the second morning, when one of our guest keynote speakers requested an unplanned hybrid livestream setup, Grandview's on-site AV technician resolved the connection within ten minutes.

Our attendees also praised the catered hot buffet lunches and the convenient underground parking facility with complimentary EV charging stations. We have already submitted a deposit to reserve the same facility for our 2027 international summit!
""",
            translationZh: """
顧客評價
評分：★★★★★ (滿分 5 顆星)
評論者：派翠西亞·沃爾許 (Patricia Walsh)，子午線物流首席活動策劃師
活動：年度區域業務會議（為期3天，140名出席者）
評論日期：2026年8月22日

我最近在巨景行政會議中心 (Grandview Executive Conference Center) 統籌了我們公司為期三天的區域領導力會議，其服務體驗在各方面都超乎我們的預期。

從半年前的首次預約開始，專屬活動經理戴倫·柯爾 (Darren Cole) 先生便提供了極佳的指導。他迅速配合了我們多變的座位安排，並為我們的二十位出席者特別安排了特殊飲食，且未加收任何費用。

長青大禮堂 (Evergreen Auditorium) 的視聽硬體設備屬於頂級規格。在整整十五場不同的簡報演講中，雙高畫質雷射投影機與清澈無比的領夾式麥克風運作順暢，未出現任何一次故障。在第二天上午，當我們的一位特邀主講嘉賓提出臨時需要線上混合直播設定時，巨景中心的現場視聽技術人員在十分鐘內便搞定了連線。

我們的與會同仁也對現場供應的精緻熱食自助午餐及附設免費電動車充電樁的便利地下停車場讚不絕口。我們已經支付訂金，預約了2027年度國際高峰會的同一場地！
""",
            difficulty: 2,
            wordCount: 185
        )
        
        let q161 = TOEICReadingQuestion(
            id: "p7_15",
            part: .part7,
            category: .mainIdea,
            passageGroupId: "p7_unit_07",
            questionNumber: 161,
            prompt: "What is the main topic of Ms. Walsh's review?",
            options: [
                "Her evaluation of a venue used for a corporate gathering",
                "Her criticism of poor audio equipment during a business speech",
                "Her complaint about unexpected catering cancellation fees",
                "Her recommendations for lowering international travel expenses"
            ],
            correctAnswer: 0,
            promptTranslation: "沃爾許女士評價的主要主題是什麼？",
            optionsTranslation: [
                "她對舉辦企業聚會場地的整體評估",
                "她對商務演講期間音響設備不佳的批評",
                "她對突發外燴取消費用的投訴抱怨",
                "她對降低國際差旅費用的建議"
            ],
            explanation: "評論開宗明義說明其統籌了為期三天的公司會議，並對會議中心之各項硬體與服務給予五星好評，故主題為對企業會議場地之綜合評估。",
            optionExplanations: [
                "(A) 正確：全篇針對會議中心場地之服務、設備與餐飲進行高度正面評價。",
                "(B) 錯誤：視聽設備運作非常順暢，未有批評。",
                "(C) 錯誤：文中未投訴取消收費，反倒是對特殊飲食免費提供表示滿意。",
                "(D) 錯誤：文中未討論差旅支出。"
            ],
            difficulty: 1,
            tags: ["CustomerReview", "MainIdea"]
        )
        
        let q162 = TOEICReadingQuestion(
            id: "p7_16",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "p7_unit_07",
            questionNumber: 162,
            prompt: "What specific assistance did the on-site technician provide on the second morning?",
            options: [
                "Replaced a broken projector bulb during a presentation",
                "Set up an impromptu hybrid livestream within ten minutes",
                "Provided extra printed copies of conference handbooks",
                "Repaired a faulty electric vehicle charging station"
            ],
            correctAnswer: 1,
            promptTranslation: "現場技術工程師在第二天早晨提供了什麼具體協助？",
            optionsTranslation: [
                "在演講期間更換損壞的投影機燈泡",
                "在十分鐘內架設完成臨時的線上混合直播",
                "提供額外加印的會議手冊",
                "維修故障的電動車充電樁"
            ],
            explanation: "第三段末句明確說明：'when one of our guest keynote speakers requested an unplanned hybrid livestream setup, Grandview's on-site AV technician resolved the connection within ten minutes.'，故答案為在十分鐘內完成直播架設。",
            optionExplanations: [
                "(A) 錯誤：投影設備並未損壞故障。",
                "(B) 正確：符合第三段所述之十分鐘內設置好臨時直播連線。",
                "(C) 錯誤：未提及列印會議手冊。",
                "(D) 錯誤：充電樁運作正常，未提損壞。"
            ],
            difficulty: 2,
            tags: ["CustomerReview", "SpecificInfo"]
        )
        
        let q163 = TOEICReadingQuestion(
            id: "p7_17",
            part: .part7,
            category: .inference,
            passageGroupId: "p7_unit_07",
            questionNumber: 163,
            prompt: "What does Ms. Walsh indicate about Meridian Logistics' future plans?",
            options: [
                "They will switch to virtual-only events next year",
                "They have already paid a deposit to use Grandview again in 2027",
                "They are planning to construct their own private auditorium",
                "They will merge their regional offices into one central location"
            ],
            correctAnswer: 1,
            promptTranslation: "沃爾許女士在信末指出了子午線物流的什麼未來計畫？",
            optionsTranslation: [
                "他們明年將全面改為純線上虛擬會議",
                "他們已經支付訂金預訂2027年再次使用巨景中心",
                "他們正計畫自行興建專屬的獨立大禮堂",
                "他們將把區域辦公室整併至單一中心地點"
            ],
            explanation: "最後一段結尾指出：'We have already submitted a deposit to reserve the same facility for our 2027 international summit!'，表明已付訂金預約2027年再次使用該場地。",
            optionExplanations: [
                "(A) 錯誤：他們預約了實體場地，並非改為全線上。",
                "(B) 正確：完全符合文末之 submitted a deposit to reserve the same facility for our 2027 summit。",
                "(C) 錯誤：文中未提自行蓋禮堂。",
                "(D) 錯誤：文中未提辦公室合併。"
            ],
            difficulty: 1,
            tags: ["CustomerReview", "Inference"]
        )
        
        return TOEICReadingUnit(
            id: "p7_unit_07",
            part: .part7,
            passageSetType: .single,
            passages: [passage],
            questions: [q161, q162, q163]
        )
    }
    
    // MARK: - Unit 8: Single Passage (News Article) - Q164-166 (3 題)
    private static func loadUnit08() -> TOEICReadingUnit {
        let passage = ReadingPassageItem(
            id: "p7_p08",
            passageGroupId: "p7_unit_08",
            type: .article,
            title: "Solaris Power Secures $80 Million for Factory Expansion",
            body: """
THE FINANCIAL DISPATCH | September 3, 2026
Clean Energy Innovator Solaris Power Secures $80 Million in Series B Funding
By Gregory Campbell

PORTLAND — Solaris Power, a rapidly expanding manufacturer of grid-scale lithium-iron-phosphate battery storage systems, announced yesterday that it has closed an $80 million Series B funding round led by GreenTech Capital Ventures, with continued participation from Pacific Clean Energy Fund.

The capital injection will be allocated toward the construction of a 250,000-square-foot automated manufacturing facility in Eugene, Oregon. Groundbreaking for the site is scheduled for late November, with commercial operations slated to commence by the third quarter of 2027. Once fully operational, the plant is expected to generate approximately 350 high-tech engineering and assembly positions.

Industry analysts observe that demand for utility-scale battery energy storage systems (BESS) has escalated drastically as municipal utilities transition toward renewable wind and solar power. Solaris Power's modular storage containers enable power companies to capture excess midday energy and discharge electricity during peak evening demand.

"Our order backlogs currently surpass $160 million across North America and Europe," noted Chief Executive Officer Elena Rostova in a press briefing. "This new facility will triple our annual production capacity, ensuring we can meet our long-term supply commitments to public utility operators."
""",
            translationZh: """
金融即時通訊 (THE FINANCIAL DISPATCH) | 2026年9月3日
綠色能源創新先驅 Solaris Power 獲 8,000 萬美元 B 輪融資
記者：格雷戈里·坎貝爾 (Gregory Campbell)

波特蘭訊 — 電網級磷酸鐵鋰電池儲能系統製造商 Solaris Power 昨日宣布，已完成由 GreenTech 創投領投、太平洋乾淨能源基金跟投的 8,000 萬美元 B 輪募資。

這筆注資將主要用於在奧勒岡州尤金市興建一座佔地 25 萬平方英尺的自動化製造工廠。該基地預計於 11 月下旬動工，並預定於 2027 年第三季正式投入商轉。工廠全面運作後，預估將創造約 350 個高科技工程與組裝就業機會。

產業分析師觀察指出，隨著各大公用事業機構積極朝風力與太陽能等再生能源轉型，電網級電池儲能系統 (BESS) 的市場需求正急遽攀升。Solaris Power 的模組化儲能貨櫃能協助電力公司捕捉正午過剩的發電量，並於晚間用電尖峰時段放電調度。

執行長艾蓮娜·羅斯托娃 (Elena Rostova) 在新聞簡報會上表示：「我們目前在北美與歐洲的在手訂單已超過 1.6 億美元。這座新工廠將使我們的年產能擴充至三倍，確保我們能夠順利履行對公用事業運營商的長期供貨承諾。」
""",
            difficulty: 2,
            wordCount: 221
        )
        
        let q164 = TOEICReadingQuestion(
            id: "p7_18",
            part: .part7,
            category: .mainIdea,
            passageGroupId: "p7_unit_08",
            questionNumber: 164,
            prompt: "What is the primary subject of the article?",
            options: [
                "A battery technology firm securing funding to build a production plant",
                "A government inquiry into solar panel manufacturing defects",
                "A sudden decrease in global energy consumption during summer",
                "The retirement of a prominent financial venture capital partner"
            ],
            correctAnswer: 0,
            promptTranslation: "這篇新聞報導的主要主題是什麼？",
            optionsTranslation: [
                "一家電池技術公司獲得資金以興建生產工廠",
                "政府對太陽能電池板製造缺陷的調查",
                "夏季全球能源消耗量的突發性減少",
                "一位知名創投合夥人的退休公告"
            ],
            explanation: "報導標題與前兩段說明電池儲能製造商 Solaris Power 完成8,000萬美元募資，並將在奧勒岡州興建一座自動化生產廠，故主題為獲得資金興建生產基地。",
            optionExplanations: [
                "(A) 正確：準確概括全篇新聞的核心事件。",
                "(B) 錯誤：文中未涉及政府品質調查。",
                "(C) 錯誤：文中提及市場需求激增，而非消耗減少。",
                "(D) 錯誤：文中未提及合夥人退休。"
            ],
            difficulty: 1,
            tags: ["NewsArticle", "MainIdea"]
        )
        
        let q165 = TOEICReadingQuestion(
            id: "p7_19",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "p7_unit_08",
            questionNumber: 165,
            prompt: "When is the new facility in Eugene expected to start commercial operations?",
            options: [
                "Late November 2026",
                "First quarter of 2027",
                "Third quarter of 2027",
                "Early 2028"
            ],
            correctAnswer: 2,
            promptTranslation: "尤金的新工廠預計何時開始投入商轉營運？",
            optionsTranslation: [
                "2026 年 11 月下旬",
                "2027 年第一季",
                "2027 年第三季",
                "2028 年初"
            ],
            explanation: "第二段清楚載明：'Groundbreaking for the site is scheduled for late November, with commercial operations slated to commence by the third quarter of 2027.'，11月下旬是動工日，商轉為2027年第三季。",
            optionExplanations: [
                "(A) 錯誤：2026年11月下旬是動工動土 (groundbreaking)。",
                "(B) 錯誤：文中為第三季，非第一季。",
                "(C) 正確：商業運轉預定於 2027 年第三季 (third quarter of 2027)。",
                "(D) 錯誤：文中無此時間。"
            ],
            difficulty: 1,
            tags: ["NewsArticle", "SpecificInfo"]
        )
        
        let q166 = TOEICReadingQuestion(
            id: "p7_20",
            part: .part7,
            category: .vocabularyInContext,
            passageGroupId: "p7_unit_08",
            questionNumber: 166,
            prompt: "In paragraph 4, line 1, the word \"surpass\" is closest in meaning to",
            options: [
                "exceed",
                "delay",
                "ignore",
                "distribute"
            ],
            correctAnswer: 0,
            promptTranslation: "在第四段第一行中，單字「surpass」的意思最接近於：",
            optionsTranslation: [
                "超過 / 逾越 (exceed)",
                "延誤 (delay)",
                "忽視 (ignore)",
                "分發 (distribute)"
            ],
            explanation: "原句為：'Our order backlogs currently surpass $160 million'，意指在手訂單金額「超過」1.6億美元，故最接近 exceed。",
            optionExplanations: [
                "(A) 正確：surpass 與 exceed 皆表示數量或水準上超越某數值。",
                "(B) 錯誤：delay 為延誤，意思相反。",
                "(C) 錯誤：ignore 為忽視，語義不合。",
                "(D) 錯誤：distribute 為分發配送，語義不合。"
            ],
            difficulty: 2,
            tags: ["VocabularyInContext"]
        )
        
        return TOEICReadingUnit(
            id: "p7_unit_08",
            part: .part7,
            passageSetType: .single,
            passages: [passage],
            questions: [q164, q165, q166]
        )
    }
    
    // MARK: - Unit 9: Single Passage (Instructions) - Q167-169 (3 題)
    private static func loadUnit09() -> TOEICReadingUnit {
        let passage = ReadingPassageItem(
            id: "p7_p09",
            passageGroupId: "p7_unit_09",
            type: .instructions,
            title: "Corporate Business Travel & Expense Policy Guidelines",
            body: """
VANGUARD GLOBAL ENTERPRISES
Corporate Travel & Expense Reimbursement Policy

1. Pre-Approval Requirements:
All international business travel and domestic trips involving commercial flights must receive formal written approval from the respective Department Director at least twenty-one (21) business days prior to departure.

2. Transportation & Lodging:
• Flights: Economy class booking is mandatory for all flights under six hours. Business class is permissible exclusively for transoceanic flights exceeding six consecutive hours.
• Hotels: Employees should reserve standard single rooms through the corporate travel portal. Nightly hotel rates should not exceed the $220 ceiling unless attending a mandatory partner conference at designated event hotels.

3. Meal Allowances & Per Diem:
The maximum daily per diem meal allowance is $85 per traveler ($20 breakfast, $25 lunch, $40 dinner). Alcoholic beverages and personal minibar charges are strictly non-reimbursable. Itemized receipts detailing food items purchased must accompany every claim; generalized credit card charge slips will not be honored.

4. Expense Report Submission:
Expense reports accompanied by digital scans of all receipts must be submitted via the Concur expense portal within fourteen (14) calendar days following the conclusion of the trip. Claims submitted past thirty (30) days will require executive committee exemption.
""",
            translationZh: """
前鋒環球企業 (VANGUARD GLOBAL ENTERPRISES)
企業商務差旅與費用報銷政策指南

1. 事前核准規定：
所有國際商務差旅以及涉及搭乘國內民航航班之行程，必須至少於出發前二十一 (21) 個工作天取得所屬部門總監之正式書面核准。

2. 交通與住宿：
• 航班：飛行時間低於六小時之航班一律限搭經濟艙。飛行時間連續超過六小時之跨洋航線方得搭乘商務艙。
• 飯店：員工應透過公司企業差旅入口網站預訂標準單人房。每晚住宿費用上限不得超過 220 美元，除非係入住大會指定合作飯店參加強制性合作夥伴論壇。

3. 膳食津貼與每日定額：
每位出差人員之每日餐費報銷上限為 85 美元（早餐 20 美元、午餐 25 美元、晚餐 40 美元）。酒精類飲料及飯店客房私人點心吧 (minibar) 費用一律嚴禁報銷。申報時必須檢附列明購買品項之明細收據；僅列有總額之一般信用卡簽單概不受理。

4. 費用報銷單提交手續：
出差人員必須在差旅結束後十四 (14) 個日曆天內，透過 Concur 費用系統提交費用報告及所有收據之數位掃描檔。逾期超過三十 (30) 天提交之申報，須經執行委員會專案豁免審查。
""",
            difficulty: 2,
            wordCount: 204
        )
        
        let q167 = TOEICReadingQuestion(
            id: "p7_21",
            part: .part7,
            category: .purpose,
            passageGroupId: "p7_unit_09",
            questionNumber: 167,
            prompt: "What is the purpose of the document?",
            options: [
                "To promote discounted hotel accommodations for vacationing employees",
                "To outline guidelines and restrictions for corporate travel reimbursement",
                "To summarize corporate flight booking revenue for the past year",
                "To announce the merger of Vanguard Global with an airline"
            ],
            correctAnswer: 1,
            promptTranslation: "這份文件的目的為何？",
            optionsTranslation: [
                "為度假員工宣傳飯店住宿折扣優惠",
                "概述企業商務差旅費用報銷的準則與限制規定",
                "總結過去一年企業航班預訂之營收",
                "宣布前鋒環球與一家航空公司的合併案"
            ],
            explanation: "文件標題為 Corporate Travel & Expense Reimbursement Policy，內文條列了審批、交通住宿、餐費及報銷時限，旨在規範公務出差與費用報銷之政策標準。",
            optionExplanations: [
                "(A) 錯誤：這是商務差旅政策，不是個人休假福利。",
                "(B) 正確：清楚涵蓋商務差旅報銷的各項規範與限制條件。",
                "(C) 錯誤：文中未總結機票營收。",
                "(D) 錯誤：文中未涉及公司合併。"
            ],
            difficulty: 1,
            tags: ["Instructions", "Purpose"]
        )
        
        let q168 = TOEICReadingQuestion(
            id: "p7_22",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "p7_unit_09",
            questionNumber: 168,
            prompt: "Within how many calendar days must employees submit their expense reports?",
            options: [
                "6 days",
                "14 days",
                "21 days",
                "30 days"
            ],
            correctAnswer: 1,
            promptTranslation: "員工必須在差旅結束後幾天內提交費用報銷報告？",
            optionsTranslation: [
                "6 天",
                "14 天",
                "21 天",
                "30 天"
            ],
            explanation: "第四點第1句明確規定：'within fourteen (14) calendar days following the conclusion of the trip'，故為14天。",
            optionExplanations: [
                "(A) 錯誤：6小時為航班艙等區隔門檻。",
                "(B) 正確：第四點明確規定為 14 個日曆天 (14 calendar days)。",
                "(C) 錯誤：21工作天為出差事前核准的申請期限。",
                "(D) 錯誤：30天為需要委員會專案審查的逾期極限。"
            ],
            difficulty: 1,
            tags: ["Instructions", "SpecificInfo"]
        )
        
        let q169 = TOEICReadingQuestion(
            id: "p7_23",
            part: .part7,
            category: .negativeFact,
            passageGroupId: "p7_unit_09",
            questionNumber: 169,
            prompt: "Which of the following expenses is NOT eligible for reimbursement?",
            options: [
                "A $20 breakfast purchase supported by an itemized receipt",
                "A standard single room booked at $210 per night",
                "Alcoholic beverages consumed during dinner",
                "A business-class flight ticket for a nine-hour transoceanic trip"
            ],
            correctAnswer: 2,
            promptTranslation: "下列哪一項費用依規定「不可」報銷？",
            optionsTranslation: [
                "附有明細收據之 20 美元早餐消費",
                "每晚 210 美元的標準單人房住宿",
                "晚餐期間飲用之酒精性飲料",
                "九小時跨洋航程之商務艙機票"
            ],
            explanation: "第三點明文規定：'Alcoholic beverages and personal minibar charges are strictly non-reimbursable.'，酒精飲料嚴禁報銷。",
            optionExplanations: [
                "(A) 錯誤：早餐上限20美元且有明細收據，符合報銷資格。",
                "(B) 錯誤：房價上限為220美元，210美元符合規定。",
                "(C) 正確：酒精飲料為嚴格禁止報銷項目 (NOT題正解)。",
                "(D) 錯誤：跨洋超過6小時航程可搭商務艙，符合規定。"
            ],
            difficulty: 2,
            tags: ["Instructions", "NegativeFact"]
        )
        
        return TOEICReadingUnit(
            id: "p7_unit_09",
            part: .part7,
            passageSetType: .single,
            passages: [passage],
            questions: [q167, q168, q169]
        )
    }
    
    // MARK: - Unit 10: Single Passage (Announcement) - Q170-172 (3 題)
    private static func loadUnit10() -> TOEICReadingUnit {
        let passage = ReadingPassageItem(
            id: "p7_p10",
            passageGroupId: "p7_unit_10",
            type: .announcement,
            title: "Annual Charity 5K Run & Family Wellness Day",
            body: """
CRESTVIEW PHARMACEUTICALS
Annual Charity 5K Fun Run & Family Wellness Carnival

Date: Saturday, October 17, 2026
Time: 08:30 A.M. – 02:00 P.M.
Location: Riverside Waterfront Park, Pavilion 3

Crestview Pharmaceuticals is delighted to host its 8th Annual Charity 5K Run. All proceeds generated from registration fees and corporate sponsorships will be donated directly to the Children's Health Research Foundation.

Event Highlights:
• 5K Competitive Run & 2K Family Walk: Open to employees, their families, and community members of all fitness levels.
• Health Screening Booths: Complimentary blood pressure checks, cholesterol screenings, and nutritional counseling provided by Crestview clinical volunteers.
• Children's Activity Zone: Inflatable obstacle courses, face painting, and healthy cooking demonstrations.

Registration Details:
The registration fee is $35 for individual runners and includes a commemorative dri-fit race shirt, stainless steel water bottle, and a post-race barbecue lunch ticket. Registration packets will be distributed at the corporate lobby during lunch hours from October 14 to 16. Participants must present their employee ID badge to collect them.

Online registration closes on Friday, October 9, at midnight. Register today at intranet.crestviewpharma.com/wellness!
""",
            translationZh: """
頂峰製藥 (CRESTVIEW PHARMACEUTICALS)
年度慈善 5 公里趣味路跑與家庭健康嘉年華

日期：2026年10月17日（星期六）
時間：上午 08:30 – 下午 02:00
地點：河濱水岸公園 3號景觀亭 (Riverside Waterfront Park, Pavilion 3)

頂峰製藥欣然宣布舉辦第八屆年度慈善 5 公里路跑。報名費與企業贊助所得之全數收益，將全額捐贈給兒童健康研究基金會。

活動亮點：
• 5公里競賽組與2公里家庭健走組：開放所有員工、家屬及各級體適能社區民眾參與。
• 健康篩檢站：由頂峰製藥臨床志工團隊免費提供血壓量測、膽固醇檢測與營養諮詢服務。
• 兒童活動專區：氣墊障礙闖關、臉部彩繪以及健康烹飪示範。

報名須知：
個人選手報名費為 35 美元，包含一件紀念排汗衫、不鏽鋼保溫水瓶以及一張賽後戶外烤肉午餐券。選手選手包將於 10月14日至16日午餐時間在公司大廳發放。同仁領取時必須出示員工識別證。

線上報名將於 10月9日（星期五）午夜截止。請即刻前往 intranet.crestviewpharma.com/wellness 完成報名！
""",
            difficulty: 2,
            wordCount: 191
        )
        
        let q170 = TOEICReadingQuestion(
            id: "p7_24",
            part: .part7,
            category: .purpose,
            passageGroupId: "p7_unit_10",
            questionNumber: 170,
            prompt: "What is the primary objective of the event?",
            options: [
                "To celebrate the release of a new clinical medication",
                "To raise charitable donations for pediatric medical research",
                "To recruit university students for pharmaceutical internships",
                "To test the physical fitness of senior executive staff"
            ],
            correctAnswer: 1,
            promptTranslation: "這場活動的主要宗旨為何？",
            optionsTranslation: [
                "慶祝一款新臨床藥物的上市",
                "為兒童醫療研究籌集慈善捐款",
                "招募大學生參與製藥實習計畫",
                "檢測高階主管團隊的體適能狀況"
            ],
            explanation: "第一段明確提到：'All proceeds generated from registration fees and corporate sponsorships will be donated directly to the Children's Health Research Foundation.'，故活動目的是為兒童健康研究基金會募集慈善善款。",
            optionExplanations: [
                "(A) 錯誤：文中未提及發布新藥。",
                "(B) 正確：符合第一段所述之為兒童健康研究基金會籌募善款。",
                "(C) 錯誤：活動並非校園徵才招募。",
                "(D) 錯誤：活動開放全年齡大眾健走，非考核主管體能。"
            ],
            difficulty: 1,
            tags: ["Announcement", "Purpose"]
        )
        
        let q171 = TOEICReadingQuestion(
            id: "p7_25",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "p7_unit_10",
            questionNumber: 171,
            prompt: "What is included with the $35 individual registration fee?",
            options: [
                "A personalized medal, running shoes, and hotel voucher",
                "A commemorative shirt, a water bottle, and a barbecue meal ticket",
                "A free annual gym membership and athletic equipment",
                "A round-trip shuttle pass and parking validation"
            ],
            correctAnswer: 1,
            promptTranslation: "35 美元的個人報名費包含哪些項目？",
            optionsTranslation: [
                "刻名獎牌、慢跑鞋及飯店禮券",
                "紀念排汗衫、保溫水瓶以及烤肉午餐券",
                "免費年度健身房會籍及運動器材",
                "來回接駁車乘車券及停車折抵"
            ],
            explanation: "報名資訊段落中明確載明：'includes a commemorative dri-fit race shirt, stainless steel water bottle, and a post-race barbecue lunch ticket.'，故正確答案為紀念衫、水瓶與烤肉午餐券。",
            optionExplanations: [
                "(A) 錯誤：未包含慢跑鞋或飯店住宿券。",
                "(B) 正確：完全對應文中列出的 shirt, water bottle, barbecue lunch ticket。",
                "(C) 錯誤：未包含健身房會籍。",
                "(D) 錯誤：未提及接駁車票券。"
            ],
            difficulty: 1,
            tags: ["Announcement", "SpecificInfo"]
        )
        
        let q172 = TOEICReadingQuestion(
            id: "p7_26",
            part: .part7,
            category: .reference,
            passageGroupId: "p7_unit_10",
            questionNumber: 172,
            prompt: "In the \"Registration Details\" section, line 4, the word \"them\" refers to",
            options: [
                "clinical volunteers",
                "registration packets",
                "charity sponsorships",
                "children's activity prizes"
            ],
            correctAnswer: 1,
            promptTranslation: "在「報名須知」段落第四行中，代名詞「them」指涉的是：",
            optionsTranslation: [
                "臨床志工人員",
                "選手報名包 (registration packets)",
                "慈善贊助金",
                "兒童活動獎品"
            ],
            explanation: "前一句提到：'Registration packets will be distributed at the corporate lobby... Participants must present their employee ID badge to collect them.'，顯然是出示證件以領取「選手包 (registration packets)」。",
            optionExplanations: [
                "(A) 錯誤：志工不是被領取的對象。",
                "(B) 正確：them 承接前句的 Registration packets。",
                "(C) 錯誤：贊助金非於公司大廳發放之物。",
                "(D) 錯誤：此處非指兒童獎品。"
            ],
            difficulty: 1,
            tags: ["Reference"]
        )
        
        return TOEICReadingUnit(
            id: "p7_unit_10",
            part: .part7,
            passageSetType: .single,
            passages: [passage],
            questions: [q170, q171, q172]
        )
    }
    
    // MARK: - Unit 11: Single Passage (Invoice) - Q173-175 (3 題)
    private static func loadUnit11() -> TOEICReadingUnit {
        let passage = ReadingPassageItem(
            id: "p7_p11",
            passageGroupId: "p7_unit_11",
            type: .invoice,
            title: "Commercial Furniture Invoice #ED-9042",
            body: """
ErgoDesign Office Solutions, Inc.
700 Industrial Parkway, Suite 300, Chicago, IL 60607
Phone: (312) 555-0198 | www.ergodesign-chicago.com

INVOICE

Invoice Number: ED-9042
Invoice Date: November 12, 2026
Payment Terms: Net 30 (Due: December 12, 2026)
Bill To: Apex Media Partners, 450 Michigan Avenue, Floor 12, Chicago, IL 60611
Attention: Mark Sullivan, Office Operations Director

ITEMS PURCHASED:
1. ErgoPro Mesh Task Chair (Model EC-500)
   Qty: 25 | Unit Price: $240.00 | Total: $6,000.00
2. Motorized Height-Adjustable Desk (Model AD-60)
   Qty: 12 | Unit Price: $550.00 | Total: $6,600.00
3. Dual-Screen Aluminum Monitor Arm (Model MA-20)
   Qty: 25 | Unit Price: $80.00  | Total: $2,000.00

Subtotal: $14,600.00
Volume Customer Discount (5% on orders over $10,000): -$730.00
White-Glove Delivery & On-Site Assembly: $450.00
State Sales Tax (8.25%): $1,181.40
TOTAL BALANCE DUE: $15,501.40

Payment Instructions:
Please remit payment via ACH electronic wire transfer or check payable to "ErgoDesign Solutions". A late penalty fee of 1.5% per month will be assessed on outstanding balances past December 12, 2026.
""",
            translationZh: """
人體工學設計辦公方案公司 (ErgoDesign Office Solutions, Inc.)
芝加哥工業大道700號300室，伊利諾州 60607
電話：(312) 555-0198 | www.ergodesign-chicago.com

商業發票

發票編號：ED-9042
開立日期：2026年11月12日
付款條件：30天內付訖（到期日：2026年12月12日）
買受人：頂點媒體合夥 (Apex Media Partners)，芝加哥密西根大道450號12樓，郵遞區號 60611
收件主管：馬克·沙利文 (Mark Sullivan)，辦公營運總監

採購品項明細：
1. ErgoPro 人體工學透氣網椅 (型號 EC-500)
   數量：25 | 單價：$240.00 | 金額：$6,000.00
2. 電動升降辦公桌 (型號 AD-60)
   數量：12 | 單價：$550.00 | 金額：$6,600.00
3. 鋁合金雙螢幕支架 (型號 MA-20)
   數量：25 | 單價：$80.00  | 金額：$2,000.00

品項小計：$14,600.00
大宗採購客戶折扣（滿 10,000 美元享 95 折扣）：-$730.00
專人頂級配送與現場組裝服務費：$450.00
州營業稅 (8.25%)：$1,181.40
應付總額：$15,501.40

付款說明：
請透過 ACH 電子匯款或開立抬頭為「ErgoDesign Solutions」的支票支付。2026年12月12日之後未付清的款項，將加收每月 1.5% 的逾期滯納金。
""",
            difficulty: 2,
            wordCount: 198
        )
        
        let q173 = TOEICReadingQuestion(
            id: "p7_27",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "p7_unit_11",
            questionNumber: 173,
            prompt: "How many motorized height-adjustable desks were ordered by Apex Media?",
            options: [
                "12",
                "25",
                "30",
                "60"
            ],
            correctAnswer: 0,
            promptTranslation: "頂點媒體一共訂購了幾張電動升降辦公桌？",
            optionsTranslation: [
                "12 張",
                "25 張",
                "30 張",
                "60 張"
            ],
            explanation: "採購清單第二項明確記載：'Motorized Height-Adjustable Desk (Model AD-60) | Qty: 12'，數量為12張（網椅與螢幕支架數量才是25）。",
            optionExplanations: [
                "(A) 正確：清單第二項數量清楚列為 12。",
                "(B) 錯誤：25 為人體工學椅與螢幕支架的數量。",
                "(C) 錯誤：30 為付款期限天數 (Net 30)。",
                "(D) 錯誤：60 為升降桌之型號 (AD-60)。"
            ],
            difficulty: 1,
            tags: ["Invoice", "SpecificInfo"]
        )
        
        let q174 = TOEICReadingQuestion(
            id: "p7_28",
            part: .part7,
            category: .inference,
            passageGroupId: "p7_unit_11",
            questionNumber: 174,
            prompt: "Why was a $730 discount deducted from the order subtotal?",
            options: [
                "Apex Media returned previous defective merchandise",
                "The order qualified for a volume discount on purchases over $10,000",
                "ErgoDesign was apologizing for a delayed delivery shipment",
                "The order was placed during an annual Black Friday promotion"
            ],
            correctAnswer: 1,
            promptTranslation: "為什麼訂單小計中扣除了 730 美元的折扣？",
            optionsTranslation: [
                "頂點媒體退回了先前有缺陷的商品",
                "該筆訂單符合消費滿 10,000 美元之大宗採購折扣資格",
                "ErgoDesign 針對出貨延遲向客戶致歉",
                "該訂單是在年度黑色星期五促銷期間下單"
            ],
            explanation: "發票明細列出：'Volume Customer Discount (5% on orders over $10,000): -$730.00'，表明因採購總額超過 10,000 美元而獲得 5% 大宗採購優惠折扣。",
            optionExplanations: [
                "(A) 錯誤：文中未提退貨補償。",
                "(B) 正確：符合發票備註之滿萬享 5% 大宗客戶折扣。",
                "(C) 錯誤：非延遲致歉賠償。",
                "(D) 錯誤：非黑五特惠活動。"
            ],
            difficulty: 1,
            tags: ["Invoice", "Inference"]
        )
        
        let q175 = TOEICReadingQuestion(
            id: "p7_29",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "p7_unit_11",
            questionNumber: 175,
            prompt: "By what date must Apex Media remit payment to avoid a late fee?",
            options: [
                "November 12, 2026",
                "November 30, 2026",
                "December 12, 2026",
                "January 1, 2027"
            ],
            correctAnswer: 2,
            promptTranslation: "頂點媒體必須在何日前繳付費用以免產生滯納金？",
            optionsTranslation: [
                "2026 年 11 月 12 日",
                "2026 年 11 月 30 日",
                "2026 年 12 月 12 日",
                "2027 年 1 月 1 日"
            ],
            explanation: "發票抬頭載明 'Payment Terms: Net 30 (Due: December 12, 2026)'，末段亦重申 'past December 12, 2026' 將收取滯納金，故到期日為 2026 年 12 月 12 日。",
            optionExplanations: [
                "(A) 錯誤：2026年11月12日是開票日。",
                "(B) 錯誤：11月30日非本發票載明日期。",
                "(C) 正確：付款到期日為 2026 年 12 月 12 日。",
                "(D) 錯誤：文中無此日期。"
            ],
            difficulty: 1,
            tags: ["Invoice", "SpecificInfo"]
        )
        
        return TOEICReadingUnit(
            id: "p7_unit_11",
            part: .part7,
            passageSetType: .single,
            passages: [passage],
            questions: [q173, q174, q175]
        )
    }
    
    // MARK: - Unit 12: Double Passage (Email Inquiry + Proposal) - Q176-180 (5 題)
    private static func loadUnit12() -> TOEICReadingUnit {
        let p1 = ReadingPassageItem(
            id: "p7_p12a",
            passageGroupId: "p7_unit_12",
            type: .email,
            title: "Inquiry Regarding Retail Inventory Management Software",
            body: """
To: Sales Department <inquiries@cloudpeak-systems.com>
From: Sarah Jenkins <sjenkins@beaconretail.com>
Date: June 2, 2026
Subject: Cloud Inventory Management Software Inquiry

Dear CloudPeak Systems Team,

I am the Operations Director at Beacon Retail Group. We currently operate eight retail fashion boutiques across the Pacific Northwest and are planning to open two additional suburban locations later this autumn.

Our existing localized inventory software lacks centralized real-time synchronization between our physical storefronts and our burgeoning e-commerce portal, frequently leading to stock discrepancies and customer fulfillment delays. We are urgently seeking a modern software-as-a-service (SaaS) inventory solution.

Our key prerequisites are as follows:
1. Multi-location support for at least eight active storefronts upon initial deployment.
2. Direct API integration with our Shopify online store.
3. System go-live completed no later than August 1 to prepare for our autumn back-to-school promotional campaign.
4. An annual operating software budget ceiling of $26,000.

Could you please provide information on your standard package tiers, implementation lead times, and onboarding fees?

Sincerely,
Sarah Jenkins, Operations Director
Beacon Retail Group
""",
            translationZh: """
收件者：業務部 <inquiries@cloudpeak-systems.com>
寄件者：莎拉·珍金斯 <sjenkins@beaconretail.com>
日期：2026年6月2日
主旨：零售庫存管理軟體諮詢

親愛的 CloudPeak Systems 團隊：

我是燈塔零售集團 (Beacon Retail Group) 的營運總監。我們目前在美西太平洋西北地區營運八家實體時尚精品專賣店，並計畫在今年秋末增開兩家郊區新門市。

我們現有的本地單機庫存軟體缺乏實體店面與蓬勃發展之電商網站間的即時集中同步功能，經常導致庫存數據落差及客戶訂單出貨延誤。我們急需導入現代化的 SaaS 雲端庫存管理方案。

我們的核心需求如下：
1. 初始部署時需支援至少八家現有實體門市的連線營運。
2. 支援與我們的 Shopify 線上網路商店進行 API 直接串接。
3. 系統必須在不晚於 8月1日前正式上線營運，以備戰秋季開學季促銷活動。
4. 年度軟體營運預算上限為 26,000 美元。

懇請提供貴公司的標準方案等級、實施導入期程及員工培訓導入費用的相關資訊。

營運總監
莎拉·珍金斯 敬上
燈塔零售集團
""",
            difficulty: 2,
            wordCount: 178
        )
        
        let p2 = ReadingPassageItem(
            id: "p7_p12b",
            passageGroupId: "p7_unit_12",
            type: .memo,
            title: "CloudPeak Inventory Solutions Proposal",
            body: """
CLOUDPEAK SYSTEMS | SOFTWARE PROPOSAL
Client: Beacon Retail Group | Attention: Sarah Jenkins
Date: June 4, 2026 | Prepared by: Liam Gallagher, VP of Enterprise Sales

Thank you for your inquiry. CloudPeak Systems offers robust cloud infrastructure engineered to streamline multi-store inventory auditing and omnichannel order routing. Below is an overview of our service packages:

• Standard Tier ($18,000/year):
  Supports up to 5 branch locations. Basic stock tracking, CSV data export, standard e-mail support. Implementation timeframe: 4 weeks.

• Enterprise Tier ($24,500/year):
  Supports up to 10 branch locations. Real-time omnichannel synchronization with seamless Shopify, WooCommerce, and Amazon API connectors. Automated replenishment alerts, 24/7 phone assistance, and a dedicated account manager. Implementation timeframe: 6 weeks (includes comprehensive staff training).

• Ultimate Global Tier ($34,000/year):
  Unlimited branch locations. Machine-learning predictive stock demand forecasting, advanced warehouse robotics integration, custom ERP development. Implementation timeframe: 10 weeks.

Important Onboarding Notice:
All contracts confirmed before June 15 will receive our complete data migration package ($2,000 value) free of charge. With our 6-week onboarding timeline, committing by June 12 ensures full deployment by July 24, comfortably ahead of your August 1 operational deadline.
""",
            translationZh: """
CLOUDPEAK SYSTEMS | 軟體提案書
客戶：燈塔零售集團 | 聯絡人：莎拉·珍金斯
日期：2026年6月4日 | 提案代表：連恩·加拉格 (Liam Gallagher)，企業業務副總裁

感謝您的諮詢。CloudPeak Systems 提供強大的雲端架構，旨在簡化多門市庫存盤點與全通路訂單分派流程。以下為我們的服務方案總覽：

• 標準方案（每年 18,000 美元）：
  支援最多 5 間分店門市。基礎庫存追蹤、CSV 數據匯出、標準電子郵件技術支援。導入上線期程：4 週。

• 企業方案（每年 24,500 美元）：
  支援最多 10 間分店門市。具備即時全通路庫存同步，包含無縫 Shopify、WooCommerce 及 Amazon API 連接器。提供自動補貨警示、24/7 全天候電話支援及專屬客戶經理。導入上線期程：6 週（含全面員工培訓）。

• 旗艦全球方案（每年 34,000 美元）：
  支援無限制分店門市。具備機器學習預測庫存需求、先進倉儲機器人串接與客製化 ERP 開發。導入上線期程：10 週。

重要導入通知：
凡於 6月15日前確認簽約之方案，我們將免費贈送完整的舊資料轉移服務（價值 2,000 美元）。依據我們 6 週的導入期程，只要在 6月12日前簽約確認，即可確保在 7月24日全面上線營運，遠早於您 8月1日的營運截止期限。
""",
            difficulty: 2,
            wordCount: 202
        )
        
        let q176 = TOEICReadingQuestion(
            id: "p7_30",
            part: .part7,
            category: .purpose,
            passageGroupId: "p7_unit_12",
            questionNumber: 176,
            prompt: "What is the primary purpose of Ms. Jenkins's e-mail?",
            options: [
                "To report a technical malfunction in an electronic cash register",
                "To inquire about purchasing a centralized inventory management system",
                "To negotiate commercial lease terms for two retail shops",
                "To invite CloudPeak staff to a grand opening celebration"
            ],
            correctAnswer: 1,
            promptTranslation: "珍金斯女士寫信的主要目的是什麼？",
            optionsTranslation: [
                "回報電子收銀機的技術故障",
                "諮詢採購集中式庫存管理系統的相關事宜",
                "洽談兩間零售門市的商務租賃條件",
                "邀請 CloudPeak 員工參加新門市開幕慶祝典禮"
            ],
            explanation: "第一篇電子郵件中，珍金斯女士明確說明現有軟體無法即時同步，急需尋找 SaaS 雲端庫存系統，並詢問方案方案報價與上線時程。",
            optionExplanations: [
                "(A) 錯誤：非回報收銀機故障。",
                "(B) 正確：信件旨在詢問採購多門市庫存軟體系統。",
                "(C) 錯誤：非洽談店面租約。",
                "(D) 錯誤：非邀請參加開幕式。"
            ],
            difficulty: 1,
            tags: ["DoublePassage", "Purpose"]
        )
        
        let q177 = TOEICReadingQuestion(
            id: "p7_31",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "p7_unit_12",
            questionNumber: 177,
            prompt: "According to the proposal, what feature is included in the Enterprise Tier?",
            options: [
                "Warehouse robotics integration",
                "Support for up to 10 branch locations and Shopify API connectivity",
                "Custom physical server hardware manufacturing",
                "A five-year price lock guarantee"
            ],
            correctAnswer: 1,
            promptTranslation: "根據提案書，企業方案 (Enterprise Tier) 包含下列哪項功能？",
            optionsTranslation: [
                "倉儲機器人自動化串接",
                "支援最多 10 間門市且具備 Shopify API 串接功能",
                "客製化實體伺服器硬體製造",
                "五年價格鎖定保證"
            ],
            explanation: "提案書中對 Enterprise Tier 的描述明確寫明：'Supports up to 10 branch locations... seamless Shopify, WooCommerce, and Amazon API connectors'。",
            optionExplanations: [
                "(A) 錯誤：機器人整合僅在旗艦全球方案 (Ultimate Global Tier) 提供。",
                "(B) 正確：Enterprise Tier 支援最多10間店面並有 Shopify 串接。",
                "(C) 錯誤：這是純軟體雲端服務，未製造硬體。",
                "(D) 錯誤：文中未提五年鎖價。"
            ],
            difficulty: 1,
            tags: ["DoublePassage", "SpecificInfo"]
        )
        
        let q178 = TOEICReadingQuestion(
            id: "p7_32",
            part: .part7,
            category: .crossTextConnection,
            passageGroupId: "p7_unit_12",
            questionNumber: 178,
            prompt: "Which package tier best satisfies all of Ms. Jenkins's criteria regarding stores and budget?",
            options: [
                "Standard Tier",
                "Enterprise Tier",
                "Ultimate Global Tier",
                "None of the available tiers meet her criteria"
            ],
            correctAnswer: 1,
            promptTranslation: "哪一個方案等級最能完全符合珍金斯女士在門市數量與預算方面的所有要求？",
            optionsTranslation: [
                "標準方案 (Standard Tier)",
                "企業方案 (Enterprise Tier)",
                "旗艦全球方案 (Ultimate Global Tier)",
                "現有方案均無法滿足其條件"
            ],
            explanation: "【跨篇整合題】第一篇指出：珍金斯目前有8間店面（規劃增至10間），預算上限為26,000美元。第二篇方案比對：Standard Tier 僅支援5間店（不合）；Enterprise Tier 支援最多10間店且年費24,500美元（在預算內且剛好支援現有8間與預計擴充的10間）；Ultimate Tier 年費34,000美元（超出預算）。因此最佳選擇為 Enterprise Tier。",
            optionExplanations: [
                "(A) 錯誤：Standard 僅支援5間門市，無法滿足現有8間店的需求。",
                "(B) 正確：支援10間門市且年費$24,500在$26,000預算內，且有Shopify串接與6週導入期。",
                "(C) 錯誤：Ultimate 年費$34,000，超出預算上限$26,000。",
                "(D) 錯誤：Enterprise 完美符合所有條件。"
            ],
            difficulty: 2,
            tags: ["DoublePassage", "CrossText"]
        )
        
        let q179 = TOEICReadingQuestion(
            id: "p7_33",
            part: .part7,
            category: .vocabularyInContext,
            passageGroupId: "p7_unit_12",
            questionNumber: 179,
            prompt: "In the proposal, the word \"streamline\" in paragraph 1 is closest in meaning to",
            options: [
                "simplify and improve",
                "decorate lavishly",
                "postpone indefinitely",
                "reject formally"
            ],
            correctAnswer: 0,
            promptTranslation: "在提案書第一段中，單字「streamline」的意思最接近於：",
            optionsTranslation: [
                "簡化並提升效率 (simplify and improve)",
                "豪華裝飾 (decorate lavishly)",
                "無限期推遲 (postpone indefinitely)",
                "正式拒絕 (reject formally)"
            ],
            explanation: "原文為：'engineered to streamline multi-store inventory auditing'，指使多門市盤點流程「更簡化、更流暢有效率」，故與 simplify and improve 同義。",
            optionExplanations: [
                "(A) 正確：streamline 指精簡化流程以提高效率。",
                "(B) 錯誤：decorate 為裝飾，意思不合。",
                "(C) 錯誤：postpone 為延期，意思不合。",
                "(D) 錯誤：reject 為拒絕，意思不合。"
            ],
            difficulty: 2,
            tags: ["VocabularyInContext"]
        )
        
        let q180 = TOEICReadingQuestion(
            id: "p7_34",
            part: .part7,
            category: .crossTextConnection,
            passageGroupId: "p7_unit_12",
            questionNumber: 180,
            prompt: "What special incentive can Beacon Retail receive if they finalize their agreement before June 15?",
            options: [
                "A free additional year of software subscription",
                "Waiver of the $2,000 data migration fee",
                "Five free barcode scanning handheld tablets",
                "A complete refund of their previous software license"
            ],
            correctAnswer: 1,
            promptTranslation: "若燈塔零售在 6月15日前定案簽約，他們可以獲得什麼特別優惠？",
            optionsTranslation: [
                "免費額外獲贈一年的軟體訂閱",
                "免除價值 2,000 美元的舊資料轉移服務費",
                "五台免費條碼掃描手持平板電腦",
                "全額退還其先前軟體的授權費用"
            ],
            explanation: "【跨篇整合題】第二篇結尾提示：'All contracts confirmed before June 15 will receive our complete data migration package ($2,000 value) free of charge.'，即免收價值2,000美元的資料轉移費用。",
            optionExplanations: [
                "(A) 錯誤：文中未贈送一年訂閱。",
                "(B) 正確：第二篇明載6月15日前簽約免收$2,000資料遷移費 (data migration package)。",
                "(C) 錯誤：未贈送平板電腦。",
                "(D) 錯誤：未退還舊軟體費用。"
            ],
            difficulty: 1,
            tags: ["DoublePassage", "CrossText"]
        )
        
        return TOEICReadingUnit(
            id: "p7_unit_12",
            part: .part7,
            passageSetType: .double,
            passages: [p1, p2],
            questions: [q176, q177, q178, q179, q180]
        )
    }
    
    // MARK: - Unit 13: Double Passage (Recall Notice + Warranty Letter) - Q181-185 (5 題)
    private static func loadUnit13() -> TOEICReadingUnit {
        let p1 = ReadingPassageItem(
            id: "p7_p13a",
            passageGroupId: "p7_unit_13",
            type: .notice,
            title: "Voluntary Product Safety Recall Notice",
            body: """
APEX OFFICE HARDWARE CORPORATION
URGENT SAFETY RECALL NOTICE
Product: ProPrint 4500 Laser Multifunction Copier/Printer
Date of Issuance: September 15, 2026

Apex Office Hardware Corporation, in coordination with the Consumer Product Safety Commission (CPSC), is initiating a voluntary safety recall on specific units of the ProPrint 4500 Laser Multifunction Printer manufactured between January 15, 2026, and April 30, 2026.

Hazard Identified:
An internal power supply capacitor (component code PS-880) may experience thermal degradation under continuous commercial duty cycles, creating an electrical short circuit and a potential smoke or fire risk.

Affected Units:
This recall strictly applies to ProPrint 4500 printers possessing serial numbers starting with "PP45-" followed by production batch digits between "2601" and "2604". Printers manufactured outside this timeframe utilize a different, certified power unit and are completely unaffected.

Remedy:
Customers must immediately power down affected units and disconnect them from wall outlets. Apex will dispatch certified field service engineers to install a redesigned, fire-retardant power module (Part #PS-900) on-site at zero charge. Alternatively, business customers may elect to receive a $300 store credit toward any new commercial hardware lease.

To verify your serial number and claim service, visit www.apexhardware-recall.com or telephone our dedicated recall desk at 1-800-555-0144.
""",
            translationZh: """
頂峰辦公硬體公司 (APEX OFFICE HARDWARE CORPORATION)
緊急產品安全召回公告
產品：ProPrint 4500 雷射多功能影印/印表機
發布日期：2026年9月15日

頂峰辦公硬體公司與消費者產品安全委員會 (CPSC) 合作，針對 2026年1月15日至 2026年4月30日期間生產之特定批次 ProPrint 4500 雷射多功能事務機，啟動自願性安全召回程序。

已確認之安全危害：
內部電源供應電容器（組件代碼 PS-880）在商業高頻率連續運作下可能發生熱老化衰退，進而引發電路短路以及潛在的冒煙或起火危險。

受影響之產品序號：
本召回僅嚴格適用於序號開頭為「PP45-」且後接製造批次碼介於「2601」至「2604」之間之 ProPrint 4500 印表機。在此日期範圍外生產之產品採用不同之合格電源模組，完全不受影響。

補救補償方案：
客戶應立即將受影響設備關機並拔除電源插頭。頂峰公司將派遣認證外勤工程師免費親赴現場安裝重新設計之阻燃級電源模組（零件號碼 #PS-900）。或者，企業客戶亦可選擇收取 300 美元的商城購物折抵金，用於租賃任何新商業硬體。

欲驗證您的機器序號並申請維修服務，請瀏覽 www.apexhardware-recall.com 或致電召回專線 1-800-555-0144。
""",
            difficulty: 2,
            wordCount: 206
        )
        
        let p2 = ReadingPassageItem(
            id: "p7_p13b",
            passageGroupId: "p7_unit_13",
            type: .letter,
            title: "Warranty Recall Claim Letter",
            body: """
STERLING & ASSOCIATES LAW OFFICES
Suite 1400, Financial District Tower
San Francisco, CA 94104

September 22, 2026

Customer Support Department
Apex Office Hardware Corporation
100 Technology Drive
Austin, TX 78759

RE: Safety Recall Remedy Request for Model ProPrint 4500

Dear Sir or Madam,

I am writing regarding the safety recall notice recently published for the ProPrint 4500 Laser Multifunction Printer.

Our law firm purchased a ProPrint 4500 on March 18, 2026, from an authorized local distributor, Bay Area Office Depot. The printer is situated in our primary legal documentation room and carries the serial number PP45-2603-9941. In accordance with your recall guidance, we verified that this unit falls squarely within the affected production batch, and we have disconnected it from power.

Because our daily legal practice requires voluminous contract printing and court filing reproduction, we cannot afford prolonged downtime. Rather than taking the equipment lease credit, we request immediate on-site replacement of the power supply with the upgraded fire-retardant module (Part #PS-900).

Enclosed with this letter is a copy of our original invoice (#BA-88120) and distributor warranty registration card. Please contact me at (415) 555-0182 or via email at rsterling@sterlinglaw.com to confirm the appointment date for your service technician.

Sincerely,

Richard Sterling
Managing Partner
Sterling & Associates Law Offices
""",
            translationZh: """
史特林法律事務所 (STERLING & ASSOCIATES LAW OFFICES)
舊金山金融區大樓1400室，加州 94104

2026年9月22日

客戶服務部
頂峰辦公硬體公司
奧斯汀科技大道100號，德州 78759

事由：ProPrint 4500 型號安全召回補救維修申請

敬啟者：

本人特此致函，關於貴公司近期公布之 ProPrint 4500 雷射多功能印表機安全召回公告事宜。

本律師事務所於 2026年3月18日向授權在地經銷商灣區辦公文具庫 (Bay Area Office Depot) 採購了一台 ProPrint 4500 印表機。該機器目前安置於本所主要法律文件室內，機器序號為 PP45-2603-9941。依據貴公司的召回指引，我們已確認該設備確實落於受影響的製造批次內，且我們已將其電源拔除。

由於我們日常法律業務需要大量列印合約與影印法院訴訟文件，無法承受長時間的設備停擺。我們決定不選擇設備租賃折抵金，而是請求貴公司立即派員親赴現場，更換升級版阻燃電源模組（零件號碼 #PS-900）。

隨信附上原始採購發票（編號 #BA-88120）及經銷商保固註冊卡影本。請撥打 (415) 555-0182 或透過電子郵件 rsterling@sterlinglaw.com 與我聯繫，以確認工程師到府維修預約日期。

管理合夥人
理查·史特林 (Richard Sterling) 敬上
史特林法律事務所
""",
            difficulty: 2,
            wordCount: 208
        )
        
        let q181 = TOEICReadingQuestion(
            id: "p7_35",
            part: .part7,
            category: .purpose,
            passageGroupId: "p7_unit_13",
            questionNumber: 181,
            prompt: "What problem prompted the product recall described in the notice?",
            options: [
                "Paper jams caused by defective rubber roller belts",
                "Laser scanner software corruption following a firmware update",
                "A power component prone to overheating and potential fire hazard",
                "Toner cartridges leaking ink onto internal circuit boards"
            ],
            correctAnswer: 2,
            promptTranslation: "公告中所描述的哪項問題引發了本次產品召回？",
            optionsTranslation: [
                "橡膠滾輪皮帶不良導致頻繁卡紙",
                "韌體更新後雷射掃描器軟體損毀",
                "電源組件容易過熱並有潛在起火風險",
                "碳粉匣漏粉污染內部電路板"
            ],
            explanation: "第一篇公告中之 'Hazard Identified' 清楚載明：內部電源電容器在連續運作下可能熱老化造成短路，存在冒煙起火危險 (smoke or fire risk)。",
            optionExplanations: [
                "(A) 錯誤：非滾輪卡紙問題。",
                "(B) 錯誤：非韌體損毀問題。",
                "(C) 正確：符合公告所述之電源組件過熱與火災風險 (potential smoke or fire risk)。",
                "(D) 錯誤：非碳粉漏墨問題。"
            ],
            difficulty: 1,
            tags: ["DoublePassage", "Purpose"]
        )
        
        let q182 = TOEICReadingQuestion(
            id: "p7_36",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "p7_unit_13",
            questionNumber: 182,
            prompt: "What remedy is Apex offering to affected printer owners free of charge?",
            options: [
                "A full cash refund mailed within five business days",
                "On-site installation of a redesigned fire-retardant power module",
                "Free lifetime delivery of replacement toner cartridges",
                "An exchange for a completely different desktop model"
            ],
            correctAnswer: 1,
            promptTranslation: "頂峰公司向受影響的印表機擁有者免費提供什麼補救措施？",
            optionsTranslation: [
                "在五個工作天內郵寄全額現金退款",
                "由專人到府免費安裝重新設計之阻燃級電源模組",
                "終身免費配送替換碳粉匣",
                "換購一台完全不同型號的桌上型印表機"
            ],
            explanation: "第一篇在 'Remedy' 段落指出：'Apex will dispatch certified field service engineers to install a redesigned, fire-retardant power module (Part #PS-900) on-site at zero charge.'，即免費到府更換阻燃電源模組。",
            optionExplanations: [
                "(A) 錯誤：未提供現金退款。",
                "(B) 正確：派遣工程師現場免費更換阻燃模組 (Part #PS-900)。",
                "(C) 錯誤：未提供免費碳粉。",
                "(D) 錯誤：非換購不同機種。"
            ],
            difficulty: 1,
            tags: ["DoublePassage", "SpecificInfo"]
        )
        
        let q183 = TOEICReadingQuestion(
            id: "p7_37",
            part: .part7,
            category: .crossTextConnection,
            passageGroupId: "p7_unit_13",
            questionNumber: 183,
            prompt: "How does Mr. Sterling confirm that his firm's printer is subject to the recall?",
            options: [
                "Its serial number includes batch code 2603, which falls within the recall range",
                "The printer began smoking and shut down during document scanning",
                "A technician from Bay Area Office Depot visited the law office",
                "He received a personalized registered letter from the CPSC"
            ],
            correctAnswer: 0,
            promptTranslation: "史特林先生如何確認其事務所的印表機屬於本次召回對象？",
            optionsTranslation: [
                "其機器序號包含批次代碼 2603，落於召回的有效範圍內",
                "印表機在文件掃描時開始冒煙並自動關機",
                "灣區辦公文具庫的工程師親訪律師事務所告知",
                "他收到了來自消費者產品安全委員會的掛號信函"
            ],
            explanation: "【跨篇整合題】第一篇公告指出：受影響序號開頭為 'PP45-' 且後接批次介於 '2601' 至 '2604'。第二篇史特林先生在信中提供其機器序號為 'PP45-2603-9941'，其中批次碼 '2603' 剛好落在此區間內，因此確認符合召回。",
            optionExplanations: [
                "(A) 正確：序號 PP45-2603-9941 屬於 2601 至 2604 召回批次範圍。",
                "(B) 錯誤：機器並未冒煙，只是依指引預防性斷電。",
                "(C) 錯誤：經銷商未派人拜訪。",
                "(D) 錯誤：未收到掛號信件。"
            ],
            difficulty: 2,
            tags: ["DoublePassage", "CrossText"]
        )
        
        let q184 = TOEICReadingQuestion(
            id: "p7_38",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "p7_unit_13",
            questionNumber: 184,
            prompt: "Which recall option did Mr. Sterling select in his letter?",
            options: [
                "The $300 commercial hardware lease credit",
                "On-site replacement of the power supply component",
                "Donating the printer to an educational charity",
                "Upgrading to an industrial printing press"
            ],
            correctAnswer: 1,
            promptTranslation: "史特林先生在信中選擇了哪一個召回方案？",
            optionsTranslation: [
                "300 美元的商用硬體租賃購物金",
                "專人到府更換電源供應器組件",
                "將印表機捐贈給教育慈善機構",
                "升級至工業級印刷機"
            ],
            explanation: "第二篇第三段明確表示：'Rather than taking the equipment lease credit, we request immediate on-site replacement of the power supply with the upgraded fire-retardant module'，故選擇了現場更換電源零件。",
            optionExplanations: [
                "(A) 錯誤：明確表示不選擇 lease credit。",
                "(B) 正確：要求立即派員到場更換電源模組。",
                "(C) 錯誤：未提捐贈。",
                "(D) 錯誤：未提升級至印刷機。"
            ],
            difficulty: 1,
            tags: ["DoublePassage", "SpecificInfo"]
        )
        
        let q185 = TOEICReadingQuestion(
            id: "p7_39",
            part: .part7,
            category: .crossTextConnection,
            passageGroupId: "p7_unit_13",
            questionNumber: 185,
            prompt: "What document did Mr. Sterling enclose to support his warranty claim?",
            options: [
                "A commercial building lease agreement",
                "A copy of the original purchase invoice and warranty card",
                "A photographic report of electrical damage",
                "A testimonial letter from a city court judge"
            ],
            correctAnswer: 1,
            promptTranslation: "史特林先生隨信附上了什麼文件以支持其保固申請？",
            optionsTranslation: [
                "商務大樓租賃合約書",
                "原始採購發票影本與保固註冊卡",
                "電氣損壞的相片鑑定報告",
                "來自市立法院法官的推薦信函"
            ],
            explanation: "【跨篇整合題】第二篇最後一段明確寫道：'Enclosed with this letter is a copy of our original invoice (#BA-88120) and distributor warranty registration card.'，故附上了購買發票與保固卡。",
            optionExplanations: [
                "(A) 錯誤：未附租約。",
                "(B) 正確：文末明確寫明附上 invoice 與 warranty registration card。",
                "(C) 錯誤：未發生損壞，故無損壞照片。",
                "(D) 錯誤：未附法官推薦信。"
            ],
            difficulty: 1,
            tags: ["DoublePassage", "CrossText"]
        )
        
        return TOEICReadingUnit(
            id: "p7_unit_13",
            part: .part7,
            passageSetType: .double,
            passages: [p1, p2],
            questions: [q181, q182, q183, q184, q185]
        )
    }
    
    // MARK: - Unit 14: Triple Passage (Job Ad + Cover Letter + Email) - Q186-190 (5 題)
    private static func loadUnit14() -> TOEICReadingUnit {
        let p1 = ReadingPassageItem(
            id: "p7_p14a",
            passageGroupId: "p7_unit_14",
            type: .advertisement,
            title: "Job Announcement: Senior Digital Marketing Director",
            body: """
CAREER OPPORTUNITY | VANTAGE MEDIA CORP.
Position: Senior Digital Marketing Director
Location: Chicago, IL (Hybrid: 3 days in-office, 2 days remote)
Posting Date: August 25, 2026 | Application Deadline: September 10, 2026

About the Role:
Vantage Media Corp., a prominent media conglomerate specializing in omnichannel brand advertising, is seeking a visionary Senior Digital Marketing Director to lead our 14-person digital growth division.

Key Responsibilities:
• Formulate comprehensive multi-platform performance advertising campaigns across Google, Meta, and LinkedIn with annual portfolio budgets exceeding $5 million.
• Oversee cross-functional teams of copywriters, SEO specialists, and data scientists.
• Deliver quarterly executive presentations evaluating customer acquisition cost (CAC) and customer lifetime value (CLV).

Minimum Requirements:
1. Bachelor's degree in Marketing, Communications, or related discipline.
2. Minimum five (5) years of progressive leadership experience managing paid digital ad campaigns.
3. Demonstrated proficiency with Google Analytics 4, Salesforce CRM, and automated bidding algorithms.
4. Professional bilingual fluency in English and Spanish is strongly preferred due to our Latin American client base.

Interested candidates must submit a cover letter and curriculum vitae to careers@vantagemedia.com.
""",
            translationZh: """
職缺公告 | 凡帝奇媒體集團 (VANTAGE MEDIA CORP.)
職位：資深數位行銷總監
工作地點：芝加哥（混合辦公：每週進辦公室 3 天，遠端 2 天）
刊登日期：2026年8月25日 | 申請截止日期：2026年9月10日

職務概述：
凡帝奇媒體集團為專營全通路品牌廣告之知名媒體集團，現正延攬一位具前瞻視野的資深數位行銷總監，領導旗下 14 人的數位成長部門。

核心職責：
• 統籌跨 Google、Meta 與 LinkedIn 之全方位績效廣告行銷專案，年度操盤廣告預算超過 500 萬美元。
• 領導由文案企劃、SEO 專家與數據科學家組成之跨領域團隊。
• 每季向高階主管發表評估顧客取得成本 (CAC) 與顧客終身價值 (CLV) 之分析簡報。

基本任職資格：
1. 具備行銷、傳播或相關領域之學士學位。
2. 具備至少五 (5) 年管理付費數位廣告專案之資深領導經驗。
3. 具備操作 Google Analytics 4、Salesforce CRM 及自動出價演算法之卓越技能。
4. 因應本公司廣大之拉丁美洲客戶群，精通英語與西班牙語雙語流利者尤佳。

有意應徵者請將求職信與個人履歷寄至 careers@vantagemedia.com。
""",
            difficulty: 2,
            wordCount: 195
        )
        
        let p2 = ReadingPassageItem(
            id: "p7_p14b",
            passageGroupId: "p7_unit_14",
            type: .letter,
            title: "Candidate Cover Letter",
            body: """
Carlos Mendoza
2840 N. Lincoln Avenue, Apt 4B
Chicago, IL 60657 | (312) 555-0149 | carlos.mendoza@email.com

September 5, 2026

Hiring Committee, Vantage Media Corp.
500 N. Michigan Avenue, Suite 1200
Chicago, IL 60611

Dear Members of the Hiring Committee,

I am writing to express my enthusiastic candidacy for the Senior Digital Marketing Director position advertised on your corporate careers portal.

With over six years of direct experience directing paid digital media campaigns at Omnicom Digital Solutions, I have successfully steered performance portfolios ranging from $3 million to $7 million annually. In my current role as Associate Media Director, I spearhead a team of ten specialists, driving a 42% average increase in qualified lead conversion while reducing average cost-per-click by 18%.

Having grown up bilingually in Mexico City and completed my Bachelor of Arts in Marketing at Northwestern University, I am fully proficient in English and Spanish. I have routinely negotiated advertising placements and conducted client strategy sessions with major commercial accounts throughout Mexico and Colombia.

My comprehensive background in automated bidding pipelines and Google Analytics 4 positions me to make an immediate, meaningful impact at Vantage Media. I welcome the opportunity to discuss my qualifications during an interview.

Sincerely,

Carlos Mendoza
""",
            translationZh: """
卡洛斯·門多薩 (Carlos Mendoza)
芝加哥市林肯北路2840號4B室，伊利諾州 60657 | (312) 555-0149 | carlos.mendoza@email.com

2026年9月5日

遴選委員會 敬啟
凡帝奇媒體集團
芝加哥密西根北路500號1200室，伊利諾州 60611

遴選委員會諸位成員：

本人特此致函，對貴公司徵才入口網站刊登之「資深數位行銷總監」職缺表達強烈的應徵意願。

本人在宏盟數位行銷方案 (Omnicom Digital Solutions) 擁有超過六年的付費數位媒體專案操盤經驗，曾成功管理每年介於 300 萬至 700 萬美元之廣告預算組合。在目前擔任副媒體總監之職務中，本人領導十位專業人員團隊，為客戶創造了合格潛在客戶轉換率平均成長 42%，同時使平均每次點擊成本 (CPC) 降低 18%。

本人在墨西哥城長大並於西北大學取得行銷文學學士學位，具備流利的英語與西班牙語雙語能力。本人經常為遍及墨西哥與哥倫比亞的重大商業客戶進行廣告版位洽談及策略諮詢會議。

本人在自動化出價機制與 Google Analytics 4 的深厚專業歷練，使本人有信心能為凡帝奇媒體帶來即時且具實質意義的貢獻。本人極度期待能有機會在面試中進一步說明個人的資歷。

卡洛斯·門多薩 敬上
""",
            difficulty: 2,
            wordCount: 209
        )
        
        let p3 = ReadingPassageItem(
            id: "p7_p14c",
            passageGroupId: "p7_unit_14",
            type: .email,
            title: "Interview Invitation & Presentation Request",
            body: """
To: Carlos Mendoza <carlos.mendoza@email.com>
From: Clara Oswald <c.oswald@vantagemedia.com>
Date: September 12, 2026
Subject: Interview Invitation: Senior Digital Marketing Director

Dear Mr. Mendoza,

Thank you for applying for the Senior Digital Marketing Director position at Vantage Media Corp. Our search committee was exceedingly impressed by your bilingual fluency and your proven leadership record managing large-scale performance budgets at Omnicom.

We would like to invite you to participate in a 45-minute virtual panel interview on Friday, September 18, at 2:00 P.M. CST. The panel will comprise myself, our Chief Marketing Officer (Mr. Arthur Pendelton), and our Lead Data Architect (Ms. Priya Nair).

Interview Format:
1. Candidate Presentation (10 minutes): Please prepare a brief presentation detailing how you would leverage machine-learning bidding models to optimize ROAS across a newly launched consumer brand.
2. Structured Panel Q&A (25 minutes).
3. Candidate Questions (10 minutes).

Please reply to this e-mail by Monday, September 14, at 5:00 P.M. to confirm your availability. Once confirmed, we will provide the secure video conference link.

Best regards,

Clara Oswald, Director of Human Resources
Vantage Media Corp.
""",
            translationZh: """
收件者：卡洛斯·門多薩 <carlos.mendoza@email.com>
寄件者：克拉拉·奧斯華 <c.oswald@vantagemedia.com>
日期：2026年9月12日
主旨：面試邀請：資深數位行銷總監職位

親愛的門多薩先生：

感謝您應徵凡帝奇媒體集團之資深數位行銷總監職位。本選拔委員會對您的雙語流利能力，以及您在宏盟管理大規模績效預算之卓越領導紀錄留下了極為深刻的印象。

我們誠摯邀請您於 9月18日（星期五）下午 2:00（中部標準時間）參加一場為期 45 分鐘的線上視訊專家小組面試。面試委員將包含本人、行銷長阿瑟·彭德爾頓 (Arthur Pendelton) 先生，以及首席數據架構師普莉雅·奈爾 (Priya Nair) 女士。

面試流程：
1. 應試者簡報（10分鐘）：請準備一份簡短簡報，詳細說明您將如何運用機器學習出價模型，來優化新推出消費品牌的廣告投資報酬率 (ROAS)。
2. 面試委員結構化問答（25分鐘）。
3. 應試者提問時間（10分鐘）。

請於 9月14日（星期一）下午 5:00 前回覆此電子郵件確認您的出席意願。確認無誤後，我們將發送安全視訊會議連結。

人力資源總監
克拉拉·奧斯華 敬上
凡帝奇媒體集團
""",
            difficulty: 2,
            wordCount: 201
        )
        
        let q186 = TOEICReadingQuestion(
            id: "p7_40",
            part: .part7,
            category: .negativeFact,
            passageGroupId: "p7_unit_14",
            questionNumber: 186,
            prompt: "What requirement is NOT listed in the job advertisement?",
            options: [
                "A Master's degree in Business Administration (MBA)",
                "At least five years of experience managing paid digital ad campaigns",
                "Proficiency with Google Analytics 4 and Salesforce CRM",
                "A Bachelor's degree in Marketing or Communications"
            ],
            correctAnswer: 0,
            promptTranslation: "徵才廣告中「未」將下列哪一項列為應徵資格要求？",
            optionsTranslation: [
                "企管碩士學位 (MBA)",
                "至少五年管理付費數位廣告的經驗",
                "精通 Google Analytics 4 與 Salesforce CRM",
                "行銷或傳播相關學士學位"
            ],
            explanation: "第一篇徵才廣告中只要求 Bachelor's degree（學士學位），完全未提及要求 Master's degree (MBA) 碩士學位。",
            optionExplanations: [
                "(A) 正確：廣告未要求企管碩士 (MBA)，為 NOT 題正解。",
                "(B) 錯誤：第二項要求清楚載明至少5年經驗。",
                "(C) 錯誤：第三項要求清楚列出 GA4 與 Salesforce 熟練度。",
                "(D) 錯誤：第一項要求清楚載明行銷或傳播學士學位。"
            ],
            difficulty: 1,
            tags: ["TriplePassage", "NegativeFact"]
        )
        
        let q187 = TOEICReadingQuestion(
            id: "p7_41",
            part: .part7,
            category: .crossTextConnection,
            passageGroupId: "p7_unit_14",
            questionNumber: 187,
            prompt: "Why does Mr. Mendoza satisfy the language preference stated in the job posting?",
            options: [
                "He completed an intensive French language program in Paris",
                "He is fluently bilingual in English and Spanish from growing up in Mexico City",
                "He holds a certification in Portuguese commercial translation",
                "He taught English literature at a community college"
            ],
            correctAnswer: 1,
            promptTranslation: "為什麼門多薩先生符合徵才公告中所偏好的語言條件？",
            optionsTranslation: [
                "他在巴黎完成了密集法語課程",
                "他在墨西哥城長大，英語與西班牙語皆達母語級流利",
                "他擁有葡萄牙語商業翻譯證書",
                "他曾在社區學院教授英國文學"
            ],
            explanation: "【跨篇整合題】第一篇職缺說明偏好英/西雙語（Latin American client base）；第二篇門多薩在求職信中表明在墨西哥城成長並於西北大學就讀，精通英語與西班牙語，曾為墨西哥與哥倫比亞客戶服務。",
            optionExplanations: [
                "(A) 錯誤：文中未提法語。",
                "(B) 正確：英西雙語流利且成長於墨西哥城，完全對應徵才偏好。",
                "(C) 錯誤：未提葡萄牙語。",
                "(D) 錯誤：未提教授文學。"
            ],
            difficulty: 1,
            tags: ["TriplePassage", "CrossText"]
        )
        
        let q188 = TOEICReadingQuestion(
            id: "p7_42",
            part: .part7,
            category: .crossTextConnection,
            passageGroupId: "p7_unit_14",
            questionNumber: 188,
            prompt: "When did Mr. Mendoza submit his application letter relative to the deadline?",
            options: [
                "On the exact day of the deadline",
                "Five days prior to the September 10 application deadline",
                "Two days after the deadline had passed",
                "Three weeks before the job posting was published"
            ],
            correctAnswer: 1,
            promptTranslation: "相較於申請截止日，門多薩先生何時寄出他的求職信？",
            optionsTranslation: [
                "在截止日當天",
                "在 9月10日申請截止日前五天",
                "在截止日期過後兩天",
                "在職缺發布前三週"
            ],
            explanation: "【跨篇整合題】第一篇公告申請截止日為 September 10, 2026；第二篇門多薩的求職信日期為 September 5, 2026，兩者相差5天，故為在截止日前5天寄出。",
            optionExplanations: [
                "(A) 錯誤：截止日為9月10日，信件日期為9月5日。",
                "(B) 正確：9月5日比截止日9月10日早了整整五天。",
                "(C) 錯誤：他未遲交。",
                "(D) 錯誤：職缺8月25日發布，他在9月5日寄信。"
            ],
            difficulty: 2,
            tags: ["TriplePassage", "CrossText"]
        )
        
        let q189 = TOEICReadingQuestion(
            id: "p7_43",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "p7_unit_14",
            questionNumber: 189,
            prompt: "What is Mr. Mendoza instructed to prepare for the interview on September 18?",
            options: [
                "A sample copy of his undergraduate diploma",
                "A 10-minute presentation on using machine-learning bidding to optimize ROAS",
                "A recommendation letter signed by his current CEO",
                "A detailed business plan for opening an office in Bogota"
            ],
            correctAnswer: 1,
            promptTranslation: "門多薩先生被指示為 9月18日的面試準備什麼？",
            optionsTranslation: [
                "其大學畢業證書的樣本影本",
                "一場關於利用機器學習出價優化廣告投報率 (ROAS) 的 10 分鐘簡報",
                "由現任執行長簽署的推薦信函",
                "在波哥大設立分公司的詳細商業計畫書"
            ],
            explanation: "第三篇面試流程第一點明確寫明：'Candidate Presentation (10 minutes): Please prepare a brief presentation detailing how you would leverage machine-learning bidding models to optimize ROAS across a newly launched consumer brand.'",
            optionExplanations: [
                "(A) 錯誤：未要求出示學歷證書。",
                "(B) 正確：完全符合信中指示準備10分鐘機器學習出價優化ROAS的簡報。",
                "(C) 錯誤：未要求推薦信。",
                "(D) 錯誤：未要求波哥大展店企劃。"
            ],
            difficulty: 1,
            tags: ["TriplePassage", "SpecificInfo"]
        )
        
        let q190 = TOEICReadingQuestion(
            id: "p7_44",
            part: .part7,
            category: .crossTextConnection,
            passageGroupId: "p7_unit_14",
            questionNumber: 190,
            prompt: "Who will participate in evaluating Mr. Mendoza during the panel interview?",
            options: [
                "Only external headhunters from Chicago",
                "Ms. Oswald, the Chief Marketing Officer, and the Lead Data Architect",
                "The entire 14-member digital marketing team",
                "Three client representatives from Omnicom Digital"
            ],
            correctAnswer: 1,
            promptTranslation: "在小組面試中，誰將參與對門多薩先生的評審考核？",
            optionsTranslation: [
                "只有來自芝加哥的外部獵人頭顧問",
                "奧斯華女士、行銷長以及首席數據架構師",
                "數位行銷部門全體 14 名組員",
                "來自宏盟數位的 3 位客戶代表"
            ],
            explanation: "【跨篇整合題】第三篇電子郵件中明確列出面試官名單：'The panel will comprise myself [Clara Oswald, HR Director], our Chief Marketing Officer (Mr. Arthur Pendelton), and our Lead Data Architect (Ms. Priya Nair).'，共三人組成評審小組。",
            optionExplanations: [
                "(A) 錯誤：面試官均為公司內部高階主管，非外部獵頭。",
                "(B) 正確：準確包含人資總監奧斯華、行銷長與首席數據架構師。",
                "(C) 錯誤：部門全員不參與面試。",
                "(D) 錯誤：宏盟是他現任雇主，非面試委員。"
            ],
            difficulty: 1,
            tags: ["TriplePassage", "CrossText"]
        )
        
        return TOEICReadingUnit(
            id: "p7_unit_14",
            part: .part7,
            passageSetType: .triple,
            passages: [p1, p2, p3],
            questions: [q186, q187, q188, q189, q190]
        )
    }
    
    // MARK: - Unit 15: Triple Passage (Order + Delay Notice + Resolution) - Q191-195 (5 題)
    private static func loadUnit15() -> TOEICReadingUnit {
        let p1 = ReadingPassageItem(
            id: "p7_p15a",
            passageGroupId: "p7_unit_15",
            type: .invoice,
            title: "Online Equipment & Supply Invoice",
            body: """
GLOBAL ESPRESSO DEPOT | E-COMMERCE ORDER INVOICE
Order Number: #TC-7712 | Order Date: October 2, 2026
Customer: Marco Rossi, Owner, Bella Vista Café
Delivery Address: 1420 Ocean Promenade, Santa Monica, CA 90401

ITEMS PURCHASED:
1. BaristaPro Dual-Boiler Commercial Espresso Machine (Model BP-200)
   Qty: 2 | Unit Price: $3,200.00 | Total: $6,400.00
2. Organic Ethiopian Highland Whole Bean Coffee (5 lb bags)
   Qty: 10 | Unit Price: $75.00   | Total: $750.00
3. Heavy-Duty Burr Coffee Grinder (Model HG-90)
   Qty: 2 | Unit Price: $450.00   | Total: $900.00

Subtotal: $8,050.00
Tax (9.5%): $764.75
Guaranteed Two-Day Priority Express Freight: $250.00
Total Paid: $9,064.75
Carrier: SwiftFreight Express (Tracking #SF-8840192)
Estimated Guaranteed Delivery Date: Monday, October 5, 2026
""",
            translationZh: """
全球義式咖啡批發庫 (GLOBAL ESPRESSO DEPOT) | 電子商務訂單發票
訂單編號：#TC-7712 | 訂購日期：2026年10月2日
買受人：馬可·羅西 (Marco Rossi)，美麗人生咖啡館負責人
送貨地址：加州聖塔莫尼卡海濱大道1420號，郵遞區號 90401

採購品項明細：
1. BaristaPro 雙鍋爐商業級義式濃縮咖啡機 (型號 BP-200)
   數量：2 | 單價：$3,200.00 | 金額：$6,400.00
2. 有機衣索比亞高地原豆咖啡豆（5磅裝袋）
   數量：10 | 單價：$75.00   | 金額：$750.00
3. 重型錐刀電動磨豆機 (型號 HG-90)
   數量：2 | 單價：$450.00   | 金額：$900.00

商品小計：$8,050.00
稅金 (9.5%)：$764.75
保證兩日內優先快捷物流費：$250.00
實付總額：$9,064.75
貨運承運商：快捷物流 (SwiftFreight Express，貨件追蹤碼 #SF-8840192)
預計保證到貨日期：2026年10月5日（星期一）
""",
            difficulty: 2,
            wordCount: 168
        )
        
        let p2 = ReadingPassageItem(
            id: "p7_p15b",
            passageGroupId: "p7_unit_15",
            type: .notice,
            title: "Carrier Service Interruption Advisory",
            body: """
SWIFTFREIGHT EXPRESS | SERVICE ADVISORY BULLETIN
Bulletin ID: ADV-2026-1004
Date of Publication: October 4, 2026

Attention All Shippers and Consignees:

Due to unseasonal heavy snowfall and severe icing along the Interstate 80 mountain pass, the California Highway Patrol has temporarily closed freight corridors connecting Nevada and Northern California.

Consequently, all commercial overland shipments routed through our Reno Sortation Hub between October 3 and October 5 will experience unavoidable transport delays of three (3) to four (4) business days. Affected tracking numbers include all consignments in the series SF-8830000 through SF-8849999.

Our local dispatch teams are monitoring weather advisories closely. As soon as road clearing operations conclude, cargo trucks will resume delivery under priority routing protocols. We sincerely regret any inconvenience caused by this hazardous meteorological event.
""",
            translationZh: """
快捷物流 (SWIFTFREIGHT EXPRESS) | 營運中斷公告
公告編號：ADV-2026-1004
發布日期：2026年10月4日

致全體託運人與收件人：

由於內華達山脈 80 號州際公路山區路段突降罕見暴風雪並發生嚴重路面結冰，加州公路巡警隊已暫時封閉連接內華達州與北加州的所有貨運走廊。

因此，所有在 10月3日至 10月5日期間經由我們雷諾 (Reno) 分揀轉運中心轉運的陸運商業貨件，將面臨三 (3) 至四 (4) 個工作天不可抗力之配送延誤。受影響之追蹤號碼涵蓋 SF-8830000 至 SF-8849999 全系列貨件。

我們的在地調度團隊正密切關注氣象警報。一旦道路除雪作業完工，貨車將立即依據優先調派協議恢復配送。對於此惡劣氣候事件所造成的任何不便，我們深表歉意。
""",
            difficulty: 2,
            wordCount: 162
        )
        
        let p3 = ReadingPassageItem(
            id: "p7_p15c",
            passageGroupId: "p7_unit_15",
            type: .email,
            title: "Shipping Compensation & New Delivery Notice",
            body: """
To: Marco Rossi <mrossi@bellavistacafe.com>
From: Customer Care, Global Espresso Depot <support@globalespresso.com>
Date: October 6, 2026
Subject: Urgent Update & Compensation regarding Order #TC-7712

Dear Mr. Rossi,

We are writing regarding your recent purchase of two BaristaPro commercial espresso machines and coffee supplies (Order #TC-7712).

As you may be aware, severe winter storms forced the closure of transit corridors through Reno over the weekend, resulting in an unexpected delay with your carrier, SwiftFreight Express. We recognize that your new cafe branch was scheduled for a soft launch this Wednesday, and we understand how critical this machinery is to your operation.

To make amends for this disruption, we have implemented the following resolutions:
1. Freight Fee Reimbursement: We have issued an immediate credit card refund of the $250.00 priority express shipping fee you paid.
2. In-Store Credit: We have applied a $300.00 credit voucher to your corporate account, valid for any future coffee bean or equipment orders.
3. Expedited Last-Mile Handover: Our regional distribution center in Los Angeles has intercepted the shipment this morning. Local couriers will hand-deliver the equipment directly to your Santa Monica location tomorrow, Thursday, October 8, before 11:00 A.M.

Please accept our apologies, and do not hesitate to contact me directly at extension 304 if you have further inquiries.

Warm regards,
Danielle Miller, Senior Customer Care Specialist
Global Espresso Depot
""",
            translationZh: """
收件者：馬可·羅西 <mrossi@bellavistacafe.com>
寄件者：全球義式咖啡批發庫 客戶關懷組 <support@globalespresso.com>
日期：2026年10月6日
主旨：關於訂單 #TC-7712 之緊急更新與補償方案

親愛的羅西先生：

我們特此致函，關於您近期採購兩台 BaristaPro 商業義式濃縮咖啡機與咖啡備品之訂單（編號 #TC-7712）。

正如您所知，週末罕見的強烈暴風雪迫使雷諾轉運走廊關閉，導致承運商快捷物流發生了意外的配送延誤。我們深知您的新咖啡館分店預定於本週三試營運，也完全理解這批設備對您的營業至關重要。

為了彌補此次干擾，我們已執行以下補救措施：
1. 運費全額退還：我們已立即向您的信用卡退還您所支付的 250.00 美元優先快捷運費。
2. 購物抵用券：我們已向您的企業帳戶存入 300.00 美元的購物券，可用於日後任何咖啡豆或設備訂單。
3. 加速最後一哩路專人配送：我們位於洛杉磯的區域物流中心今晨已接手該批貨件。在地專車將於明天（10月8日，星期四）上午 11:00 前，將設備直接送達您的聖塔莫尼卡店面。

請接受我們誠摯的歉意。若有任何進一步問題，請隨時撥打分機 304 直接與我聯繫。

資深客戶關懷專員
丹妮爾·米勒 (Danielle Miller) 敬上
全球義式咖啡批發庫
""",
            difficulty: 2,
            wordCount: 228
        )
        
        let q191 = TOEICReadingQuestion(
            id: "p7_45",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "p7_unit_15",
            questionNumber: 191,
            prompt: "What commercial equipment did Marco Rossi purchase from Global Espresso Depot?",
            options: [
                "Two commercial espresso machines and two heavy-duty grinders",
                "Four industrial dishwashers and ten dining tables",
                "Twenty cases of ceramic cappuccino mugs",
                "An automated drive-thru ordering kiosk"
            ],
            correctAnswer: 0,
            promptTranslation: "馬可·羅西向全球義式咖啡批發庫購買了什麼商業設備？",
            optionsTranslation: [
                "兩台商業義式濃縮咖啡機與兩台重型電動磨豆機",
                "四台工業洗碗機與十張餐桌",
                "二十箱陶瓷卡布奇諾馬克杯",
                "一套得來速自動點餐機台"
            ],
            explanation: "第一篇發票清單明確列出：2台 BaristaPro Dual-Boiler Commercial Espresso Machine 以及 2台 Heavy-Duty Burr Coffee Grinder（另有10袋咖啡豆）。",
            optionExplanations: [
                "(A) 正確：品項1與品項3分別為2台義式濃縮咖啡機與2台重型磨豆機。",
                "(B) 錯誤：發票未包含洗碗機與餐桌。",
                "(C) 錯誤：未購買馬克杯。",
                "(D) 錯誤：未購買點餐機。"
            ],
            difficulty: 1,
            tags: ["TriplePassage", "SpecificInfo"]
        )
        
        let q192 = TOEICReadingQuestion(
            id: "p7_46",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "p7_unit_15",
            questionNumber: 192,
            prompt: "According to the SwiftFreight advisory, what caused the transport disruption?",
            options: [
                "A labor walkout by warehouse employees in Los Angeles",
                "Severe mountain snowfall and icing that closed highway corridors",
                "A fire at the central cargo sorting terminal",
                "Engine failure aboard an overseas cargo container ship"
            ],
            correctAnswer: 1,
            promptTranslation: "根據快捷物流的公告，是什麼原因造成了運輸中斷？",
            optionsTranslation: [
                "洛杉磯倉庫員工發動的勞工罷工",
                "山區罕見強烈暴雪與結冰導致公路走廊封閉",
                "中央貨物分揀轉運站發生火災",
                "遠洋貨櫃輪船發生引擎故障"
            ],
            explanation: "第二篇營運中斷公告指出：'Due to unseasonal heavy snowfall and severe icing along the Interstate 80 mountain pass, the California Highway Patrol has temporarily closed freight corridors'，為暴風雪與結冰封路。",
            optionExplanations: [
                "(A) 錯誤：文中未提罷工。",
                "(B) 正確：大雪結冰封閉 80 號公路 (heavy snowfall and severe icing)。",
                "(C) 錯誤：未發生火災。",
                "(D) 錯誤：這是陸路貨車運輸，非遠洋輪船。"
            ],
            difficulty: 1,
            tags: ["TriplePassage", "SpecificInfo"]
        )
        
        let q193 = TOEICReadingQuestion(
            id: "p7_47",
            part: .part7,
            category: .crossTextConnection,
            passageGroupId: "p7_unit_15",
            questionNumber: 193,
            prompt: "How much money was refunded to Mr. Rossi's credit card as shipping compensation?",
            options: [
                "$75.00",
                "$250.00",
                "$300.00",
                "$764.75"
            ],
            correctAnswer: 1,
            promptTranslation: "有多少金額作為運費補償退還至羅西先生的信用卡中？",
            optionsTranslation: [
                "75.00 美元",
                "250.00 美元",
                "300.00 美元",
                "764.75 美元"
            ],
            explanation: "【跨篇整合題】第一篇發票顯示 priority express freight 為 $250.00；第三篇客服信明確寫明：'We have issued an immediate credit card refund of the $250.00 priority express shipping fee you paid.'（300美元是另外給的商店購物券，非信用卡現金退款）。",
            optionExplanations: [
                "(A) 錯誤：$75 是咖啡豆單價。",
                "(B) 正確：退還的正是第一篇發票所收取的 $250 優先快遞運費。",
                "(C) 錯誤：$300 是額外提供的商店購物抵用券 (store credit)，非退至信用卡。",
                "(D) 錯誤：$764.75 是營業稅金。"
            ],
            difficulty: 2,
            tags: ["TriplePassage", "CrossText"]
        )
        
        let q194 = TOEICReadingQuestion(
            id: "p7_48",
            part: .part7,
            category: .crossTextConnection,
            passageGroupId: "p7_unit_15",
            questionNumber: 194,
            prompt: "When is the shipment now scheduled to be delivered to Bella Vista Café?",
            options: [
                "October 2, 2026",
                "October 5, 2026",
                "October 8, 2026",
                "October 15, 2026"
            ],
            correctAnswer: 2,
            promptTranslation: "該批貨件現在預定於何時送達美麗人生咖啡館？",
            optionsTranslation: [
                "2026 年 10 月 2 日",
                "2026 年 10 月 5 日",
                "2026 年 10 月 8 日",
                "2026 年 10 月 15 日"
            ],
            explanation: "【跨篇整合題】第一篇原訂到貨日為 10月5日；第三篇客服信最後說明：洛杉磯中心已接管貨件，專車將於 'tomorrow, Thursday, October 8, before 11:00 A.M.' 直接送達店面，故新到貨日為 10月8日。",
            optionExplanations: [
                "(A) 錯誤：10月2日是下單日期。",
                "(B) 錯誤：10月5日是原訂但延誤的送達日。",
                "(C) 正確：第三篇明確承諾於 October 8 送達。",
                "(D) 錯誤：文中無此日期。"
            ],
            difficulty: 2,
            tags: ["TriplePassage", "CrossText"]
        )
        
        let q195 = TOEICReadingQuestion(
            id: "p7_49",
            part: .part7,
            category: .vocabularyInContext,
            passageGroupId: "p7_unit_15",
            questionNumber: 195,
            prompt: "In the customer care e-mail, the word \"reimbursement\" is closest in meaning to",
            options: [
                "repayment",
                "penalty",
                "investment",
                "guarantee"
            ],
            correctAnswer: 0,
            promptTranslation: "在客戶關懷電子郵件中，單字「reimbursement」的意思最接近於：",
            optionsTranslation: [
                "退款 / 補償償還 (repayment)",
                "懲罰罰金 (penalty)",
                "商業投資 (investment)",
                "品質保證 (guarantee)"
            ],
            explanation: "第三篇中 'Freight Fee Reimbursement' 指的是將客戶已支付的運費「退款償還」，故與 repayment 同義。",
            optionExplanations: [
                "(A) 正確：reimbursement 指把已支出的費用退還 (repayment)。",
                "(B) 錯誤：penalty 為罰款，意思不合。",
                "(C) 錯誤：investment 為投資，意思不合。",
                "(D) 錯誤：guarantee 為保證，意思不合。"
            ],
            difficulty: 2,
            tags: ["VocabularyInContext"]
        )
        
        return TOEICReadingUnit(
            id: "p7_unit_15",
            part: .part7,
            passageSetType: .triple,
            passages: [p1, p2, p3],
            questions: [q191, q192, q193, q194, q195]
        )
    }
    
    // MARK: - Unit 16: Triple Passage (Conference Notice + Bio + Review) - Q196-200 (5 題)
    private static func loadUnit16() -> TOEICReadingUnit {
        let p1 = ReadingPassageItem(
            id: "p7_p16a",
            passageGroupId: "p7_unit_16",
            type: .announcement,
            title: "Global Supply Chain Innovation Summit 2026",
            body: """
INTERNATIONAL LOGISTICS FEDERATION
Global Supply Chain Innovation Summit 2026
Dates: November 12–13, 2026 | Geneva International Conference Centre, Switzerland

Join over 1,200 senior operations executives, logistics directors, and procurement leaders for two days of groundbreaking keynotes, technology demonstrations, and high-level networking.

Registration Pricing:
• Early-Bird Delegate Pass: $550 (Registration confirmed on or before October 15, 2026)
• Standard Delegate Pass: $750 (Registrations after October 15, 2026)
• Group Discount: 10% reduction for corporate delegations of four or more participants.

Conference Highlights:
• Day 1 Opening Keynote (09:30 A.M.): "Decarbonizing Global Maritime Supply Chains: Realistic Milestones for Net-Zero Logistics." Delivered by renowned energy policy strategist Dr. Helena Vance.
• Interactive Technology Expo: Featuring 80+ vendors showcasing autonomous mobile warehouse robots and AI demand-forecasting software.
• Networking Gala Dinner: Grand Lakeside Pavilion on Thursday evening (included with all delegate badges).

Register online at www.ilf-summit2026.org.
""",
            translationZh: """
國際物流聯合會 (INTERNATIONAL LOGISTICS FEDERATION)
2026 全球供應鏈創新高峰會
日期：2026年11月12日至13日 | 瑞士日內瓦國際會議中心

誠邀超過 1,200 位營運高階主管、物流總監及採購領導人，共同參與為期兩天的開創性主題演講、前瞻技術展示與高層商務交流。

報名費用：
• 早鳥代表通行證：550 美元（2026年10月15日或之前完成報名）
• 標準代表通行證：750 美元（2026年10月15日之後報名）
• 團體優惠：四人或以上之企業代表團享 9 折（10% off）優惠。

會議亮點：
• 第一天開幕主題演講（上午 09:30）：「全球海運供應鏈去碳化：淨零物流的務實里程碑」。由知名能源政策策略專家海倫娜·范斯 (Helena Vance) 博士主講。
• 互動科技博覽會：超過 80 家參展廠商展示自主移動倉儲機器人與 AI 需求預測軟體。
• 商業交流晚宴：週四晚間於湖畔大會堂舉行（憑所有參會代表識別證免費入場）。

線上報名請造訪 www.ilf-summit2026.org。
""",
            difficulty: 2,
            wordCount: 174
        )
        
        let p2 = ReadingPassageItem(
            id: "p7_p16b",
            passageGroupId: "p7_unit_16",
            type: .article,
            title: "Keynote Speaker Biography: Dr. Helena Vance",
            body: """
SPEAKER SPOTLIGHT: DR. HELENA VANCE
Chief Sustainability Officer, NordEco Energy & Senior Research Fellow, Zurich Institute of Technology

Dr. Helena Vance is an internationally recognized authority on maritime logistics decarbonization and corporate environmental compliance. Over a twenty-year career, she has spearheaded energy efficiency transitions for multinational shipping conglomerates and advised the European Clean Maritime Commission.

Prior to joining NordEco Energy in 2022, Dr. Vance served as Principal Maritime Analyst at the Global Maritime Energy Forum. Her bestselling textbook, "Zero-Emission Freight: The Economic and Engineering Roadmap," was awarded the 2024 International Transport Book Prize and has been adopted by logistics management curricula across Europe and North America.

At the Global Supply Chain Innovation Summit in Geneva, Dr. Vance will present practical methodologies for commercial fleet operators to reduce carbon emissions through alternative biofuels, wind-assisted propulsion sails, and AI-optimized navigational routing.
""",
            translationZh: """
主講嘉賓專訪：海倫娜·范斯 (Dr. Helena Vance) 博士
NordEco Energy 首席永續發展長 暨 蘇黎世理工學院資深研究員

海倫娜·范斯博士是國際公認的海運物流去碳化與企業環境合規領域權威。在二十年的職業生涯中，她曾主導跨國航運巨擘的能源效率轉型計畫，並擔任歐洲清潔海運委員會的政策顧問。

在 2022 年加入 NordEco Energy 之前，范斯博士曾擔任全球海運能源論壇的首席海事分析師。她著作的暢銷教科書《零碳貨運：經濟與工程路線圖》榮獲 2024 年國際運輸圖書大獎，並已被歐洲與北美多所大學的物流管理課程採納為指定教材。

在日內瓦舉辦的全球供應鏈創新高峰會上，范斯博士將為商用船隊營運商發表實務方法論，分享如何透過替代生物燃料、風力輔助推進帆及 AI 優化航線導航來降低碳排放。
""",
            difficulty: 2,
            wordCount: 167
        )
        
        let p3 = ReadingPassageItem(
            id: "p7_p16c",
            passageGroupId: "p7_unit_16",
            type: .review,
            title: "Post-Summit Attendee Feedback Evaluation",
            body: """
SUMMIT PARTICIPANT FEEDBACK EVALUATION
Participant: Brian O'Connor, Senior Director of Fleet Logistics, TransEuro Transport
Registration Date: October 10, 2026 | Delegate Badge #D-408

Overall Summit Rating: ★★★★☆ (4 out of 5 stars)

Comments and Assessment:
The Global Supply Chain Innovation Summit was an exceptionally worthwhile event. The networking opportunities during the Thursday Gala Dinner allowed me to connect with several European container carrier executives.

The highlight of the entire conference was undoubtedly Dr. Helena Vance's opening keynote. Her actionable framework regarding wind-assisted propulsion sails and fuel switching offered practical solutions that we are already assessing for our Mediterranean fleet. I also purchased an autographed copy of her award-winning textbook at the conference bookstore.

Constructive Feedback for Organizers:
While the speaker content was world-class, the Geneva Conference Centre's exhibition hall suffered from inadequate Wi-Fi connectivity during peak hours, and the main auditorium lacked sufficient electrical charging outlets along the attendee seating rows. Additionally, sound bleed from the adjacent catering hall made parts of the afternoon panel discussions difficult to hear. Addressing these facility limitations would make the 2027 summit truly flawless.
""",
            translationZh: """
高峰會參與者回饋問卷評估
填表人：布萊恩·奧康納 (Brian O'Connor)，泛歐運輸車隊物流資深總監
報名日期：2026年10月10日 | 代表證編號：#D-408

高峰會整體評分：★★★★☆ (滿分 5 顆星中獲得 4 星)

評語與綜合評估：
本次全球供應鏈創新高峰會是一場非常有價值的盛會。週四晚宴期間的交流機會，使我有幸與數位歐洲貨櫃航運高階主管建立了直接聯繫。

整個會議最大的亮點無疑是海倫娜·范斯博士的開幕主題演講。她針對風力輔助推進帆與燃料轉換所提出的可行架構，提供了切實可行的解決方案，我們目前已在評估應用於我們地中海船隊的可行性。我還在會場書店購買了她獲獎教科書的親筆簽名本。

給主辦單位的建設性回饋：
雖然演講嘉賓的內容具備世界級水準，但日內瓦會議中心的展覽廳在尖峰時段 Wi-Fi 連線訊號相當薄弱，且大會議廳的與會者座位排缺乏足夠的充電插座。此外，隔壁餐飲廳傳來的雜音干擾，導致下午的專家座談部分內容難以聽清。若能改善這些場地硬體限制，2027年的高峰會將會無懈可擊。
""",
            difficulty: 2,
            wordCount: 206
        )
        
        let q196 = TOEICReadingQuestion(
            id: "p7_50",
            part: .part7,
            category: .crossTextConnection,
            passageGroupId: "p7_unit_16",
            questionNumber: 196,
            prompt: "How much did Mr. O'Connor pay for his individual delegate pass?",
            options: [
                "$450",
                "$550",
                "$750",
                "$1,200"
            ],
            correctAnswer: 1,
            promptTranslation: "奧康納先生為其個人代表通行證支付了多少費用？",
            optionsTranslation: [
                "450 美元",
                "550 美元",
                "750 美元",
                "1,200 美元"
            ],
            explanation: "【跨篇整合題】第一篇收費規定：10月15日或之前報名享早鳥價 $550，之後為標準價 $750。第三篇奧康納先生的回饋單上明確記載其 'Registration Date: October 10, 2026'，他在 10月10日報名，符合 10月15日前的早鳥資格，故支付了 $550。",
            optionExplanations: [
                "(A) 錯誤：文中無此金額。",
                "(B) 正確：他在 10月10日報名，享有 10月15日前之早鳥優惠價 $550。",
                "(C) 錯誤：$750 是 10月15日之後的標準價。",
                "(D) 錯誤：1,200 是預估參會人數。"
            ],
            difficulty: 2,
            tags: ["TriplePassage", "CrossText"]
        )
        
        let q197 = TOEICReadingQuestion(
            id: "p7_51",
            part: .part7,
            category: .crossTextConnection,
            passageGroupId: "p7_unit_16",
            questionNumber: 197,
            prompt: "What is the subject of the textbook written by Dr. Vance?",
            options: [
                "Navigational astronomy for container ships",
                "Decarbonization engineering and economics in freight transport",
                "Artificial intelligence algorithms in financial accounting",
                "History of Swiss lake trade routes"
            ],
            correctAnswer: 1,
            promptTranslation: "范斯博士所著之教科書的主題是什麼？",
            optionsTranslation: [
                "貨櫃輪船的天文航海學",
                "貨運交通中的去碳化工程與經濟學",
                "財務會計中的人工智慧演算法",
                "瑞士湖泊貿易路線之歷史"
            ],
            explanation: "【跨篇整合題】第二篇人物介紹載明范斯博士著作暢銷書名為《Zero-Emission Freight: The Economic and Engineering Roadmap》（零碳貨運：經濟與工程路線圖），第三篇奧康納亦提及在現場購買了該本獲獎教科書。",
            optionExplanations: [
                "(A) 錯誤：非天文航海學。",
                "(B) 正確：書名為 Zero-Emission Freight: The Economic and Engineering Roadmap，探討零排放貨運。",
                "(C) 錯誤：非財務會計AI。",
                "(D) 錯誤：非瑞士湖泊貿易史。"
            ],
            difficulty: 1,
            tags: ["TriplePassage", "CrossText"]
        )
        
        let q198 = TOEICReadingQuestion(
            id: "p7_52",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "p7_unit_16",
            questionNumber: 198,
            prompt: "What current position does Dr. Helena Vance hold?",
            options: [
                "Head of Logistics at TransEuro Transport",
                "Director of the Geneva Convention Centre",
                "Chief Sustainability Officer at NordEco Energy",
                "Lead Event Organizer for the International Logistics Federation"
            ],
            correctAnswer: 2,
            promptTranslation: "海倫娜·范斯博士目前擔任什麼職位？",
            optionsTranslation: [
                "泛歐運輸的物流主管",
                "日內瓦會議中心主任",
                "NordEco Energy 首席永續發展長",
                "國際物流聯合會首席活動籌辦人"
            ],
            explanation: "第二篇抬頭與第一段明確標明：'Chief Sustainability Officer, NordEco Energy & Senior Research Fellow, Zurich Institute of Technology'，故為 NordEco Energy 的首席永續長。",
            optionExplanations: [
                "(A) 錯誤：泛歐運輸主管是填寫回饋問卷的奧康納先生。",
                "(B) 錯誤：她非會議中心主任。",
                "(C) 正確：第二篇明確載明為 Chief Sustainability Officer at NordEco Energy。",
                "(D) 錯誤：她非高峰會主辦人。"
            ],
            difficulty: 1,
            tags: ["TriplePassage", "SpecificInfo"]
        )
        
        let q199 = TOEICReadingQuestion(
            id: "p7_53",
            part: .part7,
            category: .crossTextConnection,
            passageGroupId: "p7_unit_16",
            questionNumber: 199,
            prompt: "What technology from Dr. Vance's keynote is Mr. O'Connor considering for his fleet?",
            options: [
                "Underwater submarine cargo pods",
                "Wind-assisted propulsion sails and fuel switching",
                "Nuclear-powered freight trucks",
                "Self-driving electric delivery drones"
            ],
            correctAnswer: 1,
            promptTranslation: "奧康納先生正在考慮將范斯博士主題演講中的哪項技術應用於其船隊？",
            optionsTranslation: [
                "水下潛艇貨運艙",
                "風力輔助推進帆與燃料轉換技術",
                "核動力貨運卡車",
                "自動駕駛電動外送無人機"
            ],
            explanation: "【跨篇整合題】第二篇提到范斯博士演講提及 wind-assisted propulsion sails；第三篇奧康納在回饋中明確指出：'Her actionable framework regarding wind-assisted propulsion sails and fuel switching offered practical solutions that we are already assessing for our Mediterranean fleet.'",
            optionExplanations: [
                "(A) 錯誤：未提及水下貨運艙。",
                "(B) 正確：第三篇明確指明正在評估 wind-assisted propulsion sails 與 fuel switching。",
                "(C) 錯誤：未提及核動力卡車。",
                "(D) 錯誤：未提及無人機。"
            ],
            difficulty: 2,
            tags: ["TriplePassage", "CrossText"]
        )
        
        let q200 = TOEICReadingQuestion(
            id: "p7_54",
            part: .part7,
            category: .specificInformation,
            passageGroupId: "p7_unit_16",
            questionNumber: 200,
            prompt: "What complaint did Mr. O'Connor express regarding the conference facilities?",
            options: [
                "The gala dinner was cancelled without notice",
                "There was weak Wi-Fi in the exhibition hall and a lack of power outlets in the auditorium",
                "The hotel shuttle buses were consistently overcrowded",
                "The registration desk lost his delegate name badge"
            ],
            correctAnswer: 1,
            promptTranslation: "奧康納先生對會議場地設施表達了什麼不滿或批評？",
            optionsTranslation: [
                "交流晚宴未經通知便遭到取消",
                "展覽廳 Wi-Fi 訊號微弱且大會議廳座位缺乏充電插座",
                "飯店接駁巴士持續嚴重超載",
                "報到櫃檯遺失了他的代表證"
            ],
            explanation: "第三篇在 'Constructive Feedback for Organizers' 中明確指出：'the exhibition hall suffered from inadequate Wi-Fi connectivity during peak hours, and the main auditorium lacked sufficient electrical charging outlets along the attendee seating rows.'，故答案為 Wi-Fi 不佳與插座不足。",
            optionExplanations: [
                "(A) 錯誤：晚宴順利舉行且他有參加並建立人脈。",
                "(B) 正確：符合回饋中點出的 Wi-Fi 不足與插座缺乏問題。",
                "(C) 錯誤：未抱怨接駁車。",
                "(D) 錯誤：他的代表證 #D-408 正常發放。"
            ],
            difficulty: 1,
            tags: ["TriplePassage", "SpecificInfo"]
        )
        
        return TOEICReadingUnit(
            id: "p7_unit_16",
            part: .part7,
            passageSetType: .triple,
            passages: [p1, p2, p3],
            questions: [q196, q197, q198, q199, q200]
        )
    }
}
