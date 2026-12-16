# EnglishCoach — App Store Connect 年齡分級問卷與供應地區設定操作指南

本指南專為 **EnglishCoach iOS** 提交 App Store 審查前之后台人工設定所編寫，包含最新的「年齡分級問卷」以及「供應地區調整（取消中國大陸）」。

---

## 一、年齡分級問卷（Age Rating Questionnaire）

### 1.1 操作路徑
1. 登入 [Apple Developer / App Store Connect](https://appstoreconnect.apple.com/)。
2. 點選 **「我的 App (Apps)」** > 選擇 **「EnglishCoach」**。
3. 於左側側邊欄導航至 **「一般 (General)」** > **「App 資訊 (App Information)」**。
4. 在右側頁面找到 **「年齡分級 (Age Rating)」** 區塊。
5. 點擊 **「編輯 (Edit)」** 或 **「設定年齡分級 (Set Up Age Rating)」** 進入問卷流程。

---

### 1.2 兩項最新關鍵問題與判斷依據

#### 1. 位置分享 / 位置共享 (Location Sharing / Shared Location)
- **問卷定義**：此 App 是否允許使用者與他人共享其真實地理位置（如即時定位、好友位置地圖、打卡追蹤等）？
- **EnglishCoach 實際架構審查**：
  - 本 App 為英文學習與多益備考工具，包含單字間隔複習、聽力、閱讀、照片翻譯與語音辨識功能。
  - 本 App **絕無** 取得、收集或與任何第三方共享使用者真實 GPS 地理位置的功能。
  - *注意*：App 內「分享給朋友解鎖多益閱讀」僅為呼叫 iOS 系統原生 Share Sheet 分享 App Store 商店連結，**絕不包含任何位置資訊**。
- **填答選項**：**否（No）**。

#### 2. 交友與約會 / 交友和親密關係 (Dating & Relationships / Dating and Relationships)
- **問卷定義**：此 App 是否具有讓使用者彼此尋找伴侶、約會、交友配對、建立浪漫或親密關係之功能？
- **EnglishCoach 實際架構審查**：
  - 本 App 是完全專注於英語多益教學的個人化學習工具，沒有使用者註冊社交帳號、沒有公開社群動態牆、沒有私訊互動、沒有配對機制。
  - 紫色鸚鵡為本機端 SwiftUI 繪製的虛擬學習陪伴吉祥物，僅提供溫和激勵與完課動畫，不屬於任何真人互動或交友系統。
  - 完課畫面之「分享給 1 位朋友」僅透過原生系統分享面板傳送商店推廣連結，不構成交友或親密關係功能。
- **填答選項**：**否（No）**。

---

### 1.3 其餘常見項目建議勾選
| 檢查項目 | EnglishCoach 現狀 | 填答選項 |
| :--- | :--- | :--- |
| 卡通或奇幻暴力 | 紫色鸚鵡無任何打鬥或暴力動作 | **無（None）** |
| 擬真暴力 | 無 | **無（None）** |
| 性感或裸露內容 | 純英語單字與多益商務文章 | **無（None）** |
| 醫療/治療資訊 | 無 | **無（None）** |
| 酒精、菸草或藥物使用 | 無 | **無（None）** |
| 模擬賭博 | 無 | **無（None）** |
| 自由網路瀏覽 | 僅開啟固定官方條款/社群連結，無內嵌開放式瀏覽器 | **否（No）** |
| 競賽與獎金 | 無 | **否（No）** |

> **填寫完成後**：點選右上角「儲存 (Save)」或「完成 (Done)」，系統將自動重新計算年齡分級（通常為 **4+** 或符合教育類標準）。

---

## 二、App 供應地區：取消中國大陸（China Mainland）

### 2.1 操作路徑
1. 登入 [App Store Connect](https://appstoreconnect.apple.com/)。
2. 進入 **EnglishCoach** > 左側側邊欄點選 **「定價與供應狀況 (Pricing and Availability)」**。
3. 找到 **「App 供應狀況 (App Availability)」** 區塊。
4. 點選 **「管理供應狀況 (Manage Availability)」**。

---

### 2.2 具體操作步驟
1. 在彈出的地區選單中，展開「亞洲與大洋洲 (Asia & Oceania)」。
2. 找到 **「China mainland（中國大陸）」**，**取消勾選（Uncheck）**。
3. 確認其他地區（如 Taiwan、Hong Kong、Japan、United States 等）維持原勾選狀態不變。
4. 點擊 **「完成 (Done)」**，並於頁面右上角點擊 **「儲存 (Save)」**。

---

### 2.3 訂閱與內購商品供應地區核對（重要必備檢查）
> [!IMPORTANT]
> App 的下載供應狀況與 In-App Purchase（內購商品 / 訂閱項目）的供應狀況在 App Store Connect 中屬於不同設定！僅取消 App 本身供應不足以完整規範。

請務必同步檢查以下項目：
1. 左側選單進入 **「訂閱 (Subscriptions)」** > 進入 **EnglishCoach PRO 訂閱群組**。
2. 分別檢查：
   - **月訂閱方案** (`com.andy.EnglishCoach.subscription.monthly`)：定價 NT$99 / month
   - **年訂閱方案** (`com.andy.EnglishCoach.subscription.annual`)：定價 NT$490 / year
3. 左側選單進入 **「應用程式內購買 (In-App Purchases)」** > 檢查：
   - **永久會員方案** (`com.andy.EnglishCoach.premium`)
4. 進入各商品的 **「可用性與定價 (Availability and Pricing)」**，確認已同步排除中國大陸地區，避免在未提供服務地區產生異常訂單。

---

### 2.4 地區移除注意事項與影響評估
1. **既有使用者影響**：若之前有中國大陸地區之 Apple ID 下載過 EnglishCoach，在該地區移除後，既有用戶將無法在該地區 App Store 收到後續新版本的更新，亦無法在該地區商店中重新下載（但已安裝於裝置上的 App 仍可繼續離線使用）。
2. **審查與合規優勢**：取消中國大陸地區可完全免除中國大陸相關網際網路資訊服務備案（ICP 備案 / 應用程式備案號）之繁複審查要求。

---

## 三、設定完成確認清單

- [ ] 年齡分級問卷：已進入 App Store Connect「App 資訊」完成填寫。
- [ ] 位置共享：已確實選取「否（No）」。
- [ ] 交友和親密關係：已確實選取「否（No）」。
- [ ] App 供應地區：已於「定價與供應狀況」取消勾選「China mainland（中國大陸）」。
- [ ] 訂閱與內購商品：已同步確認商品供應地區排除中國大陸。
- [ ] 頁面儲存：所有修改均已按下「儲存 (Save)」並確認狀態更新。
