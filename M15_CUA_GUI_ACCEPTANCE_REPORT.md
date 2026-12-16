# M15 Word Example & Contextual Translation — Cua Driver & Emulator GUI Acceptance Report

## 1. Environment
- **Emulator**: `Pixel_8_API_35` (`emulator-5554`)
- **Cua Driver**: `/Users/andy/.local/bin/cua-driver` (daemon running, `Android Emulator - Pixel_8_API_35:5554` verified via `list_windows`)
- **Build**: `Android/EnglishCoachAndroid/app/build/outputs/apk/debug/app-debug.apk`

## 2. GUI Acceptance Checklist

| # | Acceptance Item | Observed Behavior | Status |
|---|---|---|---|
| 1 | 從單字頁開啟 | Dashboard → 開始今日練習 → 翻面 `village` → 點擊「情境翻譯・口說練習」開啟「單字例句・情境翻譯」 | PASS |
| 2 | 單字及音標正確 | 顯示真實單字 `village`、`/ˈvɪɫədʒ/`、`n.`、`村莊`（無寫死 `sales`） | PASS |
| 3 | 播放單字發音 | 點擊右側紫色圓形發音按鈕呼叫 `TtsManager` | PASS |
| 4 | 播放完整例句 | 點擊「聆聽例句」呼叫 `TtsManager.speakManuallyExample` | PASS |
| 5 | 英翻中 | 預設顯示 `🇺🇸 英文例句`、`英 ➔ 中`、`🇹🇼 繁中翻譯` | PASS |
| 6 | 中翻英 | 點擊切換後更新為 `🇹🇼 中文句意`、`中 ➔ 英`、`🇺🇸 英文譯文`，句意與譯文同步對調 | PASS |
| 7 | 翻譯這句 | 點擊後呼叫 `MlKitTranslationService`，顯示真實繁中翻譯成果「該公司正在探索在附近的村莊開發生態旅遊的機會。」 | PASS |
| 8 | 複習這個單字 | 點擊後展開「SM-2 智慧記憶追蹤」卡片，顯示真實狀態（`2.50`、`0 天`、`0 次`、`尚未排程`、`安全保護中`） | PASS |
| 9 | 開始口說練習 | 點擊後進入既有「情境口說練習」畫面，帶入目前單字與方向；返回後回到例句畫面 | PASS |
| 10 | 完成並返回 | 點擊右上角「完成」返回原單字學習頁（`village` 單字卡） | PASS |
| 11 | Light Mode | 淡紫灰背景 `#F2F2F7`、白色圓角卡片、2×2 色彩按鈕皆符合 iOS 截圖規範 | PASS |
| 12 | Dark Mode | 切換深色模式後卡片、標籤、按鈕對比清晰無裁切 | PASS |
| 13 | 不同單字測試 | 切換至第二個單字 `valid`（`/ˈvæɫɪd/`、`adj.`、`有效的`）及對應例句，顯示完全正確 | PASS |

## 3. Captured Emulator Screenshots (Artifacts)
- Light Mode (`village`): `/Users/andy/.gemini/antigravity-cli/brain/5d08996c-374a-4f49-862a-5e03cd98ee5d/scratch/emu_04_word_example_light.png`
- Translation Result & SM-2 Card: `/Users/andy/.gemini/antigravity-cli/brain/5d08996c-374a-4f49-862a-5e03cd98ee5d/scratch/emu_05c_scrolled.png`
- ZH-to-EN Direction Switch: `/Users/andy/.gemini/antigravity-cli/brain/5d08996c-374a-4f49-862a-5e03cd98ee5d/scratch/emu_06_zh_to_en.png`
- Contextual Speaking Transition: `/Users/andy/.gemini/antigravity-cli/brain/5d08996c-374a-4f49-862a-5e03cd98ee5d/scratch/emu_07_speaking.png`
- Dark Mode Second Word (`valid`): `/Users/andy/.gemini/antigravity-cli/brain/5d08996c-374a-4f49-862a-5e03cd98ee5d/scratch/emu_09_second_word_dark.png`
