# ASSETS · A004 Pagebloom

Every bundled asset, its source and licence (UI framework UI-1.1: no Material Icons, Cupertino
icons or SF Symbols in release builds; CI licence check reads this file).

| Asset | Source | Licence | Added |
|---|---|---|---|
| assets/fonts/PlusJakartaSans.ttf (variable, wght 200–800) | github.com/google/fonts ofl/plusjakartasans (Tokotype) | SIL OFL 1.1 (assets/fonts/OFL.txt) | A004-T-007, 2026-12-12 |
| assets/brand/gss-mark-color.png, gss-mark-mono-white.png (128 px) | GSS company mark, 02_SHARED/brand/logo v1 (company logo, not the app icon) | G-SS CO.,LTD own mark | A004-CR-012, 2026-12-12; Legal and about only (BRM-07) |
| lib/theme/glyphs.dart tab glyphs (today, history, stats, settings) | Drawn in code for GSS Labs (24 grid, 1.75 stroke, signature corner) | GSS Labs own work | A004-T-007, 2026-12-12 |
| android/app/src/main/res/mipmap-*/ic_launcher*.png, drawable-*/ic_stat_pagebloom.png, drawable-*/splash_mark.png | Pagebloom logo 10 vector rebuild (tools/brand/app_icon.py) | G-SS CO.,LTD own art | A004-DEC-01; replaces the Flutter template icon. Trademark search pending (Owner) |
| lib/core/gss/stickers/character_stickers.dart (24 characters: Goofy Buds, Grumplings) | Drawn in code for GSS Labs (100-unit canvas, die-cut border); original characters, no third-party designs | GSS Labs own work | A004-T-032, 2026-12-12; samples approved by the Owner 2026-12-12; shared library for all GSS apps (CR-018) |
| lib/core/gss/stickers/gss_micro_mark.dart (18 shapes) | GSS company mark traced from 02_SHARED/brand/logo mono SVG; micro mark inside each sticker (BRM-09b, 6% of short edge) | G-SS CO.,LTD own mark | A004-T-032, 2026-12-12 |
| lib/theme/glyphs.dart sticker and lock glyphs | Drawn in code for GSS Labs (24 grid, 1.75 stroke) | GSS Labs own work | A004-T-032, 2026-12-12 |
| assets/fonts/BlackHanSans-subset.ttf (Korean word stickers only: 오늘 사랑해 화이팅 대박 행복 최고) | Google Fonts "Black Han Sans" (Zess Type), subset by the fonts.googleapis.com text= API | SIL OFL 1.1 (assets/fonts/OFL-BlackHanSans.txt) | A004-CR-010, 2026-12-12 |
| assets/fonts/MochiyPopOne-subset.ttf (Japanese word stickers only: かわいい 最高 ありがとう 夢 がんばって すごい) | Google Fonts "Mochiy Pop One" (Fontdasu), subset the same way | SIL OFL 1.1 (assets/fonts/OFL-MochiyPopOne.txt) | A004-CR-010, 2026-12-12 |
| lib/features/templates/themes.dart backdrops (Futuristic, Fairyland, K-pop pink) | Drawn in code for GSS Labs; Canva AI images were concepts only and do not ship | GSS Labs own work | A004-CR-010, 2026-12-12 |
| lib/features/templates/frames.dart Dreamy pack (Neon grid, Fairy garden, Pink stage) | Drawn in code from the CR-010 backdrops | G-SS CO.,LTD own work | A004-T-024, 2026-12-13 |
| assets/legal/terms_en.txt, privacy_en.txt | Written for G-SS CO.,LTD (DRAFT, LEG-004) | G-SS CO.,LTD own text | A004 LEG-004, 2026-12-13 |

| assets/fonts/Caveat-SemiBold.ttf (family PagebloomHand) | Caveat by The Caveat Project Authors, Google Fonts | SIL OFL 1.1 (assets/fonts/OFL-Caveat.txt) | A004-CR-035, 2026-12-21 |
| assets/fonts/CourierPrime-Regular.ttf (family PagebloomType) | Courier Prime by The Courier Prime Project Authors, Google Fonts | SIL OFL 1.1 (assets/fonts/OFL-CourierPrime.txt) | A004-CR-035, 2026-12-21 |
| assets/fonts/Fraunces-SemiBold.ttf (family PagebloomSerif) | Fraunces by The Fraunces Project Authors, Google Fonts; static instance wght 600 opsz 36 SOFT 50, Latin subset (fontTools) | SIL OFL 1.1 (assets/fonts/OFL-Fraunces.txt) | A004-CR-048, 2026-12-22 |
| assets/fonts/Lora-Medium.ttf, Lora-SemiBold.ttf (family CalmHead) | Lora by The Lora Project Authors, Google Fonts; static instances wght 500 and 600 (fontTools) | SIL OFL 1.1 (assets/fonts/OFL-Lora.txt) | A004-CR-052, 2026-12-23 |
| assets/fonts/Quicksand-Medium.ttf, Quicksand-Bold.ttf (family CalmText) | Quicksand by The Quicksand Project Authors, Google Fonts; static instances wght 500 and 700 (fontTools) | SIL OFL 1.1 (assets/fonts/OFL-Quicksand.txt) | A004-CR-052, 2026-12-23 |

Subset fonts hold only the glyphs of the word stickers. When a sticker word changes, fetch a new subset with `https://fonts.googleapis.com/css2?family=<Family>&text=<all words>` and replace the file (CR-010).
