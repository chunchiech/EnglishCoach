import Foundation

public struct TOEICPart1Data {
    public static func loadQuestions() -> [TOEICQuestion] {
        return [
            TOEICQuestion(
                id: "p1_01",
                part: .part1,
                imageName: "part1_01",
                audioScript: "(A) He is presenting data on a whiteboard.\n(B) He is typing on a laptop computer.\n(C) He is pouring a cup of coffee.\n(D) He is walking out of the conference room.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) He is presenting data on a whiteboard.",
                    "(B) He is typing on a laptop computer.",
                    "(C) He is pouring a cup of coffee.",
                    "(D) He is walking out of the conference room."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 他正在白板前展示數據資料。",
                    "(B) 他正在筆記型電腦上打字。",
                    "(C) 他正在倒一杯咖啡。",
                    "(D) 他正走出會議室。"
                ],
                scriptTranslation: "(A) 他正在白板前展示數據資料。\n(B) 他正在筆記型電腦上打字。\n(C) 他正在倒一杯咖啡。\n(D) 他正走出會議室。",
                keyClue: "【單人動作題策略】關注主詞的肢體動作與手持物品。男子手持白板筆指向圖表說明。",
                optionExplanations: [
                    "(A) 正確：男子正在白板前說明圖表數據，動作與場景完全吻合。",
                    "(B) 錯誤：筆電放置在桌上，男子雙手未在鍵盤上打字。",
                    "(C) 錯誤：桌上有水杯但無倒水或倒咖啡動作，屬於無中生有。",
                    "(D) 錯誤：男子站立於白板前，未走向門口。"
                ],
                difficulty: 1,
                tags: ["Office", "Meeting", "Presentation"]
            ),
            TOEICQuestion(
                id: "p1_02",
                part: .part1,
                imageName: "part1_02",
                audioScript: "(A) Forklifts are being repaired by technicians.\n(B) Merchandise is stacked on metal shelves.\n(C) Workers are sweeping the warehouse floor.\n(D) Boxes are being loaded onto a delivery truck.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) Forklifts are being repaired by technicians.",
                    "(B) Merchandise is stacked on metal shelves.",
                    "(C) Workers are sweeping the warehouse floor.",
                    "(D) Boxes are being loaded onto a delivery truck."
                ],
                correctAnswer: 1,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 技工正在維修堆高機。",
                    "(B) 貨物堆疊在金屬貨架上。",
                    "(C) 工人們正在清掃倉庫地板。",
                    "(D) 箱子正在被搬上貨車。"
                ],
                scriptTranslation: "(A) 技工正在維修堆高機。\n(B) 貨物堆疊在金屬貨架上。\n(C) 工人們正在清掃倉庫地板。\n(D) 箱子正在被搬上貨車。",
                keyClue: "【靜態物品題策略】注意被動狀態或完成式。畫面呈現整齊的倉庫多層金屬貨架與紙箱。",
                optionExplanations: [
                    "(A) 錯誤：現場無堆高機或技師維修動作。",
                    "(B) 正確：紙箱與商品整齊堆置於多層金屬貨架上，精準描述靜態陳列。",
                    "(C) 錯誤：地面整潔無清掃人員。",
                    "(D) 錯誤：'being loaded' 為被動進行式，需有人正在搬運進貨車，現場無此動作。"
                ],
                difficulty: 2,
                tags: ["Warehouse", "Logistics", "Inventory"]
            ),
            TOEICQuestion(
                id: "p1_03",
                part: .part1,
                imageName: "part1_03",
                audioScript: "(A) Passengers are checking the flight information display.\n(B) Suitcases are being inspected at customs.\n(C) An airplane is taxiing on the runway.\n(D) Tickets are being issued at the boarding gate.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) Passengers are checking the flight information display.",
                    "(B) Suitcases are being inspected at customs.",
                    "(C) An airplane is taxiing on the runway.",
                    "(D) Tickets are being issued at the boarding gate."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 旅客們正在查看航班資訊螢幕。",
                    "(B) 行李箱正在海關處接受檢查。",
                    "(C) 一架飛機正在跑道上滑行。",
                    "(D) 機票正在登機門處發放。"
                ],
                scriptTranslation: "(A) 旅客們正在查看航班資訊螢幕。\n(B) 行李箱正在海關處接受檢查。\n(C) 一架飛機正在跑道上滑行。\n(D) 機票正在登機門處發放。",
                keyClue: "【多人場景題策略】旅客手推行李箱抬頭注視航班出發螢幕，確認登機資訊。",
                optionExplanations: [
                    "(A) 正確：旅客們正站在航廈大螢幕前抬頭查看航班時程。",
                    "(B) 錯誤：場景為航廈大廳，非海關開箱檢查區。",
                    "(C) 錯誤：室內大廳看不見跑道滑行的飛機。",
                    "(D) 錯誤：無登機門人員驗票發證動作。"
                ],
                difficulty: 1,
                tags: ["Airport", "Travel", "Passengers"]
            ),
            TOEICQuestion(
                id: "p1_04",
                part: .part1,
                imageName: "part1_04",
                audioScript: "(A) Workers are dismantling scaffolding from the exterior.\n(B) A construction crane is lifting building materials.\n(C) Architects are reviewing blueprints on the ground.\n(D) Safety barriers have been placed around the site.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) Workers are dismantling scaffolding from the exterior.",
                    "(B) A construction crane is lifting building materials.",
                    "(C) Architects are reviewing blueprints on the ground.",
                    "(D) Safety barriers have been placed around the site."
                ],
                correctAnswer: 3,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 工人們正在拆除外牆的鷹架。",
                    "(B) 一台起重機正在吊起建築材料。",
                    "(C) 建築師正在地面上檢視藍圖。",
                    "(D) 工地周圍已擺放安全護欄。"
                ],
                scriptTranslation: "(A) 工人們正在拆除外牆鷹架。\n(B) 起重機正在吊起建材。\n(C) 建築師在地面檢視藍圖。\n(D) 工地周圍已擺放安全護欄。",
                keyClue: "【工地靜態環境題】畫面周圍清楚圍繞橘黃色安全三角錐與圍籬護欄 (barriers)。",
                optionExplanations: [
                    "(A) 錯誤：鷹架正在架設使用中，並非正在拆除 (dismantling)。",
                    "(B) 錯誤：起重機為靜止狀態，未在吊掛建材。",
                    "(C) 錯誤：現場無人手持藍圖討論。",
                    "(D) 正確：安全圍籬與護欄整齊圍繞於建築工地周遭。"
                ],
                difficulty: 2,
                tags: ["Construction", "Safety", "Building"]
            ),
            TOEICQuestion(
                id: "p1_05",
                part: .part1,
                imageName: "part1_05",
                audioScript: "(A) A barista is preparing a beverage behind the counter.\n(B) Customers are waiting in line outside the entrance.\n(C) Pastries are being placed into display cabinets.\n(D) Tables are being cleared by restaurant staff.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) A barista is preparing a beverage behind the counter.",
                    "(B) Customers are waiting in line outside the entrance.",
                    "(C) Pastries are being placed into display cabinets.",
                    "(D) Tables are being cleared by restaurant staff."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 咖啡師正在吧檯後調製飲品。",
                    "(B) 顧客們正在門口外排隊。",
                    "(C) 糕點正被放進陳列櫃中。",
                    "(D) 店員正在清理餐桌。"
                ],
                scriptTranslation: "(A) 咖啡師正在吧檯後調製飲品。\n(B) 顧客們正在門口外排隊。\n(C) 糕點正被放進陳列櫃中。\n(D) 店員正在清理餐桌。",
                keyClue: "【餐飲櫃檯動作題】穿著圍裙的店員操作義式濃縮咖啡機蒸氣棒與拉花杯。",
                optionExplanations: [
                    "(A) 正確：咖啡師正專注於吧檯咖啡機前操作製作咖啡。",
                    "(B) 錯誤：顧客在櫃檯前點單，並非在室外排隊。",
                    "(C) 錯誤：糕點已陳列在玻璃櫃內，無人正在補貨。",
                    "(D) 錯誤：無人正在收拾擦拭桌面。"
                ],
                difficulty: 1,
                tags: ["Cafe", "Barista", "Counter"]
            ),
            TOEICQuestion(
                id: "p1_06",
                part: .part1,
                imageName: "part1_06",
                audioScript: "(A) A cashier is scanning barcode labels on packaged groceries.\n(B) Shelves are being restocked with canned goods.\n(C) Shopping carts are parked near the entrance.\n(D) A patron is pushing a cart down the aisle.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) A cashier is scanning barcode labels on packaged groceries.",
                    "(B) Shelves are being restocked with canned goods.",
                    "(C) Shopping carts are parked near the entrance.",
                    "(D) A patron is pushing a cart down the aisle."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 收銀員正在掃描包裝食品上的條碼標籤。",
                    "(B) 貨架正被重新補滿罐頭食品。",
                    "(C) 購物車停放在入口附近。",
                    "(D) 一位顧客正推著推車走在走道上。"
                ],
                scriptTranslation: "(A) 收銀員正在掃描條碼。\n(B) 貨架正被重新補貨。\n(C) 購物車停放在門口。\n(D) 顧客推推車走在走道。",
                keyClue: "【超市結帳區動作題】收銀員手持條碼掃描器對準輸送帶上的商品刷條碼。",
                optionExplanations: [
                    "(A) 正確：收銀員正拿著掃描槍刷取商品條碼進行結帳。",
                    "(B) 錯誤：背景貨架商品充足，無補貨動作。",
                    "(C) 錯誤：焦點在結帳櫃檯而非門口推車停放處。",
                    "(D) 錯誤：顧客站立於收銀機前等待結帳，未推車穿梭走道。"
                ],
                difficulty: 1,
                tags: ["Retail", "Supermarket", "Cashier"]
            ),
            TOEICQuestion(
                id: "p1_07",
                part: .part1,
                imageName: "part1_07",
                audioScript: "(A) A physician is examining medical charts on a computer screen.\n(B) Medication is being dispensed at the pharmacy.\n(C) A patient is lying on an examination bed.\n(D) Surgical equipment is being sterilized.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) A physician is examining medical charts on a computer screen.",
                    "(B) Medication is being dispensed at the pharmacy.",
                    "(C) A patient is lying on an examination bed.",
                    "(D) Surgical equipment is being sterilized."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 醫師正在電腦螢幕上檢視病歷資料。",
                    "(B) 藥品正在藥局處被調劑發放。",
                    "(C) 一位病患正躺在檢查床上。",
                    "(D) 手術器材正在進行消毒。"
                ],
                scriptTranslation: "(A) 醫師在螢幕上檢視病歷。\n(B) 藥品正在藥局發放。\n(C) 病患正躺在檢查床上。\n(D) 手術器材正在消毒。",
                keyClue: "【醫療診所題】身穿白袍的醫師坐在辦公桌前注視電腦螢幕上的 X 光片與病歷數據。",
                optionExplanations: [
                    "(A) 正確：醫師坐在電腦前細心檢視診斷圖表與病患病歷。",
                    "(B) 錯誤：此處為診間，非調劑藥局。",
                    "(C) 錯誤：病患坐在椅子上與醫師對談，未躺在床上。",
                    "(D) 錯誤：無手術消毒設備與動作。"
                ],
                difficulty: 2,
                tags: ["Clinic", "Healthcare", "Doctor"]
            ),
            TOEICQuestion(
                id: "p1_08",
                part: .part1,
                imageName: "part1_08",
                audioScript: "(A) Commuters are boarding a high-speed passenger train.\n(B) Benches have been arranged along the train platform.\n(C) Luggage is being unloaded from the cargo wagon.\n(D) A conductor is collecting travel tickets from passengers.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) Commuters are boarding a high-speed passenger train.",
                    "(B) Benches have been arranged along the train platform.",
                    "(C) Luggage is being unloaded from the cargo wagon.",
                    "(D) A conductor is collecting travel tickets from passengers."
                ],
                correctAnswer: 1,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 通勤旅客正在搭上一列高速列車。",
                    "(B) 長椅已沿著火車月台整齊排列。",
                    "(C) 行李正從貨運車廂卸下。",
                    "(D) 車長正在向乘客查收車票。"
                ],
                scriptTranslation: "(A) 通勤者正在登車。\n(B) 長椅沿著月台排列。\n(C) 行李正被卸下車廂。\n(D) 車長正在驗票。",
                keyClue: "【火車站月台景觀題】月台邊緣設置黃色警示線，數張金屬長椅沿著牆面排列。",
                optionExplanations: [
                    "(A) 錯誤：列車尚未進站，旅客在月台等候，無登車動作。",
                    "(B) 正確：月台上整齊擺放著供乘客休憩的長椅。",
                    "(C) 錯誤：無貨物列車與卸貨動作。",
                    "(D) 錯誤：無查票員驗票畫面。"
                ],
                difficulty: 2,
                tags: ["Transit", "Train", "Station"]
            ),
            TOEICQuestion(
                id: "p1_09",
                part: .part1,
                imageName: "part1_09",
                audioScript: "(A) A receptionist is handing a room keycard to a guest.\n(B) Cleaning carts are blocking the hallway.\n(C) Luggage is being weighed at the registration desk.\n(D) An elevator door is closing automatically.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) A receptionist is handing a room keycard to a guest.",
                    "(B) Cleaning carts are blocking the hallway.",
                    "(C) Luggage is being weighed at the registration desk.",
                    "(D) An elevator door is closing automatically."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 櫃檯接待員正將房間房卡遞給房客。",
                    "(B) 清潔推車阻擋了走廊通道。",
                    "(C) 行李正在登記櫃檯處稱重。",
                    "(D) 電梯門正在自動關閉。"
                ],
                scriptTranslation: "(A) 接待員正遞房卡給房客。\n(B) 清潔車擋住走廊。\n(C) 行李在櫃檯稱重。\n(D) 電梯門正在關閉。",
                keyClue: "【飯店大廳櫃檯互動題】接待人員微笑將卡套中的房卡遞給櫃檯外的旅客。",
                optionExplanations: [
                    "(A) 正確：接待員雙手遞出房卡完成入住手續，動作極為明確。",
                    "(B) 錯誤：現場為大廳櫃檯，無清潔推車阻擋走道。",
                    "(C) 錯誤：飯店櫃檯不秤重行李，混淆機場值機概念。",
                    "(D) 錯誤：未拍攝到電梯關門畫面。"
                ],
                difficulty: 1,
                tags: ["Hotel", "Reception", "Customer Service"]
            ),
            TOEICQuestion(
                id: "p1_10",
                part: .part1,
                imageName: "part1_10",
                audioScript: "(A) Books have been neatly organized on tall wooden shelves.\n(B) A librarian is stamping due dates on return cards.\n(C) Study desks have been stacked against the wall.\n(D) Computer monitors have been turned off completely.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) Books have been neatly organized on tall wooden shelves.",
                    "(B) A librarian is stamping due dates on return cards.",
                    "(C) Study desks have been stacked against the wall.",
                    "(D) Computer monitors have been turned off completely."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 書籍已整齊排列在高大的木質書架上。",
                    "(B) 圖書館員正在還書卡上蓋到期戳印。",
                    "(C) 研讀桌已被堆疊靠在牆邊。",
                    "(D) 電腦螢幕已完全關閉電源。",
                ],
                scriptTranslation: "(A) 書籍整齊排列在木架上。\n(B) 館員在書卡蓋章。\n(C) 研讀桌堆在牆邊。\n(D) 電腦螢幕已關閉。",
                keyClue: "【圖書館靜態描述題】高聳木架整齊擺滿書籍，書脊分類清晰。",
                optionExplanations: [
                    "(A) 正確：書架上琳瑯滿目的圖書整齊直立排列。",
                    "(B) 錯誤：畫面中無館員蓋章動作。",
                    "(C) 錯誤：書桌正常擺設於中央供讀者使用，未被堆疊 (stacked)。",
                    "(D) 錯誤：查詢台電腦螢幕亮著，未關閉。"
                ],
                difficulty: 2,
                tags: ["Library", "Books", "Shelves"]
            ),
            TOEICQuestion(
                id: "p1_11",
                part: .part1,
                imageName: "part1_11",
                audioScript: "(A) Large umbrellas are providing shade over outdoor dining tables.\n(B) Waiters are taking orders from patrons under the canopy.\n(C) Menus are being distributed to seated customers.\n(D) Tablecloths are being replaced after lunch service.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) Large umbrellas are providing shade over outdoor dining tables.",
                    "(B) Waiters are taking orders from patrons under the canopy.",
                    "(C) Menus are being distributed to seated customers.",
                    "(D) Tablecloths are being replaced after lunch service."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 大遮陽傘為戶外用餐桌提供了遮蔭。",
                    "(B) 服務生正在雨棚下向顧客點餐。",
                    "(C) 菜單正被發給已就座的客人。",
                    "(D) 桌巾正在午餐服務結束後進行更換。"
                ],
                scriptTranslation: "(A) 遮陽傘為戶外餐桌提供遮蔭。\n(B) 服務生正在點餐。\n(C) 菜單正被分發給客人。\n(D) 桌巾正被更換。",
                keyClue: "【戶外餐廳景觀題】露天咖啡座撐起多頂遮陽大傘，為餐桌阻擋陽光。",
                optionExplanations: [
                    "(A) 正確：戶外用餐區張開的多頂大型遮陽傘遮蔽著餐桌。",
                    "(B) 錯誤：無服務生點餐動作。",
                    "(C) 錯誤：桌上已放有餐具，無人發放菜單。",
                    "(D) 錯誤：無更換桌巾動作。"
                ],
                difficulty: 2,
                tags: ["Restaurant", "Outdoor", "Patio"]
            ),
            TOEICQuestion(
                id: "p1_12",
                part: .part1,
                imageName: "part1_12",
                audioScript: "(A) Factory machinery is being assembled by hand.\n(B) Components are moving along an automated conveyor belt.\n(C) Workers are taking a break in the employee cafeteria.\n(D) Raw materials are being delivered by truck.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) Factory machinery is being assembled by hand.",
                    "(B) Components are moving along an automated conveyor belt.",
                    "(C) Workers are taking a break in the employee cafeteria.",
                    "(D) Raw materials are being delivered by truck."
                ],
                correctAnswer: 1,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 工廠機具正在由手工進行組裝。",
                    "(B) 零組件正沿著自動輸送帶運送前進。",
                    "(C) 工人們正在員工餐廳休息。",
                    "(D) 原物料正由貨車運送抵達。"
                ],
                scriptTranslation: "(A) 機具正被手工組裝。\n(B) 零件正沿輸送帶運送。\n(C) 工人在餐廳休息。\n(D) 原料正由卡車送達。",
                keyClue: "【工廠自動化生產線】金屬輸送帶運送精密零件，穿過工業感應器。",
                optionExplanations: [
                    "(A) 錯誤：生產線為高度自動化機具，非手工組裝重型機械。",
                    "(B) 正確：輸送帶上擺放著排隊前進的電子零組件。",
                    "(C) 錯誤：廠房內有作業員專注監控，非員工休息室。",
                    "(D) 錯誤：室內廠區無卡車卸貨。"
                ],
                difficulty: 2,
                tags: ["Factory", "Conveyor", "Manufacturing"]
            ),
            TOEICQuestion(
                id: "p1_13",
                part: .part1,
                imageName: "part1_13",
                audioScript: "(A) A paved walkway curves through a public landscaped park.\n(B) Trees are being planted along the roadway.\n(C) Lawnmowers are trimming grass on the hill.\n(D) Street lamps are being installed by utility crews.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) A paved walkway curves through a public landscaped park.",
                    "(B) Trees are being planted along the roadway.",
                    "(C) Lawnmowers are trimming grass on the hill.",
                    "(D) Street lamps are being installed by utility crews."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 一條鋪石步道蜿蜒穿過這座公眾景觀公園。",
                    "(B) 樹木正被種植在道路兩側。",
                    "(C) 割草機正在山坡上修剪草皮。",
                    "(D) 路燈正由電力工程人員安裝中。"
                ],
                scriptTranslation: "(A) 鋪石步道穿過景觀公園。\n(B) 樹木正被種植在路旁。\n(C) 割草機在修剪草皮。\n(D) 路燈正在被安裝。",
                keyClue: "【公園戶外景緻題】整齊的石板步道在綠樹與草皮之間彎曲延伸。",
                optionExplanations: [
                    "(A) 正確：平整的石鋪行人步道蜿蜒穿越公園樹林。",
                    "(B) 錯誤：樹木均為已成熟成蔭的林木，無植樹動作。",
                    "(C) 錯誤：無割草機或園丁修剪動作。",
                    "(D) 錯誤：路燈已建置完成，無施工人員。"
                ],
                difficulty: 1,
                tags: ["Park", "Nature", "Walkway"]
            ),
            TOEICQuestion(
                id: "p1_14",
                part: .part1,
                imageName: "part1_14",
                audioScript: "(A) An automobile has been elevated on a hydraulic lift.\n(B) Tires are being loaded into the trunk of a car.\n(C) A mechanic is washing a windshield with a sponge.\n(D) Fuel is being pumped into a vehicle's tank.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) An automobile has been elevated on a hydraulic lift.",
                    "(B) Tires are being loaded into the trunk of a car.",
                    "(C) A mechanic is washing a windshield with a sponge.",
                    "(D) Fuel is being pumped into a vehicle's tank."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 一輛汽車已被架高在油壓升降機上。",
                    "(B) 輪胎正被裝入汽車後車廂中。",
                    "(C) 技師正用海綿清洗擋風玻璃。",
                    "(D) 燃油正被注入車輛油箱中。"
                ],
                scriptTranslation: "(A) 汽車已被架高在升降機上。\n(B) 輪胎正被裝進後車廂。\n(C) 技師正在洗擋風玻璃。\n(D) 正在為車輛加油。",
                keyClue: "【汽車維修廠設備題】車輛底盤由雙柱油壓升降機升起，技師在下方檢查底盤。",
                optionExplanations: [
                    "(A) 正確：汽車已被升降柱穩固抬高至半空中便於檢修。",
                    "(B) 錯誤：後車廂閉合，無搬運輪胎動作。",
                    "(C) 錯誤：非洗車場，無清洗玻璃動作。",
                    "(D) 錯誤：非加油站，無加油槍作業。"
                ],
                difficulty: 2,
                tags: ["Automotive", "Repair", "Workshop"]
            ),
            TOEICQuestion(
                id: "p1_15",
                part: .part1,
                imageName: "part1_15",
                audioScript: "(A) Empty seating rows face a well-lit presentation stage.\n(B) A speaker is addressing a crowded auditorium.\n(C) Stage curtains are being drawn open by stagehands.\n(D) Microphones are being dismantled from the podium.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) Empty seating rows face a well-lit presentation stage.",
                    "(B) A speaker is addressing a crowded auditorium.",
                    "(C) Stage curtains are being drawn open by stagehands.",
                    "(D) Microphones are being dismantled from the podium."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 空著的成排座位正對著採光明亮的演講舞台。",
                    "(B) 一位演講者正向座無虛席的禮堂發表談話。",
                    "(C) 舞台布幕正由劇務人員拉開。",
                    "(D) 麥克風正從講台上被拆除。"
                ],
                scriptTranslation: "(A) 空座位正對著演講台。\n(B) 講者正對滿座禮堂演講。\n(C) 舞台布幕正被拉開。\n(D) 麥克風正從講台拆除。",
                keyClue: "【大型會議禮堂靜態題】階梯式座席空無一人，前方舞台打著柔和投射燈。",
                optionExplanations: [
                    "(A) 正確：整齊成排的空座椅面向前方佈置妥當的演講舞台。",
                    "(B) 錯誤：現場尚未入場，無聽眾或講者演說。",
                    "(C) 錯誤：布幕固定於兩側，無人拉動。",
                    "(D) 錯誤：講台麥克風固定就位，未被拆解。"
                ],
                difficulty: 2,
                tags: ["Auditorium", "Conference", "Stage"]
            ),
            TOEICQuestion(
                id: "p1_16",
                part: .part1,
                imageName: "part1_16",
                audioScript: "(A) Shipping containers are stacked in a terminal yard.\n(B) A cargo vessel is sinking into the harbor waters.\n(C) Dockworkers are rowing small boats along the pier.\n(D) Truck drivers are fueling their engines at the depot.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) Shipping containers are stacked in a terminal yard.",
                    "(B) A cargo vessel is sinking into the harbor waters.",
                    "(C) Dockworkers are rowing small boats along the pier.",
                    "(D) Truck drivers are fueling their engines at the depot."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 貨櫃堆疊在貨運碼頭的堆場內。",
                    "(B) 一艘貨船正沉入港口水域中。",
                    "(C) 碼頭工人們正沿著突堤划小船。",
                    "(D) 卡車司機正在維修廠為引擎加油。"
                ],
                scriptTranslation: "(A) 貨櫃堆疊在碼頭堆場。\n(B) 貨船正在沉沒。\n(C) 工人在碼頭划小船。\n(D) 司機正在加油。",
                keyClue: "【海運港口貨櫃題】五顏六色的標準貨櫃 (shipping containers) 像積木般層層疊放。",
                optionExplanations: [
                    "(A) 正確：大量彩色海運貨櫃整齊堆疊在港灣貨櫃場。",
                    "(B) 錯誤：貨船平穩靠泊，荒謬干擾項。",
                    "(C) 錯誤：工業貨港無人划划艇。",
                    "(D) 錯誤：無司機加油畫面。"
                ],
                difficulty: 1,
                tags: ["Port", "Shipping", "Logistics"]
            ),
            TOEICQuestion(
                id: "p1_17",
                part: .part1,
                imageName: "part1_17",
                audioScript: "(A) Artwork has been mounted on the gallery walls.\n(B) An artist is painting on a canvas with a brush.\n(C) Sculptures are being packed into wooden crates.\n(D) Visitors are purchasing admission tickets at the desk.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) Artwork has been mounted on the gallery walls.",
                    "(B) An artist is painting on a canvas with a brush.",
                    "(C) Sculptures are being packed into wooden crates.",
                    "(D) Visitors are purchasing admission tickets at the desk."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 藝術畫作已裱框懸掛在展覽館牆面上。",
                    "(B) 藝術家正用畫筆在畫布上作畫。",
                    "(C) 雕像正被打包進木箱中。",
                    "(D) 參觀者正在櫃檯購買入場門票。"
                ],
                scriptTranslation: "(A) 藝術品已掛在展牆上。\n(B) 畫家正在畫布上作畫。\n(C) 雕像正被裝進木箱。\n(D) 參觀者正在買門票。",
                keyClue: "【美術館展廳題】白牆掛著裝飾典雅的油畫框，地面投射溫暖軌道燈光。",
                optionExplanations: [
                    "(A) 正確：精美畫作已被固定懸掛 (mounted) 於展覽館白牆上。",
                    "(B) 錯誤：畫作均已完成展示，無現場畫家作畫。",
                    "(C) 錯誤：無雕刻品裝箱動作。",
                    "(D) 錯誤：展廳內部非售票處。"
                ],
                difficulty: 2,
                tags: ["Gallery", "Museum", "Art"]
            ),
            TOEICQuestion(
                id: "p1_18",
                part: .part1,
                imageName: "part1_18",
                audioScript: "(A) Desktop computers are aligned in rows across workbenches.\n(B) Cables are being unplugged from the central server.\n(C) Technicians are replacing hard drives in a computer tower.\n(D) Students are taking notes in spiral notebooks.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) Desktop computers are aligned in rows across workbenches.",
                    "(B) Cables are being unplugged from the central server.",
                    "(C) Technicians are replacing hard drives in a computer tower.",
                    "(D) Students are taking notes in spiral notebooks."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 桌上型電腦沿著工作台整齊成排排列。",
                    "(B) 電纜線正從中央伺服器被拔除。",
                    "(C) 技師正在電腦主機內更換硬碟。",
                    "(D) 學生們正在線圈筆記本上記筆記。"
                ],
                scriptTranslation: "(A) 桌上型電腦整齊成排排列。\n(B) 電纜正從伺服器拔除。\n(C) 技師正在更換硬碟。\n(D) 學生正在做筆記。",
                keyClue: "【電腦教室/實驗室題】多排螢幕與鍵盤整齊排列於長型辦公桌上。",
                optionExplanations: [
                    "(A) 正確：桌上型電腦設備整齊排列在工作長桌上。",
                    "(B) 錯誤：線路整齊收納，無人拔線。",
                    "(C) 錯誤：無硬體維修拆卸畫面。",
                    "(D) 錯誤：桌上無筆記本或學生手寫動作。"
                ],
                difficulty: 1,
                tags: ["Technology", "Computers", "Office"]
            ),
            TOEICQuestion(
                id: "p1_19",
                part: .part1,
                imageName: "part1_19",
                audioScript: "(A) A chef is stirring ingredients in a stainless steel pan.\n(B) Dishes are being washed in a commercial sink.\n(C) Groceries are being unpacked from brown paper bags.\n(D) Menus are being printed on a digital press.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) A chef is stirring ingredients in a stainless steel pan.",
                    "(B) Dishes are being washed in a commercial sink.",
                    "(C) Groceries are being unpacked from brown paper bags.",
                    "(D) Menus are being printed on a digital press."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 主廚正用鍋鏟攪拌不鏽鋼平底鍋裡的食材。",
                    "(B) 餐盤正在商業洗碗槽中被清洗。",
                    "(C) 食材正從牛皮紙袋中被拿出來。",
                    "(D) 菜單正由數位印刷機印製中。"
                ],
                scriptTranslation: "(A) 主廚在平底鍋內攪拌食材。\n(B) 餐盤正在水槽洗滌。\n(C) 食材正從紙袋取出。\n(D) 菜單正在印刷。",
                keyClue: "【商業廚房烹飪題】廚師頭戴高白帽、身著廚師服，右手持木鏟翻炒平底鍋食材。",
                optionExplanations: [
                    "(A) 正確：主廚正在爐台前手持鍋鏟翻炒鍋中料理。",
                    "(B) 錯誤：水槽在背景且無洗碗動作。",
                    "(C) 錯誤：未見牛皮紙袋，食材已在鍋中加熱。",
                    "(D) 錯誤：非印刷廠，無印刷機具。"
                ],
                difficulty: 1,
                tags: ["Kitchen", "Cooking", "Chef"]
            ),
            TOEICQuestion(
                id: "p1_20",
                part: .part1,
                imageName: "part1_20",
                audioScript: "(A) Pedestrians are crossing a street at a designated crosswalk.\n(B) Traffic cones are blocking vehicular traffic on a bridge.\n(C) Bicycles are chained to a metal railing.\n(D) A bus driver is opening doors for passengers.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) Pedestrians are crossing a street at a designated crosswalk.",
                    "(B) Traffic cones are blocking vehicular traffic on a bridge.",
                    "(C) Bicycles are chained to a metal railing.",
                    "(D) A bus driver is opening doors for passengers."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 行人們正在指定的斑馬線處穿越街道。",
                    "(B) 交通錐正在橋上阻擋車輛通行。",
                    "(C) 自行車被鐵鍊鎖在金屬欄杆上。",
                    "(D) 公車司機正在為乘客開啟車門。"
                ],
                scriptTranslation: "(A) 行人正走斑馬線過街。\n(B) 交通錐在橋上阻礙交通。\n(C) 腳踏車被鎖在欄杆上。\n(D) 公車司機正在開門。",
                keyClue: "【城市街景穿越馬路題】行人跟隨綠燈信號，步行穿過白色的斑馬線 (crosswalk)。",
                optionExplanations: [
                    "(A) 正確：多位行人正步伐一致走在十字路口斑馬線上過馬路。",
                    "(B) 錯誤：路面通暢無交通錐阻擋。",
                    "(C) 錯誤：路邊無自行車上鎖畫面。",
                    "(D) 錯誤：車輛均在停等線前等待，無公車上下客。"
                ],
                difficulty: 1,
                tags: ["Street", "City", "Pedestrians"]
            ),
            TOEICQuestion(
                id: "p1_21",
                part: .part1,
                imageName: "part1_21",
                audioScript: "(A) Best-selling books are showcased on promotional tables.\n(B) A cashier is wrapping a novel in gift paper.\n(C) A ladder is leaning against an empty bookshelf.\n(D) Store windows are being wiped down with glass cleaner.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) Best-selling books are showcased on promotional tables.",
                    "(B) A cashier is wrapping a novel in gift paper.",
                    "(C) A ladder is leaning against an empty bookshelf.",
                    "(D) Store windows are being wiped down with glass cleaner."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 暢銷書籍被陳列在促銷展示桌上。",
                    "(B) 店員正用包裝紙包裝一本小說。",
                    "(C) 一把梯子正靠在一座空書架旁。",
                    "(D) 門市櫥窗正用玻璃清潔劑擦拭中。"
                ],
                scriptTranslation: "(A) 暢銷書陳列在促銷桌上。\n(B) 店員正在包裝小說。\n(C) 梯子靠在空書架上。\n(D) 櫥窗正被擦拭乾淨。",
                keyClue: "【書店陳列題】店門口特展平台陳列立式精裝書籍與推薦立牌。",
                optionExplanations: [
                    "(A) 正確：書籍封面朝上陳列於中央展示平台吸引顧客。",
                    "(B) 錯誤：櫃檯無禮品包裝動作。",
                    "(C) 錯誤：書架均擺滿圖書，且無靠牆鋁梯。",
                    "(D) 錯誤：櫥窗明淨無擦窗清潔動作。"
                ],
                difficulty: 2,
                tags: ["Bookstore", "Retail", "Display"]
            ),
            TOEICQuestion(
                id: "p1_22",
                part: .part1,
                imageName: "part1_22",
                audioScript: "(A) A housekeeper is spreading clean sheets across a hotel bed.\n(B) Suitcases are being packed inside a closet.\n(C) Curtains have been drawn to block out sunlight.\n(D) Room service is delivering a breakfast tray.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) A housekeeper is spreading clean sheets across a hotel bed.",
                    "(B) Suitcases are being packed inside a closet.",
                    "(C) Curtains have been drawn to block out sunlight.",
                    "(D) Room service is delivering a breakfast tray."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 房務員正在飯店雙人床上鋪平乾淨的床單。",
                    "(B) 行李箱正在衣櫃裡被打包收納。",
                    "(C) 窗簾已被拉上以阻擋陽光。",
                    "(D) 客房服務人員正在送遞早餐托盤。"
                ],
                scriptTranslation: "(A) 房務員正在鋪平床單。\n(B) 行李箱正在衣櫃被打包。\n(C) 窗簾已被拉上遮陽。\n(D) 客房服務正在送餐。",
                keyClue: "【飯店客房房務整理題】穿制服的房務人員雙手拉直白色床單邊角撫平皺摺。",
                optionExplanations: [
                    "(A) 正確：房務人員正雙手鋪展並拉平床單進行鋪床服務。",
                    "(B) 錯誤：客房內無行李箱或收納打包動作。",
                    "(C) 錯誤：窗簾完全敞開，陽光灑入室內。",
                    "(D) 錯誤：無餐車或送餐人員。"
                ],
                difficulty: 2,
                tags: ["Hotel", "Housekeeping", "Bed"]
            ),
            TOEICQuestion(
                id: "p1_23",
                part: .part1,
                imageName: "part1_23",
                audioScript: "(A) A delivery courier is scanning a parcel label outside a residence.\n(B) Packages are falling off an open delivery truck.\n(C) A mailbox is being installed next to a driveway.\n(D) A customer is signing a receipt with a stylus pen.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) A delivery courier is scanning a parcel label outside a residence.",
                    "(B) Packages are falling off an open delivery truck.",
                    "(C) A mailbox is being installed next to a driveway.",
                    "(D) A customer is signing a receipt with a stylus pen."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 快遞員正在住宅門外掃描包裹上的條碼標籤。",
                    "(B) 包裹正從敞開的貨車上掉落下來。",
                    "(C) 一個信箱正被安裝在車道旁邊。",
                    "(D) 顧客正用觸控筆在收據上簽名。"
                ],
                scriptTranslation: "(A) 快遞員正在掃描包裹條碼。\n(B) 包裹從貨車掉落。\n(C) 信箱正在被安裝。\n(D) 顧客正在用觸控筆簽收。",
                keyClue: "【物流配送題】身穿快遞公司背心的配送員手持 PDA 掃描紙箱上的快遞單據。",
                optionExplanations: [
                    "(A) 正確：快遞人員正手持掃描終端對準手中包裹確認投遞資訊。",
                    "(B) 錯誤：車上貨物整齊放置，無掉落事故。",
                    "(C) 錯誤：信箱已建置多年，無施工安裝動作。",
                    "(D) 錯誤：門口只有快遞員一人，無簽收客人。"
                ],
                difficulty: 1,
                tags: ["Delivery", "Courier", "Logistics"]
            ),
            TOEICQuestion(
                id: "p1_24",
                part: .part1,
                imageName: "part1_24",
                audioScript: "(A) Office workers are waiting in front of closed elevator doors.\n(B) Maintenance technicians are repairing an escalator mechanism.\n(C) People are rushing down a concrete emergency staircase.\n(D) Cleaning signs are warning pedestrians of slippery floors.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) Office workers are waiting in front of closed elevator doors.",
                    "(B) Maintenance technicians are repairing an escalator mechanism.",
                    "(C) People are rushing down a concrete emergency staircase.",
                    "(D) Cleaning signs are warning pedestrians of slippery floors."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 上班族們正在緊閉的電梯門前等候。",
                    "(B) 維修技師正在修理手扶梯機械構造。",
                    "(C) 人們正匆忙跑下混凝土緊急逃生梯。",
                    "(D) 清潔警示牌正在警告行人地面濕滑。"
                ],
                scriptTranslation: "(A) 上班族在電梯門前等候。\n(B) 技師正在修理手扶梯。\n(C) 人們正跑下逃生梯。\n(D) 地面有小心地滑警示牌。",
                keyClue: "【辦公室電梯廳題】數位提著公事包的上班族注視著上方樓層顯示燈等待電梯。",
                optionExplanations: [
                    "(A) 正確：多名商務人士在電梯門前安靜排隊等候電梯抵達。",
                    "(B) 錯誤：此處為升降電梯，非電扶梯 (escalator)。",
                    "(C) 錯誤：非逃生樓梯間。",
                    "(D) 錯誤：地面乾淨乾燥，無立式黃色小心地滑警示牌。"
                ],
                difficulty: 1,
                tags: ["Office", "Elevator", "Commute"]
            ),
            TOEICQuestion(
                id: "p1_25",
                part: .part1,
                imageName: "part1_25",
                audioScript: "(A) Fresh vegetables are displayed in wooden crates at an outdoor stall.\n(B) Vendors are packing unsold produce into storage refrigerators.\n(C) A buyer is bargaining with a farmer under a tent canopy.\n(D) Tarps are being tied down against heavy coastal winds.",
                prompt: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                options: [
                    "(A) Fresh vegetables are displayed in wooden crates at an outdoor stall.",
                    "(B) Vendors are packing unsold produce into storage refrigerators.",
                    "(C) A buyer is bargaining with a farmer under a tent canopy.",
                    "(D) Tarps are being tied down against heavy coastal winds."
                ],
                correctAnswer: 0,
                promptTranslation: "請觀察題目圖片，選出最貼切的動作或場景描述：",
                optionsTranslation: [
                    "(A) 新鮮蔬菜陳列在戶外攤位的木製果菜箱中。",
                    "(B) 攤商正把未售出的農產品裝進冷藏冰箱。",
                    "(C) 買家正在帳篷蓬頂下與農夫討價還價。",
                    "(D) 防水帆布正被綑綁以防沿海強風吹襲。"
                ],
                scriptTranslation: "(A) 新鮮蔬菜陳列在木箱內。\n(B) 攤商在收攤冷藏。\n(C) 買家在討價還價。\n(D) 帆布正在被加固防風。",
                keyClue: "【農夫市集陳列題】條紋遮雨棚下，木製淺箱分門別類擺滿番茄、胡蘿蔔與綠葉蔬菜。",
                optionExplanations: [
                    "(A) 正確：農場直送新鮮蔬果分層整齊擺放在木箱中供挑選。",
                    "(B) 錯誤：正值營業尖峰，無收攤進冰箱動作。",
                    "(C) 錯誤：無激烈討價還價對談畫面。",
                    "(D) 錯誤：天氣晴朗微風，無加固帆布作業。"
                ],
                difficulty: 1,
                tags: ["Market", "Produce", "Outdoor"]
            )
        ]
    }
}
