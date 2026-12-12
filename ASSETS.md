# ASSETS · A004 Pagebloom

Every bundled asset, its source and licence (UI framework UI-1.1: no Material Icons, Cupertino
icons or SF Symbols in release builds; CI licence check reads this file).

| Asset | Source | Licence | Added |
|---|---|---|---|
| assets/fonts/PlusJakartaSans.ttf (variable, wght 200–800) | github.com/google/fonts ofl/plusjakartasans (Tokotype) | SIL OFL 1.1 (assets/fonts/OFL.txt) | A004-T-007, 2026-12-12 |
| assets/fonts/BlackHanSans-subset.ttf (Korean word stickers only: 오늘 사랑해 화이팅 대박 행복 최고) | Google Fonts "Black Han Sans" (Zess Type), subset by the fonts.googleapis.com text= API | SIL OFL 1.1 (assets/fonts/OFL-BlackHanSans.txt) | A004-CR-010, 2026-12-12 |
| assets/fonts/MochiyPopOne-subset.ttf (Japanese word stickers only: かわいい 最高 ありがとう 夢 がんばって すごい) | Google Fonts "Mochiy Pop One" (Fontdasu), subset the same way | SIL OFL 1.1 (assets/fonts/OFL-MochiyPopOne.txt) | A004-CR-010, 2026-12-12 |
| lib/features/templates/themes.dart backdrops (Futuristic, Fairyland, K-pop pink) | Drawn in code for GSS Labs; Canva AI images were concepts only and do not ship | GSS Labs own work | A004-CR-010, 2026-12-12 |
| lib/theme/glyphs.dart tab glyphs (today, history, stats, settings) | Drawn in code for GSS Labs (24 grid, 1.75 stroke, signature corner) | GSS Labs own work | A004-T-007, 2026-12-12 |
| android/app/src/main/res/mipmap-*/ic_launcher.png | Flutter template default | BSD-3 (Flutter) | A004-T-001; MUST be replaced by the Pagebloom logo before release |

Subset fonts hold only the glyphs of the word stickers. When a sticker word changes, fetch a new subset with `https://fonts.googleapis.com/css2?family=<Family>&text=<all words>` and replace the file (CR-010).
