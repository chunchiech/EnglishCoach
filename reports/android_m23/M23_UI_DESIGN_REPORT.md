# M23 UI Design Report

## 1. Visual Alignment with iOS Reference (`TOEICTestView.swift`)
| State | Container Fill (`compositeOver(Surface)`) | Border | Letter / Status Badge (`30.dp`) |
|-------|------------------------------------------|--------|---------------------------------|
| **Unselected** | `EnglishCoachColors.Surface` (Light `#FFFFFF`, Dark `#1C1C1E`) | `1.dp` `Border.copy(0.55f)` | `SurfaceVariant` circle, `TextPrimary` letter |
| **Selected** | `Purple.copy(0.11f).compositeOver(Surface)` | `1.5.dp` `Purple` | `Purple` circle, `Color.White` letter |
| **Submitted Correct** | `Green.copy(0.12f).compositeOver(Surface)` | `1.5.dp` `Green.copy(0.75f)` | `Green` circle, `Color.White` `Check` icon |
| **Submitted Wrong** | `Red.copy(0.10f).compositeOver(Surface)` | `1.5.dp` `Red.copy(0.75f)` | `Red` circle, `Color.White` `Close` icon |

## 2. Consistency & Theme Safety
- Zero hardcoded white (`Color.White`) on card backgrounds; Light Mode (`#FFFFFF`) and Dark Mode (`#1C1C1E`) both adapt automatically through `EnglishCoachColors.Surface` and `EnglishCoachColors.SurfaceVariant`.
- Clean typography hierarchy: option English text (`15.sp`, `LineHeight 21.sp`, `TextPrimary`) and optional post-submission translation (`13.sp`, `LineHeight 18.sp`, `TextSecondary`) with no background boxes behind text.
