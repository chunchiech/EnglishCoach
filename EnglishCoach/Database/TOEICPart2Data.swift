import Foundation

public struct TOEICPart2Data {
    public static func loadQuestions() -> [TOEICQuestion] {
        return [
            TOEICQuestion(
                id: "p2_01",
                part: .part2,
                audioScript: "Question: When will the quarterly financial report be finalized?\n(A) In the third-floor conference room.\n(B) By the end of this Friday afternoon.\n(C) Yes, I reported it to the manager yesterday.",
                prompt: "When will the quarterly financial report be finalized?",
                options: [
                    "(A) In the third-floor conference room.",
                    "(B) By the end of this Friday afternoon.",
                    "(C) Yes, I reported it to the manager yesterday."
                ],
                correctAnswer: 1,
                promptTranslation: "季財務報告何時會定案？",
                optionsTranslation: [
                    "(A) 在三樓的會議室。",
                    "(B) 本週五下午結束前。",
                    "(C) 是的，我昨天已經向經理報告了。"
                ],
                scriptTranslation: "問題：季財務報告何時會定案？\n(A) 在三樓的會議室。\n(B) 本週五下午結束前。\n(C) 是的，我昨天已經向經理報告了。",
                keyClue: "【When 疑問句解題策略】問時間期限。Wh- 問句絕對不可回答 Yes/No。(A) 回答地點 (Where)，(C) 以 Yes 誘答且同源字混淆。",
                optionExplanations: [
                    "(A) 錯誤：回答地點 (Where)，非時間。",
                    "(B) 正確：'By the end of this Friday' 具體指出完工截止時間。",
                    "(C) 錯誤：Wh- 疑問句不可回答 Yes/No，且使用同源字 report 混淆。"
                ],
                difficulty: 1,
                tags: ["Finance", "Deadline", "Wh-When"]
            ),
            TOEICQuestion(
                id: "p2_02",
                part: .part2,
                audioScript: "Question: Why hasn't the shipment of printer cartridges arrived yet?\n(A) The supplier experienced an unexpected shipping delay.\n(B) About twenty boxes of glossy photo paper.\n(C) To print the marketing brochures.",
                prompt: "Why hasn't the shipment of printer cartridges arrived yet?",
                options: [
                    "(A) The supplier experienced an unexpected shipping delay.",
                    "(B) About twenty boxes of glossy photo paper.",
                    "(C) To print the marketing brochures."
                ],
                correctAnswer: 0,
                promptTranslation: "印表機墨水匣怎麼還沒送達？",
                optionsTranslation: [
                    "(A) 供應商遇到突發的貨運延誤。",
                    "(B) 大約二十箱光面相片紙。",
                    "(C) 為了列印行銷宣傳手冊。"
                ],
                scriptTranslation: "問題：印表機墨水匣怎麼還沒送達？\n(A) 供應商遇到突發的貨運延誤。\n(B) 大約二十箱光面相片紙。\n(C) 為了列印行銷宣傳手冊。",
                keyClue: "【Why 疑問句解題策略】詢問原因。答案通常為理由或不可抗力狀況。(B) 回答數量，(C) 回答目的 (For what purpose)。",
                optionExplanations: [
                    "(A) 正確：直接說明供應商遭遇出貨延遲的原因。",
                    "(B) 錯誤：回答數量，與原因無關。",
                    "(C) 錯誤：以不定詞回答用途/目的，未解釋為何尚未抵達。"
                ],
                difficulty: 2,
                tags: ["Supply Chain", "Reason", "Wh-Why"]
            ),
            TOEICQuestion(
                id: "p2_03",
                part: .part2,
                audioScript: "Question: Where should I submit my travel reimbursement form?\n(A) To Mr. Henderson in the accounting office.\n(B) It took almost three hours by commuter train.\n(C) No, the conference ended at noon.",
                prompt: "Where should I submit my travel reimbursement form?",
                options: [
                    "(A) To Mr. Henderson in the accounting office.",
                    "(B) It took almost three hours by commuter train.",
                    "(C) No, the conference ended at noon."
                ],
                correctAnswer: 0,
                promptTranslation: "我應該把差旅費報銷單交到哪裡？",
                optionsTranslation: [
                    "(A) 送去會計部的 Henderson 先生那裡。",
                    "(B) 搭乘通勤火車花了將近三個小時。",
                    "(C) 不，會議在中午就結束了。"
                ],
                scriptTranslation: "問題：我應該把差旅費報銷單交到哪裡？\n(A) 送去會計部的 Henderson 先生那裡。\n(B) 搭通勤火車花了三小時。\n(C) 不，會議中午結束了。",
                keyClue: "【Where 疑問句解題策略】詢問提交地點或對應部門窗口。Wh- 問句不可答 No。",
                optionExplanations: [
                    "(A) 正確：清楚指明承辦人與部門地點 (accounting office)。",
                    "(B) 錯誤：回答耗費交通時間 (How long)。",
                    "(C) 錯誤：以 No 回答 Wh- 問句為典型干擾項。"
                ],
                difficulty: 1,
                tags: ["Accounting", "Forms", "Wh-Where"]
            ),
            TOEICQuestion(
                id: "p2_04",
                part: .part2,
                audioScript: "Question: Who is in charge of organizing next week's annual charity gala?\n(A) The tickets are fifty dollars each.\n(B) Sarah from the corporate relations team.\n(C) Yes, we held it at the grand ballroom.",
                prompt: "Who is in charge of organizing next week's annual charity gala?",
                options: [
                    "(A) The tickets are fifty dollars each.",
                    "(B) Sarah from the corporate relations team.",
                    "(C) Yes, we held it at the grand ballroom."
                ],
                correctAnswer: 1,
                promptTranslation: "誰負責籌辦下週的年度慈善晚會？",
                optionsTranslation: [
                    "(A) 門票每張五十美元。",
                    "(B) 公共關係部的 Sarah。",
                    "(C) 是的，我們在大型宴會廳舉行。"
                ],
                scriptTranslation: "問題：誰負責籌辦下週的年度慈善晚會？\n(A) 門票每張五十美元。\n(B) 公共關係部的 Sarah。\n(C) 是的，我們在大型宴會廳舉行。",
                keyClue: "【Who 疑問句解題策略】詢問負責人。答案通常為人名、職稱或特定團隊部門。",
                optionExplanations: [
                    "(A) 錯誤：回答票價金額 (How much)。",
                    "(B) 正確：明確給出負責承辦人員 (Sarah) 與所屬部門。",
                    "(C) 錯誤：回答 Yes 且使用過去式 held，時態矛盾。"
                ],
                difficulty: 1,
                tags: ["Event", "Responsibility", "Wh-Who"]
            ),
            TOEICQuestion(
                id: "p2_05",
                part: .part2,
                audioScript: "Question: How often are the server backups performed?\n(A) Automatically every evening at midnight.\n(B) Yes, the technician repaired the network cables.\n(C) To prevent data corruption during power outages.",
                prompt: "How often are the server backups performed?",
                options: [
                    "(A) Automatically every evening at midnight.",
                    "(B) Yes, the technician repaired the network cables.",
                    "(C) To prevent data corruption during power outages."
                ],
                correctAnswer: 0,
                promptTranslation: "伺服器備份多久執行一次？",
                optionsTranslation: [
                    "(A) 每天午夜自動執行一次。",
                    "(B) 是的，技師已經修復了網路線。",
                    "(C) 為了防止停電時資料損毀。"
                ],
                scriptTranslation: "問題：伺服器備份多久執行一次？\n(A) 每天午夜自動執行。\n(B) 是的，技師修復了網路線。\n(C) 為了防止停電時資料損毀。",
                keyClue: "【How often 頻率問句】答案必須提供頻率週期（每天、每週、固定時間等）。",
                optionExplanations: [
                    "(A) 正確：'every evening at midnight' 提供明確執行頻率。",
                    "(B) 錯誤：以 Yes 回答特殊問句，非正解。",
                    "(C) 錯誤：回答備份目的，而非執行頻率。"
                ],
                difficulty: 1,
                tags: ["IT", "Frequency", "Wh-How"]
            ),
            TOEICQuestion(
                id: "p2_06",
                part: .part2,
                audioScript: "Question: Would you prefer having lunch at the Italian bistro or the sushi bar?\n(A) Either option works fine for me.\n(B) No, I haven't ordered yet.\n(C) Yes, Italian coffee is quite popular.",
                prompt: "Would you prefer having lunch at the Italian bistro or the sushi bar?",
                options: [
                    "(A) Either option works fine for me.",
                    "(B) No, I haven't ordered yet.",
                    "(C) Yes, Italian coffee is quite popular."
                ],
                correctAnswer: 0,
                promptTranslation: "你比較想去義大利餐館還是壽司店吃午餐？",
                optionsTranslation: [
                    "(A) 兩個選項我都可以接受。",
                    "(B) 不，我還沒有點餐。",
                    "(C) 是的，義大利咖啡相當受歡迎。"
                ],
                scriptTranslation: "問題：你想吃義式餐館還是壽司？\n(A) 兩個選項我都可以。\n(B) 不，我還沒點餐。\n(C) 是的，義大利咖啡很受歡迎。",
                keyClue: "【選擇疑問句 A or B】二選一問句不可回答 Yes/No。常見答法包含選 A、選 B，或是中立回答 'Either is fine' / 'Neither'。",
                optionExplanations: [
                    "(A) 正確：中立表示皆可 (Either option works fine)，為二選一經典回覆。",
                    "(B) 錯誤：二選一問句不可回答 No。",
                    "(C) 錯誤：不可回答 Yes，且重複 Italian 一字混淆主題。"
                ],
                difficulty: 2,
                tags: ["Dining", "Preference", "Choice-Question"]
            ),
            TOEICQuestion(
                id: "p2_07",
                part: .part2,
                audioScript: "Question: Could you give me a ride to the central station after the briefing?\n(A) The train leaves in twenty minutes.\n(B) Certainly, I can drop you off on my way home.\n(C) The driver's license application was approved.",
                prompt: "Could you give me a ride to the central station after the briefing?",
                options: [
                    "(A) The train leaves in twenty minutes.",
                    "(B) Certainly, I can drop you off on my way home.",
                    "(C) The driver's license application was approved."
                ],
                correctAnswer: 1,
                promptTranslation: "簡報結束後你能順道載我一程去中央車站嗎？",
                optionsTranslation: [
                    "(A) 火車二十分鐘後出發。",
                    "(B) 當然可以，我回家路上可以順路載你下車。",
                    "(C) 駕照申請已經核准通過了。"
                ],
                scriptTranslation: "問題：簡報後你能載我去中央車站嗎？\n(A) 火車二十分鐘後開。\n(B) 當然可以，順路載你。\n(C) 駕照申請已通過。",
                keyClue: "【請求協助問句 Could you...?】答覆通常為答應協助 (Certainly / Sure / Of course) 或委婉拒絕說明理由。",
                optionExplanations: [
                    "(A) 錯誤：回答火車發車時間，未回應是否願意載送。",
                    "(B) 正確：熱情答應 (Certainly) 並說明順路載送 (drop you off)。",
                    "(C) 錯誤：同源字 ride 聯想至駕照 (driver's license) 誘答。"
                ],
                difficulty: 1,
                tags: ["Travel", "Request", "Assistance"]
            ),
            TOEICQuestion(
                id: "p2_08",
                part: .part2,
                audioScript: "Question: Why don't we review the client contract together before signing?\n(A) That sounds like a prudent idea.\n(B) Yes, I signed the package delivery receipt.\n(C) Because the pen ran out of ink.",
                prompt: "Why don't we review the client contract together before signing?",
                options: [
                    "(A) That sounds like a prudent idea.",
                    "(B) Yes, I signed the package delivery receipt.",
                    "(C) Because the pen ran out of ink."
                ],
                correctAnswer: 0,
                promptTranslation: "我們在簽字前何不一起先審查一下客戶合約？",
                optionsTranslation: [
                    "(A) 這聽起來是個謹慎穩妥的好主意。",
                    "(B) 是的，我簽收了包裹遞送收據。",
                    "(C) 因為原子筆沒墨水了。"
                ],
                scriptTranslation: "問題：簽字前何不先審查合約？\n(A) 聽起來是個穩妥的好主意。\n(B) 是的，我簽收了包裹收據。\n(C) 因為筆沒墨水了。",
                keyClue: "【提議句型 Why don't we...?】表面上以 Why 開頭，實為提議 (Suggestion)。答法為贊成 (That sounds great) 或反對。",
                optionExplanations: [
                    "(A) 正確：正面贊同該項提議 (That sounds like a prudent idea)。",
                    "(B) 錯誤：以簽包裹收據重複簽名 (signed) 一字混淆。",
                    "(C) 錯誤：將提議句誤當成原因詢問句而回答 Because。"
                ],
                difficulty: 2,
                tags: ["Legal", "Suggestion", "Agreement"]
            ),
            TOEICQuestion(
                id: "p2_09",
                part: .part2,
                audioScript: "Question: Has the maintenance crew fixed the air conditioning in the lobby yet?\n(A) No, they are waiting for a replacement compressor part.\n(B) The weather forecast predicts thunderstorms tomorrow.\n(C) About twenty-two degrees Celsius.",
                prompt: "Has the maintenance crew fixed the air conditioning in the lobby yet?",
                options: [
                    "(A) No, they are waiting for a replacement compressor part.",
                    "(B) The weather forecast predicts thunderstorms tomorrow.",
                    "(C) About twenty-two degrees Celsius."
                ],
                correctAnswer: 0,
                promptTranslation: "維修人員修好大廳的空調冷氣了嗎？",
                optionsTranslation: [
                    "(A) 還沒，他們正在等待更換的壓縮機零件送達。",
                    "(B) 天氣預報預測明天會有雷陣雨。",
                    "(C) 大約攝氏二十二度。"
                ],
                scriptTranslation: "問題：維修人員修好大廳空調了嗎？\n(A) 還沒，正在等零件。\n(B) 天氣預報明天有雷陣雨。\n(C) 大約攝氏二十二度。",
                keyClue: "【一般疑問句 Has...yet?】詢問完成與否。常以 Yes / No 回答並補充進度細節。",
                optionExplanations: [
                    "(A) 正確：以 No 回答並具體解釋尚未修復之原因 (waiting for replacement part)。",
                    "(B) 錯誤：空調聯想至天氣雷雨，離題誘答。",
                    "(C) 錯誤：回答溫度數值，非進度回覆。"
                ],
                difficulty: 1,
                tags: ["Maintenance", "Status", "General-Question"]
            ),
            TOEICQuestion(
                id: "p2_10",
                part: .part2,
                audioScript: "Question: What time is the keynote speaker scheduled to arrive?\n(A) Her flight was delayed by forty minutes.\n(B) At the grand ballroom podium.\n(C) Yes, she gave an inspiring lecture.",
                prompt: "What time is the keynote speaker scheduled to arrive?",
                options: [
                    "(A) Her flight was delayed by forty minutes.",
                    "(B) At the grand ballroom podium.",
                    "(C) Yes, she gave an inspiring lecture."
                ],
                correctAnswer: 0,
                promptTranslation: "主講嘉賓預計什麼時候抵達？",
                optionsTranslation: [
                    "(A) 她的班機延誤了四十分鐘。",
                    "(B) 在大宴會廳的講台上。",
                    "(C) 是的，她發表了一場啟發人心的演講。"
                ],
                scriptTranslation: "問題：主講嘉賓預計何時抵達？\n(A) 她的班機延誤了四十分鐘。\n(B) 在宴會廳講台。\n(C) 是的，她發表了演講。",
                keyClue: "【間接回覆型問答】未直接給出時間點，而是以「班機延誤40分鐘」說明最新狀況，為多益高頻考法。",
                optionExplanations: [
                    "(A) 正確：間接告知因班機延遲而影響抵達時間。",
                    "(B) 錯誤：回答演講地點 (Where)。",
                    "(C) 錯誤：Wh- 問句不可答 Yes，且使用過去式 gave 矛盾。"
                ],
                difficulty: 3,
                tags: ["Conference", "Schedule", "Indirect-Response"]
            ),
            TOEICQuestion(
                id: "p2_11",
                part: .part2,
                audioScript: "Question: Which laptop model did the engineering department select?\n(A) The lightweight model with extended battery life.\n(B) The project deadline is next Tuesday.\n(C) Yes, the engineers are very capable.",
                prompt: "Which laptop model did the engineering department select?",
                options: [
                    "(A) The lightweight model with extended battery life.",
                    "(B) The project deadline is next Tuesday.",
                    "(C) Yes, the engineers are very capable."
                ],
                correctAnswer: 0,
                promptTranslation: "工程部門選擇了哪一款筆記型電腦型號？",
                optionsTranslation: [
                    "(A) 具備長效電池續航力的那款輕量型號。",
                    "(B) 專案截止日期是下週二。",
                    "(C) 是的，工程師們非常有能力。"
                ],
                scriptTranslation: "問題：工程部選擇了哪款筆電？\n(A) 具長效續航的輕量款。\n(B) 專案截止日是下週二。\n(C) 是的，工程師很有能力。",
                keyClue: "【Which 疑問句解題策略】詢問特定挑選之品項。常使用 'The one with...' 或具體特徵答覆。",
                optionExplanations: [
                    "(A) 正確：具體指出所挑選型號之特色 (lightweight with extended battery)。",
                    "(B) 錯誤：回答截止期限 (When)。",
                    "(C) 錯誤：以 Yes 答覆特殊問句，且重複 engineers 一字。"
                ],
                difficulty: 1,
                tags: ["Procurement", "Hardware", "Wh-Which"]
            ),
            TOEICQuestion(
                id: "p2_12",
                part: .part2,
                audioScript: "Question: Shouldn't we order extra supplies before the fiscal year ends?\n(A) I already sent the requisition to purchasing.\n(B) Yes, the printer paper is recycled.\n(C) About fifty dollars per cartridge.",
                prompt: "Shouldn't we order extra supplies before the fiscal year ends?",
                options: [
                    "(A) I already sent the requisition to purchasing.",
                    "(B) Yes, the printer paper is recycled.",
                    "(C) About fifty dollars per cartridge."
                ],
                correctAnswer: 0,
                promptTranslation: "我們難道不應該在會計年度結束前加訂備品嗎？",
                optionsTranslation: [
                    "(A) 我已經把請購單送交採購部了。",
                    "(B) 是的，印表機紙是環保回收紙。",
                    "(C) 每個墨水匣大約五十美元。"
                ],
                scriptTranslation: "問題：難道不該在年底前加訂備品？\n(A) 我已送交請購單了。\n(B) 是的，紙張是回收紙。\n(C) 墨水匣約五十美元。",
                keyClue: "【否定疑問句 Shouldn't we...?】表達建議或提醒。最佳回答說明「早已完成該動作」以化解疑慮。",
                optionExplanations: [
                    "(A) 正確：說明已提早完成請購流程 (already sent the requisition)。",
                    "(B) 錯誤：討論紙張材質，答非所問。",
                    "(C) 錯誤：回答單價金額 (How much)。"
                ],
                difficulty: 2,
                tags: ["Budget", "Supplies", "Negative-Question"]
            ),
            TOEICQuestion(
                id: "p2_13",
                part: .part2,
                audioScript: "Question: We need to reserve a shuttle bus for the delegates, don't we?\n(A) The travel coordinator handled that this morning.\n(B) The bus ticket costs fifteen dollars.\n(C) Yes, they walked along the pedestrian walkway.",
                prompt: "We need to reserve a shuttle bus for the delegates, don't we?",
                options: [
                    "(A) The travel coordinator handled that this morning.",
                    "(B) The bus ticket costs fifteen dollars.",
                    "(C) Yes, they walked along the pedestrian walkway."
                ],
                correctAnswer: 0,
                promptTranslation: "我們需要為與會代表預訂接駁車，對吧？",
                optionsTranslation: [
                    "(A) 差旅協調專員今天早上已經處理好了。",
                    "(B) 公車車票要價十五美元。",
                    "(C) 是的，他們沿著人行步道步行。"
                ],
                scriptTranslation: "問題：我們得預訂接駁車對吧？\n(A) 差旅專員早上已處理。\n(B) 車票要價十五美元。\n(C) 是的，他們走人行步道。",
                keyClue: "【附加問句 Tag Question】尋求確認。回答者告知第三者已代為處理完畢。",
                optionExplanations: [
                    "(A) 正確：直接確認該事項已由專人辦妥 (coordinator handled that)。",
                    "(B) 錯誤：討論票價，未確認是否需預訂。",
                    "(C) 錯誤：步行與接駁車相矛盾。"
                ],
                difficulty: 2,
                tags: ["Logistics", "Conference", "Tag-Question"]
            ),
            TOEICQuestion(
                id: "p2_14",
                part: .part2,
                audioScript: "Question: Who authorized the modifications to the architectural layout?\n(A) Construction will commence in early October.\n(B) The senior project manager signed off on them.\n(C) Over forty pages of technical drawings.",
                prompt: "Who authorized the modifications to the architectural layout?",
                options: [
                    "(A) Construction will commence in early October.",
                    "(B) The senior project manager signed off on them.",
                    "(C) Over forty pages of technical drawings."
                ],
                correctAnswer: 1,
                promptTranslation: "是誰核准了建築格局的變更修改？",
                optionsTranslation: [
                    "(A) 施工將於十月初開始。",
                    "(B) 資深專案經理簽核批准的。",
                    "(C) 超過四十頁的技術圖紙。"
                ],
                scriptTranslation: "問題：誰核准了格局變更？\n(A) 施工十月初開始。\n(B) 資深經理簽核的。\n(C) 四十多頁的圖紙。",
                keyClue: "【Who 疑問句授權問句】問誰核准 (authorized)。'signed off on' 為多益商務核心片語，意同核准同意。",
                optionExplanations: [
                    "(A) 錯誤：回答工程開工時間 (When)。",
                    "(B) 正確：明確說明由資深專案經理簽字核准 (signed off on them)。",
                    "(C) 錯誤：回答圖紙頁數 (How many)。"
                ],
                difficulty: 2,
                tags: ["Architecture", "Approval", "Wh-Who"]
            ),
            TOEICQuestion(
                id: "p2_15",
                part: .part2,
                audioScript: "Question: Can you help me move these filing cabinets into the storage closet?\n(A) I'm just about to step into a client meeting.\n(B) The storage closet is located on floor B2.\n(C) Yes, they filed the patent yesterday.",
                prompt: "Can you help me move these filing cabinets into the storage closet?",
                options: [
                    "(A) I'm just about to step into a client meeting.",
                    "(B) The storage closet is located on floor B2.",
                    "(C) Yes, they filed the patent yesterday."
                ],
                correctAnswer: 0,
                promptTranslation: "你能幫我把這些檔案櫃搬進儲藏室嗎？",
                optionsTranslation: [
                    "(A) 我正準備要進去參加一場客戶會議。",
                    "(B) 儲藏室位於地下二樓。",
                    "(C) 是的，他們昨天申請了專利。"
                ],
                scriptTranslation: "問題：能幫我搬檔案櫃嗎？\n(A) 我正要參加客戶會議。\n(B) 儲藏室在地下二樓。\n(C) 是的，他們昨天申請專利。",
                keyClue: "【委婉拒絕協助問句】以「即將開會」委婉說明當下無法幫忙，為常見間接答覆。",
                optionExplanations: [
                    "(A) 正確：委婉說明無法協助之合理理由 (about to step into a meeting)。",
                    "(B) 錯誤：回答地點，未回應請求。",
                    "(C) 錯誤：以 filing cabinet 聯想 patent filing 混淆詞義。"
                ],
                difficulty: 2,
                tags: ["Office", "Assistance", "Polite-Refusal"]
            ),
            TOEICQuestion(
                id: "p2_16",
                part: .part2,
                audioScript: "Question: When will the new security badges be distributed to personnel?\n(A) At the main entrance turnstiles.\n(B) The human resources director will send an email tomorrow.\n(C) To enhance facility safety standards.",
                prompt: "When will the new security badges be distributed to personnel?",
                options: [
                    "(A) At the main entrance turnstiles.",
                    "(B) The human resources director will send an email tomorrow.",
                    "(C) To enhance facility safety standards."
                ],
                correctAnswer: 1,
                promptTranslation: "新門禁識別證何時會發放給員工？",
                optionsTranslation: [
                    "(A) 在主要入口旋轉門處。",
                    "(B) 人力資源總監明天會發布電子郵件通知。",
                    "(C) 為了提升設施安全標準。"
                ],
                scriptTranslation: "問題：新識別證何時發放？\n(A) 在大門旋轉門處。\n(B) 人資總監明天會發信通知。\n(C) 為了提升安全標準。",
                keyClue: "【When 間接時間告知】提及「明天人資會發郵件公布」，給予具體時點與來源。",
                optionExplanations: [
                    "(A) 錯誤：回答地點 (Where)。",
                    "(B) 正確：明確給出時間 (tomorrow) 與後續發布窗口。",
                    "(C) 錯誤：回答更新識別證的目的 (Why)。"
                ],
                difficulty: 2,
                tags: ["HR", "Security", "Wh-When"]
            ),
            TOEICQuestion(
                id: "p2_17",
                part: .part2,
                audioScript: "Question: Is the marketing division hosting the orientation seminar or the sales team?\n(A) The marketing team has taken the lead this semester.\n(B) Yes, the orientation was very informative.\n(C) Around ninety attendees registered.",
                prompt: "Is the marketing division hosting the orientation seminar or the sales team?",
                options: [
                    "(A) The marketing team has taken the lead this semester.",
                    "(B) Yes, the orientation was very informative.",
                    "(C) Around ninety attendees registered."
                ],
                correctAnswer: 0,
                promptTranslation: "是行銷部門還是業務團隊要主辦這次的新人訓練研討會？",
                optionsTranslation: [
                    "(A) 本期是由行銷團隊主導統籌。",
                    "(B) 是的，這場新人培訓內容非常豐富。",
                    "(C) 大約有九十位參加者報名。"
                ],
                scriptTranslation: "問題：是行銷還是業務主辦培訓？\n(A) 本期由行銷團隊主導。\n(B) 是的，培訓很實用。\n(C) 約九十人報名。",
                keyClue: "【選擇疑問句 A or B】二選一問句。回答者明確選擇行銷部門 (marketing team has taken the lead)。",
                optionExplanations: [
                    "(A) 正確：清楚選出由行銷團隊負責主辦。",
                    "(B) 錯誤：二選一不可答 Yes。",
                    "(C) 錯誤：回答報名人數，非主辦方。"
                ],
                difficulty: 2,
                tags: ["HR", "Training", "Choice-Question"]
            ),
            TOEICQuestion(
                id: "p2_18",
                part: .part2,
                audioScript: "Question: Where can I find the replacement toner cartridges for the photocopier?\n(A) In the cabinet right behind the reception desk.\n(B) Two hundred pages per minute.\n(C) No, the copy machine is currently operational.",
                prompt: "Where can I find the replacement toner cartridges for the photocopier?",
                options: [
                    "(A) In the cabinet right behind the reception desk.",
                    "(B) Two hundred pages per minute.",
                    "(C) No, the copy machine is currently operational."
                ],
                correctAnswer: 0,
                promptTranslation: "我在哪裡可以找到影印機的替換碳粉匣？",
                optionsTranslation: [
                    "(A) 就在接待櫃檯正後方的櫃子裡。",
                    "(B) 每分鐘列印兩百頁。",
                    "(C) 不，影印機目前運轉正常。"
                ],
                scriptTranslation: "問題：哪裡有替換碳粉匣？\n(A) 就在櫃檯後方的櫃子裡。\n(B) 每分鐘兩百頁。\n(C) 不，影印機運轉正常。",
                keyClue: "【Where 地點問句】明確回答物品存放位置 (In the cabinet right behind...)。",
                optionExplanations: [
                    "(A) 正確：具體指出碳粉匣存放之櫃子位置。",
                    "(B) 錯誤：回答影印機速度 (How fast)。",
                    "(C) 錯誤：Wh- 問句不可答 No。"
                ],
                difficulty: 1,
                tags: ["Office", "Supplies", "Wh-Where"]
            ),
            TOEICQuestion(
                id: "p2_19",
                part: .part2,
                audioScript: "Question: Do you know why the client meeting was rescheduled to Thursday?\n(A) The regional manager's flight was grounded by fog.\n(B) In room 405 on the fourth floor.\n(C) Yes, they agreed to sign the proposal.",
                prompt: "Do you know why the client meeting was rescheduled to Thursday?",
                options: [
                    "(A) The regional manager's flight was grounded by fog.",
                    "(B) In room 405 on the fourth floor.",
                    "(C) Yes, they agreed to sign the proposal."
                ],
                correctAnswer: 0,
                promptTranslation: "你知道為什麼客戶會議改期到週四嗎？",
                optionsTranslation: [
                    "(A) 區域經理的班機因為濃霧停飛了。",
                    "(B) 在四樓的 405 室。",
                    "(C) 是的，他們同意簽署提案。"
                ],
                scriptTranslation: "問題：知道會議為何改到週四嗎？\n(A) 經理的班機因大霧停飛。\n(B) 在四樓 405 室。\n(C) 是的，他們同意簽署提案。",
                keyClue: "【間接問句 Do you know why...?】焦點在於原因 (why)。回答因大霧班機停飛而導致改期。",
                optionExplanations: [
                    "(A) 正確：解釋延期之真實原因 (flight was grounded by fog)。",
                    "(B) 錯誤：回答會議地點 (Where)。",
                    "(C) 錯誤：回答提案簽署，未說明改期緣由。"
                ],
                difficulty: 2,
                tags: ["Meeting", "Reschedule", "Indirect-Question"]
            ),
            TOEICQuestion(
                id: "p2_20",
                part: .part2,
                audioScript: "Question: How long does the express delivery service typically take to Tokyo?\n(A) Usually two business days via priority airmail.\n(B) The package weighs roughly four kilograms.\n(C) Yes, the postal clerk verified the customs code.",
                prompt: "How long does the express delivery service typically take to Tokyo?",
                options: [
                    "(A) Usually two business days via priority airmail.",
                    "(B) The package weighs roughly four kilograms.",
                    "(C) Yes, the postal clerk verified the customs code."
                ],
                correctAnswer: 0,
                promptTranslation: "快遞寄到東京通常需要花多少時間？",
                optionsTranslation: [
                    "(A) 透過優先空運通常需要兩個工作天。",
                    "(B) 包裹大約重四公斤。",
                    "(C) 是的，郵務人員核對了海關編號。"
                ],
                scriptTranslation: "問題：快遞到東京要花多久？\n(A) 空運通常要兩個工作天。\n(B) 包裹大約重四公斤。\n(C) 是的，郵務員核對了編號。",
                keyClue: "【How long 時間長度問句】預期答案為時間期間（幾天、幾週、幾小時）。",
                optionExplanations: [
                    "(A) 正確：'two business days' 清楚提供所需時間。",
                    "(B) 錯誤：回答包裹重量 (How heavy)。",
                    "(C) 錯誤：Wh- 特殊問句不可答 Yes。"
                ],
                difficulty: 1,
                tags: ["Shipping", "Duration", "Wh-HowLong"]
            ),
            TOEICQuestion(
                id: "p2_21",
                part: .part2,
                audioScript: "Question: The graphic designer hasn't finalized the website mockup yet, has he?\n(A) He said he will email the revisions before noon.\n(B) Yes, the color printer was replaced.\n(C) About ten gigabytes of cloud storage.",
                prompt: "The graphic designer hasn't finalized the website mockup yet, has he?",
                options: [
                    "(A) He said he will email the revisions before noon.",
                    "(B) Yes, the color printer was replaced.",
                    "(C) About ten gigabytes of cloud storage."
                ],
                correctAnswer: 0,
                promptTranslation: "平面設計師還沒定案網站原型圖，對吧？",
                optionsTranslation: [
                    "(A) 他說他會在中午前將修改稿寄出。",
                    "(B) 是的，彩色印表機已經更換了。",
                    "(C) 大約十個十億位元組的雲端儲存空間。"
                ],
                scriptTranslation: "問題：設計師還沒定案原型圖對吧？\n(A) 他說中午前會寄出修改稿。\n(B) 是的，印表機已更換。\n(C) 約十 GB 雲端空間。",
                keyClue: "【附加問句 確認進度】回答者告知設計師承諾的時間點 (before noon)。",
                optionExplanations: [
                    "(A) 正確：清楚回覆最新進度與預期提交時間。",
                    "(B) 錯誤：回答印表機更換，離題干擾。",
                    "(C) 錯誤：回答儲存容量 (How much space)。"
                ],
                difficulty: 2,
                tags: ["Design", "Status", "Tag-Question"]
            ),
            TOEICQuestion(
                id: "p2_22",
                part: .part2,
                audioScript: "Question: What is the registration fee for the international logistics summit?\n(A) Early-bird admission is three hundred dollars.\n(B) At the convention center adjacent to the harbor.\n(C) Yes, I registered online last Wednesday.",
                prompt: "What is the registration fee for the international logistics summit?",
                options: [
                    "(A) Early-bird admission is three hundred dollars.",
                    "(B) At the convention center adjacent to the harbor.",
                    "(C) Yes, I registered online last Wednesday."
                ],
                correctAnswer: 0,
                promptTranslation: "國際物流高峰會的報名費用是多少？",
                optionsTranslation: [
                    "(A) 早鳥報名票價是三百美元。",
                    "(B) 在鄰近港口的會議中心。",
                    "(C) 是的，我上週三在線上報名了。"
                ],
                scriptTranslation: "問題：國際物流峰會報名費多少？\n(A) 早鳥票價是三百美元。\n(B) 在港口旁的會議中心。\n(C) 是的，我上週三已報名。",
                keyClue: "【What is the fee 費用問句】尋求具體金額數值 (three hundred dollars)。",
                optionExplanations: [
                    "(A) 正確：清楚告知早鳥票價金額 (three hundred dollars)。",
                    "(B) 錯誤：回答舉辦地點 (Where)。",
                    "(C) 錯誤：以 Yes 回答特殊問句，且重複 registered。"
                ],
                difficulty: 1,
                tags: ["Conference", "Pricing", "Wh-What"]
            ),
            TOEICQuestion(
                id: "p2_23",
                part: .part2,
                audioScript: "Question: Could we arrange an onsite product demonstration for the client tomorrow?\n(A) The sales engineer has a conflicting commitment all morning.\n(B) The product catalog is printed in full color.\n(C) Yes, forty units were exported overseas.",
                prompt: "Could we arrange an onsite product demonstration for the client tomorrow?",
                options: [
                    "(A) The sales engineer has a conflicting commitment all morning.",
                    "(B) The product catalog is printed in full color.",
                    "(C) Yes, forty units were exported overseas."
                ],
                correctAnswer: 0,
                promptTranslation: "我們明天能為客戶安排一場現場產品示範嗎？",
                optionsTranslation: [
                    "(A) 銷售工程師整個上午都有行程衝突。",
                    "(B) 產品型錄是以全彩印刷。",
                    "(C) 是的，四十台設備已外銷出口。"
                ],
                scriptTranslation: "問題：明天能安排現場展示嗎？\n(A) 銷售工程師上午行程衝突。\n(B) 產品型錄是全彩印刷。\n(C) 是的，四十台已出口。",
                keyClue: "【能否安排問句 Could we arrange...?】間接委婉告知人員時間衝突 (conflicting commitment)，表示不可行。",
                optionExplanations: [
                    "(A) 正確：間接告知工程師行程衝突無法安排。",
                    "(B) 錯誤：型錄色彩與示範時程無關。",
                    "(C) 錯誤：回答出口數量，離題干擾。"
                ],
                difficulty: 3,
                tags: ["Sales", "Demonstration", "Indirect-Response"]
            ),
            TOEICQuestion(
                id: "p2_24",
                part: .part2,
                audioScript: "Question: Why did the board members reject the proposed branch merger?\n(A) The projected operational synergies were deemed insufficient.\n(B) The board meets on the fourth Wednesday of each month.\n(C) Yes, the merger was finalized in December.",
                prompt: "Why did the board members reject the proposed branch merger?",
                options: [
                    "(A) The projected operational synergies were deemed insufficient.",
                    "(B) The board meets on the fourth Wednesday of each month.",
                    "(C) Yes, the merger was finalized in December."
                ],
                correctAnswer: 0,
                promptTranslation: "董事會成員為何否決了分行合併提案？",
                optionsTranslation: [
                    "(A) 預估的營運綜效被評估為不足夠。",
                    "(B) 董事會固定於每個月第四個週三開會。",
                    "(C) 是的，合併案於十二月定案。"
                ],
                scriptTranslation: "問題：董事會為何否決合併案？\n(A) 預估營運綜效被認為不足。\n(B) 董事會每個月第四個週三開會。\n(C) 是的，合併案十二月定案。",
                keyClue: "【Why 高階商務原因題】詢問否決原因。回答商業專業術語「營運綜效不足 (operational synergies insufficient)」。",
                optionExplanations: [
                    "(A) 正確：清楚點明董事會否決之核心商業原因。",
                    "(B) 錯誤：回答開會固定例行時間 (When)。",
                    "(C) 錯誤：回答已定案與題幹否決 (reject) 相矛盾。"
                ],
                difficulty: 3,
                tags: ["Corporate", "Merger", "Wh-Why"]
            ),
            TOEICQuestion(
                id: "p2_25",
                part: .part2,
                audioScript: "Question: Who should the prospective vendors contact regarding contract terms?\n(A) Ms. Reynolds in the legal affairs division.\n(B) In three equal milestone installments.\n(C) No, the tender bidding closed on Monday.",
                prompt: "Who should the prospective vendors contact regarding contract terms?",
                options: [
                    "(A) Ms. Reynolds in the legal affairs division.",
                    "(B) In three equal milestone installments.",
                    "(C) No, the tender bidding closed on Monday."
                ],
                correctAnswer: 0,
                promptTranslation: "潛在供應商應就合約條款與誰聯繫？",
                optionsTranslation: [
                    "(A) 法務部門的 Reynolds 女士。",
                    "(B) 分為三期等額里程碑款項支付。",
                    "(C) 不，招標已於週一截止。"
                ],
                scriptTranslation: "問題：供應商應就合約條款與誰聯繫？\n(A) 法務部的 Reynolds 女士。\n(B) 分三期里程碑付款。\n(C) 不，招標週一已截止。",
                keyClue: "【Who 窗口問句】明確指出法務聯絡人 (Ms. Reynolds in legal affairs)。",
                optionExplanations: [
                    "(A) 正確：清楚提供負責窗口姓名與部門。",
                    "(B) 錯誤：回答付款分期方式 (How will it be paid)。",
                    "(C) 錯誤：Wh- 問句不可答 No。"
                ],
                difficulty: 1,
                tags: ["Procurement", "Contract", "Wh-Who"]
            )
        ]
    }
}
