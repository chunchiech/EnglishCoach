# M16 — Cua Driver & Emulator GUI Acceptance Report

## 1. Environment
- **Emulator**: `Pixel_8_API_35` (`emulator-5554`)
- **APK**: `app-debug.apk` (`146M`)

## 2. Observed GUI Flows
| # | Flow / Screen | Observed Result | Mode | Status |
|---|---|---|---|---|
| 1 | Dashboard `英文翻譯工具` Section | Header `"英文翻譯工具"` + `"口說・截圖・例句"` pill + 3 cards (`照片截圖即時翻譯 [推薦]`, `雙向語音即時翻譯`, `單字例句情境翻譯`) | Dark | PASS |
| 2 | Photo Translation Main Screen | `"關閉"`, `"照片與截圖翻譯"`, History, `"PRO"`, Info Card, `"目前方向：英文 → 繁體中文"`, `"自動偵測中"`, `"今日免費翻譯：10 / 10"`, `"觀看廣告・增加 10 次"`, dashed picker box (`相機拍攝`, `相簿選取`) | Light & Dark | PASS |
| 3 | Direction Toggle | Tapping direction row updates `"目前方向：英文 → 繁體中文"` ↔ `"目前方向：繁體中文 → 英文"` | Dark | PASS |
| 4 | History Modal | Tapping History icon opens `"翻譯歷史（僅文字）"` empty state and `"關閉"` returns cleanly | Dark | PASS |

## 3. Emulator Screenshots (Artifacts)
- `m16_01_dashboard_tools.png` (Dashboard Translation Tools, Dark Mode)
- `m16_02_photo_light.png` (Photo Translation, Dark Mode)
- `m16_03_photo_direction_dark.png` (Photo Translation ZH->EN toggle, Dark Mode)
- `m16_04_photo_history.png` (Photo Translation History empty state)
- `m16_07_photo_light_mode.png` (Photo Translation, Light Mode)
