import Foundation
import SQLite3

public class DatabaseManager {
    public static let shared = DatabaseManager()
    private var db: OpaquePointer?
    
    private init() {
        openDatabase()
        createTables()
        migrateDatabaseIfNeeded()
        cleanupExtWordsIfNeeded()
        seedWordsIfNeeded()
        importToeicIfNeeded()
        migrateVocabularyExamplesIfNeeded()
        migrateContentVersionSchemaIfNeeded()
    }
    
    deinit {
        if db != nil {
            sqlite3_close(db)
        }
    }
    
    private func openDatabase() {
        let fileManager = FileManager.default
        guard let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first else {
            print("Failed to get documents directory")
            return
        }
        let dbURL = documentsURL.appendingPathComponent("EnglishCoach.sqlite")
        print("Database path: \(dbURL.path)")
        
        if sqlite3_open(dbURL.path, &db) != SQLITE_OK {
            print("Error opening database")
        } else {
            sqlite3_busy_timeout(db, 5000)
        }
    }
    
    private func createTables() {
        let createTableString = """
        CREATE TABLE IF NOT EXISTS words(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            word TEXT NOT NULL UNIQUE,
            phonetic TEXT,
            translation TEXT NOT NULL,
            example TEXT,
            example_translation TEXT,
            learned INTEGER DEFAULT 0,
            learned_date TEXT,
            correct_count INTEGER DEFAULT 0,
            wrong_count INTEGER DEFAULT 0,
            easiness_factor REAL DEFAULT 2.5,
            interval_days INTEGER DEFAULT 0,
            repetition_count INTEGER DEFAULT 0,
            next_review_date TEXT,
            level TEXT DEFAULT 'toeic_basic',
            difficulty INTEGER DEFAULT 1,
            topic TEXT DEFAULT '',
            subtopic TEXT DEFAULT '',
            exam_tags TEXT DEFAULT 'TOEIC',
            part_of_speech TEXT DEFAULT ''
        );

        CREATE TABLE IF NOT EXISTS user_saved_words(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            word TEXT NOT NULL UNIQUE,
            phonetic TEXT DEFAULT '',
            translation TEXT DEFAULT '',
            source_sentence TEXT DEFAULT '',
            source_translation TEXT DEFAULT '',
            toeic_word_id INTEGER,
            is_toeic_word INTEGER DEFAULT 0,
            easiness_factor REAL DEFAULT 2.5,
            interval_days INTEGER DEFAULT 0,
            repetition_count INTEGER DEFAULT 0,
            next_review_date TEXT,
            correct_count INTEGER DEFAULT 0,
            wrong_count INTEGER DEFAULT 0,
            created_at TEXT NOT NULL
        );
        CREATE INDEX IF NOT EXISTS idx_user_saved_words_next_review ON user_saved_words(next_review_date);
        CREATE INDEX IF NOT EXISTS idx_user_saved_words_word ON user_saved_words(word);

        CREATE TABLE IF NOT EXISTS photo_translation_history(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            original_text TEXT NOT NULL,
            translated_text TEXT NOT NULL,
            created_at TEXT NOT NULL
        );
        CREATE INDEX IF NOT EXISTS idx_photo_trans_created_at ON photo_translation_history(created_at);

        CREATE TABLE IF NOT EXISTS vocabulary_examples(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            word_id INTEGER NOT NULL,
            english_sentence TEXT NOT NULL,
            chinese_translation TEXT NOT NULL,
            difficulty_level INTEGER DEFAULT 1,
            category TEXT DEFAULT 'general',
            created_at TEXT DEFAULT CURRENT_TIMESTAMP,
            UNIQUE(word_id, english_sentence)
        );
        CREATE INDEX IF NOT EXISTS idx_vocab_examples_word_id ON vocabulary_examples(word_id);

        CREATE TABLE IF NOT EXISTS content_versions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            version_code TEXT NOT NULL UNIQUE,
            version_name TEXT NOT NULL,
            release_date TEXT NOT NULL,
            notes TEXT DEFAULT '',
            is_current INTEGER DEFAULT 1,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP
        );

        CREATE TABLE IF NOT EXISTS toeic_content_items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            content_id TEXT NOT NULL UNIQUE,
            content_category TEXT NOT NULL,
            content_version TEXT NOT NULL DEFAULT '2026.12',
            release_date TEXT NOT NULL DEFAULT '2026-12-01',
            access_level TEXT NOT NULL DEFAULT 'free',
            is_new INTEGER DEFAULT 0,
            title TEXT NOT NULL,
            metadata_json TEXT DEFAULT ''
        );
        CREATE INDEX IF NOT EXISTS idx_toeic_content_cat_ver ON toeic_content_items(content_category, content_version);
        """
        
        var errMsg: UnsafeMutablePointer<Int8>? = nil
        if sqlite3_exec(db, createTableString, nil, nil, &errMsg) != SQLITE_OK {
            let error = String(cString: errMsg!)
            print("Error creating table: \(error)")
            sqlite3_free(errMsg)
        }
    }
    
    private func getTodayDateString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }
    
    private func insertWord(
        word: String,
        phonetic: String,
        translation: String,
        example: String,
        exampleTranslation: String,
        level: String = "toeic_basic",
        difficulty: Int = 1,
        topic: String = "",
        subtopic: String = "",
        examTags: String = "TOEIC",
        partOfSpeech: String = ""
    ) {
        let insertStatementString = """
        INSERT OR IGNORE INTO words (word, phonetic, translation, example, example_translation, level, difficulty, topic, subtopic, exam_tags, part_of_speech)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        var statement: OpaquePointer? = nil
        
        if sqlite3_prepare_v2(db, insertStatementString, -1, &statement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            
            sqlite3_bind_text(statement, 1, word, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 2, phonetic, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 3, translation, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 4, example, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 5, exampleTranslation, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 6, level, -1, SQLITE_TRANSIENT)
            sqlite3_bind_int(statement, 7, Int32(difficulty))
            sqlite3_bind_text(statement, 8, topic, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 9, subtopic, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 10, examTags, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 11, partOfSpeech, -1, SQLITE_TRANSIENT)
            
            _ = sqlite3_step(statement)
        } else {
            print("INSERT statement could not be prepared.")
        }
        sqlite3_finalize(statement)
    }
    
    private func updateWordMetadata(
        word: String,
        level: String,
        difficulty: Int,
        topic: String,
        subtopic: String,
        examTags: String,
        partOfSpeech: String
    ) {
        let updateStatement = """
        UPDATE words SET level = ?, difficulty = ?, topic = ?, subtopic = ?, exam_tags = ?, part_of_speech = ? WHERE word = ?;
        """
        var statement: OpaquePointer? = nil
        if sqlite3_prepare_v2(db, updateStatement, -1, &statement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            sqlite3_bind_text(statement, 1, level, -1, SQLITE_TRANSIENT)
            sqlite3_bind_int(statement, 2, Int32(difficulty))
            sqlite3_bind_text(statement, 3, topic, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 4, subtopic, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 5, examTags, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 6, partOfSpeech, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 7, word, -1, SQLITE_TRANSIENT)
            _ = sqlite3_step(statement)
        }
        sqlite3_finalize(statement)
    }
    
    private func seedWordsIfNeeded() {
        var count = 0
        let queryString = "SELECT COUNT(*) FROM words;"
        var statement: OpaquePointer? = nil
        
        if sqlite3_prepare_v2(db, queryString, -1, &statement, nil) == SQLITE_OK {
            if sqlite3_step(statement) == SQLITE_ROW {
                count = Int(sqlite3_column_int(statement, 0))
            }
        }
        sqlite3_finalize(statement)
        
        if count == 0 {
            print("Seeding words...")
            let seedData = [
                ("abandon", "/əˈbændən/", "拋棄，放棄", "Never abandon your dreams.", "永遠不要放棄你的夢想。"),
                ("abolish", "/əˈbɒlɪʃ/", "廢除，廢止", "The government decided to abolish the old tax law.", "政府決定廢除舊的稅法。"),
                ("abundant", "/əˈbʌndənt/", "豐富的，充裕的", "The region is abundant in natural resources.", "該地區擁有豐富的自然資源。"),
                ("accelerate", "/əkˈseləreɪt/", "加速，促進", "We need to accelerate the development of the project.", "我們需要加快項目的進度。"),
                ("accumulate", "/əˈkjuːmjəleɪt/", "累積，積聚", "Dust began to accumulate on the old books.", "舊書上開始積起灰塵。"),
                ("accurate", "/ˈækjərət/", "精確的，準確的", "The weather forecast was surprisingly accurate.", "天氣預報出奇地準確。"),
                ("acquire", "/əˈkwaɪər/", "獲得，學得", "She managed to acquire a good knowledge of English.", "她成功掌握了良好的英語知識。"),
                ("adapt", "/əˈdæpt/", "適應，改編", "It took him a while to adapt to the new environment.", "他花了一段時間才適應新環境。"),
                ("advocate", "/ˈædvəkeɪt/", "擁護，提倡", "He is a strong advocate of free education.", "他是免費教育的強烈擁護者。"),
                ("aesthetic", "/esˈθetɪk/", "美學的，美感的", "The building has high aesthetic value.", "這棟建築具有很高的美學價值。"),
                ("aggregate", "/ˈæɡrɪɡət/", "總數，合計", "The aggregate score was 4-3 in our favor.", "總比分是4比3，對我們有利。"),
                ("allocate", "/ˈæləkeɪt/", "分配，分派", "We must allocate our budget wisely.", "我們必須明智地分配預算。"),
                ("alter", "/ˈɔːltər/", "改變，更改", "The tailor altered the jacket to fit him.", "裁縫修改了夾克以適合他。"),
                ("ambiguity", "/ˌæmbɪˈɡjuːəti/", "模稜兩可，含糊其詞", "There is a lot of ambiguity in this contract.", "這份合同中有很多含糊之處。"),
                ("analyze", "/ˈænəlaɪz/", "分析", "We need to analyze the data before making a decision.", "我們需要在做出決定前分析數據。"),
                ("anticipate", "/ænˈtɪsɪpeɪt/", "預期，期望", "We anticipate that the sales will increase next month.", "我們預計下個月銷售量將會增加。"),
                ("apparent", "/əˈpærənt/", "明顯的，顯而易見的", "It was apparent that she was not happy.", "很明顯她不高興。"),
                ("appreciate", "/əˈpriːʃieɪt/", "感激，欣賞", "I really appreciate your help.", "我非常感激你的幫助。"),
                ("arbitrary", "/ˈɑːrbɪtreri/", "任意的，武斷的", "The decision seemed completely arbitrary.", "這個決定似乎完全是武斷的。"),
                ("assemble", "/əˈsembl/", "集合，裝配", "The students assembled in the school hall.", "學生們在學校禮堂集合。"),
                ("assert", "/əˈsɜːrt/", "斷言，聲稱", "She continued to assert her innocence.", "她繼續聲稱自己是無辜的。"),
                ("attribute", "/əˈtrɪbjuːt/", "歸因於", "He attributes his success to hard work.", "他將他的成功歸因於努力工作。"),
                ("barrier", "/ˈbæriər/", "障礙，阻礙", "Language should not be a barrier to friendship.", "語言不應該成為友誼的障礙。"),
                ("benefit", "/ˈbenɪfɪt/", "利益，得益", "The new policy will benefit local businesses.", "新政策將使本地企業受益。"),
                ("bias", "/ˈbaɪəs/", "偏見，偏袒", "The journalist wrote the report without bias.", "記者毫無偏見地撰寫了這篇報導。"),
                ("brief", "/briːf/", "簡短的，短暫的", "Let's have a brief meeting before we start.", "在我們開始之前，讓我們開個簡短的會。"),
                ("capacity", "/kəˈpæsəti/", "容量，能力", "The stadium has a seating capacity of 50,000.", "該體育場可容納5萬個座位。"),
                ("category", "/ˈkætəɡɔːri/", "類別，範疇", "The books are divided into three categories.", "這些書分為三類。"),
                ("channel", "/ˈtʃænl/", "頻道，渠道", "We need to find a better channel of communication.", "我們需要尋找更好的溝通渠道。"),
                ("clarify", "/ˈklærəfaɪ/", "澄清，闡明", "Could you please clarify your question?", "能請你澄清一下你的問題嗎？"),
                ("coherent", "/koʊˈhɪrənt/", "連貫的，條理清楚的", "His argument was not very coherent.", "他的論點不是很連貫。"),
                ("coincide", "/ˌkoʊɪnˈsaɪd/", "同時發生，一致", "Our holidays coincide with theirs.", "我們的假期與他們的假期重疊。"),
                ("collapse", "/kəˈlæps/", "倒塌，崩潰", "The building collapsed during the earthquake.", "這棟建築在地震中倒塌了。"),
                ("commence", "/kəˈmens/", "開始，倡導", "The ceremony will commence at 10 AM.", "儀式將於上午10點開始。"),
                ("compile", "/kəˈpaɪl/", "彙編，編輯", "We need to compile all the test results.", "我們需要彙編所有的測試結果。"),
                ("complement", "/ˈkɑːmplɪment/", "補充，相輔相成", "The red wine complements the steak perfectly.", "紅酒與牛排完美搭配。"),
                ("complex", "/kəmˈpleks/", "複雜的", "The brain is a complex organ.", "大腦是一個複雜的器官。"),
                ("comply", "/kəˈplaɪ/", "遵守，順從", "We must comply with the safety regulations.", "我們必須遵守安全規範。"),
                ("component", "/kəmˈpoʊnənt/", "組件，成分", "Trust is a vital component of any relationship.", "信任是任何關係中至關重要的成分。"),
                ("comprehensive", "/ˌkɑːmprɪˈhensɪv/", "全面的，廣泛的", "This is a comprehensive guide to learning Swift.", "這是學習 Swift 的全面指南。"),
                ("concede", "/kənˈsiːd/", "承認，讓步", "He was forced to concede defeat.", "他被迫承認失敗。"),
                ("concentrate", "/ˈkɑːnsnteɪt/", "集中，專注", "I can't concentrate on my study with this noise.", "伴隨着噪音，我無法集中精力學習。"),
                ("conclude", "/kənˈkluːd/", "得出結論，結束", "We can conclude that the experiment was a success.", "我們可以得出結論，實驗是成功的。"),
                ("conduct", "/kənˈdʌkt/", "進行，實施", "The company will conduct a customer satisfaction survey.", "公司將進行一項客戶滿意度調查。"),
                ("confine", "/kənˈfaɪn/", "限制，監禁", "Please confine your comments to the topic.", "請將您的評論限制在該主題之內。"),
                ("confirm", "/kənˈfɜːrm/", "確認，證實", "I want to confirm my flight reservation.", "我想確認我的航班預訂。"),
                ("consent", "/kənˈsent/", "同意，准許", "You need written consent from your parents.", "你需要父母的書面同意。"),
                ("consequence", "/ˈkɑːnsəkwens/", "後果，影響", "You must accept the consequences of your actions.", "你必須承擔你行為的後果。"),
                ("consistent", "/kənˈsɪstənt/", "一貫的，一致的", "His performance has been very consistent this season.", "他本賽季的表現非常穩定。"),
                ("constant", "/ˈkɑːnstənt/", "不動的，恆定的", "The temperature remained constant throughout the day.", "整天溫度保持恆定。"),
                ("constitute", "/ˈkɑːnstɪtuːt/", "構成，組成", "Twelve months constitute a year.", "十二個月構成一年。"),
                ("constrain", "/kənˈstreɪn/", "限制，束縛", "We are constrained by our budget constraints.", "我們受到預算限制的束縛。"),
                ("consult", "/kənˈsʌlt/", "諮詢，商量", "You should consult a doctor before starting a diet.", "在開始節食之前，你應該諮詢醫生。"),
                ("consume", "/kənˈsuːm/", "消耗，消費", "Cars consume a lot of fuel.", "汽車消耗很多燃料。"),
                ("contemplate", "/ˈkɑːntəmpleɪt/", "沉思，考量", "She is contemplating moving to another country.", "她正在考慮移居另一個國家。"),
                ("contradict", "/ˌkɑːntrəˈdɪkt/", "矛盾，反駁", "His words contradict his actions.", "他的言行不一。"),
                ("contrary", "/ˈkɑːntreri/", "相反的", "Contrary to expectations, the project succeeded.", "與預期相反，項目成功了。"),
                ("contribute", "/kənˈtrɪbjuːt/", "貢獻，捐助", "Every member contributed to the team's success.", "每個成員都為團隊的成功做出了貢獻。"),
                ("controversy", "/ˈkɑːntrəvɜːrsi/", "爭議，辯論", "The new policy caused a lot of controversy.", "新政策引起了很多爭議。"),
                ("convene", "/kənˈviːn/", "召集，集合", "The committee will convene tomorrow morning.", "委員會將於明天上午召集會議。"),
                ("coordinate", "/koʊˈɔːrdɪneɪt/", "協調", "We need to coordinate our efforts.", "我們需要協調我們的努力。"),
                ("core", "/kɔːr/", "核心，中心", "The core value of this school is respect.", "這所學校的核心價值是尊重。"),
                ("corporate", "/ˈkɔːrpərət/", "企業的，法人的", "He works in the corporate world.", "他在企業界工作。"),
                ("correspond", "/ˌkɔːrəˈspɑːnd/", "符合，通信", "His behavior does not correspond with his words.", "他的行為與他的言語不符。"),
                ("crucial", "/ˈkruːʃl/", "關鍵的，至關重要的", "Exercise plays a crucial role in staying healthy.", "運動在保持健康中起著至關重要的作用。"),
                ("decade", "/ˈdekeɪd/", "十年", "The company has grown significantly in the past decade.", "公司在過去的十年中顯著增長。"),
                ("decline", "/dɪˈklaɪn/", "下降，衰退，拒絕", "The price of oil continues to decline.", "石油價格繼續下跌。"),
                ("dedicate", "/ˈdedɪkeɪt/", "致力於，獻給", "She dedicated her life to helping the poor.", "她致力於幫助窮人。"),
                ("definite", "/ˈdefɪnət/", "明確的，確定的", "We need a definite answer by tomorrow.", "我們明天之前需要一個明確的答覆。"),
                ("demonstrate", "/ˈdemənstreɪt/", "證實，演示", "The experiment demonstrates the law of gravity.", "該實驗證實了萬有引力定律。"),
                ("denote", "/dɪˈnoʊt/", "表示，指示", "A red sign denotes danger.", "紅色標誌表示危險。"),
                ("depict", "/dɪˈpɪkt/", "描繪，描述", "The painting depicts a beautiful sunset.", "這幅畫描繪了美麗的落日。"),
                ("derive", "/dɪˈraɪv/", "源於，獲得", "Many words in English are derived from Latin.", "英語中許多單詞源於拉丁語。"),
                ("deviate", "/ˈdiːvieɪt/", "偏離，背離", "Do not deviate from the plan.", "不要偏離計劃。"),
                ("device", "/dɪˈvaɪs/", "裝置，設備", "The iPhone is a popular mobile device.", "iPhone 是一款受歡迎的行動裝置。"),
                ("devote", "/dɪˈvoʊt/", "奉獻，致力於", "He devotes all his free time to photography.", "他把所有的空閒時間都奉獻給了攝影。"),
                ("diminish", "/dɪˈmɪnɪʃ/", "減少，減弱", "The pain will diminish over time.", "疼痛會隨時間減輕。"),
                ("discreet", "/dɪˈskriːt/", "謹慎的，不引人注目的", "She made some discreet inquiries.", "她進行了一些謹慎的詢問。"),
                ("discriminate", "/dɪˈskrɪmɪneɪt/", "歧視，區別", "It is illegal to discriminate against employees.", "歧視員工是違法的。"),
                ("displace", "/dɪsˈpleɪs/", "取代，替代", "New technology will displace many old workers.", "新技術將取代許多老工人。"),
                ("distinct", "/dɪˈstɪŋkt/", "獨特的，清晰的", "There is a distinct difference between the two.", "兩者之間有明顯的區別。"),
                ("distort", "/dɪˈstɔːrt/", "扭曲，歪曲", "The media distorted the truth.", "媒體歪曲了事實。"),
                ("diverse", "/daɪˈvɜːrs/", "多樣的，不同的", "The city has a diverse population.,", "這座城市擁有多樣化的人口。"),
                ("document", "/ˈdɑːkjumənt/", "文件，紀錄", "Please sign the document.", "請在文件上簽字。"),
                ("domestic", "/dəˈmestɪk/", "國內的，家庭的", "The domestic market is growing rapidly.", "國內市場正在迅速增長。"),
                ("dominant", "/ˈdɑːmɪnənt/", "支配的，佔優勢的", "Red is the dominant color in the room.", "紅色是房間裡的主導色。"),
                ("draft", "/dræft/", "草稿，起草", "I have written the first draft of my essay.", "我已經寫好了文章的初稿。"),
                ("drama", "/ˈdrɑːmə/", "戲劇，戲劇性事件", "She loves watching television dramas.", "她喜歡看電視劇。"),
                ("dynamic", "/daɪˈnæmɪk/", "動態的，有活力的", "He is a dynamic and enthusiastic teacher.", "他是一位充滿活力和熱情的老師。"),
                ("eliminate", "/ɪˈlɪmɪneɪt/", "消除，淘汰", "We need to eliminate unnecessary waste.", "我們需要消除不必要的浪費。"),
                ("emerge", "/ɪˈmɜːrdʒ/", "出現，顯露", "The sun emerged from behind the clouds.", "太陽從雲層後面露了出來。"),
                ("emphasis", "/ˈemfəsɪs/", "強調，重點", "The school places great emphasis on sports.", "該學校非常重視體育運動。"),
                ("empirical", "/emˈpɪrɪkl/", "經驗主義的，實證的", "We need empirical evidence to support this claim.", "我們需要實證證據來支持這一說法。"),
                ("encounter", "/ɪnˈkaʊntər/", "遭遇，遇到", "We encountered some difficulties during the trip.", "我們在旅行中遇到了一些困難。"),
                ("enhance", "/ɪnˈhæns/", "提高，增強", "Beautiful pictures enhance the book.", "美麗的圖片增色了這本書。"),
                ("enormous", "/ɪˈnɔːrməs/", "巨大的，極大的", "The project costs an enormous amount of money.", "該項目耗資巨大。"),
                ("ensure", "/ɪnˈʃʊr/", "確保，保證", "Please ensure that all doors are locked.", "請確保所有門都鎖好了。"),
                ("entity", "/ˈentəti/", "實體，獨立存在", "The two companies will merge into a single entity.", "這兩家公司將合併為一個實體。"),
                ("equivalent", "/ɪˈkwɪvələnt/", "等值的，等價的", "A mile is equivalent to about 1.6 kilometers.", "1英里相當於大約1.6公里。"),
                ("estimate", "/ˈestɪmeɪt/", "估計，估算", "We estimate the cost will be around $500.", "我們估計成本將在500美元左右。")
            ]
            for item in seedData {
                insertWord(word: item.0, phonetic: item.1, translation: item.2, example: item.3, exampleTranslation: item.4)
            }
            print("Seeding completed. Total words: \(seedData.count)")
        }
    }
    
    private let SELECT_FIELDS = "id, word, phonetic, translation, example, example_translation, learned, learned_date, correct_count, wrong_count, easiness_factor, interval_days, repetition_count, next_review_date, level, difficulty, topic, subtopic, exam_tags, part_of_speech"
    public let kTodayWordsDatePrefix = "englishcoach_today_words_date_"
    public let kTodayWordsIdsPrefix = "englishcoach_today_words_ids_"
    
    public func clearTodayWordsCache(for level: String? = nil) {
        if let level = level {
            let normalized = ToeicTarget.from(rawString: level).rawValue
            UserDefaults.standard.removeObject(forKey: "\(kTodayWordsDatePrefix)\(normalized)")
            UserDefaults.standard.removeObject(forKey: "\(kTodayWordsIdsPrefix)\(normalized)")
        } else {
            for target in ToeicTarget.allCases {
                UserDefaults.standard.removeObject(forKey: "\(kTodayWordsDatePrefix)\(target.rawValue)")
                UserDefaults.standard.removeObject(forKey: "\(kTodayWordsIdsPrefix)\(target.rawValue)")
            }
            for legacy in ["Beginner", "Intermediate", "Advanced"] {
                UserDefaults.standard.removeObject(forKey: "\(kTodayWordsDatePrefix)\(legacy)")
                UserDefaults.standard.removeObject(forKey: "\(kTodayWordsIdsPrefix)\(legacy)")
            }
        }
    }
    
    public func countWordsByLevel(_ level: String) -> Int {
        let normalized: String
        if let target = ToeicTarget(rawValue: level) {
            normalized = target.rawValue
        } else {
            switch level {
            case "Beginner", "550+": normalized = ToeicTarget.basic.rawValue
            case "Intermediate", "750+": normalized = ToeicTarget.advanced.rawValue
            case "Advanced", "860+": normalized = ToeicTarget.gold.rawValue
            default: normalized = level
            }
        }
        var count = 0
        var statement: OpaquePointer? = nil
        let query = "SELECT COUNT(*) FROM words WHERE level = ?;"
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            sqlite3_bind_text(statement, 1, normalized, -1, SQLITE_TRANSIENT)
            if sqlite3_step(statement) == SQLITE_ROW {
                count = Int(sqlite3_column_int(statement, 0))
            }
        }
        sqlite3_finalize(statement)
        return count
    }
    
    public func countUnlearnedWordsByLevel(_ level: String) -> Int {
        let normalized: String
        if let target = ToeicTarget(rawValue: level) {
            normalized = target.rawValue
        } else {
            switch level {
            case "Beginner", "550+": normalized = ToeicTarget.basic.rawValue
            case "Intermediate", "750+": normalized = ToeicTarget.advanced.rawValue
            case "Advanced", "860+": normalized = ToeicTarget.gold.rawValue
            default: normalized = level
            }
        }
        var count = 0
        var statement: OpaquePointer? = nil
        let query = "SELECT COUNT(*) FROM words WHERE level = ? AND learned = 0;"
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            sqlite3_bind_text(statement, 1, normalized, -1, SQLITE_TRANSIENT)
            if sqlite3_step(statement) == SQLITE_ROW {
                count = Int(sqlite3_column_int(statement, 0))
            }
        }
        sqlite3_finalize(statement)
        return count
    }
    
    public func isTierCompleted(level: String) -> Bool {
        let total = countWordsByLevel(level)
        let unlearned = countUnlearnedWordsByLevel(level)
        return total > 0 && unlearned == 0
    }
    
    private func fetchWords(query: String, bindings: [String] = []) -> [Word] {
        var words: [Word] = []
        var statement: OpaquePointer? = nil
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            for (index, val) in bindings.enumerated() {
                sqlite3_bind_text(statement, Int32(index + 1), val, -1, SQLITE_TRANSIENT)
            }
            
            while sqlite3_step(statement) == SQLITE_ROW {
                let id = Int(sqlite3_column_int(statement, 0))
                
                guard let wordRaw = sqlite3_column_text(statement, 1),
                      let translationRaw = sqlite3_column_text(statement, 3) else {
                    continue
                }
                
                let word = String(cString: wordRaw)
                let translation = String(cString: translationRaw)
                
                let phonetic = sqlite3_column_text(statement, 2) != nil ? String(cString: sqlite3_column_text(statement, 2)!) : ""
                let example = sqlite3_column_text(statement, 4) != nil ? String(cString: sqlite3_column_text(statement, 4)!) : ""
                let exampleTranslation = sqlite3_column_text(statement, 5) != nil ? String(cString: sqlite3_column_text(statement, 5)!) : ""
                
                let learned = sqlite3_column_int(statement, 6) != 0
                
                let learnedDatePtr = sqlite3_column_text(statement, 7)
                let learnedDate = learnedDatePtr != nil ? String(cString: learnedDatePtr!) : nil
                
                let correctCount = Int(sqlite3_column_int(statement, 8))
                let wrongCount = Int(sqlite3_column_int(statement, 9))
                
                let easinessFactor = sqlite3_column_double(statement, 10)
                let intervalDays = Int(sqlite3_column_int(statement, 11))
                let repetitionCount = Int(sqlite3_column_int(statement, 12))
                
                let nextReviewDatePtr = sqlite3_column_text(statement, 13)
                let nextReviewDate = nextReviewDatePtr != nil ? String(cString: nextReviewDatePtr!) : nil
                
                let levelPtr = sqlite3_column_text(statement, 14)
                let level = levelPtr != nil ? String(cString: levelPtr!) : "toeic_basic"
                
                let difficultyVal = Int(sqlite3_column_int(statement, 15))
                let difficulty = difficultyVal > 0 ? difficultyVal : 1
                
                let topicPtr = sqlite3_column_text(statement, 16)
                let topic = topicPtr != nil ? String(cString: topicPtr!) : ""
                
                let subtopicPtr = sqlite3_column_text(statement, 17)
                let subtopic = subtopicPtr != nil ? String(cString: subtopicPtr!) : ""
                
                let examTagsRaw = sqlite3_column_text(statement, 18) != nil ? String(cString: sqlite3_column_text(statement, 18)!) : "TOEIC"
                let examTags = examTagsRaw.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                
                let posPtr = sqlite3_column_text(statement, 19)
                let partOfSpeech = posPtr != nil ? String(cString: posPtr!) : ""
                
                words.append(Word(
                    id: id,
                    word: word,
                    phonetic: phonetic,
                    translation: translation,
                    example: example,
                    exampleTranslation: exampleTranslation,
                    learned: learned,
                    learnedDate: learnedDate,
                    correctCount: correctCount,
                    wrongCount: wrongCount,
                    easinessFactor: easinessFactor,
                    intervalDays: intervalDays,
                    repetitionCount: repetitionCount,
                    nextReviewDate: nextReviewDate,
                    level: level,
                    difficulty: difficulty,
                    topic: topic,
                    subtopic: subtopic,
                    examTags: examTags.isEmpty ? ["TOEIC"] : examTags,
                    partOfSpeech: partOfSpeech
                ))
            }
        } else {
            print("Query preparation failed: \(query)")
        }
        sqlite3_finalize(statement)
        return words
    }
    
    public func getAllWords() -> [Word] {
        return fetchWords(query: "SELECT \(SELECT_FIELDS) FROM words ORDER BY word ASC;")
    }
    
    public func getWord(byId id: Int) -> Word? {
        return fetchWords(query: "SELECT \(SELECT_FIELDS) FROM words WHERE id = ?;", bindings: [String(id)]).first
    }
    
    @MainActor
    public func getTodayWords(limit: Int? = nil, isPremium: Bool? = nil) -> [Word] {
        let verifiedPremium = isPremium ?? PremiumManager.shared.isPremium
        return getTodayWordsInternal(limit: limit, isPremium: verifiedPremium)
    }
    
    public func getTodayWordsInternal(limit: Int? = nil, isPremium: Bool) -> [Word] {
        let targetCount: Int
        if let limit = limit {
            targetCount = limit
        } else if isPremium {
            let savedTarget = UserDefaults.standard.object(forKey: "premium_daily_target") as? Int ?? 10
            targetCount = savedTarget == -1 ? 100 : savedTarget
        } else {
            targetCount = DailyPracticeManager.getEffectiveDailyWordLimit(isPremium: false)
        }
        
        let today = getTodayDateString()
        let prefs = PersonalizedOnboardingPreferences.shared
        let rawLvl = UserDefaults.standard.string(forKey: "user_level") ?? prefs.recommendedLevel
        let toeicTarget = ToeicTarget.from(rawString: rawLvl)
        let targetLevel = toeicTarget.rawValue
        
        let dateKey = "\(kTodayWordsDatePrefix)\(targetLevel)"
        let idsKey = "\(kTodayWordsIdsPrefix)\(targetLevel)"
        
        let savedDate = UserDefaults.standard.string(forKey: dateKey)
        var selectedIds: [Int] = []
        if savedDate == today {
            selectedIds = UserDefaults.standard.array(forKey: idsKey) as? [Int] ?? []
            if selectedIds.isEmpty && !isTierCompleted(level: targetLevel) {
                UserDefaults.standard.removeObject(forKey: dateKey)
                UserDefaults.standard.removeObject(forKey: idsKey)
            }
        }
        
        var words: [Word] = []
        if !selectedIds.isEmpty {
            let placeholders = selectedIds.map { _ in "?" }.joined(separator: ",")
            let query = "SELECT \(SELECT_FIELDS) FROM words WHERE id IN (\(placeholders)) AND level = ?;"
            var bindings = selectedIds.map(String.init)
            bindings.append(targetLevel)
            let fetched = fetchWords(query: query, bindings: bindings)
            let dict = Dictionary(uniqueKeysWithValues: fetched.map { ($0.id, $0) })
            words = selectedIds.compactMap { dict[$0] }
            if words.isEmpty && !isTierCompleted(level: targetLevel) {
                UserDefaults.standard.removeObject(forKey: dateKey)
                UserDefaults.standard.removeObject(forKey: idsKey)
            }
        }
        
        if words.count < targetCount {
            var selectedIdSet = Set(words.map { $0.id })
            
            // Tier 1: Due Review (SM-2 Spaced Repetition) restricted strictly to current target level
            let stillNeededForDue = targetCount - words.count
            let dueQuery = "SELECT \(SELECT_FIELDS) FROM words WHERE learned = 1 AND next_review_date <= ? AND level = ? ORDER BY next_review_date ASC, wrong_count DESC;"
            var dueWords = fetchWords(query: dueQuery, bindings: [today, targetLevel])
            dueWords.removeAll { selectedIdSet.contains($0.id) }
            
            if !dueWords.isEmpty {
                let toAddCount = min(dueWords.count, stillNeededForDue)
                let dueToAdd = Array(dueWords.prefix(toAddCount))
                words.append(contentsOf: dueToAdd)
                for w in dueToAdd {
                    selectedIdSet.insert(w.id)
                }
            }
            
            // Tier 2: Unlearned Pool strictly restricted to targetLevel
            // WHERE learned = 0 AND level = ?
            if words.count < targetCount {
                let remainingSlot = targetCount - words.count
                
                let unlearnedQuery = "SELECT \(SELECT_FIELDS) FROM words WHERE learned = 0 AND level = ?;"
                var unlearnedCandidates = fetchWords(query: unlearnedQuery, bindings: [targetLevel])
                unlearnedCandidates.removeAll { selectedIdSet.contains($0.id) }
                
                if !unlearnedCandidates.isEmpty {
                    var scoredCandidates: [(word: Word, key: Double)] = []
                    for candidate in unlearnedCandidates {
                        let w = prefs.calculateTotalWeight(
                            level: candidate.level,
                            difficulty: candidate.difficulty,
                            topic: candidate.topic,
                            subtopic: candidate.subtopic
                        )
                        // A-Res algorithm key: k_i = u_i ^ (1 / w_i)
                        let u = Double.random(in: 0.0001...0.9999)
                        let key = pow(u, 1.0 / max(0.01, w))
                        scoredCandidates.append((word: candidate, key: key))
                    }
                    
                    // Sort descending by A-Res key
                    scoredCandidates.sort { $0.key > $1.key }
                    
                    let sampled = scoredCandidates.prefix(remainingSlot).map { $0.word }
                    words.append(contentsOf: sampled)
                    for w in sampled {
                        selectedIdSet.insert(w.id)
                    }
                }
            }
            
            // NO automatic tier degradation!
            // When all words in targetLevel are learned, we do NOT pull words from other levels.
            // The tier completed state is displayed, and users can review via Review Center.
            
            // Supplement if needed to ensure requested target count is fulfilled, but ONLY if tier is NOT completed
            if words.count < targetCount && !isTierCompleted(level: targetLevel) {
                let stillNeeded = targetCount - words.count
                let extra = getWordsForQuizSupplement(excluding: selectedIdSet, count: stillNeeded)
                words.append(contentsOf: extra)
                for w in extra {
                    selectedIdSet.insert(w.id)
                }
            }
            
            // Save the stable daily selected word IDs without prematurely mutating SQLite
            // Only non-empty word lists are persisted to prevent locking in an empty session
            if !words.isEmpty {
                UserDefaults.standard.set(today, forKey: dateKey)
                UserDefaults.standard.set(words.map { $0.id }, forKey: idsKey)
            } else {
                UserDefaults.standard.removeObject(forKey: dateKey)
                UserDefaults.standard.removeObject(forKey: idsKey)
            }
        }
        
        if words.count > targetCount {
            words = Array(words.prefix(targetCount))
        }
        
        return words
    }
    
    public func markWordAsLearned(wordId: Int) {
        let today = getTodayDateString()
        let nextReview = calculateNextReviewDate(afterDays: 1)
        let query = """
        UPDATE words SET 
            learned = 1, 
            learned_date = COALESCE(learned_date, ?), 
            next_review_date = COALESCE(next_review_date, ?),
            interval_days = CASE WHEN interval_days = 0 THEN 1 ELSE interval_days END,
            repetition_count = CASE WHEN repetition_count = 0 THEN 1 ELSE repetition_count END
        WHERE id = ?;
        """
        var statement: OpaquePointer? = nil
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            sqlite3_bind_text(statement, 1, today, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 2, nextReview, -1, SQLITE_TRANSIENT)
            sqlite3_bind_int(statement, 3, Int32(wordId))
            if sqlite3_step(statement) != SQLITE_DONE {
                print("Failed to mark word as learned")
            }
        }
        sqlite3_finalize(statement)
    }
    
    public func updateWordLearnedState(wordId: Int, learned: Bool, date: String?) {
        let nextReview = calculateNextReviewDate(afterDays: 1)
        let query = "UPDATE words SET learned = ?, learned_date = ?, next_review_date = COALESCE(next_review_date, ?) WHERE id = ?;"
        var statement: OpaquePointer? = nil
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            sqlite3_bind_int(statement, 1, learned ? 1 : 0)
            if let date = date {
                sqlite3_bind_text(statement, 2, date, -1, SQLITE_TRANSIENT)
                sqlite3_bind_text(statement, 3, nextReview, -1, SQLITE_TRANSIENT)
            } else {
                sqlite3_bind_null(statement, 2)
                sqlite3_bind_null(statement, 3)
            }
            sqlite3_bind_int(statement, 4, Int32(wordId))
            
            if sqlite3_step(statement) != SQLITE_DONE {
                print("Failed to update learned state")
            }
        }
        sqlite3_finalize(statement)
    }
    
    // MARK: - Quiz Session Commit & Status
    private let kTodayQuizCompletedDate = "today_quiz_completed_date"
    private let kTodayLearningCompletedDate = "today_learning_completed_date"
    
    public func isTodayQuizCompleted() -> Bool {
        let today = getTodayDateString()
        return UserDefaults.standard.string(forKey: kTodayQuizCompletedDate) == today
    }
    
    public func markTodayQuizCompleted() {
        let today = getTodayDateString()
        UserDefaults.standard.set(today, forKey: kTodayQuizCompletedDate)
    }
    
    public func clearTodayQuizCompleted() {
        UserDefaults.standard.removeObject(forKey: kTodayQuizCompletedDate)
    }
    
    public func isTodayLearningCompleted() -> Bool {
        let today = getTodayDateString()
        return UserDefaults.standard.string(forKey: kTodayLearningCompletedDate) == today
    }
    
    public func markTodayLearningCompleted() {
        let today = getTodayDateString()
        UserDefaults.standard.set(today, forKey: kTodayLearningCompletedDate)
    }
    
    public func resetDailyStatusForTesting() {
        UserDefaults.standard.removeObject(forKey: kTodayQuizCompletedDate)
        UserDefaults.standard.removeObject(forKey: kTodayLearningCompletedDate)
    }
    
    @discardableResult
    public func commitQuizSession(results: [(word: Word, isCorrect: Bool)]) -> Bool {
        guard !results.isEmpty else { return false }
        let today = getTodayDateString()
        
        sqlite3_exec(db, "BEGIN TRANSACTION;", nil, nil, nil)
        
        for (word, isCorrect) in results {
            if isCorrect {
                let query = "UPDATE words SET correct_count = correct_count + 1, learned = 1, learned_date = COALESCE(learned_date, ?) WHERE id = ?;"
                var statement: OpaquePointer? = nil
                if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
                    let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
                    sqlite3_bind_text(statement, 1, today, -1, SQLITE_TRANSIENT)
                    sqlite3_bind_int(statement, 2, Int32(word.id))
                    if sqlite3_step(statement) != SQLITE_DONE {
                        print("Failed to update correct count in transaction for word \(word.id)")
                    }
                }
                sqlite3_finalize(statement)
                updateSM2(wordId: word.id, isCorrect: true)
            } else {
                let query = "UPDATE words SET wrong_count = wrong_count + 1, learned = 1, learned_date = COALESCE(learned_date, ?) WHERE id = ?;"
                var statement: OpaquePointer? = nil
                if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
                    let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
                    sqlite3_bind_text(statement, 1, today, -1, SQLITE_TRANSIENT)
                    sqlite3_bind_int(statement, 2, Int32(word.id))
                    if sqlite3_step(statement) != SQLITE_DONE {
                        print("Failed to update wrong count in transaction for word \(word.id)")
                    }
                }
                sqlite3_finalize(statement)
                updateSM2(wordId: word.id, isCorrect: false)
            }
        }
        
        if sqlite3_exec(db, "COMMIT;", nil, nil, nil) != SQLITE_OK {
            print("Failed to commit quiz session transaction")
            sqlite3_exec(db, "ROLLBACK;", nil, nil, nil)
            return false
        }
        
        markTodayQuizCompleted()
        return true
    }
    
    public func incrementCorrectCount(wordId: Int) {
        let today = getTodayDateString()
        let query = "UPDATE words SET correct_count = correct_count + 1, learned = 1, learned_date = COALESCE(learned_date, ?) WHERE id = ?;"
        var statement: OpaquePointer? = nil
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            sqlite3_bind_text(statement, 1, today, -1, SQLITE_TRANSIENT)
            sqlite3_bind_int(statement, 2, Int32(wordId))
            if sqlite3_step(statement) != SQLITE_DONE {
                print("Failed to increment correct count")
            }
        }
        sqlite3_finalize(statement)
        updateSM2(wordId: wordId, isCorrect: true)
    }
    
    public func incrementWrongCount(wordId: Int) {
        let today = getTodayDateString()
        let query = "UPDATE words SET wrong_count = wrong_count + 1, learned = 1, learned_date = COALESCE(learned_date, ?) WHERE id = ?;"
        var statement: OpaquePointer? = nil
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            sqlite3_bind_text(statement, 1, today, -1, SQLITE_TRANSIENT)
            sqlite3_bind_int(statement, 2, Int32(wordId))
            if sqlite3_step(statement) != SQLITE_DONE {
                print("Failed to increment wrong count")
            }
        }
        sqlite3_finalize(statement)
        updateSM2(wordId: wordId, isCorrect: false)
    }
    
    public func decrementWrongCount(wordId: Int) {
        let query = "UPDATE words SET wrong_count = MAX(0, wrong_count - 1) WHERE id = ?;"
        var statement: OpaquePointer? = nil
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_int(statement, 1, Int32(wordId))
            if sqlite3_step(statement) != SQLITE_DONE {
                print("Failed to decrement wrong count")
            }
        }
        sqlite3_finalize(statement)
        updateSM2(wordId: wordId, isCorrect: true)
    }
    
    public func getErrorWords() -> [Word] {
        return fetchWords(query: "SELECT \(SELECT_FIELDS) FROM words WHERE wrong_count > 0 ORDER BY wrong_count DESC;")
    }
    
    public func getReviewList() -> [Word] {
        let today = getTodayDateString()
        return fetchWords(query: "SELECT \(SELECT_FIELDS) FROM words WHERE wrong_count > 0 OR (learned = 1 AND next_review_date <= ?) ORDER BY wrong_count DESC, next_review_date ASC;", bindings: [today])
    }
    
    public func getReviewDueCount() -> Int {
        let today = getTodayDateString()
        let query = "SELECT COUNT(*) FROM words WHERE learned = 1 AND next_review_date <= ?;"
        var statement: OpaquePointer? = nil
        var count = 0
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            sqlite3_bind_text(statement, 1, today, -1, SQLITE_TRANSIENT)
            if sqlite3_step(statement) == SQLITE_ROW {
                count = Int(sqlite3_column_int(statement, 0))
            }
        }
        sqlite3_finalize(statement)
        return count
    }
    
    public func getRandomDistractors(excludeWordId: Int, count: Int = 3) -> [String] {
        let query = "SELECT translation FROM words WHERE id != ? ORDER BY RANDOM() LIMIT ?;"
        var statement: OpaquePointer? = nil
        var distractors: [String] = []
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_int(statement, 1, Int32(excludeWordId))
            sqlite3_bind_int(statement, 2, Int32(count))
            
            while sqlite3_step(statement) == SQLITE_ROW {
                if let text = sqlite3_column_text(statement, 0) {
                    distractors.append(String(cString: text))
                }
            }
        }
        sqlite3_finalize(statement)
        return distractors
    }
    
    public func getWordsForQuizSupplement(excluding: Set<Int>, count: Int) -> [Word] {
        guard count > 0 else { return [] }
        
        let prefs = PersonalizedOnboardingPreferences.shared
        let rawLvl = UserDefaults.standard.string(forKey: "user_level") ?? prefs.recommendedLevel
        let toeicTarget = ToeicTarget.from(rawString: rawLvl)
        let targetLevel = toeicTarget.rawValue
        
        var words: [Word] = []
        var excludeSet = excluding
        
        // 1. Try to fetch from current level first
        if !excludeSet.isEmpty {
            let placeholders = excludeSet.map { _ in "?" }.joined(separator: ",")
            let query = "SELECT \(SELECT_FIELDS) FROM words WHERE id NOT IN (\(placeholders)) AND level = ? ORDER BY RANDOM() LIMIT ?;"
            var bindings = excludeSet.map(String.init)
            bindings.append(targetLevel)
            bindings.append(String(count))
            words = fetchWords(query: query, bindings: bindings)
        } else {
            let query = "SELECT \(SELECT_FIELDS) FROM words WHERE level = ? ORDER BY RANDOM() LIMIT ?;"
            words = fetchWords(query: query, bindings: [targetLevel, String(count)])
        }
        
        for w in words {
            excludeSet.insert(w.id)
        }
        
        // 2. If still needed, fallback to any words in the database
        if words.count < count {
            let stillNeeded = count - words.count
            let fallbackWords: [Word]
            if !excludeSet.isEmpty {
                let placeholders = excludeSet.map { _ in "?" }.joined(separator: ",")
                let query = "SELECT \(SELECT_FIELDS) FROM words WHERE id NOT IN (\(placeholders)) ORDER BY RANDOM() LIMIT ?;"
                var bindings = excludeSet.map(String.init)
                bindings.append(String(stillNeeded))
                fallbackWords = fetchWords(query: query, bindings: bindings)
            } else {
                let query = "SELECT \(SELECT_FIELDS) FROM words ORDER BY RANDOM() LIMIT ?;"
                fallbackWords = fetchWords(query: query, bindings: [String(stillNeeded)])
            }
            words.append(contentsOf: fallbackWords)
        }
        
        return words
    }
    
    // MARK: - SM-2 Algorithm implementation
    public func updateSM2(wordId: Int, isCorrect: Bool) {
        var ef = 2.5
        var interval = 0
        var repCount = 0
        
        let selectQuery = "SELECT easiness_factor, interval_days, repetition_count FROM words WHERE id = ?;"
        var statement: OpaquePointer? = nil
        if sqlite3_prepare_v2(db, selectQuery, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_int(statement, 1, Int32(wordId))
            if sqlite3_step(statement) == SQLITE_ROW {
                let col0 = sqlite3_column_double(statement, 0)
                ef = col0 > 0 && col0.isFinite ? col0 : 2.5
                interval = Int(sqlite3_column_int(statement, 1))
                repCount = Int(sqlite3_column_int(statement, 2))
            }
        }
        sqlite3_finalize(statement)
        
        // Response quality parameter (q):
        // 4: correct response, after a hesitation (isCorrect == true)
        // 1: incorrect response (isCorrect == false)
        let q = isCorrect ? 4 : 1
        
        if q < 3 {
            // Incorrect answer resets the interval and repetition count
            repCount = 0
            interval = 1
        } else {
            // Correct answer calculates interval
            if repCount <= 0 {
                interval = 1
            } else if repCount == 1 {
                interval = 6
            } else {
                let rawInterval = Double(max(1, interval)) * ef
                interval = rawInterval.isFinite ? Int(round(rawInterval)) : 6
            }
            repCount += 1
        }
        
        // Calculate new Easiness Factor (EF)
        // EF' = EF + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02))
        let qDouble = Double(q)
        ef = ef + (0.1 - (5.0 - qDouble) * (0.08 + (5.0 - qDouble) * 0.02))
        if ef < 1.3 {
            ef = 1.3
        }
        
        // Ensure interval is bounded: min 1 day, max 36,500 days (~100 years)
        // to prevent integer and calendar date calculation overflow
        let safeInterval = max(1, min(interval, 36500))
        let safeRepCount = max(0, min(repCount, 10000))
        
        let nextDate = calculateNextReviewDate(afterDays: safeInterval)
        
        let updateQuery = """
        UPDATE words SET 
            easiness_factor = ?, 
            interval_days = ?, 
            repetition_count = ?, 
            next_review_date = ? 
        WHERE id = ?;
        """
        var updateStatement: OpaquePointer? = nil
        if sqlite3_prepare_v2(db, updateQuery, -1, &updateStatement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            sqlite3_bind_double(updateStatement, 1, ef)
            sqlite3_bind_int(updateStatement, 2, Int32(clamping: safeInterval))
            sqlite3_bind_int(updateStatement, 3, Int32(clamping: safeRepCount))
            sqlite3_bind_text(updateStatement, 4, nextDate, -1, SQLITE_TRANSIENT)
            sqlite3_bind_int(updateStatement, 5, Int32(wordId))
            
            if sqlite3_step(updateStatement) != SQLITE_DONE {
                print("Failed to update SM-2 status for word \(wordId)")
            }
        }
        sqlite3_finalize(updateStatement)
    }
    
    public func resetWordSM2ForTesting(wordId: Int) {
        let query = "UPDATE words SET easiness_factor = 2.5, interval_days = 0, repetition_count = 0, next_review_date = NULL WHERE id = ?;"
        var stmt: OpaquePointer? = nil
        if sqlite3_prepare_v2(db, query, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_int(stmt, 1, Int32(wordId))
            _ = sqlite3_step(stmt)
        }
        sqlite3_finalize(stmt)
    }
    
    private func calculateNextReviewDate(afterDays days: Int) -> String {
        let safeDays = max(1, min(days, 36500))
        let calendar = Calendar.current
        let today = Date()
        guard let futureDate = calendar.date(byAdding: .day, value: safeDays, to: today) else {
            let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? today
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            return formatter.string(from: tomorrow)
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: futureDate)
    }
    
    // MARK: - Auto-Migration logic
    private func migrateDatabaseIfNeeded() {
        let columnsToAdd = [
            ("easiness_factor", "REAL DEFAULT 2.5"),
            ("interval_days", "INTEGER DEFAULT 0"),
            ("repetition_count", "INTEGER DEFAULT 0"),
            ("next_review_date", "TEXT"),
            ("level", "TEXT DEFAULT 'toeic_basic'"),
            ("difficulty", "INTEGER DEFAULT 1"),
            ("topic", "TEXT DEFAULT ''"),
            ("subtopic", "TEXT DEFAULT ''"),
            ("exam_tags", "TEXT DEFAULT 'TOEIC'"),
            ("part_of_speech", "TEXT DEFAULT ''")
        ]
        
        for (columnName, type) in columnsToAdd {
            if !columnExists(columnName: columnName, inTable: "words") {
                let alterQuery = "ALTER TABLE words ADD COLUMN \(columnName) \(type);"
                var errMsg: UnsafeMutablePointer<Int8>? = nil
                if sqlite3_exec(db, alterQuery, nil, nil, &errMsg) == SQLITE_OK {
                    print("Successfully migrated column: \(columnName)")
                } else {
                    if let error = errMsg {
                        print("Failed to add column \(columnName): \(String(cString: error))")
                        sqlite3_free(errMsg)
                    }
                }
            }
        }
    }
    
    private func columnExists(columnName: String, inTable tableName: String) -> Bool {
        let query = "PRAGMA table_info(\(tableName));"
        var statement: OpaquePointer? = nil
        var exists = false
        
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            while sqlite3_step(statement) == SQLITE_ROW {
                if let name = sqlite3_column_text(statement, 1) {
                    let nameStr = String(cString: name)
                    if nameStr.lowercased() == columnName.lowercased() {
                        exists = true
                        break
                    }
                 }
            }
        }
        sqlite3_finalize(statement)
        return exists
    }
    
    // MARK: - Legacy -ext anomalous word cleanup & migration
    public func cleanupExtWordsIfNeeded() {
        var extCount = 0
        let checkQuery = "SELECT COUNT(*) FROM words WHERE word LIKE '%-ext%';"
        var statement: OpaquePointer? = nil
        if sqlite3_prepare_v2(db, checkQuery, -1, &statement, nil) == SQLITE_OK {
            if sqlite3_step(statement) == SQLITE_ROW {
                extCount = Int(sqlite3_column_int(statement, 0))
            }
        }
        sqlite3_finalize(statement)
        
        guard extCount > 0 else { return }
        print("Detected \(extCount) legacy -ext anomalous records. Running safe migration...")
        
        // 1. Fetch any -ext words that had active learning records (learned == 1 or wrong_count > 0 or correct_count > 0)
        let queryLearned = "SELECT word, learned, learned_date, correct_count, wrong_count, easiness_factor, interval_days, repetition_count, next_review_date FROM words WHERE word LIKE '%-ext%' AND (learned = 1 OR wrong_count > 0 OR correct_count > 0);"
        var learnedExtWords: [(canonical: String, learned: Int, learnedDate: String?, correct: Int, wrong: Int, ef: Double, interval: Int, rep: Int, nextDate: String?)] = []
        
        if sqlite3_prepare_v2(db, queryLearned, -1, &statement, nil) == SQLITE_OK {
            while sqlite3_step(statement) == SQLITE_ROW {
                let w = String(cString: sqlite3_column_text(statement, 0)!)
                // Extract canonical word (strip -ext<digits>)
                let canonical = w.replacingOccurrences(of: #"-ext\d+$"#, with: "", options: .regularExpression)
                let l = Int(sqlite3_column_int(statement, 1))
                let ld = sqlite3_column_text(statement, 2).map { String(cString: $0) }
                let cc = Int(sqlite3_column_int(statement, 3))
                let wc = Int(sqlite3_column_int(statement, 4))
                let ef = sqlite3_column_double(statement, 5)
                let interval = Int(sqlite3_column_int(statement, 6))
                let rep = Int(sqlite3_column_int(statement, 7))
                let nrd = sqlite3_column_text(statement, 8).map { String(cString: $0) }
                learnedExtWords.append((canonical, l, ld, cc, wc, ef, interval, rep, nrd))
            }
        }
        sqlite3_finalize(statement)
        
        sqlite3_exec(db, "BEGIN TRANSACTION;", nil, nil, nil)
        
        // 2. Merge progress into canonical words if applicable
        for item in learnedExtWords {
            let mergeQuery = """
            UPDATE words SET 
                learned = MAX(learned, ?),
                learned_date = COALESCE(learned_date, ?),
                correct_count = correct_count + ?,
                wrong_count = wrong_count + ?,
                easiness_factor = CASE WHEN ? < easiness_factor THEN ? ELSE easiness_factor END,
                interval_days = MAX(interval_days, ?),
                repetition_count = MAX(repetition_count, ?),
                next_review_date = COALESCE(next_review_date, ?)
            WHERE word = ?;
            """
            var mergeStmt: OpaquePointer? = nil
            if sqlite3_prepare_v2(db, mergeQuery, -1, &mergeStmt, nil) == SQLITE_OK {
                let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
                sqlite3_bind_int(mergeStmt, 1, Int32(item.learned))
                if let ld = item.learnedDate { sqlite3_bind_text(mergeStmt, 2, ld, -1, SQLITE_TRANSIENT) } else { sqlite3_bind_null(mergeStmt, 2) }
                sqlite3_bind_int(mergeStmt, 3, Int32(item.correct))
                sqlite3_bind_int(mergeStmt, 4, Int32(item.wrong))
                sqlite3_bind_double(mergeStmt, 5, item.ef)
                sqlite3_bind_double(mergeStmt, 6, item.ef)
                sqlite3_bind_int(mergeStmt, 7, Int32(item.interval))
                sqlite3_bind_int(mergeStmt, 8, Int32(item.rep))
                if let nrd = item.nextDate { sqlite3_bind_text(mergeStmt, 9, nrd, -1, SQLITE_TRANSIENT) } else { sqlite3_bind_null(mergeStmt, 9) }
                sqlite3_bind_text(mergeStmt, 10, item.canonical, -1, SQLITE_TRANSIENT)
                
                sqlite3_step(mergeStmt)
            }
            sqlite3_finalize(mergeStmt)
        }
        
        // 3. Delete all -ext records from words table
        sqlite3_exec(db, "DELETE FROM words WHERE word LIKE '%-ext%';", nil, nil, nil)
        sqlite3_exec(db, "COMMIT;", nil, nil, nil)
        
        print("Successfully cleaned up -ext records and preserved all learning data.")
    }
    
    // MARK: - CSV Import & Migration Logic (v2)
    private func importToeicIfNeeded() {
        let vocabVersion = UserDefaults.standard.integer(forKey: "toeic_vocabulary_version")
        
        var tierCount = 0
        let queryString = "SELECT COUNT(*) FROM words WHERE level IN ('toeic_basic', 'toeic_advanced', 'toeic_gold');"
        var statement: OpaquePointer? = nil
        
        if sqlite3_prepare_v2(db, queryString, -1, &statement, nil) == SQLITE_OK {
            if sqlite3_step(statement) == SQLITE_ROW {
                tierCount = Int(sqlite3_column_int(statement, 0))
            }
        }
        sqlite3_finalize(statement)
        
        // Ensure all 3,600 TOEIC words are imported and metadata is enriched with version 3
        if vocabVersion < 3 || tierCount < 3600 {
            print("TOEIC vocabulary migration required (version: \(vocabVersion), 3-tier count: \(tierCount)). Importing toeic_3600.csv...")
            do {
                try importToeicVocabulary()
                migrateLegacyUserPreferences()
                UserDefaults.standard.set(3, forKey: "toeic_vocabulary_version")
                print("Successfully completed TOEIC vocabulary migration to version 3.")
            } catch {
                print("CRITICAL: TOEIC vocabulary migration failed: \(error). Rollback was performed; version flag remains \(vocabVersion).")
            }
        }
    }
    
    private func migrateLegacyUserPreferences() {
        // 1. Migrate user_level
        if let currentLevel = UserDefaults.standard.string(forKey: "user_level") {
            switch currentLevel {
            case "Beginner":
                UserDefaults.standard.set("toeic_basic", forKey: "user_level")
            case "Intermediate":
                UserDefaults.standard.set("toeic_advanced", forKey: "user_level")
            case "Advanced":
                UserDefaults.standard.set("toeic_gold", forKey: "user_level")
            default:
                break
            }
        }
        
        // 2. Migrate recommended starting level in PersonalizedOnboardingPreferences
        let recKey = "userRecommendedStartingLevel"
        if let recLevel = UserDefaults.standard.string(forKey: recKey) {
            switch recLevel {
            case "Beginner":
                UserDefaults.standard.set("toeic_basic", forKey: recKey)
            case "Intermediate":
                UserDefaults.standard.set("toeic_advanced", forKey: recKey)
            case "Advanced":
                UserDefaults.standard.set("toeic_gold", forKey: recKey)
            default:
                break
            }
        }
        
        // 3. Clear legacy daily words cache to avoid key mismatch on upgrade day
        let legacyLevels = ["Beginner", "Intermediate", "Advanced", "toeic_basic", "toeic_advanced", "toeic_gold"]
        for lvl in legacyLevels {
            UserDefaults.standard.removeObject(forKey: "\(kTodayWordsDatePrefix)\(lvl)")
            UserDefaults.standard.removeObject(forKey: "\(kTodayWordsIdsPrefix)\(lvl)")
        }
        
        print("Successfully migrated legacy user preferences and refreshed today words cache.")
    }
    
    public func importToeicVocabulary() throws {
        // Find toeic_3600.csv inside resources bundle with safe fallback to toeic_3000.csv
        guard let csvURL = Bundle.main.url(forResource: "toeic_3600", withExtension: "csv") ?? Bundle.main.url(forResource: "toeic_3000", withExtension: "csv") else {
            print("Could not find toeic_3600.csv or toeic_3000.csv in main bundle")
            throw NSError(domain: "DatabaseManager", code: 404, userInfo: [NSLocalizedDescriptionKey: "Could not find toeic_3600.csv in main bundle"])
        }
        
        let data = try String(contentsOf: csvURL, encoding: .utf8)
        let lines = data.components(separatedBy: .newlines)
        
        // Execute in single SQLite transaction for sub-second performance & atomicity
        if sqlite3_exec(db, "BEGIN TRANSACTION;", nil, nil, nil) != SQLITE_OK {
            let errMsg = db.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "Unknown error"
            throw NSError(domain: "DatabaseManager", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to begin transaction: \(errMsg)"])
        }
        
        var insertStmt: OpaquePointer? = nil
        var updateStmt: OpaquePointer? = nil
        
        do {
            // Phase 3.1 Migration: Merge redundant mechanical inflections into canonical lemmas with FULL SM-2 state preservation
            let mergePairs: [(inflection: String, canonical: String)] = [
                ("cooks", "cook"), ("cooked", "cook"), ("cooking", "cook"),
                ("stays", "stay"), ("stayed", "stay"), ("staying", "stay"),
                ("adds", "add"), ("added", "add"), ("adding", "add"),
                ("cars", "car"), ("cups", "cup"), ("meals", "meal"), ("seats", "seat"),
                ("fixes", "fix"), ("fixed", "fix"), ("drinks", "drink"), ("drinking", "drink"),
                ("delays", "delay"), ("delayed", "delay"), ("parks", "park"), ("parking", "park"),
                ("calls", "call"), ("hotels", "hotel"), ("trains", "train"),
                ("bags", "bag"), ("belts", "belt"), ("carts", "cart"), ("cuts", "cut"),
                ("deals", "deal"), ("desks", "desk"), ("dinners", "dinner"), ("dishes", "dish"),
                ("doors", "door"), ("drops", "drop"), ("eating", "eat"), ("ended", "end"),
                ("facts", "fact"), ("fails", "fail"), ("feels", "feel"), ("flights", "flight"),
                ("flying", "fly"), ("forms", "form"), ("gets", "get"), ("gifts", "gift")
            ]
            
            for pair in mergePairs {
                let transferQuery = """
                UPDATE words SET 
                    learned = MAX(learned, (SELECT learned FROM words WHERE word = '\(pair.inflection)')),
                    learned_date = COALESCE(learned_date, (SELECT learned_date FROM words WHERE word = '\(pair.inflection)')),
                    wrong_count = MAX(wrong_count, (SELECT wrong_count FROM words WHERE word = '\(pair.inflection)')),
                    correct_count = correct_count + (SELECT correct_count FROM words WHERE word = '\(pair.inflection)'),
                    easiness_factor = CASE 
                        WHEN learned = 0 AND (SELECT learned FROM words WHERE word = '\(pair.inflection)') = 1 
                            THEN (SELECT easiness_factor FROM words WHERE word = '\(pair.inflection)')
                        WHEN learned = 1 AND (SELECT learned FROM words WHERE word = '\(pair.inflection)') = 1 AND (SELECT repetition_count FROM words WHERE word = '\(pair.inflection)') > repetition_count
                            THEN (SELECT easiness_factor FROM words WHERE word = '\(pair.inflection)')
                        ELSE easiness_factor
                    END,
                    interval_days = CASE 
                        WHEN learned = 0 AND (SELECT learned FROM words WHERE word = '\(pair.inflection)') = 1 
                            THEN (SELECT interval_days FROM words WHERE word = '\(pair.inflection)')
                        WHEN learned = 1 AND (SELECT learned FROM words WHERE word = '\(pair.inflection)') = 1 AND (SELECT repetition_count FROM words WHERE word = '\(pair.inflection)') > repetition_count
                            THEN (SELECT interval_days FROM words WHERE word = '\(pair.inflection)')
                        ELSE interval_days
                    END,
                    repetition_count = CASE 
                        WHEN learned = 0 AND (SELECT learned FROM words WHERE word = '\(pair.inflection)') = 1 
                            THEN (SELECT repetition_count FROM words WHERE word = '\(pair.inflection)')
                        WHEN learned = 1 AND (SELECT learned FROM words WHERE word = '\(pair.inflection)') = 1 AND (SELECT repetition_count FROM words WHERE word = '\(pair.inflection)') > repetition_count
                            THEN (SELECT repetition_count FROM words WHERE word = '\(pair.inflection)')
                        ELSE repetition_count
                    END,
                    next_review_date = CASE
                        WHEN next_review_date IS NULL 
                            THEN (SELECT next_review_date FROM words WHERE word = '\(pair.inflection)')
                        WHEN (SELECT next_review_date FROM words WHERE word = '\(pair.inflection)') IS NOT NULL 
                            THEN MIN(next_review_date, (SELECT next_review_date FROM words WHERE word = '\(pair.inflection)'))
                        ELSE next_review_date
                    END
                WHERE word = '\(pair.canonical)' AND EXISTS (SELECT 1 FROM words WHERE word = '\(pair.inflection)');
                """
                if sqlite3_exec(db, transferQuery, nil, nil, nil) != SQLITE_OK {
                    let errMsg = db.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "Unknown error"
                    throw NSError(domain: "DatabaseManager", code: 501, userInfo: [NSLocalizedDescriptionKey: "Failed transfer for \(pair.inflection): \(errMsg)"])
                }
                
                if sqlite3_exec(db, "DELETE FROM words WHERE word = '\(pair.inflection)';", nil, nil, nil) != SQLITE_OK {
                    let errMsg = db.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "Unknown error"
                    throw NSError(domain: "DatabaseManager", code: 502, userInfo: [NSLocalizedDescriptionKey: "Failed delete for \(pair.inflection): \(errMsg)"])
                }
            }
            
            // Phase 3.1 Migration: Remove outdated non-TOEIC candidate words
            let removeWords = [
                "genocide", "insurgent", "weaponry", "terrorism", "abortion",
                "kidnap", "self-defense", "fridays", "jumped", "leaves", "hello", "okay",
                "terrorist"
            ]
            for rw in removeWords {
                if sqlite3_exec(db, "DELETE FROM words WHERE word = '\(rw)';", nil, nil, nil) != SQLITE_OK {
                    let errMsg = db.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "Unknown error"
                    throw NSError(domain: "DatabaseManager", code: 503, userInfo: [NSLocalizedDescriptionKey: "Failed delete for \(rw): \(errMsg)"])
                }
            }
            
            let insertStatementString = """
            INSERT OR IGNORE INTO words (word, phonetic, translation, example, example_translation, level, difficulty, topic, subtopic, exam_tags, part_of_speech)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
            """
            let updateStatementString = """
            UPDATE words SET level = ?, difficulty = ?, topic = ?, subtopic = ?, exam_tags = ?, part_of_speech = ?, phonetic = ?, translation = ?, example = ?, example_translation = ? WHERE word = ?;
            """
            
            guard sqlite3_prepare_v2(db, insertStatementString, -1, &insertStmt, nil) == SQLITE_OK,
                  sqlite3_prepare_v2(db, updateStatementString, -1, &updateStmt, nil) == SQLITE_OK else {
                let errMsg = db.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "Unknown error"
                throw NSError(domain: "DatabaseManager", code: 504, userInfo: [NSLocalizedDescriptionKey: "Failed to prepare insert/update statement: \(errMsg)"])
            }
            
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            
            var count = 0
            for (index, line) in lines.enumerated() {
                if index == 0 || line.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    continue // Skip header and empty lines
                }
                
                let fields = parseCSVRow(line)
                if fields.count >= 6 {
                    let word = fields[0]
                    let phonetic = fields[1]
                    let translation = fields[2]
                    let example = fields[3]
                    let exampleTranslation = fields[4]
                    let level = fields[5]
                    let difficulty = fields.count >= 11 ? (Int(fields[6]) ?? 1) : 1
                    let topic = fields.count >= 11 ? fields[7] : ""
                    let subtopic = fields.count >= 11 ? fields[8] : ""
                    let examTags = fields.count >= 11 ? fields[9] : "TOEIC"
                    let pos = fields.count >= 11 ? fields[10] : ""
                    
                    if let stmt = insertStmt {
                        sqlite3_bind_text(stmt, 1, word, -1, SQLITE_TRANSIENT)
                        sqlite3_bind_text(stmt, 2, phonetic, -1, SQLITE_TRANSIENT)
                        sqlite3_bind_text(stmt, 3, translation, -1, SQLITE_TRANSIENT)
                        sqlite3_bind_text(stmt, 4, example, -1, SQLITE_TRANSIENT)
                        sqlite3_bind_text(stmt, 5, exampleTranslation, -1, SQLITE_TRANSIENT)
                        sqlite3_bind_text(stmt, 6, level, -1, SQLITE_TRANSIENT)
                        sqlite3_bind_int(stmt, 7, Int32(difficulty))
                        sqlite3_bind_text(stmt, 8, topic, -1, SQLITE_TRANSIENT)
                        sqlite3_bind_text(stmt, 9, subtopic, -1, SQLITE_TRANSIENT)
                        sqlite3_bind_text(stmt, 10, examTags, -1, SQLITE_TRANSIENT)
                        sqlite3_bind_text(stmt, 11, pos, -1, SQLITE_TRANSIENT)
                        _ = sqlite3_step(stmt)
                        sqlite3_reset(stmt)
                    }
                    
                    if let stmt = updateStmt {
                        sqlite3_bind_text(stmt, 1, level, -1, SQLITE_TRANSIENT)
                        sqlite3_bind_int(stmt, 2, Int32(difficulty))
                        sqlite3_bind_text(stmt, 3, topic, -1, SQLITE_TRANSIENT)
                        sqlite3_bind_text(stmt, 4, subtopic, -1, SQLITE_TRANSIENT)
                        sqlite3_bind_text(stmt, 5, examTags, -1, SQLITE_TRANSIENT)
                        sqlite3_bind_text(stmt, 6, pos, -1, SQLITE_TRANSIENT)
                        sqlite3_bind_text(stmt, 7, phonetic, -1, SQLITE_TRANSIENT)
                        sqlite3_bind_text(stmt, 8, translation, -1, SQLITE_TRANSIENT)
                        sqlite3_bind_text(stmt, 9, example, -1, SQLITE_TRANSIENT)
                        sqlite3_bind_text(stmt, 10, exampleTranslation, -1, SQLITE_TRANSIENT)
                        sqlite3_bind_text(stmt, 11, word, -1, SQLITE_TRANSIENT)
                        _ = sqlite3_step(stmt)
                        sqlite3_reset(stmt)
                    }
                    
                    count += 1
                }
            }
            
            if let stmt = insertStmt { sqlite3_finalize(stmt) }
            if let stmt = updateStmt { sqlite3_finalize(stmt) }
            insertStmt = nil
            updateStmt = nil
            
            if sqlite3_exec(db, "COMMIT;", nil, nil, nil) != SQLITE_OK {
                let errMsg = db.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "Unknown error"
                throw NSError(domain: "DatabaseManager", code: 505, userInfo: [NSLocalizedDescriptionKey: "Failed to commit transaction: \(errMsg)"])
            }
            print("Successfully imported/enriched \(count) TOEIC words in single batch transaction.")
        } catch {
            if let stmt = insertStmt { sqlite3_finalize(stmt) }
            if let stmt = updateStmt { sqlite3_finalize(stmt) }
            sqlite3_exec(db, "ROLLBACK;", nil, nil, nil)
            print("CRITICAL: TOEIC migration failed, transaction rolled back cleanly: \(error)")
            throw error
        }
    }
    
    private func parseCSVRow(_ line: String) -> [String] {
        var result: [String] = []
        var currentField = ""
        var inQuotes = false
        
        let chars = Array(line)
        var i = 0
        while i < chars.count {
            let char = chars[i]
            if char == "\"" {
                inQuotes.toggle()
            } else if char == "," && !inQuotes {
                result.append(currentField.trimmingCharacters(in: .whitespacesAndNewlines))
                currentField = ""
            } else {
                currentField.append(char)
            }
            i += 1
        }
        result.append(currentField.trimmingCharacters(in: .whitespacesAndNewlines))
        return result
    }
    
    // MARK: - Statistics
    public struct Statistics {
        public let totalWords: Int
        public let learnedWords: Int
        public let errorWords: Int
        public let accuracy: Double
        public let reviewDueCount: Int
    }
    
    public func getStatistics() -> Statistics {
        var total = 0
        var learned = 0
        var errors = 0
        var totalCorrect = 0
        var totalWrong = 0
        
        var statement: OpaquePointer? = nil
        
        // Total words
        if sqlite3_prepare_v2(db, "SELECT COUNT(*) FROM words;", -1, &statement, nil) == SQLITE_OK {
            if sqlite3_step(statement) == SQLITE_ROW {
                total = Int(sqlite3_column_int(statement, 0))
            }
        }
        sqlite3_finalize(statement)
        
        // Learned words
        if sqlite3_prepare_v2(db, "SELECT COUNT(*) FROM words WHERE learned = 1;", -1, &statement, nil) == SQLITE_OK {
            if sqlite3_step(statement) == SQLITE_ROW {
                learned = Int(sqlite3_column_int(statement, 0))
            }
        }
        sqlite3_finalize(statement)
        
        // Error words
        if sqlite3_prepare_v2(db, "SELECT COUNT(*) FROM words WHERE wrong_count > 0;", -1, &statement, nil) == SQLITE_OK {
            if sqlite3_step(statement) == SQLITE_ROW {
                errors = Int(sqlite3_column_int(statement, 0))
            }
        }
        sqlite3_finalize(statement)
        
        // Accuracy calculation
        if sqlite3_prepare_v2(db, "SELECT SUM(correct_count), SUM(wrong_count) FROM words;", -1, &statement, nil) == SQLITE_OK {
            if sqlite3_step(statement) == SQLITE_ROW {
                totalCorrect = Int(sqlite3_column_int(statement, 0))
                totalWrong = Int(sqlite3_column_int(statement, 1))
            }
        }
        sqlite3_finalize(statement)
        
        let totalAttempts = totalCorrect + totalWrong
        let accuracy = totalAttempts > 0 ? (Double(totalCorrect) / Double(totalAttempts)) * 100.0 : 0.0
        
        let reviewDue = getReviewDueCount()
        
        return Statistics(
            totalWords: total,
            learnedWords: learned,
            errorWords: errors,
            accuracy: accuracy,
            reviewDueCount: reviewDue
        )
    }
    
    // MARK: - User Saved Words (Personal Collection & Isolated SM-2)
    
    @discardableResult
    public func saveUserWord(
        word: String,
        phonetic: String = "",
        translation: String = "",
        sourceSentence: String = "",
        sourceTranslation: String = "",
        toeicWordId: Int? = nil,
        isToeicWord: Bool = false
    ) -> UserSavedWord? {
        let trimmedWord = word.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedWord.isEmpty else { return nil }
        
        // 1. Prevent duplicate collection (case-insensitive check)
        let checkQuery = "SELECT id, word, phonetic, translation, source_sentence, source_translation, toeic_word_id, is_toeic_word, easiness_factor, interval_days, repetition_count, next_review_date, correct_count, wrong_count, created_at FROM user_saved_words WHERE LOWER(word) = LOWER(?);"
        var statement: OpaquePointer? = nil
        if sqlite3_prepare_v2(db, checkQuery, -1, &statement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            sqlite3_bind_text(statement, 1, trimmedWord, -1, SQLITE_TRANSIENT)
            if sqlite3_step(statement) == SQLITE_ROW {
                let existing = parseUserSavedWord(statement: statement!)
                sqlite3_finalize(statement)
                return existing
            }
        }
        sqlite3_finalize(statement)
        
        // 2. Insert new saved word
        let today = getTodayDateString()
        let nowString = ISO8601DateFormatter().string(from: Date())
        let insertQuery = """
        INSERT INTO user_saved_words (
            word, phonetic, translation, source_sentence, source_translation, 
            toeic_word_id, is_toeic_word, easiness_factor, interval_days, 
            repetition_count, next_review_date, correct_count, wrong_count, created_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, 2.5, 0, 0, ?, 0, 0, ?)
        ON CONFLICT(word) DO UPDATE SET
            phonetic = excluded.phonetic,
            translation = excluded.translation,
            source_sentence = excluded.source_sentence,
            source_translation = excluded.source_translation,
            toeic_word_id = excluded.toeic_word_id,
            is_toeic_word = excluded.is_toeic_word;
        """
        
        if sqlite3_prepare_v2(db, insertQuery, -1, &statement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            sqlite3_bind_text(statement, 1, trimmedWord, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 2, phonetic, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 3, translation, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 4, sourceSentence, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 5, sourceTranslation, -1, SQLITE_TRANSIENT)
            if let tId = toeicWordId {
                sqlite3_bind_int(statement, 6, Int32(tId))
            } else {
                sqlite3_bind_null(statement, 6)
            }
            sqlite3_bind_int(statement, 7, isToeicWord ? 1 : 0)
            sqlite3_bind_text(statement, 8, today, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 9, nowString, -1, SQLITE_TRANSIENT)
            
            if sqlite3_step(statement) == SQLITE_DONE {
                var lastId = Int(sqlite3_last_insert_rowid(db))
                sqlite3_finalize(statement)
                if lastId <= 0 {
                    let fetchQuery = "SELECT id FROM user_saved_words WHERE LOWER(word) = LOWER(?);"
                    var idStmt: OpaquePointer? = nil
                    if sqlite3_prepare_v2(db, fetchQuery, -1, &idStmt, nil) == SQLITE_OK {
                        sqlite3_bind_text(idStmt, 1, trimmedWord, -1, SQLITE_TRANSIENT)
                        if sqlite3_step(idStmt) == SQLITE_ROW {
                            lastId = Int(sqlite3_column_int(idStmt, 0))
                        }
                    }
                    sqlite3_finalize(idStmt)
                }
                return UserSavedWord(
                    id: lastId,
                    word: trimmedWord,
                    phonetic: phonetic,
                    translation: translation,
                    sourceSentence: sourceSentence,
                    sourceTranslation: sourceTranslation,
                    toeicWordId: toeicWordId,
                    isToeicWord: isToeicWord,
                    easinessFactor: 2.5,
                    intervalDays: 0,
                    repetitionCount: 0,
                    nextReviewDate: today,
                    correctCount: 0,
                    wrongCount: 0,
                    createdAt: nowString
                )
            }
        }
        sqlite3_finalize(statement)
        return nil
    }
    
    @discardableResult
    public func removeUserSavedWord(id: Int) -> Bool {
        let deleteQuery = "DELETE FROM user_saved_words WHERE id = ?;"
        var statement: OpaquePointer? = nil
        var success = false
        if sqlite3_prepare_v2(db, deleteQuery, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_int(statement, 1, Int32(id))
            success = (sqlite3_step(statement) == SQLITE_DONE)
        }
        sqlite3_finalize(statement)
        return success
    }
    
    @discardableResult
    public func removeUserSavedWord(word: String) -> Bool {
        let trimmedWord = word.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedWord.isEmpty else { return false }
        let deleteQuery = "DELETE FROM user_saved_words WHERE LOWER(word) = LOWER(?);"
        var statement: OpaquePointer? = nil
        var success = false
        if sqlite3_prepare_v2(db, deleteQuery, -1, &statement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            sqlite3_bind_text(statement, 1, trimmedWord, -1, SQLITE_TRANSIENT)
            success = (sqlite3_step(statement) == SQLITE_DONE)
        }
        sqlite3_finalize(statement)
        return success
    }
    
    public func isWordSaved(word: String) -> Bool {
        let trimmedWord = word.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedWord.isEmpty else { return false }
        let query = "SELECT COUNT(*) FROM user_saved_words WHERE LOWER(word) = LOWER(?);"
        var statement: OpaquePointer? = nil
        var count = 0
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            sqlite3_bind_text(statement, 1, trimmedWord, -1, SQLITE_TRANSIENT)
            if sqlite3_step(statement) == SQLITE_ROW {
                count = Int(sqlite3_column_int(statement, 0))
            }
        }
        sqlite3_finalize(statement)
        return count > 0
    }
    
    public func getAllSavedWords() -> [UserSavedWord] {
        let query = "SELECT id, word, phonetic, translation, source_sentence, source_translation, toeic_word_id, is_toeic_word, easiness_factor, interval_days, repetition_count, next_review_date, correct_count, wrong_count, created_at FROM user_saved_words ORDER BY id DESC;"
        return fetchUserSavedWords(query: query)
    }
    
    public func searchSavedWords(query: String) -> [UserSavedWord] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return getAllSavedWords() }
        let pattern = "%\(trimmed)%"
        let sql = """
        SELECT id, word, phonetic, translation, source_sentence, source_translation, toeic_word_id, is_toeic_word, easiness_factor, interval_days, repetition_count, next_review_date, correct_count, wrong_count, created_at 
        FROM user_saved_words 
        WHERE word LIKE ? OR translation LIKE ? OR source_sentence LIKE ? 
        ORDER BY id DESC;
        """
        var statement: OpaquePointer? = nil
        var results: [UserSavedWord] = []
        if sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            sqlite3_bind_text(statement, 1, pattern, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 2, pattern, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 3, pattern, -1, SQLITE_TRANSIENT)
            while sqlite3_step(statement) == SQLITE_ROW {
                results.append(parseUserSavedWord(statement: statement!))
            }
        }
        sqlite3_finalize(statement)
        return results
    }
    
    public func getSavedWordsDueForReview() -> [UserSavedWord] {
        let today = getTodayDateString()
        let query = "SELECT id, word, phonetic, translation, source_sentence, source_translation, toeic_word_id, is_toeic_word, easiness_factor, interval_days, repetition_count, next_review_date, correct_count, wrong_count, created_at FROM user_saved_words WHERE next_review_date <= ? ORDER BY next_review_date ASC, id ASC;"
        var statement: OpaquePointer? = nil
        var results: [UserSavedWord] = []
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            sqlite3_bind_text(statement, 1, today, -1, SQLITE_TRANSIENT)
            while sqlite3_step(statement) == SQLITE_ROW {
                results.append(parseUserSavedWord(statement: statement!))
            }
        }
        sqlite3_finalize(statement)
        return results
    }
    
    public func getSavedWordsDueCount() -> Int {
        let today = getTodayDateString()
        let query = "SELECT COUNT(*) FROM user_saved_words WHERE next_review_date <= ?;"
        var statement: OpaquePointer? = nil
        var count = 0
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            sqlite3_bind_text(statement, 1, today, -1, SQLITE_TRANSIENT)
            if sqlite3_step(statement) == SQLITE_ROW {
                count = Int(sqlite3_column_int(statement, 0))
            }
        }
        sqlite3_finalize(statement)
        return count
    }
    
    @discardableResult
    public func updateUserSavedWordSM2(savedWordId: Int, isCorrect: Bool) -> UserSavedWord? {
        var ef = 2.5
        var interval = 0
        var repCount = 0
        
        let selectQuery = "SELECT easiness_factor, interval_days, repetition_count FROM user_saved_words WHERE id = ?;"
        var selectStatement: OpaquePointer? = nil
        if sqlite3_prepare_v2(db, selectQuery, -1, &selectStatement, nil) == SQLITE_OK {
            sqlite3_bind_int(selectStatement, 1, Int32(savedWordId))
            if sqlite3_step(selectStatement) == SQLITE_ROW {
                let col0 = sqlite3_column_double(selectStatement, 0)
                ef = col0 > 0 && col0.isFinite ? col0 : 2.5
                interval = Int(sqlite3_column_int(selectStatement, 1))
                repCount = Int(sqlite3_column_int(selectStatement, 2))
            }
        }
        sqlite3_finalize(selectStatement)
        
        // Exact SM-2 algorithm matching standard:
        let q = isCorrect ? 4 : 1
        if q < 3 {
            repCount = 0
            interval = 1
        } else {
            if repCount <= 0 {
                interval = 1
            } else if repCount == 1 {
                interval = 6
            } else {
                let rawInterval = Double(max(1, interval)) * ef
                interval = rawInterval.isFinite ? Int(round(rawInterval)) : 6
            }
            repCount += 1
        }
        
        let qDouble = Double(q)
        ef = ef + (0.1 - (5.0 - qDouble) * (0.08 + (5.0 - qDouble) * 0.02))
        if ef < 1.3 {
            ef = 1.3
        }
        
        let safeInterval = max(1, min(interval, 36500))
        let safeRepCount = max(0, min(repCount, 10000))
        let nextDate = calculateNextReviewDate(afterDays: safeInterval)
        
        let updateQuery = """
        UPDATE user_saved_words SET 
            easiness_factor = ?, 
            interval_days = ?, 
            repetition_count = ?, 
            next_review_date = ?,
            correct_count = correct_count + ?,
            wrong_count = wrong_count + ?
        WHERE id = ?;
        """
        var updateStatement: OpaquePointer? = nil
        if sqlite3_prepare_v2(db, updateQuery, -1, &updateStatement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            sqlite3_bind_double(updateStatement, 1, ef)
            sqlite3_bind_int(updateStatement, 2, Int32(clamping: safeInterval))
            sqlite3_bind_int(updateStatement, 3, Int32(clamping: safeRepCount))
            sqlite3_bind_text(updateStatement, 4, nextDate, -1, SQLITE_TRANSIENT)
            sqlite3_bind_int(updateStatement, 5, isCorrect ? 1 : 0)
            sqlite3_bind_int(updateStatement, 6, isCorrect ? 0 : 1)
            sqlite3_bind_int(updateStatement, 7, Int32(savedWordId))
            
            if sqlite3_step(updateStatement) != SQLITE_DONE {
                print("Failed to update SM-2 for user saved word \(savedWordId)")
            }
        }
        sqlite3_finalize(updateStatement)
        
        // Return updated word
        let fetchQuery = "SELECT id, word, phonetic, translation, source_sentence, source_translation, toeic_word_id, is_toeic_word, easiness_factor, interval_days, repetition_count, next_review_date, correct_count, wrong_count, created_at FROM user_saved_words WHERE id = ?;"
        var fetchStatement: OpaquePointer? = nil
        if sqlite3_prepare_v2(db, fetchQuery, -1, &fetchStatement, nil) == SQLITE_OK {
            sqlite3_bind_int(fetchStatement, 1, Int32(savedWordId))
            if sqlite3_step(fetchStatement) == SQLITE_ROW {
                let updated = parseUserSavedWord(statement: fetchStatement!)
                sqlite3_finalize(fetchStatement)
                return updated
            }
        }
        sqlite3_finalize(fetchStatement)
        return nil
    }
    
    // MARK: - Photo Translation History
    
    @discardableResult
    public func addPhotoTranslationHistory(originalText: String, translatedText: String) -> PhotoTranslationHistoryItem? {
        let trimmedOrig = originalText.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedTrans = translatedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedOrig.isEmpty else { return nil }
        
        let nowString = ISO8601DateFormatter().string(from: Date())
        let insertQuery = "INSERT INTO photo_translation_history (original_text, translated_text, created_at) VALUES (?, ?, ?);"
        var statement: OpaquePointer? = nil
        if sqlite3_prepare_v2(db, insertQuery, -1, &statement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            sqlite3_bind_text(statement, 1, trimmedOrig, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 2, trimmedTrans, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 3, nowString, -1, SQLITE_TRANSIENT)
            
            if sqlite3_step(statement) == SQLITE_DONE {
                let lastId = Int(sqlite3_last_insert_rowid(db))
                sqlite3_finalize(statement)
                return PhotoTranslationHistoryItem(
                    id: lastId,
                    originalText: trimmedOrig,
                    translatedText: trimmedTrans,
                    createdAt: nowString
                )
            }
        }
        sqlite3_finalize(statement)
        return nil
    }
    
    public func getPhotoTranslationHistory() -> [PhotoTranslationHistoryItem] {
        let query = "SELECT id, original_text, translated_text, created_at FROM photo_translation_history ORDER BY id DESC;"
        var statement: OpaquePointer? = nil
        var items: [PhotoTranslationHistoryItem] = []
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            while sqlite3_step(statement) == SQLITE_ROW {
                let id = Int(sqlite3_column_int(statement, 0))
                let orig = String(cString: sqlite3_column_text(statement, 1))
                let trans = String(cString: sqlite3_column_text(statement, 2))
                let date = String(cString: sqlite3_column_text(statement, 3))
                items.append(PhotoTranslationHistoryItem(id: id, originalText: orig, translatedText: trans, createdAt: date))
            }
        }
        sqlite3_finalize(statement)
        return items
    }
    
    @discardableResult
    public func deletePhotoTranslationHistory(id: Int) -> Bool {
        let query = "DELETE FROM photo_translation_history WHERE id = ?;"
        var statement: OpaquePointer? = nil
        var success = false
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_int(statement, 1, Int32(id))
            success = (sqlite3_step(statement) == SQLITE_DONE)
        }
        sqlite3_finalize(statement)
        return success
    }
    
    @discardableResult
    public func clearAllPhotoTranslationHistory() -> Bool {
        let query = "DELETE FROM photo_translation_history;"
        var errMsg: UnsafeMutablePointer<Int8>? = nil
        return sqlite3_exec(db, query, nil, nil, &errMsg) == SQLITE_OK
    }
    
    private func fetchUserSavedWords(query: String) -> [UserSavedWord] {
        var statement: OpaquePointer? = nil
        var words: [UserSavedWord] = []
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            while sqlite3_step(statement) == SQLITE_ROW {
                words.append(parseUserSavedWord(statement: statement!))
            }
        }
        sqlite3_finalize(statement)
        return words
    }
    
    private func parseUserSavedWord(statement: OpaquePointer) -> UserSavedWord {
        let id = Int(sqlite3_column_int(statement, 0))
        let word = String(cString: sqlite3_column_text(statement, 1))
        let phonetic = sqlite3_column_text(statement, 2).map { String(cString: $0) } ?? ""
        let translation = sqlite3_column_text(statement, 3).map { String(cString: $0) } ?? ""
        let srcSent = sqlite3_column_text(statement, 4).map { String(cString: $0) } ?? ""
        let srcTrans = sqlite3_column_text(statement, 5).map { String(cString: $0) } ?? ""
        
        var toeicId: Int? = nil
        if sqlite3_column_type(statement, 6) != SQLITE_NULL {
            toeicId = Int(sqlite3_column_int(statement, 6))
        }
        let isToeic = sqlite3_column_int(statement, 7) == 1
        let ef = sqlite3_column_double(statement, 8)
        let interval = Int(sqlite3_column_int(statement, 9))
        let rep = Int(sqlite3_column_int(statement, 10))
        let nextReview = sqlite3_column_text(statement, 11).map { String(cString: $0) } ?? ""
        let correct = Int(sqlite3_column_int(statement, 12))
        let wrong = Int(sqlite3_column_int(statement, 13))
        let createdAt = sqlite3_column_text(statement, 14).map { String(cString: $0) } ?? ""
        
        return UserSavedWord(
            id: id,
            word: word,
            phonetic: phonetic,
            translation: translation,
            sourceSentence: srcSent,
            sourceTranslation: srcTrans,
            toeicWordId: toeicId,
            isToeicWord: isToeic,
            easinessFactor: ef,
            intervalDays: interval,
            repetitionCount: rep,
            nextReviewDate: nextReview,
            correctCount: correct,
            wrongCount: wrong,
            createdAt: createdAt
        )
    }
    
    // MARK: - Phase 14: Vocabulary Examples & Search Integration
    
    public func migrateVocabularyExamplesIfNeeded() {
        let createTable = """
        CREATE TABLE IF NOT EXISTS vocabulary_examples(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            word_id INTEGER NOT NULL,
            english_sentence TEXT NOT NULL,
            chinese_translation TEXT NOT NULL,
            difficulty_level INTEGER DEFAULT 1,
            category TEXT DEFAULT 'general',
            created_at TEXT DEFAULT CURRENT_TIMESTAMP,
            UNIQUE(word_id, english_sentence)
        );
        CREATE INDEX IF NOT EXISTS idx_vocab_examples_word_id ON vocabulary_examples(word_id);

        CREATE TABLE IF NOT EXISTS content_versions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            version_code TEXT NOT NULL UNIQUE,
            version_name TEXT NOT NULL,
            release_date TEXT NOT NULL,
            notes TEXT DEFAULT '',
            is_current INTEGER DEFAULT 1,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP
        );

        CREATE TABLE IF NOT EXISTS toeic_content_items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            content_id TEXT NOT NULL UNIQUE,
            content_category TEXT NOT NULL,
            content_version TEXT NOT NULL DEFAULT '2026.12',
            release_date TEXT NOT NULL DEFAULT '2026-12-01',
            access_level TEXT NOT NULL DEFAULT 'free',
            is_new INTEGER DEFAULT 0,
            title TEXT NOT NULL,
            metadata_json TEXT DEFAULT ''
        );
        CREATE INDEX IF NOT EXISTS idx_toeic_content_cat_ver ON toeic_content_items(content_category, content_version);
        """
        _ = sqlite3_exec(db, createTable, nil, nil, nil)
        
        let populateQuery = """
        INSERT OR IGNORE INTO vocabulary_examples (word_id, english_sentence, chinese_translation, difficulty_level, category)
        SELECT id, example, example_translation, difficulty, topic 
        FROM words 
        WHERE example IS NOT NULL AND TRIM(example) != '';
        """
        _ = sqlite3_exec(db, populateQuery, nil, nil, nil)
    }
    
    public func getExamples(forWordId wordId: Int) -> [VocabularyExample] {
        var list: [VocabularyExample] = []
        let query = "SELECT id, word_id, english_sentence, chinese_translation, difficulty_level, category FROM vocabulary_examples WHERE word_id = ? ORDER BY id ASC;"
        var statement: OpaquePointer? = nil
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            sqlite3_bind_int(statement, 1, Int32(wordId))
            while sqlite3_step(statement) == SQLITE_ROW {
                let id = Int(sqlite3_column_int(statement, 0))
                let wId = Int(sqlite3_column_int(statement, 1))
                let sentence = sqlite3_column_text(statement, 2).flatMap { String(cString: $0) } ?? ""
                let translation = sqlite3_column_text(statement, 3).flatMap { String(cString: $0) } ?? ""
                let difficulty = Int(sqlite3_column_int(statement, 4))
                let category = sqlite3_column_text(statement, 5).flatMap { String(cString: $0) } ?? "general"
                
                list.append(VocabularyExample(
                    id: id,
                    wordId: wId,
                    englishSentence: sentence,
                    chineseTranslation: translation,
                    difficultyLevel: difficulty,
                    category: category
                ))
            }
        }
        sqlite3_finalize(statement)
        return list
    }
    
    public func getExample(forWord word: String) -> VocabularyExample? {
        guard let found = findWord(byText: word) else { return nil }
        if let firstExample = getExamples(forWordId: found.id).first {
            return firstExample
        }
        if !found.example.isEmpty {
            return VocabularyExample(
                id: found.id,
                wordId: found.id,
                englishSentence: found.example,
                chineseTranslation: found.exampleTranslation,
                difficultyLevel: found.difficulty,
                category: found.topic
            )
        }
        return nil
    }
    
    @discardableResult
    public func insertExample(
        wordId: Int,
        englishSentence: String,
        chineseTranslation: String,
        difficultyLevel: Int = 1,
        category: String = "general"
    ) -> Bool {
        let insertQuery = """
        INSERT OR IGNORE INTO vocabulary_examples (word_id, english_sentence, chinese_translation, difficulty_level, category)
        VALUES (?, ?, ?, ?, ?);
        """
        var statement: OpaquePointer? = nil
        var success = false
        if sqlite3_prepare_v2(db, insertQuery, -1, &statement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            sqlite3_bind_int(statement, 1, Int32(wordId))
            sqlite3_bind_text(statement, 2, englishSentence, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 3, chineseTranslation, -1, SQLITE_TRANSIENT)
            sqlite3_bind_int(statement, 4, Int32(difficultyLevel))
            sqlite3_bind_text(statement, 5, category, -1, SQLITE_TRANSIENT)
            
            if sqlite3_step(statement) == SQLITE_DONE {
                success = true
            }
        }
        sqlite3_finalize(statement)
        return success
    }
    
    public func findWord(byText text: String) -> Word? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return nil }
        return fetchWords(query: "SELECT \(SELECT_FIELDS) FROM words WHERE LOWER(word) = ? LIMIT 1;", bindings: [trimmed]).first
    }
    
    // MARK: - Phase 15: Content Version Schema Migration
    
    public func migrateContentVersionSchemaIfNeeded() {
        // Register current version into content_versions
        let insertVersionQuery = """
        INSERT OR IGNORE INTO content_versions (version_code, version_name, release_date, notes, is_current)
        VALUES ('2026.12', '2026 年 12 月版本', '2026-12-01', 'Initial December 2026 release with 3600 vocabulary, Part 1~4 listening, Part 5~7 reading, and example sentences.', 1);
        """
        sqlite3_exec(db, insertVersionQuery, nil, nil, nil)
        
        // Seed base content catalog items (all is_new = 0 to prevent bogus NEW labels)
        let defaultItems: [(id: String, title: String, category: String, accessLevel: String)] = [
            ("vocab_3600_bank", "3,600 核心商務多益單字", "vocabulary", "free"),
            ("listening_part1_4", "TOEIC 聽力 Part 1~4 精選教材", "listening", "free"),
            ("reading_part5_7_100", "TOEIC 閱讀 100 題擬真測驗", "reading", "share_unlocked"),
            ("vocab_examples_pool", "TOEIC 單字商務情境例句庫", "example", "free")
        ]
        
        for item in defaultItems {
            insertContentItem(
                contentId: item.id,
                title: item.title,
                category: item.category,
                version: "2026.12",
                releaseDate: "2026-12-01",
                accessLevel: item.accessLevel,
                isNew: false
            )
        }
    }
    
    public func getCurrentContentVersion() -> (code: String, name: String, releaseDate: String) {
        let query = "SELECT version_code, version_name, release_date FROM content_versions WHERE is_current = 1 LIMIT 1;"
        var statement: OpaquePointer? = nil
        var result = (code: "2026.12", name: "2026 年 12 月版本", releaseDate: "2026-12-01")
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            if sqlite3_step(statement) == SQLITE_ROW {
                if let cCode = sqlite3_column_text(statement, 0),
                   let cName = sqlite3_column_text(statement, 1),
                   let cDate = sqlite3_column_text(statement, 2) {
                    result = (String(cString: cCode), String(cString: cName), String(cString: cDate))
                }
            }
        }
        sqlite3_finalize(statement)
        return result
    }
    
    public func getContentItems(category: String? = nil) -> [TOEICContentItem] {
        var query = "SELECT content_id, title, content_category, content_version, release_date, access_level, is_new FROM toeic_content_items"
        if let cat = category, !cat.isEmpty {
            query += " WHERE content_category = '\(cat)'"
        }
        query += " ORDER BY id ASC;"
        
        var list: [TOEICContentItem] = []
        var statement: OpaquePointer? = nil
        if sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK {
            while sqlite3_step(statement) == SQLITE_ROW {
                let id = sqlite3_column_text(statement, 0).flatMap { String(cString: $0) } ?? ""
                let title = sqlite3_column_text(statement, 1).flatMap { String(cString: $0) } ?? ""
                let catRaw = sqlite3_column_text(statement, 2).flatMap { String(cString: $0) } ?? "vocabulary"
                let ver = sqlite3_column_text(statement, 3).flatMap { String(cString: $0) } ?? "2026.12"
                let date = sqlite3_column_text(statement, 4).flatMap { String(cString: $0) } ?? "2026-12-01"
                let accRaw = sqlite3_column_text(statement, 5).flatMap { String(cString: $0) } ?? "free"
                let isNew = sqlite3_column_int(statement, 6) != 0
                
                let cat = TOEICContentVersionManager.ContentCategory(rawValue: catRaw) ?? .vocabulary
                let acc = TOEICContentVersionManager.ContentAccessLevel(rawValue: accRaw) ?? .free
                
                list.append(TOEICContentItem(
                    id: id,
                    title: title,
                    category: cat,
                    version: ver,
                    releaseDate: date,
                    accessLevel: acc,
                    isNew: isNew
                ))
            }
        }
        sqlite3_finalize(statement)
        return list
    }
    
    @discardableResult
    public func insertContentItem(
        contentId: String,
        title: String,
        category: String,
        version: String = "2026.12",
        releaseDate: String = "2026-12-01",
        accessLevel: String = "free",
        isNew: Bool = false
    ) -> Bool {
        let insertQuery = """
        INSERT OR IGNORE INTO toeic_content_items (content_id, title, content_category, content_version, release_date, access_level, is_new)
        VALUES (?, ?, ?, ?, ?, ?, ?);
        """
        var statement: OpaquePointer? = nil
        var success = false
        if sqlite3_prepare_v2(db, insertQuery, -1, &statement, nil) == SQLITE_OK {
            let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            sqlite3_bind_text(statement, 1, contentId, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 2, title, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 3, category, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 4, version, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 5, releaseDate, -1, SQLITE_TRANSIENT)
            sqlite3_bind_text(statement, 6, accessLevel, -1, SQLITE_TRANSIENT)
            sqlite3_bind_int(statement, 7, isNew ? 1 : 0)
            
            if sqlite3_step(statement) == SQLITE_DONE {
                success = true
            }
        }
        sqlite3_finalize(statement)
        return success
    }
}

