# M11 Remaining Gaps & Pixel 8a Physical Device QA Checklist

## 1. 尚待補齊之軟體功能項目（非阻斷性）
1. **Photo Translation 中文圖片 OCR（受限於 `app/build.gradle.kts` 保護規則）**：
   - 需經使用者核准於 `app/build.gradle.kts` 加入 `com.google.mlkit:text-recognition-chinese` 後，即可在 `MlKitPhotoOcrService` 啟用中文圖片文字辨識。
2. **TOEIC Listening 獨立模擬測驗與錯題複習專用 UI**：
   - `ToeicListeningWrongStore` 已記錄聽力錯題，`ToeicListeningRepository` 已支援 `ToeicTestResultEntity`，尚待補上專用交卷模式與錯題複習列表 UI。
3. **TOEIC Reading Wrong Review Part 篩選膠囊**：
   - `ToeicReadingViewModel.startWrongAnswerReview(partFilter)` 已支援篩選，UI 尚待加上 `全部 / Part 5 / Part 6 / Part 7` 膠囊列。
4. **GentleRecommendationManager**：
   - 各單元完成後的「溫和 PRO 推薦卡」尚未移植。

---

## 2. Pixel 8a 實體設備人工驗收清單（DEVICE QA PENDING）
> `adb devices -l` 確認目前無實體 Pixel 8a 連線，以下項目須於實機連接後由人工／實機 QA 執行：

| # | 驗收類別 | 測試步驟與預期結果 | 狀態 |
|---|---|---|---|
| 1 | 麥克風與語音辨識（Speaking / Voice Translation） | 實機允許 `RECORD_AUDIO` 權限，分別以英文與繁體中文唸出句子，確認即時轉錄、LCS 比對分數與 ML Kit 雙向翻譯結果正確。 | **DEVICE QA PENDING** |
| 2 | 相機與相簿（Photo Translation） | 實機允許 `CAMERA` 權限拍攝英文文件，並從相簿選取長截圖；確認方向校正、雙指縮放、OCR 辨識與加入個人收藏正常且無 OOM。 | **DEVICE QA PENDING** |
| 3 | TTS 發音與音訊焦點 | 實機開啟單字連續發音並切換至背景／鎖屏，確認發音正確暫停且無重複疊音。 | **DEVICE QA PENDING** |
| 4 | Google Play Billing Sandbox | 使用授權測試帳號於 Paywall 測試月訂／年訂購買流程、取消流程與「恢復購買」，確認顯示 `localizedPrice` 且權益即時生效。 | **DEVICE QA PENDING** |
| 5 | 網路切換與離線容錯 | 關閉 Wi-Fi / 行動網路測試離線單字學習、已下載 ML Kit 模型翻譯，以及未下載模型／廣告載入時的友善錯誤提示。 | **DEVICE QA PENDING** |
| 6 | App 背景切換與系統深色模式 | 於學習／測驗／限時閱讀中切至背景並切換系統深色模式後返回，確認狀態保留且深淺色對比清晰。 | **DEVICE QA PENDING** |
