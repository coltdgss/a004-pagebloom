# 25 · Acceptance criteria

- Input documents: P2 doc (J2), CR-001..006, `_db/registry.yaml`
- Revision: v1.0 2026-12-11 (generated view; the registry is the source of truth)
- Texts written in Vietnamese at P2 stay as approved; new AC from P4 are in English.

| AC | Parent | Given | When | Then | Label | CR |
|---|---|---|---|---|---|---|
| AC-AD01-01 | AD-01 | Remove ads bought, holdout cohort, or age under 13 | History opens | No native ad requested or shown | PROVISIONAL | — |
| AC-AD01-02 | AD-01 | Offline or no fill | History opens | No empty card; list renders as if no ad | PROVISIONAL | — |
| AC-AD01-03 | AD-01 | Native ad shown | User looks at the card | Card carries an 'Ad' label and AdChoices icon and looks different from entry cards (RULE-06) | PROVISIONAL | — |
| AC-AD02-01 | AD-02 | Fewer than 3 entries | Stats opens | No banner (the screen shows only the 'write 3 pages' hint) | PROVISIONAL | — |
| AC-AD02-02 | AD-02 | Offline or no fill | Stats opens | Banner slot collapses to 0 dp | PROVISIONAL | — |
| AC-AD02-03 | AD-02 | Age 13-17 or no consent for personalised ads | Banner requested | Request is non-personalised | PROVISIONAL | — |
| AC-AD03-01 | AD-03 | The page being shared has mood 1-2, or age under 13, or Remove ads, or holdout | User picks a share target | No interstitial | PROVISIONAL | — |
| AC-AD03-02 | AD-03 | Share sheet dismissed without a target, export failed, or offline | Back on page view | No interstitial | PROVISIONAL | — |
| AC-AD03-03 | AD-03 | An interstitial showed 3 minutes ago, or 3 already today | User shares again | No interstitial | PROVISIONAL | — |
| AC-AD04-01 | AD-04 | Age under 13 | User opens a locked pack | Pack is free; no ad offered (RULE-11, A004-DEC-09) | CONFIRMED | CR-005 |
| AC-AD04-02 | AD-04 | No fill or offline | User taps Watch | MSG-I-04, pack stays locked | PROVISIONAL | — |
| AC-AD04-03 | AD-04 | User closes the ad before the reward | Ad closes | Pack stays locked; offer stays available | PROVISIONAL | — |
| AC-FN01-01 | FN-01 | On Today, device in airplane mode | Tap +, pick a mood, type one line, tap Save | The entry appears at the top of Today within ≤ 1 s, the day streak goes +1, and event gss_core_action is logged | PROVISIONAL | — |
| AC-FN01-02 | FN-01 | Composing, no mood picked | Tap Save | Nothing is saved, the mood row shakes lightly and MSG-V-01 "Pick a mood to save." is shown | CONFIRMED | CR-005 |
| AC-FN01-03 | FN-01 | An entry is saved | Inspect the DB file and the logs | The content is encrypted; logs and Crashlytics contain no entry text | PROVISIONAL | — |
| AC-FN01-04 | FN-01 | A new page has a text block, a quote block and a checklist block | The user moves the quote above the text with Move up (or by dragging) and saves | Reopening shows quote, text, checklist in that order; the stored body text follows the same order; the main text block cannot be removed | CONFIRMED | CR-016 |
| AC-FN01-05 | FN-01 | A page saved by the previous app version (schema v1) with text and a voice clip | The app updates to schema v2 and the page is opened and saved again | The text and the voice clip are intact; the page reads as a text block followed by a voice block | CONFIRMED | CR-016 |
| AC-FN02-01 | FN-02 | Microphone permission granted | Hold the record button in the voice panel, then release | The clip is attached to the page, shows its duration and can be played back | CONFIRMED | CR-005 |
| AC-FN02-02 | FN-02 | Recording | The 3-minute mark is reached | Recording stops automatically, the recorded part is kept, and "3-minute limit" is shown | PROVISIONAL | — |
| AC-FN02-03 | FN-02 | Microphone permission denied | Tap Voice | An explanation and a link to system Settings are shown; text writing still works normally | PROVISIONAL | — |
| AC-FN03-01 | FN-03 | Camera permission granted | Scan a paper page | The image is cropped and flattened and tagged "Scan" with the date | PROVISIONAL | — |
| AC-FN03-02 | FN-03 | No page edge is found | Capture | Scanner UI lets the user crop manually; the original photo is kept if no edge is found | PROVISIONAL | CR-003 |
| AC-FN03-03 | FN-03 | ML Kit scanner unavailable (no Play services module or unsupported device) | User taps Scan | MSG-E-04 shown and Photo opens instead; the app never requests CAMERA | PROVISIONAL | CR-003 |
| AC-FN04-01 | FN-04 | The page has a 3-photo frame | Pick 3 photos | Each photo goes into one slot, compressed to ≤ 300 KB | PROVISIONAL | — |
| AC-FN04-02 | FN-04 | The page already has 6 photos | Add a 7th photo | Refused, with "Up to 6 photos per page" | PROVISIONAL | — |
| AC-FN04-03 | FN-04 | Any state | Add a photo | The photo is stored in the app's private storage, encrypted, and does not appear in the device gallery | PROVISIONAL | — |
| AC-FN05-01 | FN-05 | Work mode | Open the layout list | All 6 layouts are shown; picking one opens a new page within ≤ 1 s | PROVISIONAL | — |
| AC-FN05-02 | FN-05 | A Work page with content | Switch to another layout | Content is kept; anything that does not fit moves to the Notes section, no text is lost | PROVISIONAL | — |
| AC-FN05-03 | FN-05 | System font scale 200% | Open any layout | No text is clipped; touch targets are ≥ 48 dp | PROVISIONAL | — |
| AC-FN06-01 | FN-06 | Personal mode | Pick a frame family, change the colour, add a sticker | The page updates at once, is saved with the entry and reopens exactly the same | PROVISIONAL | — |
| AC-FN06-02 | FN-06 | Frame pack not downloaded, device offline | Pick a frame from the pack | A network-needed notice is shown; the 10 built-in frame families still work | PROVISIONAL | — |
| AC-FN06-03 | FN-06 | Any state | A mood colour is displayed | It always comes with a text label and meets WCAG AA contrast | PROVISIONAL | — |
| AC-FN07-01 | FN-07 | A saved page | Tap Export or Share page | A PNG 1080 px wide is created and the share sheet opens | PROVISIONAL | — |
| AC-FN07-02 | FN-07 | The page has a voice note | Export as image | The image shows "voice 0:32" in place of the audio; no audio file is attached | PROVISIONAL | — |
| AC-FN07-03 | FN-07 | The user has not bought Remove ads | Export finishes and the user returns | An interstitial may show per RULE-05; never before the export has finished | PROVISIONAL | — |
| AC-FN07-04 | FN-07 | A saved page and the small app mark switch is off (default) | Export as image | The PNG has no visible mark. With the switch on, the PNG shows only the app glyph and "Pagebloom" in the bottom-right corner at 3% of the short side; no ©, no company name; the choice is remembered | CONFIRMED | CR-012 |
| AC-FN07-05 | FN-07 | Image details is on (default) and the page has a photo with GPS | Export as image | The PNG metadata holds only Software "Pagebloom <version>" and CreatorTool "Pagebloom by G-SS CO.,LTD"; no GPS, no title, caption or diary text. With Image details off, none of these fields are written | CONFIRMED | CR-012 |
| AC-FN08-01 | FN-08 | First app launch | Pick a system avatar | The avatar shows on Today and on Personal pages | PROVISIONAL | — |
| AC-FN08-02 | FN-08 | The user skips | Tap Skip | The default avatar is used and can be changed in Settings | PROVISIONAL | — |
| AC-FN08-03 | FN-08 | The user uses their own photo | Pick a photo | The photo stays on the device only; exported Work pages carry no avatar | PROVISIONAL | — |
| AC-FN09-01 | FN-09 | Entries exist in the last 30 days | Open Stats | The 7- and 30-day charts show the correct entry count per mood level | PROVISIONAL | — |
| AC-FN09-02 | FN-09 | Exactly 1 day missed | Open Today | The streak is kept and "1 skip day used" is shown (RULE-02) | PROVISIONAL | — |
| AC-FN09-03 | FN-09 | No entries yet | Open History | The empty state has a write-your-first-entry button and no ads | PROVISIONAL | — |
| AC-FN10-01 | FN-10 | Lock is on | Open the app, or return after 1 minute | The lock screen is shown; it unlocks with biometrics or PIN | PROVISIONAL | — |
| AC-FN10-02 | FN-10 | Wrong PIN entered 5 times | Enter it a 6th time | A 30-second wait, increasing each time; no data is deleted | PROVISIONAL | — |
| AC-FN10-03 | FN-10 | Lock is on | Open the recent apps list | The app preview is hidden (FLAG_SECURE) | PROVISIONAL | — |
| AC-FN11-01 | FN-11 | Reminder set for 20:00 and no entry today | Device clock reaches 20:00 | A local notification shows one of the fixed reminder lines (MSG-I-05 or notif.prompt2..5, rotating by day, CR-028) with no diary text, mood or tag | PROVISIONAL | — |
| AC-FN11-02 | FN-11 | Notification permission denied | User turns on the reminder | Explanation plus a link to system settings; the app keeps working without reminders | PROVISIONAL | — |
| AC-FN11-03 | FN-11 | Home-screen widget added and device locked | Widget is shown | Widget shows only the streak count and a + button, never entry text (RULE-07) | PROVISIONAL | — |
| AC-FN12-01 | FN-12 | Not purchased | Remove ads purchase succeeds | All ads disappear at once, without restarting the app | PROVISIONAL | — |
| AC-FN12-02 | FN-12 | Payment fails or is cancelled | Return to the app | Nothing changes and a short error is shown | PROVISIONAL | — |
| AC-FN12-03 | FN-12 | Purchased, app reinstalled | Tap Restore purchase | The Remove ads entitlement is restored from Play | PROVISIONAL | — |
| AC-FN12-04 | FN-12 | Age group is under 13 | User opens Settings or a locked frame pack | No Remove ads row, no purchase button and SCR-15 cannot be opened (RULE-11) | PROVISIONAL | CR-004 |
| AC-FN13-01 | FN-13 | Online, ad consent resolved, frame pack locked | User taps 'Watch an ad to unlock' and finishes the rewarded ad | Pack unlocks permanently, Entitlement saved, gss_feature_use logged | PROVISIONAL | — |
| AC-FN13-02 | FN-13 | Offline or no fill | User taps unlock | Message 'No ad available right now', no empty ad space, pack stays locked, the 10 built-in frame families stay usable | PROVISIONAL | — |
| AC-FN13-03 | FN-13 | User aged 13-17 or under 13 | A rewarded unlock is offered | 13-17: request is non-personalized (RULE-08). Under 13: no ad request is made and the pack is already free (RULE-11) | CONFIRMED | CR-005 |
| AC-FN17-01 | FN-17 | Entries exist this month | Open Calendar | Each day with entries is coloured by that day's highest mood level | PROVISIONAL | — |
| AC-FN17-02 | FN-17 | A day with no entry | Tap its cell | The composer opens for that day (backfill) | PROVISIONAL | — |
| AC-FN17-03 | FN-17 | Colour-blind user | View Calendar | Each cell shows its level symbol (1–5) when the accessibility option is on | PROVISIONAL | — |
| AC-FN19-01 | FN-19 | User in the EEA, UK or Switzerland | First app launch | The UMP form shows before the ads SDK is initialised | PROVISIONAL | — |
| AC-FN19-02 | FN-19 | Age signal or self-declared age < 18 | Any ad display | Only non-personalised ads, content rated PG at most | PROVISIONAL | — |
| AC-FN19-03 | FN-19 | Any state | Open Settings | A Privacy options item reopens the UMP form | PROVISIONAL | — |
| AC-FN19-04 | FN-19 | No age signal from the store | First app open | Ask birth year with a neutral question and place the user in 1 of 4 age groups | PROVISIONAL | — |
| AC-FN19-05 | FN-19 | User in the US or device sends GPC | Open Privacy options | 'Do not sell or share my info' button shown and ads switch to non-personalized | PROVISIONAL | — |
| AC-FN19-06 | FN-19 | Any user | Open Legal and about | The company block shows the GSS mark (mono-white in dark mode) with "from G-SS CO.,LTD" and "© 2026 G-SS CO.,LTD | Labs"; no other screen shows the company mark or ©; "More apps from G-SS" shows only when the developer page URL is set | CONFIRMED | CR-012 |
| AC-FN20-01 | FN-20 | A backup file exported with a password | Import that file on a new device | All entries, photos, voice notes, profile, unlocks and settings return (except consent, age, PIN; asked again) | PROVISIONAL | CR-002 |
| AC-FN20-02 | FN-20 | Wrong password | Import the file | Refused; existing data is not overwritten | PROVISIONAL | — |
| AC-FN20-03 | FN-20 | Any state | Inspect network traffic during backup | Nothing is sent to GSS, ad or analytics partners; only the Android system backup leaves the device, end-to-end encrypted (ADR-0002) | PROVISIONAL | CR-004 |
| AC-FN20-04 | FN-20 | Any data exists | User taps Delete all data, confirms MSG-W-07 and types DELETE | All pages, media, settings, keys and purchases cache are erased; app restarts at SCR-02; a wrong typed word keeps the button disabled | CONFIRMED | CR-006 |
| AC-FN20-05 | FN-20 | Any pages exist | User taps Export as text and confirms MSG-W-06 | A plain .txt file with dates, moods and text is offered to the share sheet; no media; nothing is uploaded by the app | CONFIRMED | CR-006 |
| AC-FN21-01 | FN-21 | New install assigned to the ad-free holdout cohort | User uses the app for 7 days | No ad is requested; cohort flag (not user content) is attached to gss_* events so D1 can be compared | PROVISIONAL | — |
| AC-FN22-01 | FN-22 | User saved >= 5 pages on >= 3 days, last save just succeeded | Save completes | In-app review sheet may show (store decides), max once per 60 days | PROVISIONAL | CR-001 |
| AC-FN22-02 | FN-22 | Last action was an error, an ad, or a mood 1-2 entry | Any trigger | No rating prompt | PROVISIONAL | CR-001 |
| AC-FN22-03 | FN-22 | Offline | Trigger met | Nothing shown; retried at next eligible save | PROVISIONAL | CR-001 |
| AC-FN23-01 | FN-23 | The last 14 pages were saved around 22:00 and the reminder is set for 20:00 | Today opens | The insight card offers to move the reminder to 22:00; accepting changes the reminder; with fewer than 5 pages no such card shows | CONFIRMED | CR-013 |
| AC-FN23-02 | FN-23 | 4 weeks of pages where Fridays average at least 0.5 mood above the overall average with 3 or more Friday pages | Insights are computed | "Fridays feel brighter" is a candidate; negative patterns (a weekday, tag or mode that feels worse) are never shown | CONFIRMED | CR-013 |
| AC-FN23-03 | FN-23 | It is the 1st to 3rd day of a month and the previous month has pages | Stats opens | The insights list shows the month recap with page count and best weekday group; week recap shows on Sunday and Monday | CONFIRMED | CR-013 |
| AC-FN23-04 | FN-23 | A page exists on the same date one year ago | Today opens | The "On this day" card shows and opens that page; a card the user closed does not return for 14 days | CONFIRMED | CR-013 |
| AC-FN23-05 | FN-23 | Insight inputs and settings | The service runs, the Why sheet opens, or Personal insights is turned off | The service never reads entry body text (inputs are dates, moods, mode, media kinds, tag ids); the Why sheet names the data used; with the switch off no card shows and nothing is computed | CONFIRMED | CR-013 |
| AC-FN23-06 | FN-23 | Daily reminder on and no page saved for 3 days in a row | The next reminder is armed | Reminders go to every other day and Today offers a new time; saving any page restores daily reminders (RULE-14) | CONFIRMED | CR-013 |
| AC-FN24-01 | FN-24 | The app is installed | The user long-presses the launcher icon and taps Write today or Voice note | Pagebloom opens a new page for today, with the voice recorder open for Voice note; the lock screen still applies | CONFIRMED | CR-013 |
| AC-FN25-01 | FN-25 | A new install, age 13+ | The user opens Stickers from the editor toolbar | 3 stickers of each pack are usable, the rest show a lock badge, and the picker shows "6 of 24 collected"; tapping a usable sticker places it on the page and it is saved with the page | CONFIRMED | — |
| AC-FN25-02 | FN-25 | Age 13+, ads allowed, a rewarded video is ready | The user taps a locked sticker, chooses Watch a short video and finishes it | That sticker unlocks; at most 3 video unlocks a day (the sheet shows how many are left); a skipped video unlocks nothing | CONFIRMED | — |
| AC-FN25-03 | FN-25 | The user is under 13 or the age is unknown | The user opens Stickers | Only owned stickers are shown; no lock badges, prices, progress bar or video option, and nothing can be bought (ADR-0003) | CONFIRMED | — |
| AC-FN25-04 | FN-25 | Age 13+, the store is connected | The user buys a pack from the unlock sheet | The pack unlocks, a gift sheet offers up to 3 gift sets from packs the user does not own, and after one is chosen exactly one upgrade offer (All packs) appears; no further offer follows; prices are the store's real-money prices (no coins) | CONFIRMED | — |
| AC-FN25-05 | FN-25 | The store or ads are unavailable, or a purchase is pending or fails | The user taps a locked sticker or a buy button | The sheet says unlocks are not available and shows no dead buttons; a pending or failed purchase unlocks nothing and shows a message | CONFIRMED | — |
| AC-FN26-01 | FN-26 | A page in the editor, finger or stylus | The user adds a Handwriting block and draws 3 strokes, then saves and reopens the page | The 3 strokes come back with the same shape (each point within 1 dp) and the block shows them in Page view and in the exported image | CONFIRMED | — |
| AC-FN26-02 | FN-26 | A stylus is touching the block and a palm touches it too | The user writes | Only the stylus draws; touches marked as palm or as a finger while a stylus is down do not add strokes | CONFIRMED | — |
| AC-FN26-03 | FN-26 | A block with 2,000 points | The user keeps drawing | Each new point is painted in the next frame (no full repaint of old strokes); Undo removes the last stroke and Clear asks first | CONFIRMED | — |
| AC-FN26-04 | FN-26 | Android 14 or later with a stylus and a keyboard that supports handwriting | The user writes with the stylus in the page text field | The text field accepts handwriting (stylusHandwritingEnabled stays on); with no such support the keyboard opens as before | CONFIRMED | — |
| AC-FN27-01 | FN-27 | Pages on 3 days in 2 months | The user opens History and picks Tree | The tree shows the year, 2 months and 3 days in order, newest first, each day with its pages; months and years collapse and expand | CONFIRMED | — |
| AC-FN27-02 | FN-27 | No branches yet | The user creates branch Work > Project A and moves a page into it | The page shows under Project A on the tree and keeps its date; the branch name, colour and order are saved and come back after restart | CONFIRMED | — |
| AC-FN27-03 | FN-27 | A branch with pages | The user deletes the branch | A confirm dialog says the pages stay; after it the pages move to No branch and no page is deleted | CONFIRMED | — |
| AC-FN27-04 | FN-27 | An install with pages saved before the tree | The app updates to the tree schema | Every old page is kept and shows under its date with No branch (migration test from N-1 and N-2) | CONFIRMED | — |
| AC-TR-01 | FN-01 | A page is in Trash for more than 30 days | Daily purge job runs | Page, its photos and voice files are deleted for good | PROVISIONAL | CR-002 |
| AC-TR-02 | FN-01 | A page is in Trash | User taps Restore | Page returns to History on its original date with all media | PROVISIONAL | CR-002 |
| AC-TR-03 | FN-01 | A page is in Trash | User taps Delete now and confirms MSG-W-05 | Page and its photos and voice files are deleted at once; Cancel changes nothing | CONFIRMED | CR-006 |
