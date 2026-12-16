# M12 Pixel 8a Physical Device QA Report

## 1. 實體設備連線檢查
- **執行命令**：`/Users/andy/Library/Android/sdk/platform-tools/adb devices -l`
- **輸出結果**：
  ```text
  List of devices attached
  emulator-5554          device product:sdk_gphone64_arm64 model:sdk_gphone64_arm64 device:emu64a transport_id:1838
  ```
- **判定狀態**：**DEVICE QA PENDING**（目前無實體 Pixel 8a 連線；嚴格遵守「不得以 Emulator 測試冒充實機測試」原則）。

---

## 2. Pixel 8a 實機人工／現場 QA 驗收清單

| # | 測試項目 | 驗收步驟 | 預期結果 | 目前狀態 |
|---|---|---|---|---|
| 1 | App 安裝與啟動 | `adb install -r app-debug.apk` 後於 Pixel 8a 啟動 | 冷啟動無閃退，正確載入 3,600 單字與 TOEIC 題庫 | **DEVICE QA PENDING** |
| 2 | Daily Learning & TTS | 完成 10 張單字卡、開啟「連續發音」並切換背景／鎖屏 | 單字 `0.86x` / 例句 `0.81x` 發音自然，背景時正確暫停不疊音 | **DEVICE QA PENDING** |
| 3 | Speaking & 麥克風權限 | 允許 `RECORD_AUDIO`，分別以英文／中文唸出例句 | 即時轉錄、RMS 音量條與 LCS+F1 比對分數正常 | **DEVICE QA PENDING** |
| 4 | Voice Translation | 測試雙向語音辨識＋ML Kit 翻譯＋TTS 播報 | 5 秒靜音自動停止、手動停止不重複扣額度 | **DEVICE QA PENDING** |
| 5 | Camera / Gallery & Photo Translation | 允許 `CAMERA` 拍英文文件，並從相簿選長截圖雙指縮放 | EXIF 方向正確、無 OOM、OCR 辨識與收藏單字正常 | **DEVICE QA PENDING** |
| 6 | TOEIC Listening & Reading | 播放 Part 1–4 音訊與變速，完成 Reading 15 分鐘限時測驗 | 音訊焦點正常、倒數計時準確、錯題分類獨立 | **DEVICE QA PENDING** |
| 7 | Google Play Billing Sandbox | 以 License Tester 帳號檢視 Paywall 與測試購買／恢復購買 | 顯示 Play `localizedPrice`、權益生效且不破壞既有狀態機 | **DEVICE QA PENDING** |
| 8 | Dark Mode & App Background / Resume | 切換系統深色模式與設定頁主題，測驗中切至背景後恢復 | 深淺色對比清晰、測驗進度與計時器不遺失 | **DEVICE QA PENDING** |
