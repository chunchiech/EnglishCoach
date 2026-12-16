import Foundation

public struct TOEICPart4Data {
    public static func loadGroups() -> [TOEICQuestionGroup] {
        var groups: [TOEICQuestionGroup] = []
        
        // ==========================================
        // Group 1: Airport Delay Announcement (2 questions)
        // ==========================================
        let g1_script = """
        Good morning, passengers on Flight 842 bound for Seattle. We would like to inform you that boarding has been temporarily delayed by approximately thirty minutes due to routine maintenance inspection on the aircraft's navigational instruments. We apologize for this unexpected inconvenience. Gate agents are currently distributing complimentary beverage vouchers at Desk 14. We will make another boarding announcement as soon as the maintenance crew clears the plane for departure. Thank you for your cooperation and patience.
        """
        let g1_trans = """
        早安，搭乘前往西雅圖 842 號航班的旅客請注意。由於飛機導航儀器正在進行例行維護檢查，登機時間將暫時延遲約三十分鐘。我們對於這項突如其來的困擾致上歉意。地勤人員目前正在 14 號櫃檯發放免費飲料兌換券。維修人員確認飛機符合起飛標準後，我們將立即播送最新登機通知。感謝您的配合與耐心。
        """
        let g1_q1 = TOEICQuestion(
            id: "p4_01_q1",
            part: .part4,
            questionGroupId: "p4_group_01",
            audioScript: g1_script,
            prompt: "What is the primary purpose of the announcement?",
            options: [
                "(A) To announce a flight gate change",
                "(B) To report an aircraft boarding delay",
                "(C) To offer upgrades to business class",
                "(D) To cancel an international flight"
            ],
            correctAnswer: 1,
            promptTranslation: "此廣播的主要目的為何？",
            optionsTranslation: [
                "(A) 宣布登機門變更",
                "(B) 通知航班登機延誤",
                "(C) 提供商務艙升等優惠",
                "(D) 取消一班國際航班"
            ],
            scriptTranslation: g1_trans,
            keyClue: "【公告主旨題】廣播核心關鍵句：'boarding has been temporarily delayed by approximately thirty minutes'。",
            optionExplanations: [
                "(A) 錯誤：廣播未更改登機門。",
                "(B) 正確：明確說明因維修檢查暫時延遲約 30 分鐘登機。",
                "(C) 錯誤：未提及升等資訊。",
                "(D) 錯誤：僅延遲半小時，並未取消航班 (cancel)。"
            ],
            difficulty: 1,
            tags: ["Airport", "Announcement", "Purpose"]
        )
        let g1_q2 = TOEICQuestion(
            id: "p4_01_q2",
            part: .part4,
            questionGroupId: "p4_group_01",
            audioScript: g1_script,
            prompt: "What are passengers invited to do at Desk 14?",
            options: [
                "(A) Rebook their travel tickets",
                "(B) Pick up free beverage vouchers",
                "(C) Check extra oversized baggage",
                "(D) Submit feedback to airport staff"
            ],
            correctAnswer: 1,
            promptTranslation: "旅客受邀至 14 號櫃檯做什麼？",
            optionsTranslation: [
                "(A) 更改機票時間",
                "(B) 領取免費飲料兌換券",
                "(C) 託運超大件行李",
                "(D) 向機場人員提交意見回饋"
            ],
            scriptTranslation: g1_trans,
            keyClue: "【細節定位題】定位關鍵字 'Desk 14'，前句為 'distributing complimentary beverage vouchers'（complimentary = free）。",
            optionExplanations: [
                "(A) 錯誤：未提供改票服務。",
                "(B) 正確：'complimentary beverage vouchers' 換句話說即為 free beverage vouchers。",
                "(C) 錯誤：未提及大件行李託運。",
                "(D) 錯誤：未提及填寫意見表。"
            ],
            difficulty: 2,
            tags: ["Airport", "Detail", "Vocabulary"]
        )
        groups.append(TOEICQuestionGroup(
            id: "p4_group_01",
            part: .part4,
            title: "獨白組 1：機場航班延誤廣播",
            contextDescription: "Questions 1-2 refer to the following airport announcement.",
            script: g1_script,
            scriptTranslation: g1_trans,
            questions: [g1_q1, g1_q2]
        ))
        
        // ==========================================
        // Group 2: Corporate AGM CEO Address (3 questions)
        // ==========================================
        let g2_script = """
        Good morning, esteemed shareholders and partners. I am thrilled to report that our fiscal third quarter marked an unprecedented fourteen percent growth in international revenue, largely driven by our expansion into the Southeast Asian electric vehicle market. In order to sustain this momentum, our board of directors has approved a forty-million-dollar capital investment to construct an automated battery manufacturing facility in Vietnam. We project ground-breaking to begin next February. I will now open the floor to take questions regarding our capital expenditure strategy.
        """
        let g2_trans = """
        各位尊敬的股東與合作夥伴早安。我非常榮幸地向各位報告，受惠於我們拓展東南亞電動車市場的強勁動能，公司第三季度國際營收創下前所未有的 14% 增長。為了保持這股成長態勢，董事會已核准一項四千萬美元的資本投資案，將在越南興建一座自動化電池生產廠。我們預計工程將於明年二月動工。現在我將開放現場提問，歡迎就我們的資本支出策略提出問題。
        """
        let g2_q1 = TOEICQuestion(
            id: "p4_02_q1",
            part: .part4,
            questionGroupId: "p4_group_02",
            audioScript: g2_script,
            prompt: "Who is most likely addressing the audience?",
            options: [
                "(A) An environmental research scientist",
                "(B) A corporate chief executive officer",
                "(C) A travel tour guide",
                "(D) An auto insurance claims agent"
            ],
            correctAnswer: 1,
            promptTranslation: "說話者最可能是什麼身份？",
            optionsTranslation: [
                "(A) 環境研究科學家",
                "(B) 企業執行長 (CEO)",
                "(C) 觀光導遊",
                "(D) 車險理賠專員"
            ],
            scriptTranslation: g2_trans,
            keyClue: "【說話者身份推論文】稱呼 'esteemed shareholders'（股東），報告季營收 (quarterly revenue) 與宣布董事會投資案，為典型執行長談話。",
            optionExplanations: [
                "(A) 錯誤：非環保學者。",
                "(B) 正確：企業執行長或最高管理階層 (chief executive officer)。",
                "(C) 錯誤：非導遊。",
                "(D) 錯誤：非車險理賠員。"
            ],
            difficulty: 1,
            tags: ["Corporate", "Executive", "Speaker"]
        )
        let g2_q2 = TOEICQuestion(
            id: "p4_02_q2",
            part: .part4,
            questionGroupId: "p4_group_02",
            audioScript: g2_script,
            prompt: "What new facility will be constructed?",
            options: [
                "(A) An automated battery manufacturing plant",
                "(B) A corporate legal headquarters",
                "(C) A commercial shopping mall",
                "(D) A wind turbine power station"
            ],
            correctAnswer: 0,
            promptTranslation: "將會建造什麼樣的新設施？",
            optionsTranslation: [
                "(A) 自動化電池生產工廠",
                "(B) 企業法務總部大樓",
                "(C) 商業購物中心",
                "(D) 風力渦輪發電站"
            ],
            scriptTranslation: g2_trans,
            keyClue: "【設施細節定位】講者說明：'construct an automated battery manufacturing facility in Vietnam'。",
            optionExplanations: [
                "(A) 正確：自動化電池製造工廠 (automated battery manufacturing plant)。",
                "(B) 錯誤：非總部大樓。",
                "(C) 錯誤：非商場。",
                "(D) 錯誤：非風力發電廠。"
            ],
            difficulty: 1,
            tags: ["Investment", "Manufacturing", "Detail"]
        )
        let g2_q3 = TOEICQuestion(
            id: "p4_02_q3",
            part: .part4,
            questionGroupId: "p4_group_02",
            audioScript: g2_script,
            prompt: "What will happen next in the meeting?",
            options: [
                "(A) Shareholders will vote on board nominees.",
                "(B) The speaker will answer audience questions.",
                "(C) Financial audits will be distributed on paper.",
                "(D) The meeting will adjourn immediately."
            ],
            correctAnswer: 1,
            promptTranslation: "會議接下來會進行什麼程序？",
            optionsTranslation: [
                "(A) 股東將對董事候選人進行投票。",
                "(B) 講者將回答現場觀眾的提問。",
                "(C) 財務審計報告將以紙本分發。",
                "(D) 會議將立刻休會結束。"
            ],
            scriptTranslation: g2_trans,
            keyClue: "【後續程序題】講者末句：'I will now open the floor to take questions'（開放現場提問）。",
            optionExplanations: [
                "(A) 錯誤：未進入投票程序。",
                "(B) 正確：開放現場問答交流 (answer audience questions)。",
                "(C) 錯誤：非分發紙本報告。",
                "(D) 錯誤：會議尚未結束。"
            ],
            difficulty: 2,
            tags: ["Action", "Q&A", "Meeting"]
        )
        groups.append(TOEICQuestionGroup(
            id: "p4_group_02",
            part: .part4,
            title: "獨白組 2：股東大會執行長營運成果報告",
            contextDescription: "Questions 1-3 refer to the following talk.",
            script: g2_script,
            scriptTranslation: g2_trans,
            questions: [g2_q1, g2_q2, g2_q3]
        ))
        
        // ==========================================
        // Group 3: Radio Traffic Report (3 questions)
        // ==========================================
        let g3_script = """
        This is Marcus Bradley with your 98.7 Metro Traffic Update. Motorists heading northbound on Interstate 95 should prepare for significant delays. A multi-vehicle collision near Exit 22 has shut down the two right lanes, resulting in a five-mile traffic bottleneck stretching back to Elmwood Avenue. Emergency responders and tow trucks are on the scene, but authorities estimate clearance will take at least ninety minutes. Drivers bound for the international airport are strongly advised to divert onto Route 4 to avoid missing scheduled flights. Stay tuned for another update in twenty minutes.
        """
        let g3_trans = """
        我是 Marcus Bradley，為您播報 98.7 都會交通最新路況。行駛於 95 號州際公路北上方向的駕駛人請預先做好嚴重延誤的心理準備。22 號出口附近發生多車追撞事故，目前已封閉右側兩線車道，造成回堵長達五英里，車陣一路延續至 Elmwood 大道。緊急救援人員與拖吊車已抵達現場處理，但警方預估至少需要九十分鐘才能完全排除。強烈建議前往國際機場的駕駛人改道行駛 4 號公路，以免錯過登機時間。請持續鎖定，二十分鐘後將帶來最新路況更新。
        """
        let g3_q1 = TOEICQuestion(
            id: "p4_03_q1",
            part: .part4,
            questionGroupId: "p4_group_03",
            audioScript: g3_script,
            prompt: "What is the cause of the traffic congestion?",
            options: [
                "(A) Road repaving construction",
                "(B) A multi-vehicle accident",
                "(C) Severe flash flooding across lanes",
                "(D) A marathon athletic event"
            ],
            correctAnswer: 1,
            promptTranslation: "造成交通壅塞的原因是什麼？",
            optionsTranslation: [
                "(A) 道路重新鋪設柏油施工",
                "(B) 多車追撞交通事故",
                "(C) 車道發生嚴重暴雨積水",
                "(D) 馬拉松體育賽事"
            ],
            scriptTranslation: g3_trans,
            keyClue: "【事故原因定位】廣播說明：'A multi-vehicle collision near Exit 22 has shut down the two right lanes'（collision = accident）。",
            optionExplanations: [
                "(A) 錯誤：非鋪路施工。",
                "(B) 正確：多車連環追撞事故 (multi-vehicle accident)。",
                "(C) 錯誤：非豪雨淹水。",
                "(D) 錯誤：非馬拉松。"
            ],
            difficulty: 1,
            tags: ["Traffic", "Radio", "Accident"]
        )
        let g3_q2 = TOEICQuestion(
            id: "p4_03_q2",
            part: .part4,
            questionGroupId: "p4_group_03",
            audioScript: g3_script,
            prompt: "How long is lane clearance expected to take?",
            options: [
                "(A) Fifteen minutes",
                "(B) Thirty minutes",
                "(C) Forty-five minutes",
                "(D) Ninety minutes"
            ],
            correctAnswer: 3,
            promptTranslation: "警方預估現場排除需要花費多少時間？",
            optionsTranslation: [
                "(A) 十五分鐘",
                "(B) 三十分鐘",
                "(C) 四十五分鐘",
                "(D) 九十分鐘"
            ],
            scriptTranslation: g3_trans,
            keyClue: "【時間數字題】廣播明確指出：'authorities estimate clearance will take at least ninety minutes'。",
            optionExplanations: [
                "(A) 錯誤：數字不符。",
                "(B) 錯誤：數字不符。",
                "(C) 錯誤：數字不符。",
                "(D) 正確：至少 90 分鐘 (ninety minutes)。"
            ],
            difficulty: 1,
            tags: ["Duration", "Detail", "Traffic"]
        )
        let g3_q3 = TOEICQuestion(
            id: "p4_03_q3",
            part: .part4,
            questionGroupId: "p4_group_03",
            audioScript: g3_script,
            prompt: "What are airport-bound travelers recommended to do?",
            options: [
                "(A) Cancel their flight bookings immediately",
                "(B) Divert onto Route 4",
                "(C) Board the commuter train line",
                "(D) Park at Elmwood Avenue"
            ],
            correctAnswer: 1,
            promptTranslation: "前往機場的旅客被建議採取什麼措施？",
            optionsTranslation: [
                "(A) 立即取消機票預約",
                "(B) 改道行駛 4 號公路",
                "(C) 改搭通勤火車",
                "(D) 停靠在 Elmwood 大道"
            ],
            scriptTranslation: g3_trans,
            keyClue: "【建議措施題】廣播末段建議：'strongly advised to divert onto Route 4'。",
            optionExplanations: [
                "(A) 錯誤：非取消機票。",
                "(B) 正確：改走替代道路 4 號公路 (divert onto Route 4)。",
                "(C) 錯誤：未提及搭火車。",
                "(D) 錯誤：非停車等待。"
            ],
            difficulty: 2,
            tags: ["Detour", "Recommendation", "Airport"]
        )
        groups.append(TOEICQuestionGroup(
            id: "p4_group_03",
            part: .part4,
            title: "獨白組 3：廣播電台都會路況即時快報",
            contextDescription: "Questions 1-3 refer to the following radio broadcast.",
            script: g3_script,
            scriptTranslation: g3_trans,
            questions: [g3_q1, g3_q2, g3_q3]
        ))
        
        // ==========================================
        // Group 4: Supermarket Promotional Broadcast (3 questions)
        // ==========================================
        let g4_script = """
        Attention, shoppers at Harvest Fresh Market. In celebration of our tenth anniversary, we are offering an exclusive flash discount across our organic bakery section for the next two hours only. All artisan sourdough breads and gluten-free pastries are buy-one-get-one-half-off. Additionally, loyalty cardholders will earn double reward points on all fresh produce purchases today. If you haven't enrolled in our loyalty program yet, simply stop by the customer service counter near the main exit to register free of charge. Thank you for making Harvest Fresh Market your neighborhood grocer.
        """
        let g4_trans = """
        各位在 Harvest 鮮活超市購物的顧客請注意。為了慶祝本店成立十週年，接下來兩小時內，有機烘焙專區將舉辦專屬限時特惠活動。所有歐式酵母手作麵包與無麩質點心一律享有「買一送一（第二件五折）」優惠。此外，會員卡持卡人今天在生鮮蔬果區的所有消費均可賺取雙倍紅利點數。如果您尚未加入我們的會員計畫，只需前往靠近大門出口的顧客服務櫃檯即可免費註冊。感謝您讓 Harvest 鮮活超市成為您的社區好鄰居。
        """
        let g4_q1 = TOEICQuestion(
            id: "p4_04_q1",
            part: .part4,
            questionGroupId: "p4_group_04",
            audioScript: g4_script,
            prompt: "What is the reason for the special discount?",
            options: [
                "(A) A change in store ownership",
                "(B) A tenth anniversary celebration",
                "(C) The clearance of seasonal surplus",
                "(D) A grand opening event"
            ],
            correctAnswer: 1,
            promptTranslation: "舉辦特別折扣特惠的原因是什麼？",
            optionsTranslation: [
                "(A) 店面經營權更換",
                "(B) 十週年店慶活動",
                "(C) 出清季節性過剩庫存",
                "(D) 新開幕活動"
            ],
            scriptTranslation: g4_trans,
            keyClue: "【活動緣由定位】廣播開頭說明：'In celebration of our tenth anniversary'。",
            optionExplanations: [
                "(A) 錯誤：非經營權異動。",
                "(B) 正確：慶祝開業十週年 (tenth anniversary celebration)。",
                "(C) 錯誤：非庫存出清。",
                "(D) 錯誤：已開業十年，非新店開幕 (grand opening)。"
            ],
            difficulty: 1,
            tags: ["Supermarket", "Promotion", "Anniversary"]
        )
        let g4_q2 = TOEICQuestion(
            id: "p4_04_q2",
            part: .part4,
            questionGroupId: "p4_group_04",
            audioScript: g4_script,
            prompt: "Which department is offering a flash discount?",
            options: [
                "(A) Seafood and butcher",
                "(B) Frozen dairy",
                "(C) Organic bakery",
                "(D) Household cleaning products"
            ],
            correctAnswer: 2,
            promptTranslation: "哪一個專區正在推出限時特惠？",
            optionsTranslation: [
                "(A) 海鮮與肉品部",
                "(B) 冷凍乳品部",
                "(C) 有機烘焙專區",
                "(D) 家用清潔用品專區"
            ],
            scriptTranslation: g4_trans,
            keyClue: "【專區定位題】廣播提到：'flash discount across our organic bakery section'。",
            optionExplanations: [
                "(A) 錯誤：非生鮮肉品。",
                "(B) 錯誤：非冷凍乳製品。",
                "(C) 正確：有機烘焙麵包區 (organic bakery)。",
                "(D) 錯誤：非清潔用品。"
            ],
            difficulty: 1,
            tags: ["Retail", "Bakery", "Detail"]
        )
        let g4_q3 = TOEICQuestion(
            id: "p4_04_q3",
            part: .part4,
            questionGroupId: "p4_group_04",
            audioScript: g4_script,
            prompt: "Where can shoppers sign up for the loyalty program?",
            options: [
                "(A) At the checkout register with a cashier",
                "(B) At the customer service counter near the exit",
                "(C) On the supermarket's mobile smartphone app",
                "(D) At the entrance parking kiosk"
            ],
            correctAnswer: 1,
            promptTranslation: "顧客可以在哪裡註冊加入會員？",
            optionsTranslation: [
                "(A) 在結帳收銀台向收銀員辦理",
                "(B) 在靠近出口的顧客服務櫃檯",
                "(C) 在超市的手機應用程式上",
                "(D) 在入口停車場繳費亭"
            ],
            scriptTranslation: g4_trans,
            keyClue: "【地點定位題】廣播說明：'stop by the customer service counter near the main exit'。",
            optionExplanations: [
                "(A) 錯誤：廣播指定至服務台，非收銀台。",
                "(B) 正確：大門出口旁的顧客服務櫃檯 (customer service counter near exit)。",
                "(C) 錯誤：未提及手機 app。",
                "(D) 錯誤：非停車亭。"
            ],
            difficulty: 2,
            tags: ["Customer Service", "Loyalty", "Location"]
        )
        groups.append(TOEICQuestionGroup(
            id: "p4_group_04",
            part: .part4,
            title: "獨白組 4：生鮮超市十週年店慶限時特惠廣播",
            contextDescription: "Questions 1-3 refer to the following store announcement.",
            script: g4_script,
            scriptTranslation: g4_trans,
            questions: [g4_q1, g4_q2, g4_q3]
        ))
        
        // ==========================================
        // Group 5: Museum Guided Tour Guidelines (3 questions)
        // ==========================================
        let g5_script = """
        Welcome to the National Heritage Museum of Modern Art. My name is Gregory, and I will be leading your ninety-minute architectural highlights tour today. Before we step into the central gallery, I must remind everyone of our exhibition guidelines. Flash photography and video recording are strictly prohibited inside all exhibition wings to protect delicate pigment layers on historical canvases. You are welcome to take non-flash photographs in the outdoor sculpture courtyard. Also, complimentary audio headsets are available at the information desk if you have difficulty hearing my commentary. Please follow me through the bronze archway.
        """
        let g5_trans = """
        歡迎蒞臨國立現代藝術文物館。我的名字是 Gregory，今天將由我帶領各位進行九十分鐘的建築精華巡禮。在我們步入中央展廳前，我必須提醒大家幾點參觀須知。為了保護歷史畫布上脆弱的顏料塗層，所有展覽館內嚴禁使用閃光燈拍照與錄影。歡迎大家在室外雕塑庭園內進行不開閃光燈的攝影留念。此外，如果您聽不清楚我的解說，服務台備有免費的語音耳機供借用。現在請大家跟隨我穿過青銅拱門。
        """
        let g5_q1 = TOEICQuestion(
            id: "p4_05_q1",
            part: .part4,
            questionGroupId: "p4_group_05",
            audioScript: g5_script,
            prompt: "What is Gregory's role?",
            options: [
                "(A) A museum security guard",
                "(B) A guided tour leader",
                "(C) An art restoration painter",
                "(D) An antique auctioneer"
            ],
            correctAnswer: 1,
            promptTranslation: "Gregory 的身份角色是什麼？",
            optionsTranslation: [
                "(A) 博物館警衛保安",
                "(B) 導覽導遊 (tour leader)",
                "(C) 藝術品修復畫家",
                "(D) 古董拍賣師"
            ],
            scriptTranslation: g5_trans,
            keyClue: "【說話者角色題】導遊自我介紹：'leading your ninety-minute architectural highlights tour today'。",
            optionExplanations: [
                "(A) 錯誤：非警衛。",
                "(B) 正確：導覽解說員 (guided tour leader)。",
                "(C) 錯誤：非修復人員。",
                "(D) 錯誤：非拍賣官。"
            ],
            difficulty: 1,
            tags: ["Museum", "Tour", "Speaker"]
        )
        let g5_q2 = TOEICQuestion(
            id: "p4_05_q2",
            part: .part4,
            questionGroupId: "p4_group_05",
            audioScript: g5_script,
            prompt: "What is strictly prohibited inside the exhibition wings?",
            options: [
                "(A) Eating snack foods",
                "(B) Flash photography and video recording",
                "(C) Wearing formal business attire",
                "(D) Carrying umbrellas"
            ],
            correctAnswer: 1,
            promptTranslation: "展廳內嚴格禁止什麼行為？",
            optionsTranslation: [
                "(A) 食用零食點心",
                "(B) 閃光燈拍照與錄影",
                "(C) 穿著正式商務服裝",
                "(D) 攜帶雨傘"
            ],
            scriptTranslation: g5_trans,
            keyClue: "【規定細節題】導遊說明：'Flash photography and video recording are strictly prohibited inside all exhibition wings'。",
            optionExplanations: [
                "(A) 錯誤：未提及零食。",
                "(B) 正確：閃光燈攝影與錄影 (flash photography and video recording)。",
                "(C) 錯誤：服裝不受限。",
                "(D) 錯誤：未提及雨傘。"
            ],
            difficulty: 1,
            tags: ["Rules", "Museum", "Detail"]
        )
        let g5_q3 = TOEICQuestion(
            id: "p4_05_q3",
            part: .part4,
            questionGroupId: "p4_group_05",
            audioScript: g5_script,
            prompt: "What equipment can visitors borrow at the information desk?",
            options: [
                "(A) Walking canes and wheelchairs",
                "(B) Audio headsets",
                "(C) Digital zoom cameras",
                "(D) Translation dictionaries"
            ],
            correctAnswer: 1,
            promptTranslation: "參觀者可以在服務台借用什麼設備？",
            optionsTranslation: [
                "(A) 拐杖與輪椅",
                "(B) 語音導覽耳機",
                "(C) 數位相機",
                "(D) 翻譯字典"
            ],
            scriptTranslation: g5_trans,
            keyClue: "【設備借用題】導遊說明：'complimentary audio headsets are available at the information desk'。",
            optionExplanations: [
                "(A) 錯誤：未提及拐杖輪椅。",
                "(B) 正確：語音耳機 (audio headsets)。",
                "(C) 錯誤：非借相機。",
                "(D) 錯誤：非字典。"
            ],
            difficulty: 1,
            tags: ["Service", "Audio", "Information"]
        )
        groups.append(TOEICQuestionGroup(
            id: "p4_group_05",
            part: .part4,
            title: "獨白組 5：美術館導覽須知與展廳攝影規定",
            contextDescription: "Questions 1-3 refer to the following tour instructions.",
            script: g5_script,
            scriptTranslation: g5_trans,
            questions: [g5_q1, g5_q2, g5_q3]
        ))
        
        // ==========================================
        // Group 6: Voicemail Regarding Invoice Discrepancy (3 questions)
        // ==========================================
        let g6_script = """
        Hello Mr. Wallace, this is Cheryl Davies from the accounts payable department at Vanguard Logistics. I'm calling regarding your invoice number 4082 for the warehouse shelving installation completed last Thursday. In our contract, the agreed labor rate was eighty-five dollars per hour, but the invoice itemizes labor at ninety-five dollars per hour. This resulted in an overcharge of twelve hundred dollars. I have temporarily placed a hold on the payment release. Could you please review your billing records and issue an amended invoice? You can reach me directly at extension 402. Thank you.
        """
        let g6_trans = """
        Wallace 先生您好，我是 Vanguard 物流公司應付帳款部門的 Cheryl Davies。我致電是關於您上週四完成的倉庫貨架安裝工程，發票號碼為 4082。在我們的合約中，雙方同意的人工費率為每小時 85 美元，但發票明細上的工資卻列為每小時 95 美元。這導致溢收了 1,200 美元。我已暫時扣住款項發放。能否請您檢視您的帳務記錄並補發更正後的發票？您可以直接撥打分機 402 與我聯繫。謝謝。
        """
        let g6_q1 = TOEICQuestion(
            id: "p4_06_q1",
            part: .part4,
            questionGroupId: "p4_group_06",
            audioScript: g6_script,
            prompt: "Why is the speaker calling Mr. Wallace?",
            options: [
                "(A) To schedule a warehouse job interview",
                "(B) To report an error on a recent invoice",
                "(C) To solicit a charitable donation",
                "(D) To cancel a construction permit"
            ],
            correctAnswer: 1,
            promptTranslation: "說話者為何致電 Wallace 先生？",
            optionsTranslation: [
                "(A) 安排倉庫職缺面試",
                "(B) 指出近期發票上的一項錯誤",
                "(C) 募集慈善捐款",
                "(D) 取消建築施工許可證"
            ],
            scriptTranslation: g6_trans,
            keyClue: "【致電目的題】留言說明：'calling regarding your invoice... resulted in an overcharge'（通知發票金額有誤）。",
            optionExplanations: [
                "(A) 錯誤：非求職面試。",
                "(B) 正確：反映發票費率金額錯誤 (report an error on an invoice)。",
                "(C) 錯誤：非募款。",
                "(D) 錯誤：非取消許可證。"
            ],
            difficulty: 1,
            tags: ["Voicemail", "Invoice", "Accounting"]
        )
        let g6_q2 = TOEICQuestion(
            id: "p4_06_q2",
            part: .part4,
            questionGroupId: "p4_group_06",
            audioScript: g6_script,
            prompt: "What is the discrepancy mentioned by the speaker?",
            options: [
                "(A) Incorrect delivery address",
                "(B) Higher hourly labor rate than contracted",
                "(C) Missing installation hardware components",
                "(D) Untaxed merchandise charges"
            ],
            correctAnswer: 1,
            promptTranslation: "說話者提到的出入錯誤是什麼？",
            optionsTranslation: [
                "(A) 送貨地址填寫錯誤",
                "(B) 每小時人工費率高於合約約定",
                "(C) 缺少安裝五金配件",
                "(D) 未計稅的商品費用"
            ],
            scriptTranslation: g6_trans,
            keyClue: "【出入細節題】合約 85 美元，發票卻開 95 美元：'agreed labor rate was eighty-five dollars... invoice itemizes labor at ninety-five'。",
            optionExplanations: [
                "(A) 錯誤：非地址問題。",
                "(B) 正確：工時費率高於合約規範 (higher hourly labor rate than contracted)。",
                "(C) 錯誤：工程已完工，非配件缺失。",
                "(D) 錯誤：非稅額問題。"
            ],
            difficulty: 2,
            tags: ["Discrepancy", "Contract", "Rate"]
        )
        let g6_q3 = TOEICQuestion(
            id: "p4_06_q3",
            part: .part4,
            questionGroupId: "p4_group_06",
            audioScript: g6_script,
            prompt: "What does the speaker request Mr. Wallace to do?",
            options: [
                "(A) Dismantle the installed shelves",
                "(B) Issue an amended invoice",
                "(C) Visit the warehouse in person",
                "(D) Sign a legal dispute affidavit"
            ],
            correctAnswer: 1,
            promptTranslation: "說話者要求 Wallace 先生做什麼？",
            optionsTranslation: [
                "(A) 拆除已安裝的貨架",
                "(B) 開立修正後的正確發票",
                "(C) 親自前往倉庫現場",
                "(D) 簽署法律訴訟聲明書"
            ],
            scriptTranslation: g6_trans,
            keyClue: "【請求行動題】留言請求：'review your billing records and issue an amended invoice'。",
            optionExplanations: [
                "(A) 錯誤：施工無問題，無需拆架。",
                "(B) 正確：重開修正後發票 (issue an amended invoice)。",
                "(C) 錯誤：非親訪現場。",
                "(D) 錯誤：尚未進入法律爭議。"
            ],
            difficulty: 1,
            tags: ["Action", "Invoice", "Request"]
        )
        groups.append(TOEICQuestionGroup(
            id: "p4_group_06",
            part: .part4,
            title: "獨白組 6：應付帳款發票工資費率出入電話留言",
            contextDescription: "Questions 1-3 refer to the following recorded message.",
            script: g6_script,
            scriptTranslation: g6_trans,
            questions: [g6_q1, g6_q2, g6_q3]
        ))
        
        // ==========================================
        // Group 7: Factory Safety Training (3 questions)
        // ==========================================
        let g7_script = """
        Good afternoon, plant technicians. Today's safety orientation covers our new emergency chemical spill protocol. Under federal OSHA regulations, whenever a solvent container leaks in the processing bay, the technician nearest the leak must immediately pull the red alarm lever located beside every fire hose station. Do not attempt to neutralize hazardous chemicals yourself. All floor personnel must evacuate through Exit B onto the east gravel parking lot and report to their designated team captain within three minutes. Attendance will be verified using the digital badge muster scanners. Let's practice the evacuation drill now.
        """
        let g7_trans = """
        廠區技術員午安。今天的安全講習重點為全新的化學品外洩緊急應變程序。根據聯邦職業安全法規，只要製程區有溶劑容器發生滲漏，距離外洩點最近的技術員必須立即拉下每個消防栓箱旁的紅色警報拉桿。切勿自行嘗試中和危險化學品。現場所有人員必須從 B 出口撤離至東側碎石停車場，並在三分鐘內向各自的指定組長報到。我們將使用數位感應掃描機清點人員到齊狀況。現在就讓我們開始進行疏散演練。
        """
        let g7_q1 = TOEICQuestion(
            id: "p4_07_q1",
            part: .part4,
            questionGroupId: "p4_group_07",
            audioScript: g7_script,
            prompt: "What is the topic of the orientation?",
            options: [
                "(A) Chemical spill emergency protocol",
                "(B) Overtime compensation policies",
                "(C) Installing solar roof panels",
                "(D) Software programming standards"
            ],
            correctAnswer: 0,
            promptTranslation: "這場講習的主題是什麼？",
            optionsTranslation: [
                "(A) 化學品洩漏緊急應變程序",
                "(B) 加班津貼補助政策",
                "(C) 安裝屋頂太陽能板",
                "(D) 軟體程式編寫規範"
            ],
            scriptTranslation: g7_trans,
            keyClue: "【主題定位題】講者首句：'covers our new emergency chemical spill protocol'。",
            optionExplanations: [
                "(A) 正確：化學溶劑洩漏緊急程序 (chemical spill emergency protocol)。",
                "(B) 錯誤：非薪資福利。",
                "(C) 錯誤：非太陽能施工。",
                "(D) 錯誤：非軟體規範。"
            ],
            difficulty: 1,
            tags: ["Factory", "Safety", "Training"]
        )
        let g7_q2 = TOEICQuestion(
            id: "p4_07_q2",
            part: .part4,
            questionGroupId: "p4_group_07",
            audioScript: g7_script,
            prompt: "What should personnel avoid doing during a spill?",
            options: [
                "(A) Pulling the alarm lever",
                "(B) Attempting to neutralize the chemicals themselves",
                "(C) Leaving through Exit B",
                "(D) Reporting to the team captain"
            ],
            correctAnswer: 1,
            promptTranslation: "人員在外洩發生時應避免做出什麼行為？",
            optionsTranslation: [
                "(A) 拉下警報拉桿",
                "(B) 自行嘗試中和危險化學品",
                "(C) 從 B 出口離開",
                "(D) 向分組組長報到"
            ],
            scriptTranslation: g7_trans,
            keyClue: "【禁止事項題】講者特別告誡：'Do not attempt to neutralize hazardous chemicals yourself'。",
            optionExplanations: [
                "(A) 錯誤：拉警報是必要步驟。",
                "(B) 正確：切勿自行中和化學品 (avoid attempting to neutralize chemicals)。",
                "(C) 錯誤：B 出口為指定疏散口。",
                "(D) 錯誤：向組長報到為必做步驟。"
            ],
            difficulty: 2,
            tags: ["Safety", "Warning", "Negative"]
        )
        let g7_q3 = TOEICQuestion(
            id: "p4_07_q3",
            part: .part4,
            questionGroupId: "p4_group_07",
            audioScript: g7_script,
            prompt: "Where should evacuated workers assemble?",
            options: [
                "(A) In the basement cafeteria",
                "(B) In the east gravel parking lot",
                "(C) Inside the processing bay",
                "(D) Across the highway bridge"
            ],
            correctAnswer: 1,
            promptTranslation: "疏散員工應在哪裡集合？",
            optionsTranslation: [
                "(A) 地下室員工餐廳",
                "(B) 東側碎石停車場",
                "(C) 製程廠房內",
                "(D) 跨越公路陸橋"
            ],
            scriptTranslation: g7_trans,
            keyClue: "【疏散集合點定位】講者指定：'evacuate through Exit B onto the east gravel parking lot'。",
            optionExplanations: [
                "(A) 錯誤：不可留在室內地下室。",
                "(B) 正確：東側碎石停車場 (east gravel parking lot)。",
                "(C) 錯誤：廠房為外洩危險區。",
                "(D) 錯誤：非公路橋。"
            ],
            difficulty: 1,
            tags: ["Evacuation", "Location", "Assembly"]
        )
        groups.append(TOEICQuestionGroup(
            id: "p4_group_07",
            part: .part4,
            title: "獨白組 7：工廠化學品洩漏安全講習與疏散指示",
            contextDescription: "Questions 1-3 refer to the following safety talk.",
            script: g7_script,
            scriptTranslation: g7_trans,
            questions: [g7_q1, g7_q2, g7_q3]
        ))
        
        // ==========================================
        // Group 8: Coastal Weather Forecast & Storm Prep (3 questions)
        // ==========================================
        let g8_script = """
        This is meteorologist Laura Jenkins from the Coastal Weather Bureau with a severe weather advisory for the Tri-County region. Tropical Storm Vanessa has accelerated and is tracking northward along our coastline. Meteorologists anticipate sustained gale-force winds exceeding sixty miles per hour, accompanied by torrential downpours starting around 6 PM tonight. Low-lying coastal harbors are under mandatory flood watches until Thursday morning. Commercial mariners are instructed to secure vessel moorings immediately. Residents should stock up on potable water, non-perishable canned food, and flashlights in anticipation of widespread electrical power outages.
        """
        let g8_trans = """
        我是沿海氣象局的氣象學家 Laura Jenkins，為三郡地區發布強烈天氣特報。熱帶風暴「凡妮莎」已加速並正沿著我國海岸線向北移動。氣象人員預計從今晚 6 點左右開始，將出現時速超過 60 英里的持續強風與豪大雨。地勢低窪的沿海港口至週四上午前均發布強制防汛警戒。商業船隻人員應立即加固船隻繫纜。居民請備妥飲用水、罐頭不易腐乾糧與手電筒，以防大範圍停電。
        """
        let g8_q1 = TOEICQuestion(
            id: "p4_08_q1",
            part: .part4,
            questionGroupId: "p4_group_08",
            audioScript: g8_script,
            prompt: "What severe weather event is approaching?",
            options: [
                "(A) A polar blizzard",
                "(B) A tropical storm",
                "(C) A prolonged summer drought",
                "(D) A desert dust storm"
            ],
            correctAnswer: 1,
            promptTranslation: "什麼樣的劇烈天氣系統正在逼近？",
            optionsTranslation: [
                "(A) 極地暴風雪",
                "(B) 熱帶風暴 (tropical storm)",
                "(C) 乾旱缺水",
                "(D) 沙漠沙塵暴"
            ],
            scriptTranslation: g8_trans,
            keyClue: "【天氣系統識別】氣象主播指出：'Tropical Storm Vanessa has accelerated'。",
            optionExplanations: [
                "(A) 錯誤：非暴風雪。",
                "(B) 正確：熱帶風暴 (tropical storm)。",
                "(C) 錯誤：非乾旱。",
                "(D) 錯誤：非沙塵暴。"
            ],
            difficulty: 1,
            tags: ["Weather", "Storm", "Advisory"]
        )
        let g8_q2 = TOEICQuestion(
            id: "p4_08_q2",
            part: .part4,
            questionGroupId: "p4_group_08",
            audioScript: g8_script,
            prompt: "What are commercial mariners instructed to do?",
            options: [
                "(A) Sail out to international waters",
                "(B) Secure vessel moorings immediately",
                "(C) Unload refrigerated fish cargo",
                "(D) Paint the boat hulls"
            ],
            correctAnswer: 1,
            promptTranslation: "商業船員被指示採取什麼防護作為？",
            optionsTranslation: [
                "(A) 航向公海外海",
                "(B) 立即加固船隻繫纜",
                "(C) 卸下冷藏漁獲",
                "(D) 為船體粉刷防鏽漆"
            ],
            scriptTranslation: g8_trans,
            keyClue: "【船隻指示細節】主播要求：'Commercial mariners are instructed to secure vessel moorings immediately'。",
            optionExplanations: [
                "(A) 錯誤：風暴期間禁止出海。",
                "(B) 正確：固定牢繫船隻纜繩 (secure vessel moorings)。",
                "(C) 錯誤：非卸漁獲。",
                "(D) 錯誤：非保養上漆。"
            ],
            difficulty: 2,
            tags: ["Maritime", "Instruction", "Safety"]
        )
        let g8_q3 = TOEICQuestion(
            id: "p4_08_q3",
            part: .part4,
            questionGroupId: "p4_group_08",
            audioScript: g8_script,
            prompt: "Why should residents prepare flashlights and emergency supplies?",
            options: [
                "(A) In anticipation of electrical power outages",
                "(B) Because streetlamps are being removed",
                "(C) For a nighttime community festival",
                "(D) To explore local nature caves"
            ],
            correctAnswer: 0,
            promptTranslation: "居民為何應準備手電筒與應急物資？",
            optionsTranslation: [
                "(A) 預防大範圍停電 (power outages)",
                "(B) 因為路燈正在被拆除",
                "(C) 為了夜間社區園遊會",
                "(D) 為了探索自然洞穴"
            ],
            scriptTranslation: g8_trans,
            keyClue: "【原因推論文】主播提醒：'in anticipation of widespread electrical power outages'（防備大停電）。",
            optionExplanations: [
                "(A) 正確：預防強風導致停電 (electrical power outages)。",
                "(B) 錯誤：非拆除路燈。",
                "(C) 錯誤：非節慶活動。",
                "(D) 錯誤：荒謬干擾項。"
            ],
            difficulty: 1,
            tags: ["Preparation", "Supplies", "Emergency"]
        )
        groups.append(TOEICQuestionGroup(
            id: "p4_group_08",
            part: .part4,
            title: "獨白組 8：熱帶風暴來襲沿海氣象特報與防颱指示",
            contextDescription: "Questions 1-3 refer to the following weather report.",
            script: g8_script,
            scriptTranslation: g8_trans,
            questions: [g8_q1, g8_q2, g8_q3]
        ))
        
        // ==========================================
        // Group 9: Community Park Renovation Project (3 questions)
        // ==========================================
        let g9_script = """
        Good evening, neighborhood residents. Thank you for attending tonight's municipal council briefing on the Oakridge Park revitalization initiative. With municipal grant funding approved, construction will begin on September 10th to replace the aging playground swings with inclusive sensory play structures for children with disabilities. We will also pave a new two-mile continuous fitness jogging trail encircling the lake. The city is organizing a community planting weekend on October 5th, where local volunteers can help plant native drought-resistant shrubs. If you would like to participate in the volunteer planting day, please sign the roster on the table at the back of the auditorium.
        """
        let g9_trans = """
        各位社區居民晚安。感謝大家今晚出席市議會有關 Oakridge 公園活化改造專案的簡報會。在市府補助款核准後，工程將於 9 月 10 日動工，將老舊的遊樂場鞦韆更換為適合身障兒童的共融式感官遊具。我們也將鋪設一條全長兩英里、環繞湖泊的無障礙健走慢跑道。市政府正籌辦 10 月 5 日的社區植樹週末，歡迎在地志工協助種植本土抗旱灌木。如果您想參加志工植樹活動，請在禮堂後方桌上的報名名冊上簽名。
        """
        let g9_q1 = TOEICQuestion(
            id: "p4_09_q1",
            part: .part4,
            questionGroupId: "p4_group_09",
            audioScript: g9_script,
            prompt: "What is the primary purpose of the revitalization project?",
            options: [
                "(A) To build a commercial shopping complex",
                "(B) To upgrade park recreational facilities",
                "(C) To pave an automobile expressway",
                "(D) To convert the lake into a reservoir"
            ],
            correctAnswer: 1,
            promptTranslation: "公園活化改造專案的主要目的是什麼？",
            optionsTranslation: [
                "(A) 興建商業購物商場",
                "(B) 升級翻新公園休閒設施",
                "(C) 鋪設汽車快速道路",
                "(D) 將湖泊改建為水庫"
            ],
            scriptTranslation: g9_trans,
            keyClue: "【專案宗旨題】發言人指出：'replace playground swings with inclusive play structures... pave new jogging trail'（提升休閒遊具與跑道）。",
            optionExplanations: [
                "(A) 錯誤：非商場開闢。",
                "(B) 正確：升級公園遊憩設施 (upgrade park recreational facilities)。",
                "(C) 錯誤：非汽車公路。",
                "(D) 錯誤：非水庫。"
            ],
            difficulty: 1,
            tags: ["Community", "Park", "Revitalization"]
        )
        let g9_q2 = TOEICQuestion(
            id: "p4_09_q2",
            part: .part4,
            questionGroupId: "p4_group_09",
            audioScript: g9_script,
            prompt: "What event will take place on October 5th?",
            options: [
                "(A) A volunteer native shrub planting day",
                "(B) A charity triathlon championship",
                "(C) A park food truck festival",
                "(D) A city council election"
            ],
            correctAnswer: 0,
            promptTranslation: "10 月 5 日將舉行什麼活動？",
            optionsTranslation: [
                "(A) 志工本土灌木種植日",
                "(B) 慈善鐵人三項錦標賽",
                "(C) 公園美食餐車節",
                "(D) 市議會選舉投票"
            ],
            scriptTranslation: g9_trans,
            keyClue: "【活動日期定位】演講說明：'organizing a community planting weekend on October 5th... plant native drought-resistant shrubs'。",
            optionExplanations: [
                "(A) 正確：志工種植本土抗旱灌木活動 (volunteer planting day)。",
                "(B) 錯誤：非鐵人三項。",
                "(C) 錯誤：非美食節。",
                "(D) 錯誤：非選舉投票。"
            ],
            difficulty: 1,
            tags: ["Volunteer", "Planting", "Date"]
        )
        let g9_q3 = TOEICQuestion(
            id: "p4_09_q3",
            part: .part4,
            questionGroupId: "p4_group_09",
            audioScript: g9_script,
            prompt: "How can residents register for the volunteer activity?",
            options: [
                "(A) Mail a paper ballot to city hall",
                "(B) Sign the roster at the back of the auditorium",
                "(C) Download a mobile ticketing app",
                "(D) Call the park ranger hotline"
            ],
            correctAnswer: 1,
            promptTranslation: "居民如何報名參加這項志工活動？",
            optionsTranslation: [
                "(A) 郵寄紙本選票至市府",
                "(B) 在禮堂後方桌上的名冊上簽名",
                "(C) 下載手機票券應用程式",
                "(D) 致電國家公園巡邏員專線"
            ],
            scriptTranslation: g9_trans,
            keyClue: "【報名方式定位】演講末句指示：'please sign the roster on the table at the back of the auditorium'。",
            optionExplanations: [
                "(A) 錯誤：非郵寄投票。",
                "(B) 正確：在禮堂後方桌上簽名報名 (sign roster at back of auditorium)。",
                "(C) 錯誤：未提及手機 app。",
                "(D) 錯誤：非電話熱線。"
            ],
            difficulty: 1,
            tags: ["Registration", "Action", "Volunteer"]
        )
        groups.append(TOEICQuestionGroup(
            id: "p4_group_09",
            part: .part4,
            title: "獨白組 9：社區公園共融式遊具活化與志工植樹簡報",
            contextDescription: "Questions 1-3 refer to the following municipal talk.",
            script: g9_script,
            scriptTranslation: g9_trans,
            questions: [g9_q1, g9_q2, g9_q3]
        ))
        
        return groups
    }
}
