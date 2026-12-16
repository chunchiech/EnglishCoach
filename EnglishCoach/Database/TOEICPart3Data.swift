import Foundation

public struct TOEICPart3Data {
    public static func loadGroups() -> [TOEICQuestionGroup] {
        var groups: [TOEICQuestionGroup] = []
        
        // ==========================================
        // Group 1: Product Launch Budget (2 questions)
        // ==========================================
        let g1_script = """
        Man: Hi Brenda, have you had a chance to look at the budget proposal for next month's product launch?
        Woman: Yes, I went through it this morning, Kevin. The venue rental cost is reasonable, but the marketing allocation seems much higher than what we approved in the planning meeting.
        Man: That's because the digital media agency recommended running short video ads across social networks to reach younger demographics.
        Woman: I see. In that case, let's schedule a conference call with their campaign director tomorrow at 10 AM to discuss their expected return on investment.
        """
        let g1_trans = """
        男：嗨 Brenda，妳有機會看過下個月產品發表會的預算提案了嗎？
        女：有的，Kevin，我今天早上看過了。場地租金很合理，但行銷預算分配看起來比我們在企劃會議上核准的高出許多。
        男：那是因為數位媒體代理商建議在社群平台上投放短影音廣告，以觸及年輕族群。
        女：我明白了。既然這樣，我們明天上午 10 點和他們的行銷總監安排一場電話會議，討論預期的投資報酬率吧。
        """
        let g1_q1 = TOEICQuestion(
            id: "p3_01_q1",
            part: .part3,
            questionGroupId: "p3_group_01",
            audioScript: g1_script,
            prompt: "What are the speakers mainly discussing?",
            options: [
                "(A) A venue renovation schedule",
                "(B) A product launch budget proposal",
                "(C) The hiring of new marketing interns",
                "(D) Feedback from a client satisfaction survey"
            ],
            correctAnswer: 1,
            promptTranslation: "說話者主要在討論什麼？",
            optionsTranslation: [
                "(A) 場地翻新時程",
                "(B) 產品發表會預算提案",
                "(C) 招募新行銷實習生",
                "(D) 客戶滿意度調查的回饋"
            ],
            scriptTranslation: g1_trans,
            keyClue: "【主旨題】對話開首即提問：'budget proposal for next month's product launch'。",
            optionExplanations: [
                "(A) 錯誤：僅提到 venue rental，非翻新工程。",
                "(B) 正確：主題圍繞產品發表預算展開討論。",
                "(C) 錯誤：未提及招募實習生。",
                "(D) 錯誤：未提及客戶滿意度調查。"
            ],
            difficulty: 1,
            tags: ["Budget", "Marketing", "Main Idea"]
        )
        let g1_q2 = TOEICQuestion(
            id: "p3_01_q2",
            part: .part3,
            questionGroupId: "p3_group_01",
            audioScript: g1_script,
            prompt: "Why did the marketing expenses increase?",
            options: [
                "(A) Premium print catalogs will be distributed.",
                "(B) Celebrity endorsements were secured.",
                "(C) Social media video campaigns were added.",
                "(D) The launch date was postponed to autumn."
            ],
            correctAnswer: 2,
            promptTranslation: "行銷費用增加的原因是什麼？",
            optionsTranslation: [
                "(A) 將發送精美印刷型錄。",
                "(B) 簽下了名人代言合約。",
                "(C) 新增了社群媒體短影音宣傳活動。",
                "(D) 發表日期被延後至秋季。"
            ],
            scriptTranslation: g1_trans,
            keyClue: "【細節原因題】男士提到：'agency recommended running short video ads across social networks'。",
            optionExplanations: [
                "(A) 錯誤：未提及紙本型錄。",
                "(B) 錯誤：未提及名人代言。",
                "(C) 正確：對應社群影音廣告 (video ads across social networks)。",
                "(D) 錯誤：活動未被延期。"
            ],
            difficulty: 2,
            tags: ["Marketing", "Detail", "Cost"]
        )
        groups.append(TOEICQuestionGroup(
            id: "p3_group_01",
            part: .part3,
            title: "對話組 1：產品發表預算討論",
            contextDescription: "Questions 1-2 refer to the following conversation.",
            script: g1_script,
            scriptTranslation: g1_trans,
            questions: [g1_q1, g1_q2]
        ))
        
        // ==========================================
        // Group 2: Office Relocation & IT Setup (3 questions)
        // ==========================================
        let g2_script = """
        Woman: David, have the IT technicians finished configuring the network connections in our new downtown office?
        Man: Almost, Linda. The workstations and printers on the fifth floor are fully operational, but the teleconference equipment in the executive boardroom still requires software calibration.
        Woman: That could be a problem because CEO Mr. Tanaka has an international video conference scheduled with our Tokyo branch this Thursday.
        Man: Don't worry. I'll personally contact the vendor's chief engineer this afternoon to expedite the setup.
        """
        let g2_trans = """
        女：David，資訊部技師完成我們市中心新辦公室的網路設定了嗎？
        男：差不多了，Linda。五樓的工作站與印表機已完全正常運作，但高階主管會議室的視訊會議設備仍需要軟體校準。
        女：那可能會有問題，因為田中執行長排定本週四要與東京分公司召開跨國視訊會議。
        男：別擔心，我今天下午會親自聯絡廠商的首席工程師來加速完成設定。
        """
        let g2_q1 = TOEICQuestion(
            id: "p3_02_q1",
            part: .part3,
            questionGroupId: "p3_group_02",
            audioScript: g2_script,
            prompt: "What is the conversation mainly about?",
            options: [
                "(A) Upgrading warehouse logistics software",
                "(B) Preparing IT equipment at a new office location",
                "(C) Designing an employee health insurance plan",
                "(D) Reviewing sales figures from the Tokyo office"
            ],
            correctAnswer: 1,
            promptTranslation: "這段對話主要在討論什麼？",
            optionsTranslation: [
                "(A) 升級倉庫物流軟體",
                "(B) 在新辦公室準備資訊設備",
                "(C) 設計員工健康保險方案",
                "(D) 檢視東京辦公室的銷售數據"
            ],
            scriptTranslation: g2_trans,
            keyClue: "【主旨題】女士問：'finished configuring the network connections in our new downtown office'。",
            optionExplanations: [
                "(A) 錯誤：非倉庫軟體。",
                "(B) 正確：主要確認新辦公室 IT 設備與網路連線就緒狀況。",
                "(C) 錯誤：未提及健保方案。",
                "(D) 錯誤：非檢視銷售數字。"
            ],
            difficulty: 1,
            tags: ["IT", "Relocation", "Office"]
        )
        let g2_q2 = TOEICQuestion(
            id: "p3_02_q2",
            part: .part3,
            questionGroupId: "p3_group_02",
            audioScript: g2_script,
            prompt: "What is scheduled to occur on Thursday?",
            options: [
                "(A) A building safety inspection",
                "(B) An executive teleconference with Tokyo",
                "(C) An all-hands employee town hall",
                "(D) A farewell reception for Mr. Tanaka"
            ],
            correctAnswer: 1,
            promptTranslation: "週四預計要舉行什麼活動？",
            optionsTranslation: [
                "(A) 建築安全檢查",
                "(B) 與東京召開的高階視訊會議",
                "(C) 全體員工大會",
                "(D) 田中先生的歡送酒會"
            ],
            scriptTranslation: g2_trans,
            keyClue: "【時間與細節題】女士說明：'Mr. Tanaka has an international video conference scheduled with our Tokyo branch this Thursday'。",
            optionExplanations: [
                "(A) 錯誤：非安檢。",
                "(B) 正確：執行長與東京分部的高階視訊會議。",
                "(C) 錯誤：非員工大會。",
                "(D) 錯誤：田中先生為現任 CEO，非離職歡送。"
            ],
            difficulty: 2,
            tags: ["Meeting", "Schedule", "Tokyo"]
        )
        let g2_q3 = TOEICQuestion(
            id: "p3_02_q3",
            part: .part3,
            questionGroupId: "p3_group_02",
            audioScript: g2_script,
            prompt: "What will the man do this afternoon?",
            options: [
                "(A) Buy additional office furniture",
                "(B) Fly to Tokyo for negotiations",
                "(C) Contact a vendor's chief engineer",
                "(D) Cancel the conference room reservation"
            ],
            correctAnswer: 2,
            promptTranslation: "男士今天下午打算做什麼？",
            optionsTranslation: [
                "(A) 採購額外辦公家具",
                "(B) 飛往東京進行談判",
                "(C) 聯絡設備廠商的首席工程師",
                "(D) 取消會議室預約"
            ],
            scriptTranslation: g2_trans,
            keyClue: "【後續行動題】男士末句承諾：'I'll personally contact the vendor's chief engineer this afternoon'。",
            optionExplanations: [
                "(A) 錯誤：未提及買家具。",
                "(B) 錯誤：男士未安排出差。",
                "(C) 正確：聯絡廠商工程師加速校準 (contact vendor's chief engineer)。",
                "(D) 錯誤：男士正全力確保設備就緒，絕非取消會議。"
            ],
            difficulty: 1,
            tags: ["Action", "Contact", "Vendor"]
        )
        groups.append(TOEICQuestionGroup(
            id: "p3_group_02",
            part: .part3,
            title: "對話組 2：新辦公室 IT 網路配置",
            contextDescription: "Questions 1-3 refer to the following conversation.",
            script: g2_script,
            scriptTranslation: g2_trans,
            questions: [g2_q1, g2_q2, g2_q3]
        ))
        
        // ==========================================
        // Group 3: Supply Chain Delay & Client Notification (3 questions)
        // ==========================================
        let g3_script = """
        Man: Good morning, Rachel. Have you heard from our freight forwarder regarding the overseas shipment of circuit boards?
        Woman: Yes, unfortunately the cargo vessel was held at customs due to updated import documentation requirements. It won't clear port until Friday.
        Man: That will push back our assembly timeline for Apex Electronics by at least four days. Have they been notified yet?
        Woman: Not yet. I'm preparing an official revised delivery schedule right now, and I will call their procurement director as soon as it's signed.
        """
        let g3_trans = """
        男：早安，Rachel。妳有收到貨運承攬商關於那批海外電路板船運的消息了嗎？
        女：有的，很不幸地，貨船因為進口文件新法規在海關被扣留檢查。週五前無法清關。
        男：這會讓我們為 Apex 電子組裝的時程至少延誤四天。他們接獲通知了嗎？
        女：還沒。我現在正在擬定正式的修訂交貨時程表，一經簽署我會立刻致電他們的採購總監。
        """
        let g3_q1 = TOEICQuestion(
            id: "p3_03_q1",
            part: .part3,
            questionGroupId: "p3_group_03",
            audioScript: g3_script,
            prompt: "What problem are the speakers discussing?",
            options: [
                "(A) A software license expiration",
                "(B) A shipment delay at customs",
                "(C) A budget deficit in the factory",
                "(D) A damaged warehouse facility"
            ],
            correctAnswer: 1,
            promptTranslation: "說話者正在討論什麼問題？",
            optionsTranslation: [
                "(A) 軟體授權到期",
                "(B) 貨物在海關延誤",
                "(C) 工廠預算赤字",
                "(D) 倉庫設施受損"
            ],
            scriptTranslation: g3_trans,
            keyClue: "【問題識別題】女士說明：'cargo vessel was held at customs due to updated import documentation'。",
            optionExplanations: [
                "(A) 錯誤：非軟體問題。",
                "(B) 正確：海運貨物因海關文件延遲 (shipment delay at customs)。",
                "(C) 錯誤：未提及預算赤字。",
                "(D) 錯誤：無設施毀損。"
            ],
            difficulty: 1,
            tags: ["Supply Chain", "Customs", "Problem"]
        )
        let g3_q2 = TOEICQuestion(
            id: "p3_03_q2",
            part: .part3,
            questionGroupId: "p3_group_03",
            audioScript: g3_script,
            prompt: "Who is Apex Electronics?",
            options: [
                "(A) A customs inspection agency",
                "(B) A client awaiting assembled products",
                "(C) A legal consulting firm",
                "(D) A container shipping provider"
            ],
            correctAnswer: 1,
            promptTranslation: "Apex Electronics 是什麼角色？",
            optionsTranslation: [
                "(A) 海關檢驗機構",
                "(B) 等待組裝產品的客戶",
                "(C) 法律諮詢事務所",
                "(D) 貨櫃航運供應商"
            ],
            scriptTranslation: g3_trans,
            keyClue: "【角色推論題】男士提到：'our assembly timeline for Apex Electronics by at least four days'，女士後續致電其採購總監，可推知為客戶。",
            optionExplanations: [
                "(A) 錯誤：非官方海關機構。",
                "(B) 正確：等待交貨的企業客戶 (client awaiting assembled products)。",
                "(C) 錯誤：非法律事務所。",
                "(D) 錯誤：非航運商。"
            ],
            difficulty: 2,
            tags: ["Client", "Electronics", "Inference"]
        )
        let g3_q3 = TOEICQuestion(
            id: "p3_03_q3",
            part: .part3,
            questionGroupId: "p3_group_03",
            audioScript: g3_script,
            prompt: "What will the woman do next?",
            options: [
                "(A) Fly overseas to inspect the vessel",
                "(B) Call the client after revising the schedule",
                "(C) Hire a new freight forwarder",
                "(D) Cancel the order for circuit boards"
            ],
            correctAnswer: 1,
            promptTranslation: "女士接下來要做什麼？",
            optionsTranslation: [
                "(A) 飛往海外檢查貨船",
                "(B) 修改時程表後致電客戶",
                "(C) 雇用新的貨運承攬商",
                "(D) 取消電路板訂單"
            ],
            scriptTranslation: g3_trans,
            keyClue: "【後續行動題】女士說明：'preparing an official revised delivery schedule... call their procurement director'。",
            optionExplanations: [
                "(A) 錯誤：無海外出差計畫。",
                "(B) 正確：擬定新交期表並通知客戶採購主管。",
                "(C) 錯誤：未更換貨運代理。",
                "(D) 錯誤：貨已在清關中，並未取消訂單。"
            ],
            difficulty: 1,
            tags: ["Action", "Schedule", "Communication"]
        )
        groups.append(TOEICQuestionGroup(
            id: "p3_group_03",
            part: .part3,
            title: "對話組 3：零組件海關延誤與客戶通知",
            contextDescription: "Questions 1-3 refer to the following conversation.",
            script: g3_script,
            scriptTranslation: g3_trans,
            questions: [g3_q1, g3_q2, g3_q3]
        ))
        
        // ==========================================
        // Group 4: Hotel Conference Booking & Catering (3 questions)
        // ==========================================
        let g4_script = """
        Woman: Hello, this is Karen from Meridian Biotech. I'm inquiring about booking your Grand Ballroom for our regional sales symposium on November 15th.
        Man: Certainly, Ms. Karen. That date is currently open. The ballroom accommodates up to two hundred fifty guests in banquet seating. Will you be needing our in-house catering service?
        Woman: Yes, we would like a buffet luncheon with vegetarian and gluten-free dietary options. Could you email me your banquet package options and audio-visual rates?
        Man: I'd be glad to. I'll send our event brochure and quote to your email address within the hour.
        """
        let g4_trans = """
        女：你好，我是 Meridian 生技的 Karen。我想詢問 11 月 15 日預訂貴飯店大宴會廳舉辦區域銷售研討會的事宜。
        男：當然可以，Karen 女士。該日期目前仍有空檔。大宴會廳以宴席座位配置可容納多達 250 位賓客。您會需要我們的館內餐飲外燴服務嗎？
        女：需要的，我們希望提供包含素食與無麩質飲食選項的自助午餐。你能把宴席方案與影音設備費用價目表寄電子郵件給我嗎？
        男：我很樂意。我會在一個小時內將活動手冊與報價單寄到您的電子信箱。
        """
        let g4_q1 = TOEICQuestion(
            id: "p3_04_q1",
            part: .part3,
            questionGroupId: "p3_group_04",
            audioScript: g4_script,
            prompt: "Why is the woman calling?",
            options: [
                "(A) To apply for a hotel management position",
                "(B) To reserve a venue for an upcoming corporate event",
                "(C) To complain about substandard catering food",
                "(D) To cancel an existing room reservation"
            ],
            correctAnswer: 1,
            promptTranslation: "女士為何致電？",
            optionsTranslation: [
                "(A) 應徵飯店管理職缺",
                "(B) 為即將到來的企業活動預訂場地",
                "(C) 抱怨不合標準的外燴食物",
                "(D) 取消現有的客房訂房"
            ],
            scriptTranslation: g4_trans,
            keyClue: "【致電目的題】女士首句：'inquiring about booking your Grand Ballroom for our regional sales symposium'。",
            optionExplanations: [
                "(A) 錯誤：非求職。",
                "(B) 正確：為公司研討會預訂飯店宴會廳 (reserve a venue for corporate event)。",
                "(C) 錯誤：非客訴投訴。",
                "(D) 錯誤：非取消訂房。"
            ],
            difficulty: 1,
            tags: ["Hotel", "Booking", "Purpose"]
        )
        let g4_q2 = TOEICQuestion(
            id: "p3_04_q2",
            part: .part3,
            questionGroupId: "p3_group_04",
            audioScript: g4_script,
            prompt: "What dietary requirement does the woman mention?",
            options: [
                "(A) Low-sodium only",
                "(B) Vegetarian and gluten-free",
                "(C) Traditional barbecue seafood",
                "(D) Organic dairy products"
            ],
            correctAnswer: 1,
            promptTranslation: "女士提到了哪些飲食特殊需求？",
            optionsTranslation: [
                "(A) 僅限低鈉",
                "(B) 素食與無麩質",
                "(C) 傳統海鮮燒烤",
                "(D) 有機乳製品"
            ],
            scriptTranslation: g4_trans,
            keyClue: "【細節定位題】女士明確提及：'vegetarian and gluten-free dietary options'。",
            optionExplanations: [
                "(A) 錯誤：未提及低鈉。",
                "(B) 正確：精準指出素食與無麩質 (vegetarian and gluten-free)。",
                "(C) 錯誤：未提及海鮮燒烤。",
                "(D) 錯誤：未提及乳製品。"
            ],
            difficulty: 1,
            tags: ["Catering", "Dietary", "Detail"]
        )
        let g4_q3 = TOEICQuestion(
            id: "p3_04_q3",
            part: .part3,
            questionGroupId: "p3_group_04",
            audioScript: g4_script,
            prompt: "What will the man send within an hour?",
            options: [
                "(A) An event brochure and pricing quote",
                "(B) A contract ready for legal signing",
                "(C) Sample tasting dishes for approval",
                "(D) Photographs of previous weddings"
            ],
            correctAnswer: 0,
            promptTranslation: "男士會在一小時內寄出什麼？",
            optionsTranslation: [
                "(A) 活動簡介手冊與報價單",
                "(B) 可供法律簽署的合約書",
                "(C) 供確認品嚐的樣品菜餚",
                "(D) 過去婚禮活動的照片"
            ],
            scriptTranslation: g4_trans,
            keyClue: "【後續行動題】男士末句承諾：'send our event brochure and quote to your email address within the hour'。",
            optionExplanations: [
                "(A) 正確：寄送活動簡介手冊與價目報價 (brochure and quote)。",
                "(B) 錯誤：詢價階段尚未出具正式合約。",
                "(C) 錯誤：非試吃樣品菜。",
                "(D) 錯誤：非婚宴照片。"
            ],
            difficulty: 1,
            tags: ["Quote", "Brochure", "Action"]
        )
        groups.append(TOEICQuestionGroup(
            id: "p3_group_04",
            part: .part3,
            title: "對話組 4：飯店宴會廳預訂與餐飲需求",
            contextDescription: "Questions 1-3 refer to the following conversation.",
            script: g4_script,
            scriptTranslation: g4_trans,
            questions: [g4_q1, g4_q2, g4_q3]
        ))
        
        // ==========================================
        // Group 5: Software Upgrade & Training (3 questions)
        // ==========================================
        let g5_script = """
        Man: Emily, have you explored the new accounting software our firm deployed over the weekend?
        Woman: I logged in earlier, Mark, but the invoice processing module looks completely different from the legacy platform. I couldn't locate where to import supplier CSV sheets.
        Man: You're not alone. The IT department scheduled a mandatory one-hour interactive webinar this Wednesday at 2 PM to walk staff through the updated workflows.
        Woman: That's reassuring. I'll make sure to block off my calendar so I don't schedule client meetings during that session.
        """
        let g5_trans = """
        男：Emily，妳試用過我們公司週末部署的新會計軟體了嗎？
        女：Mark，我剛剛登入了，但發票請款模組看起來和以前的舊系統完全不同。我找不到在哪裡匯入廠商 CSV 試算表。
        男：不只妳這樣。資訊部排定本週三下午 2 點舉辦一小時的強制性線上互動研討會，帶領員工熟悉更新後的作業流程。
        女：那我就放心了。我會把行事曆時間空下來，避免在那個時段安排客戶會議。
        """
        let g5_q1 = TOEICQuestion(
            id: "p3_05_q1",
            part: .part3,
            questionGroupId: "p3_group_05",
            audioScript: g5_script,
            prompt: "What difficulty is the woman experiencing?",
            options: [
                "(A) Her password has expired permanently.",
                "(B) She cannot navigate a new accounting software module.",
                "(C) Her computer monitor has failed to power on.",
                "(D) A client refused to accept a digital invoice."
            ],
            correctAnswer: 1,
            promptTranslation: "女士遇到了什麼困難？",
            optionsTranslation: [
                "(A) 她的密碼已永久過期。",
                "(B) 她不熟悉新會計軟體模組的操作介面。",
                "(C) 她的電腦螢幕無法開啟電源。",
                "(D) 客戶拒絕接收電子發票。"
            ],
            scriptTranslation: g5_trans,
            keyClue: "【問題識別題】女士提到：'invoice processing module looks completely different... couldn't locate where to import'。",
            optionExplanations: [
                "(A) 錯誤：她已成功登入，非密碼過期。",
                "(B) 正確：不熟悉新會計系統介面操作 (cannot navigate new software module)。",
                "(C) 錯誤：非硬體螢幕故障。",
                "(D) 錯誤：未提及客戶拒收發票。"
            ],
            difficulty: 2,
            tags: ["Software", "Accounting", "Problem"]
        )
        let g5_q2 = TOEICQuestion(
            id: "p3_05_q2",
            part: .part3,
            questionGroupId: "p3_group_05",
            audioScript: g5_script,
            prompt: "When will the training webinar take place?",
            options: [
                "(A) Monday morning at 9 AM",
                "(B) Wednesday afternoon at 2 PM",
                "(C) Friday evening at 5 PM",
                "(D) Next month during annual review"
            ],
            correctAnswer: 1,
            promptTranslation: "培訓線上研討會何時舉行？",
            optionsTranslation: [
                "(A) 週一上午 9 點",
                "(B) 週三下午 2 點",
                "(C) 週五傍晚 5 點",
                "(D) 下個月年度考核期間"
            ],
            scriptTranslation: g5_trans,
            keyClue: "【時間定位題】男士清楚指出：'this Wednesday at 2 PM'。",
            optionExplanations: [
                "(A) 錯誤：非週一上午。",
                "(B) 正確：週三下午兩點整 (Wednesday at 2 PM)。",
                "(C) 錯誤：非週五傍晚。",
                "(D) 錯誤：非下個月。"
            ],
            difficulty: 1,
            tags: ["Training", "Schedule", "Detail"]
        )
        let g5_q3 = TOEICQuestion(
            id: "p3_05_q3",
            part: .part3,
            questionGroupId: "p3_group_05",
            audioScript: g5_script,
            prompt: "What does the woman plan to do?",
            options: [
                "(A) Ask for a transfer to another division",
                "(B) Block off her schedule to attend the session",
                "(C) Purchase third-party accounting textbooks",
                "(D) Submit an IT complaint ticket"
            ],
            correctAnswer: 1,
            promptTranslation: "女士打算做什麼？",
            optionsTranslation: [
                "(A) 申請轉調到其他部門",
                "(B) 將行事曆時段保留以參加課程",
                "(C) 購買外部會計教科書",
                "(D) 提交資訊部門客訴單"
            ],
            scriptTranslation: g5_trans,
            keyClue: "【後續行動題】女士末句：'block off my calendar so I don't schedule client meetings during that session'。",
            optionExplanations: [
                "(A) 錯誤：無轉調意願。",
                "(B) 正確：將時間空出以參加線上培訓 (block off schedule to attend)。",
                "(C) 錯誤：未提及買書自學。",
                "(D) 錯誤：非投訴 IT。"
            ],
            difficulty: 1,
            tags: ["Action", "Calendar", "Webinar"]
        )
        groups.append(TOEICQuestionGroup(
            id: "p3_group_05",
            part: .part3,
            title: "對話組 5：會計軟體升級與線上培訓",
            contextDescription: "Questions 1-3 refer to the following conversation.",
            script: g5_script,
            scriptTranslation: g5_trans,
            questions: [g5_q1, g5_q2, g5_q3]
        ))
        
        // ==========================================
        // Group 6: Client Product Feedback & Quality (3 questions)
        // ==========================================
        let g6_script = """
        Woman: Jason, the quality assurance team tested the latest batch of wireless noise-canceling headphones, and about six percent showed intermittent Bluetooth connectivity issues.
        Man: That defect rate exceeds our allowable quality threshold of two percent. Did the engineers pinpoint the root cause?
        Woman: They discovered that the internal antenna solder joints were vibrating loose during the ultrasonic casing bonding process.
        Man: Let's immediately pause the packaging line and notify the factory floor manager to recalibrate the bonding frequency.
        """
        let g6_trans = """
        女：Jason，品保團隊檢驗了最新一批無線降噪耳機，發現大約有 6% 出現間歇性藍牙連線問題。
        男：這個不良率超過了我們 2% 的容許品質門檻。工程師查出根本原因了嗎？
        女：他們發現內部天線焊點在超音波外殼黏合工序中因震動而鬆動。
        男：我們立刻暫停包裝產線，並通知廠長重新校準超音波黏合頻率。
        """
        let g6_q1 = TOEICQuestion(
            id: "p3_06_q1",
            part: .part3,
            questionGroupId: "p3_group_06",
            audioScript: g6_script,
            prompt: "What product is being discussed?",
            options: [
                "(A) Wireless headphones",
                "(B) Digital camera lenses",
                "(C) Microwave ovens",
                "(D) Electric toothbrushes"
            ],
            correctAnswer: 0,
            promptTranslation: "正在討論什麼產品？",
            optionsTranslation: [
                "(A) 無線耳機",
                "(B) 數位相機鏡頭",
                "(C) 微波爐",
                "(D) 電動牙刷"
            ],
            scriptTranslation: g6_trans,
            keyClue: "【產品定位題】女士明確提及：'wireless noise-canceling headphones'。",
            optionExplanations: [
                "(A) 正確：無線降噪耳機 (wireless headphones)。",
                "(B) 錯誤：非相機鏡頭。",
                "(C) 錯誤：非廚房家電。",
                "(D) 錯誤：非牙刷。"
            ],
            difficulty: 1,
            tags: ["Manufacturing", "Hardware", "Product"]
        )
        let g6_q2 = TOEICQuestion(
            id: "p3_06_q2",
            part: .part3,
            questionGroupId: "p3_group_06",
            audioScript: g6_script,
            prompt: "What caused the connectivity defect?",
            options: [
                "(A) A battery firmware programming bug",
                "(B) Loose antenna joints from ultrasonic bonding",
                "(C) Water damage during shipping",
                "(D) Missing user instruction manuals"
            ],
            correctAnswer: 1,
            promptTranslation: "是什麼原因導致連線瑕疵？",
            optionsTranslation: [
                "(A) 電池韌體程式設計錯誤",
                "(B) 超音波黏合工序造成天線焊點鬆脫",
                "(C) 運輸過程中的進水受損",
                "(D) 缺少使用者說明書"
            ],
            scriptTranslation: g6_trans,
            keyClue: "【原因細節題】女士說明：'internal antenna solder joints were vibrating loose during the ultrasonic casing bonding'。",
            optionExplanations: [
                "(A) 錯誤：非韌體問題。",
                "(B) 正確：外殼超音波黏合震動導致天線焊點鬆脫。",
                "(C) 錯誤：非受潮損壞。",
                "(D) 錯誤：非說明書缺失。"
            ],
            difficulty: 2,
            tags: ["Quality", "Engineering", "Defect"]
        )
        let g6_q3 = TOEICQuestion(
            id: "p3_06_q3",
            part: .part3,
            questionGroupId: "p3_group_06",
            audioScript: g6_script,
            prompt: "What immediate action does the man propose?",
            options: [
                "(A) Pausing the packaging line",
                "(B) Laying off temporary factory workers",
                "(C) Filing an insurance damage claim",
                "(D) Discounting the defective inventory"
            ],
            correctAnswer: 0,
            promptTranslation: "男士提議立即採取什麼行動？",
            optionsTranslation: [
                "(A) 暫停包裝產線運作",
                "(B) 解雇工廠臨時員工",
                "(C) 申請保險理賠",
                "(D) 折價促銷瑕疵庫存"
            ],
            scriptTranslation: g6_trans,
            keyClue: "【即時行動題】男士末句指出：'immediately pause the packaging line'。",
            optionExplanations: [
                "(A) 正確：立即暫停包裝產線 (pause the packaging line)。",
                "(B) 錯誤：無裁員規劃。",
                "(C) 錯誤：未提及申請保險。",
                "(D) 錯誤：不可折價外流品質不合格品。"
            ],
            difficulty: 1,
            tags: ["Production", "Action", "Quality Assurance"]
        )
        groups.append(TOEICQuestionGroup(
            id: "p3_group_06",
            part: .part3,
            title: "對話組 6：電子產品品質檢驗與不良率排查",
            contextDescription: "Questions 1-3 refer to the following conversation.",
            script: g6_script,
            scriptTranslation: g6_trans,
            questions: [g6_q1, g6_q2, g6_q3]
        ))
        
        // ==========================================
        // Group 7: Job Interview Scheduling (3 questions)
        // ==========================================
        let g7_script = """
        Man: Lisa, how is the screening process going for the senior financial analyst position?
        Woman: We received over sixty applications, and the hiring committee shortlisted four outstanding candidates. I'm hoping to conduct initial interviews next Tuesday.
        Man: Keep in mind that Vice President Sterling is traveling on Tuesday. Could we hold the interview sessions on Wednesday instead?
        Woman: Certainly. I'll reach out to the candidates today to confirm their availability for Wednesday morning.
        """
        let g7_trans = """
        男：Lisa，資深財務分析師職缺的履歷篩選進度如何？
        女：我們收到了 60 多份申請，甄選委員會初選出 4 位優秀人選。我希望能安排在下週二進行初試面試。
        男：請留意 Sterling 副總裁週二出差。我們能把面試改在週三舉行嗎？
        女：當然可以。我今天會聯絡求職者，確認他們週三上午是否方便出席。
        """
        let g7_q1 = TOEICQuestion(
            id: "p3_07_q1",
            part: .part3,
            questionGroupId: "p3_group_07",
            audioScript: g7_script,
            prompt: "What job opening are the speakers discussing?",
            options: [
                "(A) Graphic designer",
                "(B) Senior financial analyst",
                "(C) Warehouse safety inspector",
                "(D) Executive chef"
            ],
            correctAnswer: 1,
            promptTranslation: "說話者正在討論哪一個職缺？",
            optionsTranslation: [
                "(A) 平面設計師",
                "(B) 資深財務分析師",
                "(C) 倉庫安全檢驗員",
                "(D) 行政主廚"
            ],
            scriptTranslation: g7_trans,
            keyClue: "【職缺定位題】男士首句提問：'senior financial analyst position'。",
            optionExplanations: [
                "(A) 錯誤：非設計師。",
                "(B) 正確：資深財務分析師 (senior financial analyst)。",
                "(C) 錯誤：非倉管安檢員。",
                "(D) 錯誤：非廚師。"
            ],
            difficulty: 1,
            tags: ["HR", "Recruitment", "Job"]
        )
        let g7_q2 = TOEICQuestion(
            id: "p3_07_q2",
            part: .part3,
            questionGroupId: "p3_group_07",
            audioScript: g7_script,
            prompt: "Why can't interviews be conducted on Tuesday?",
            options: [
                "(A) The office building will undergo pest control.",
                "(B) An executive is traveling on business.",
                "(C) The candidates requested a delay.",
                "(D) The conference rooms are fully booked."
            ],
            correctAnswer: 1,
            promptTranslation: "為何週二無法進行面試？",
            optionsTranslation: [
                "(A) 辦公大樓將進行消毒除蟲。",
                "(B) 一位高階主管正在出差。",
                "(C) 應徵者要求延期。",
                "(D) 會議室已被預訂一空。"
            ],
            scriptTranslation: g7_trans,
            keyClue: "【原因細節題】男士說明：'Vice President Sterling is traveling on Tuesday'。",
            optionExplanations: [
                "(A) 錯誤：非除蟲消毒。",
                "(B) 正確：副總裁因公出差 (executive is traveling on business)。",
                "(C) 錯誤：非應徵者要求改期。",
                "(D) 錯誤：非會議室預約額滿。"
            ],
            difficulty: 2,
            tags: ["Scheduling", "Conflict", "Travel"]
        )
        let g7_q3 = TOEICQuestion(
            id: "p3_07_q3",
            part: .part3,
            questionGroupId: "p3_group_07",
            audioScript: g7_script,
            prompt: "What will the woman do today?",
            options: [
                "(A) Draft a new employment contract",
                "(B) Post the job advertisement online",
                "(C) Contact candidates to confirm Wednesday availability",
                "(D) Reject all sixty applicants"
            ],
            correctAnswer: 2,
            promptTranslation: "女士今天將做什麼事？",
            optionsTranslation: [
                "(A) 起草新的聘僱合約",
                "(B) 在網路上刊登招聘廣告",
                "(C) 聯絡應試者確認週三是否方便面試",
                "(D) 拒絕全部六十位應徵者"
            ],
            scriptTranslation: g7_trans,
            keyClue: "【後續行動題】女士末句承諾：'reach out to the candidates today to confirm their availability for Wednesday'。",
            optionExplanations: [
                "(A) 錯誤：面試尚未開始，非擬合約。",
                "(B) 錯誤：職缺早已刊登且已初選。",
                "(C) 正確：聯繫人選確認週三面試時間 (confirm Wednesday availability)。",
                "(D) 錯誤：荒謬干擾項。"
            ],
            difficulty: 1,
            tags: ["Action", "Interview", "Candidates"]
        )
        groups.append(TOEICQuestionGroup(
            id: "p3_group_07",
            part: .part3,
            title: "對話組 7：財務分析師面試時程協調",
            contextDescription: "Questions 1-3 refer to the following conversation.",
            script: g7_script,
            scriptTranslation: g7_trans,
            questions: [g7_q1, g7_q2, g7_q3]
        ))
        
        // ==========================================
        // Group 8: Flight Rescheduling & Airport Shuttle (3 questions)
        // ==========================================
        let g8_script = """
        Woman: Excuse me, front desk? My connecting flight from Dallas was rescheduled from 3 PM to 7 PM. Would it be possible to arrange a late checkout until 4 PM?
        Man: Certainly, ma'am. Since you are an executive loyalty member, we can extend your checkout to 4 PM free of charge.
        Woman: That's a great relief. Also, does your complimentary airport shuttle depart directly from the lobby?
        Man: Yes, our shuttle van departs every half hour on the hour and half-hour. I recommend boarding the 4:30 PM shuttle to ensure ample time for terminal security.
        """
        let g8_trans = """
        女：不好意思，櫃檯嗎？我從達拉斯轉機的接續航班從下午 3 點改到了下午 7 點。請問有可能安排延後退房到下午 4 點嗎？
        男：當然可以，女士。因為您是高階貴賓會員，我們可以免費為您延長退房時間至下午 4 點。
        女：這真讓我鬆了一口氣。另外，請問貴飯店的免費機場接駁車是直接從大廳發車嗎？
        男：是的，我們的接駁廂型車每半小時（整點與半點）發車一次。我建議您搭乘下午 4 點 30 分的班次，以確保有充裕時間通過航廈安檢。
        """
        let g8_q1 = TOEICQuestion(
            id: "p3_08_q1",
            part: .part3,
            questionGroupId: "p3_group_08",
            audioScript: g8_script,
            prompt: "Why does the woman need a late checkout?",
            options: [
                "(A) She overslept due to jet lag.",
                "(B) Her connecting flight was delayed.",
                "(C) Her business meeting was postponed.",
                "(D) She wants to use the hotel swimming pool."
            ],
            correctAnswer: 1,
            promptTranslation: "女士為何需要延後退房？",
            optionsTranslation: [
                "(A) 她因時差而睡過頭。",
                "(B) 她的轉機接續航班延遲改期了。",
                "(C) 她的商務會議被延期了。",
                "(D) 她想使用飯店游泳池。"
            ],
            scriptTranslation: g8_trans,
            keyClue: "【原因細節題】女士開頭說明：'connecting flight from Dallas was rescheduled from 3 PM to 7 PM'。",
            optionExplanations: [
                "(A) 錯誤：非睡過頭。",
                "(B) 正確：轉機航班被延誤改期 (connecting flight delayed)。",
                "(C) 錯誤：未提及會議。",
                "(D) 錯誤：非使用設施。"
            ],
            difficulty: 1,
            tags: ["Hotel", "Checkout", "Flight Delay"]
        )
        let g8_q2 = TOEICQuestion(
            id: "p3_08_q2",
            part: .part3,
            questionGroupId: "p3_group_08",
            audioScript: g8_script,
            prompt: "Why won't the woman be charged for the late checkout?",
            options: [
                "(A) The hotel system made a billing error.",
                "(B) She is an executive loyalty club member.",
                "(C) Her employer has an exclusive corporate discount.",
                "(D) The hotel manager is her personal acquaintance."
            ],
            correctAnswer: 1,
            promptTranslation: "女士為何不會被收取延後退房費用？",
            optionsTranslation: [
                "(A) 飯店系統出現帳務錯誤。",
                "(B) 她是高階貴賓會員。",
                "(C) 她的雇主享有專屬企業折扣。",
                "(D) 飯店經理是她的私人熟人。"
            ],
            scriptTranslation: g8_trans,
            keyClue: "【細節推論文】男士說明：'Since you are an executive loyalty member, we can extend your checkout... free of charge'。",
            optionExplanations: [
                "(A) 錯誤：非系統錯誤。",
                "(B) 正確：她是高階貴賓常客會員 (executive loyalty member)。",
                "(C) 錯誤：未提及企業特約。",
                "(D) 錯誤：非私人交情。"
            ],
            difficulty: 2,
            tags: ["Loyalty", "Membership", "Benefit"]
        )
        let g8_q3 = TOEICQuestion(
            id: "p3_08_q3",
            part: .part3,
            questionGroupId: "p3_group_08",
            audioScript: g8_script,
            prompt: "What shuttle departure does the man suggest?",
            options: [
                "(A) 3:00 PM",
                "(B) 4:00 PM",
                "(C) 4:30 PM",
                "(D) 6:00 PM"
            ],
            correctAnswer: 2,
            promptTranslation: "男士建議搭乘幾點的接駁車班次？",
            optionsTranslation: [
                "(A) 下午 3:00",
                "(B) 下午 4:00",
                "(C) 下午 4:30",
                "(D) 傍晚 6:00"
            ],
            scriptTranslation: g8_trans,
            keyClue: "【具體數字建議題】男士末句建議：'recommend boarding the 4:30 PM shuttle'。",
            optionExplanations: [
                "(A) 錯誤：時間過早。",
                "(B) 錯誤：4:00 為退房時點。",
                "(C) 正確：建議搭乘 4:30 PM 的接駁車班次。",
                "(D) 錯誤：6:00 太接近 7:00 起飛時間。"
            ],
            difficulty: 1,
            tags: ["Shuttle", "Transit", "Time"]
        )
        groups.append(TOEICQuestionGroup(
            id: "p3_group_08",
            part: .part3,
            title: "對話組 8：航班改期、延後退房與接駁車服務",
            contextDescription: "Questions 1-3 refer to the following conversation.",
            script: g8_script,
            scriptTranslation: g8_trans,
            questions: [g8_q1, g8_q2, g8_q3]
        ))
        
        // ==========================================
        // Group 9: Marketing Brochure Graphic Design (3 questions)
        // ==========================================
        let g9_script = """
        Man: Chloe, how are the proofs coming along for our autumn product catalog?
        Woman: The layout is almost finalized, Andrew. However, the printing company informed us that the cover photo resolution is below their required 300 DPI threshold. It will look pixelated if printed as is.
        Man: That's unacceptable for our premium merchandise line. Do we have the raw uncompressed photo files from the studio photographer?
        Woman: Yes, they are stored on our shared drive. I'll re-export the high-resolution TIFF file and upload it to the printer's FTP server before 5 PM today.
        """
        let g9_trans = """
        男：Chloe，我們秋季產品型錄的打樣進度如何了？
        女：Andrew，版面編排差不多定案了。但是印刷廠通知我們，封面照片的解析度低於他們要求的 300 DPI 門檻。如果直接照樣印刷會顯得模糊且有鋸齒狀。
        男：這對我們的高階旗艦產品線來說是無法接受的。我們有攝影棚攝影師拍的原始未壓縮圖檔嗎？
        女：有的，檔案存在我們的共享硬碟上。我今天下午 5 點前會重新匯出高解析度的 TIFF 檔案並上傳到印刷廠的 FTP 伺服器。
        """
        let g9_q1 = TOEICQuestion(
            id: "p3_09_q1",
            part: .part3,
            questionGroupId: "p3_group_09",
            audioScript: g9_script,
            prompt: "What project are the speakers working on?",
            options: [
                "(A) A television commercial script",
                "(B) An autumn product catalog",
                "(C) An office safety manual",
                "(D) An architectural blueprint"
            ],
            correctAnswer: 1,
            promptTranslation: "說話者正在進行什麼專案？",
            optionsTranslation: [
                "(A) 電視廣告腳本",
                "(B) 秋季產品型錄",
                "(C) 辦公室安全手冊",
                "(D) 建築藍圖"
            ],
            scriptTranslation: g9_trans,
            keyClue: "【專案主題題】男士首句提問：'proofs coming along for our autumn product catalog'。",
            optionExplanations: [
                "(A) 錯誤：非電視廣告。",
                "(B) 正確：秋季產品目錄 (autumn product catalog)。",
                "(C) 錯誤：非安全守則。",
                "(D) 錯誤：非建築藍圖。"
            ],
            difficulty: 1,
            tags: ["Publishing", "Catalog", "Marketing"]
        )
        let g9_q2 = TOEICQuestion(
            id: "p3_09_q2",
            part: .part3,
            questionGroupId: "p3_group_09",
            audioScript: g9_script,
            prompt: "What issue did the printing company report?",
            options: [
                "(A) The paper stock is currently out of supply.",
                "(B) The cover image resolution is insufficient.",
                "(C) The invoice payment was declined by the bank.",
                "(D) The delivery address was incorrectly labeled."
            ],
            correctAnswer: 1,
            promptTranslation: "印刷廠反映了什麼問題？",
            optionsTranslation: [
                "(A) 紙張目前缺貨。",
                "(B) 封面圖片解析度不足。",
                "(C) 發票款項被銀行拒絕支付。",
                "(D) 配送地址標籤填寫錯誤。"
            ],
            scriptTranslation: g9_trans,
            keyClue: "【問題細節題】女士說明：'cover photo resolution is below their required 300 DPI threshold'。",
            optionExplanations: [
                "(A) 錯誤：未提及缺紙。",
                "(B) 正確：封面解析度未達印刷標準 (cover image resolution insufficient)。",
                "(C) 錯誤：非款項問題。",
                "(D) 錯誤：非地址問題。"
            ],
            difficulty: 2,
            tags: ["Printing", "Resolution", "Problem"]
        )
        let g9_q3 = TOEICQuestion(
            id: "p3_09_q3",
            part: .part3,
            questionGroupId: "p3_group_09",
            audioScript: g9_script,
            prompt: "What will the woman do before 5 PM?",
            options: [
                "(A) Reshoot the entire product collection",
                "(B) Cancel the contract with the printing company",
                "(C) Upload a high-resolution file to the printer's server",
                "(D) Issue refunds to early catalog subscribers"
            ],
            correctAnswer: 2,
            promptTranslation: "女士在下午 5 點前要做什麼？",
            optionsTranslation: [
                "(A) 重新拍攝整組產品系列",
                "(B) 取消與印刷廠的合約",
                "(C) 將高解析度圖檔上傳至印刷廠伺服器",
                "(D) 發放退款給早鳥型錄訂閱者"
            ],
            scriptTranslation: g9_trans,
            keyClue: "【後續行動題】女士末句：'re-export the high-resolution TIFF file and upload it to the printer's FTP server before 5 PM'。",
            optionExplanations: [
                "(A) 錯誤：已有原始照片，無須重拍。",
                "(B) 錯誤：並未解約。",
                "(C) 正確：重新匯出高解析檔案並上傳至廠商伺服器 (upload high-resolution file)。",
                "(D) 錯誤：無退款事宜。"
            ],
            difficulty: 1,
            tags: ["Action", "Upload", "FTP"]
        )
        groups.append(TOEICQuestionGroup(
            id: "p3_group_09",
            part: .part3,
            title: "對話組 9：產品型錄封面解析度與印刷修改",
            contextDescription: "Questions 1-3 refer to the following conversation.",
            script: g9_script,
            scriptTranslation: g9_trans,
            questions: [g9_q1, g9_q2, g9_q3]
        ))
        
        return groups
    }
}
