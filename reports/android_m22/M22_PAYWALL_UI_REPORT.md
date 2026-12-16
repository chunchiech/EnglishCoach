# M22 PRO Paywall UI Upgrade Report

## Before vs After

| Section | Before M22 | After M22 |
|---------|-----------|-----------|
| Top Brand Header | Plain icon circle + title | Gradient crown badge + `EnglishCoach PRO` pill + clear headline & subtitle + `X` close button |
| Core Benefits Comparison | 5 rows; omitted implemented `TOEIC 閱讀 Part 5–7` | 6 truthful rows covering `TOEIC 聽力 Part 1–4`, `3,600 核心商務多益單字庫`, `照片翻譯與雙向語音翻譯`, `TOEIC 閱讀 Part 5–7`, `智慧複習（SM-2）與口說練習`, `廣告體驗與專屬特權` |
| Continuous PRO Promise | Not present | Added `ProContinuousPromiseCard` matching iOS `PremiumView.swift` |
| Annual Plan Value | Raw `$490.00 / 年` only | Shows live Google Play `$490.00 / 年`, `年度 PRO・省 59%`, `平均每月約 $41`, `相較月繳一年 $1,188，現省 $698`, and `適合長期 TOEIC 備考學習者` |
| Monthly Plan Value | Raw `$99.00 / 月` only | Shows live Google Play `$99.00 / 月`, `彈性首選`, `適合短期體驗及彈性學習者` |
| Hardcoded Prices | None | None (`ProductDetails.localizedPrice` strictly; error/loading states disable CTA) |

## Live Google Play Prices Observed on `Pixel 8a`
- **Monthly (`com.andy.englishcoach.premium.monthly`)**: `$99.00 / 月`
- **Annual (`com.andy.englishcoach.premium.annual`)**: `$490.00 / 年` (`年度 PRO・省 59%`, `平均每月約 $41`, `相較月繳一年 $1,188，現省 $698`)
