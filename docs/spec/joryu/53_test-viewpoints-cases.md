# 53 · Test viewpoints and cases

- Input documents: 25_acceptance-criteria (72 AC), NFR (10), BR (5), V-model (skill §13)
- Revision: v1.0 2026-12-12 (P5 draft, generated from `_db/registry.yaml`)
- IDs omit the `A004-` prefix inside this app's documents.

| Level | Cases |
|---|---|
| ITa (batch/job) | 1 |
| ITb (ads integration) | 12 |
| ST (non-functional) | 10 |
| ST (system test) | 59 |
| UAT (soft launch G-D7/G-D30) | 5 |

| TC | Verifies | Level | Steps | Expected | Automation |
|---|---|---|---|---|---|
| TC-AD01-01 | AC-AD01-01 | ITb (ads integration) | Given Remove ads bought, holdout cohort, or age under 13; When History opens | No native ad requested or shown | test/acceptance/a004_ads_test.dart |
| TC-AD01-02 | AC-AD01-02 | ITb (ads integration) | Given Offline or no fill; When History opens | No empty card; list renders as if no ad | test/acceptance/a004_ads_test.dart |
| TC-AD01-03 | AC-AD01-03 | ITb (ads integration) | Given Native ad shown; When User looks at the card | Card carries an 'Ad' label and AdChoices icon and looks different from entry cards (RULE-06) | test/acceptance/a004_ads_test.dart |
| TC-AD02-01 | AC-AD02-01 | ITb (ads integration) | Given Fewer than 3 entries; When Stats opens | No banner (the screen shows only the 'write 3 pages' hint) | test/acceptance/a004_ads_test.dart |
| TC-AD02-02 | AC-AD02-02 | ITb (ads integration) | Given Offline or no fill; When Stats opens | Banner slot collapses to 0 dp | test/acceptance/a004_ads_test.dart |
| TC-AD02-03 | AC-AD02-03 | ITb (ads integration) | Given Age 13-17 or no consent for personalised ads; When Banner requested | Request is non-personalised | test/acceptance/a004_ads_test.dart |
| TC-AD03-01 | AC-AD03-01 | ITb (ads integration) | Given The page being shared has mood 1-2, or age under 13, or Remove ads, or holdout; When User picks a share target | No interstitial | test/acceptance/a004_ads_test.dart |
| TC-AD03-02 | AC-AD03-02 | ITb (ads integration) | Given Share sheet dismissed without a target, export failed, or offline; When Back on page view | No interstitial | test/acceptance/a004_ads_test.dart |
| TC-AD03-03 | AC-AD03-03 | ITb (ads integration) | Given An interstitial showed 3 minutes ago, or 3 already today; When User shares again | No interstitial | test/acceptance/a004_ads_test.dart |
| TC-AD04-01 | AC-AD04-01 | ITb (ads integration) | Given Age under 13; When User opens a locked pack | Pack is free; no ad offered (RULE-11, A004-DEC-09) | test/acceptance/a004_ads_test.dart |
| TC-AD04-02 | AC-AD04-02 | ITb (ads integration) | Given No fill or offline; When User taps Watch | MSG-I-04, pack stays locked | test/acceptance/a004_ads_test.dart |
| TC-AD04-03 | AC-AD04-03 | ITb (ads integration) | Given User closes the ad before the reward; When Ad closes | Pack stays locked; offer stays available | test/acceptance/a004_ads_test.dart |
| TC-BR-01 | BR-01 | UAT (soft launch G-D7/G-D30) | Read Command Center / Play Console / AdMob for the soft-launch cohort | Retention D1/D7/D30 35%/15%/7% within 90 days of soft launch | metrics review |
| TC-BR-02 | BR-02 | UAT (soft launch G-D7/G-D30) | Read Command Center / Play Console / AdMob for the soft-launch cohort | Store rating >= 4.5 within 90 days of soft launch | metrics review |
| TC-BR-03 | BR-03 | UAT (soft launch G-D7/G-D30) | Read Command Center / Play Console / AdMob for the soft-launch cohort | Entries per active user per week >= 4 within 90 days | metrics review |
| TC-BR-04 | BR-04 | UAT (soft launch G-D7/G-D30) | Read Command Center / Play Console / AdMob for the soft-launch cohort | Ad revenue ARPDAU target set at Money gate | metrics review |
| TC-BR-05 | BR-05 | UAT (soft launch G-D7/G-D30) | Read Command Center / Play Console / AdMob for the soft-launch cohort | Ads do not lower D1: D1 with ads >= D1 ads-off - 2 pts (soft launch A/B) | metrics review |
| TC-FN01-01 | AC-FN01-01 | ST (system test) | Given Đang ở Hôm nay, máy ở chế độ máy bay; When Bấm +, chọn tâm trạng, gõ 1 dòng, bấm Lưu | Mục xuất hiện đầu Hôm nay trong ≤ 1 giây, chuỗi ngày +1, ghi sự kiện gss_core_action | test/acceptance/a004_fn_01_test.dart |
| TC-FN01-02 | AC-FN01-02 | ST (system test) | Given Đang soạn, chưa chọn tâm trạng; When Bấm Lưu | Không lưu, hàng tâm trạng rung nhẹ và hiện MSG-V-01 "Pick a mood to save." | test/acceptance/a004_fn_01_test.dart |
| TC-FN01-03 | AC-FN01-03 | ST (system test) | Given Mục đã lưu; When Kiểm tra file DB và log | Nội dung được mã hóa; log và Crashlytics không chứa chữ của mục | test/acceptance/a004_fn_01_test.dart |
| TC-FN02-01 | AC-FN02-01 | ST (system test) | Given Quyền micro đã cấp; When Hold the record button in the voice panel, then release | Đoạn ghi gắn vào trang, hiện thời lượng, phát lại được | test/acceptance/a004_fn_02_test.dart |
| TC-FN02-02 | AC-FN02-02 | ST (system test) | Given Đang ghi; When Chạm mốc 3 phút | Tự dừng, giữ phần đã ghi, báo "3-minute limit" | test/acceptance/a004_fn_02_test.dart |
| TC-FN02-03 | AC-FN02-03 | ST (system test) | Given Quyền micro bị từ chối; When Bấm Voice | Hiện giải thích và lối mở Cài đặt; viết chữ vẫn dùng bình thường | test/acceptance/a004_fn_02_test.dart |
| TC-FN03-01 | AC-FN03-01 | ST (system test) | Given Quyền camera đã cấp; When Chụp một trang giấy | Ảnh được cắt góc, làm phẳng, gắn nhãn "Scan" và ngày | test/acceptance/a004_fn_03_test.dart |
| TC-FN03-02 | AC-FN03-02 | ST (system test) | Given Không tìm thấy mép trang; When Chụp | Scanner UI lets the user crop manually; the original photo is kept if no edge is found | test/acceptance/a004_fn_03_test.dart |
| TC-FN03-03 | AC-FN03-03 | ST (system test) | Given ML Kit scanner unavailable (no Play services module or unsupported device); When User taps Scan | MSG-E-04 shown and Photo opens instead; the app never requests CAMERA | test/acceptance/a004_fn_03_test.dart |
| TC-FN04-01 | AC-FN04-01 | ST (system test) | Given Trang có khung 3 ô ảnh; When Chọn 3 ảnh | Mỗi ảnh vào một ô, nén còn ≤ 300 KB | test/acceptance/a004_fn_04_test.dart |
| TC-FN04-02 | AC-FN04-02 | ST (system test) | Given Trang đã có 6 ảnh; When Thêm ảnh thứ 7 | Từ chối và báo "Up to 6 photos per page" | test/acceptance/a004_fn_04_test.dart |
| TC-FN04-03 | AC-FN04-03 | ST (system test) | Given Bất kỳ; When Thêm ảnh | Ảnh lưu trong vùng riêng của app, mã hóa, không xuất hiện trong thư viện ảnh của máy | test/acceptance/a004_fn_04_test.dart |
| TC-FN05-01 | AC-FN05-01 | ST (system test) | Given Chế độ Công việc; When Mở danh sách bố cục | Thấy đủ 6 bố cục, chọn một cái được trang mới trong ≤ 1 giây | test/acceptance/a004_fn_05_test.dart |
| TC-FN05-02 | AC-FN05-02 | ST (system test) | Given Trang Công việc đã có nội dung; When Đổi sang bố cục khác | Nội dung được giữ; phần không vừa đưa vào mục Notes, không mất chữ | test/acceptance/a004_fn_05_test.dart |
| TC-FN05-03 | AC-FN05-03 | ST (system test) | Given Cỡ chữ hệ thống 200%; When Mở bất kỳ bố cục nào | Không có chữ bị cắt, vùng chạm ≥ 48 dp | test/acceptance/a004_fn_05_test.dart |
| TC-FN06-01 | AC-FN06-01 | ST (system test) | Given Chế độ Cá nhân; When Chọn họ khung, đổi màu, thêm sticker | Trang đổi ngay, lưu cùng mục, mở lại y nguyên | test/acceptance/a004_fn_06_test.dart |
| TC-FN06-02 | AC-FN06-02 | ST (system test) | Given Gói khung chưa tải, máy offline; When Chọn khung trong gói | Báo cần mạng; 10 họ khung có sẵn vẫn dùng được | test/acceptance/a004_fn_06_test.dart |
| TC-FN06-03 | AC-FN06-03 | ST (system test) | Given Bất kỳ; When Màu tâm trạng hiển thị | Luôn kèm chữ, tương phản đạt WCAG AA | test/acceptance/a004_fn_06_test.dart |
| TC-FN07-01 | AC-FN07-01 | ST (system test) | Given Một trang đã lưu; When Bấm Export hoặc Share page | Tạo ảnh PNG 1080 px chiều ngang và mở share sheet | test/acceptance/a004_fn_07_test.dart |
| TC-FN07-02 | AC-FN07-02 | ST (system test) | Given Trang có ghi âm; When Xuất ảnh | Ảnh ghi "voice 0:32" thay cho file âm; không kèm file âm | test/acceptance/a004_fn_07_test.dart |
| TC-FN07-03 | AC-FN07-03 | ST (system test) | Given Người dùng chưa mua Bỏ QC; When Xuất xong và quay lại | Có thể hiện interstitial theo RULE-05; không bao giờ hiện trước khi xuất xong | test/acceptance/a004_fn_07_test.dart |
| TC-FN08-01 | AC-FN08-01 | ST (system test) | Given Đang mở app lần đầu; When Chọn avatar hệ thống | Avatar hiện ở Hôm nay và trên trang Cá nhân | test/acceptance/a004_fn_08_test.dart |
| TC-FN08-02 | AC-FN08-02 | ST (system test) | Given Người dùng bỏ qua; When Bấm Skip | Dùng avatar mặc định, sửa được trong Cài đặt | test/acceptance/a004_fn_08_test.dart |
| TC-FN08-03 | AC-FN08-03 | ST (system test) | Given Người dùng dùng ảnh riêng; When Chọn ảnh | Ảnh chỉ lưu trên máy; trang Công việc xuất ra không có avatar | test/acceptance/a004_fn_08_test.dart |
| TC-FN09-01 | AC-FN09-01 | ST (system test) | Given Có mục trong 30 ngày; When Mở Thống kê | Biểu đồ 7 và 30 ngày đúng số mục theo từng mức tâm trạng | test/acceptance/a004_fn_09_test.dart |
| TC-FN09-02 | AC-FN09-02 | ST (system test) | Given Bỏ lỡ đúng 1 ngày; When Mở Hôm nay | Chuỗi giữ nguyên và hiện "1 skip day used" (RULE-02) | test/acceptance/a004_fn_09_test.dart |
| TC-FN09-03 | AC-FN09-03 | ST (system test) | Given Chưa có mục nào; When Mở Lịch sử | Trạng thái rỗng có nút viết mục đầu, không có quảng cáo | test/acceptance/a004_fn_09_test.dart |
| TC-FN10-01 | AC-FN10-01 | ST (system test) | Given Khóa đang bật; When Mở app hoặc quay lại sau 1 phút | Hiện màn khóa; mở bằng sinh trắc học hoặc PIN | test/acceptance/a004_fn_10_test.dart |
| TC-FN10-02 | AC-FN10-02 | ST (system test) | Given Nhập sai PIN 5 lần; When Nhập lần thứ 6 | Chờ 30 giây, tăng dần; không xóa dữ liệu | test/acceptance/a004_fn_10_test.dart |
| TC-FN10-03 | AC-FN10-03 | ST (system test) | Given Khóa đang bật; When Mở danh sách app gần đây | Ảnh xem trước của app bị che (FLAG_SECURE) | test/acceptance/a004_fn_10_test.dart |
| TC-FN11-01 | AC-FN11-01 | ST (system test) | Given Reminder set for 20:00 and no entry today; When Device clock reaches 20:00 | A local notification shows a fixed prompt ("Time for today's page") with no diary text, mood or tag | test/acceptance/a004_fn_11_test.dart |
| TC-FN11-02 | AC-FN11-02 | ST (system test) | Given Notification permission denied; When User turns on the reminder | Explanation plus a link to system settings; the app keeps working without reminders | test/acceptance/a004_fn_11_test.dart |
| TC-FN11-03 | AC-FN11-03 | ST (system test) | Given Home-screen widget added and device locked; When Widget is shown | Widget shows only the streak count and a + button, never entry text (RULE-07) | test/acceptance/a004_fn_11_test.dart |
| TC-FN12-01 | AC-FN12-01 | ST (system test) | Given Chưa mua; When Mua Bỏ quảng cáo thành công | Mọi quảng cáo biến mất ngay, không cần mở lại app | test/acceptance/a004_fn_12_test.dart |
| TC-FN12-02 | AC-FN12-02 | ST (system test) | Given Thanh toán lỗi hoặc bị hủy; When Quay lại app | Không thay đổi gì, báo lỗi ngắn | test/acceptance/a004_fn_12_test.dart |
| TC-FN12-03 | AC-FN12-03 | ST (system test) | Given Đã mua, cài lại app; When Bấm Restore purchase | Quyền Bỏ QC được khôi phục từ Play | test/acceptance/a004_fn_12_test.dart |
| TC-FN12-04 | AC-FN12-04 | ST (system test) | Given Age group is under 13; When User opens Settings or a locked frame pack | No Remove ads row, no purchase button and SCR-15 cannot be opened (RULE-11) | test/acceptance/a004_fn_12_test.dart |
| TC-FN13-01 | AC-FN13-01 | ST (system test) | Given Online, ad consent resolved, frame pack locked; When User taps 'Watch an ad to unlock' and finishes the rewarded ad | Pack unlocks permanently, Entitlement saved, gss_feature_use logged | test/acceptance/a004_fn_13_test.dart |
| TC-FN13-02 | AC-FN13-02 | ST (system test) | Given Offline or no fill; When User taps unlock | Message 'No ad available right now', no empty ad space, pack stays locked, the 10 built-in frame families stay usable | test/acceptance/a004_fn_13_test.dart |
| TC-FN13-03 | AC-FN13-03 | ST (system test) | Given User aged 13-17 or under 13; When A rewarded unlock is offered | 13-17: request is non-personalized (RULE-08). Under 13: no ad request is made and the pack is already free (RULE-11) | test/acceptance/a004_fn_13_test.dart |
| TC-FN17-01 | AC-FN17-01 | ST (system test) | Given Có mục trong tháng; When Mở Lịch | Mỗi ngày có mục được tô màu của mức tâm trạng cao nhất trong ngày | test/acceptance/a004_fn_17_test.dart |
| TC-FN17-02 | AC-FN17-02 | ST (system test) | Given Ngày không có mục; When Chạm vào ô | Mở trình soạn cho ngày đó (ghi bù) | test/acceptance/a004_fn_17_test.dart |
| TC-FN17-03 | AC-FN17-03 | ST (system test) | Given Người dùng mù màu; When Xem Lịch | Mỗi ô có ký hiệu mức (1–5) khi bật chế độ tiếp cận | test/acceptance/a004_fn_17_test.dart |
| TC-FN19-01 | AC-FN19-01 | ST (system test) | Given Người dùng ở EEA/UK/CH; When Mở app lần đầu | Form UMP hiện trước khi khởi tạo SDK quảng cáo | test/acceptance/a004_fn_19_test.dart |
| TC-FN19-02 | AC-FN19-02 | ST (system test) | Given Tín hiệu tuổi hoặc tự khai < 18; When Bất kỳ lần hiện quảng cáo | Chỉ quảng cáo không cá nhân hóa, nội dung tối đa PG | test/acceptance/a004_fn_19_test.dart |
| TC-FN19-03 | AC-FN19-03 | ST (system test) | Given Bất kỳ; When Mở Cài đặt | Có mục Privacy options mở lại form UMP | test/acceptance/a004_fn_19_test.dart |
| TC-FN19-04 | AC-FN19-04 | ST (system test) | Given No age signal from the store; When First app open | Ask birth year with a neutral question and place the user in 1 of 4 age groups | test/acceptance/a004_fn_19_test.dart |
| TC-FN19-05 | AC-FN19-05 | ST (system test) | Given User in the US or device sends GPC; When Open Privacy options | 'Do not sell or share my info' button shown and ads switch to non-personalized | test/acceptance/a004_fn_19_test.dart |
| TC-FN20-01 | AC-FN20-01 | ST (system test) | Given Xuất file sao lưu với mật khẩu; When Nhập file đó trên máy mới | All entries, photos, voice notes, profile, unlocks and settings return (except consent, age, PIN; asked again) | test/acceptance/a004_fn_20_test.dart |
| TC-FN20-02 | AC-FN20-02 | ST (system test) | Given Sai mật khẩu; When Nhập file | Từ chối, không ghi đè dữ liệu hiện có | test/acceptance/a004_fn_20_test.dart |
| TC-FN20-03 | AC-FN20-03 | ST (system test) | Given Bất kỳ; When Kiểm tra luồng mạng khi sao lưu | Nothing is sent to GSS, ad or analytics partners; only the Android system backup leaves the device, end-to-end encrypted (ADR-0002) | test/acceptance/a004_fn_20_test.dart |
| TC-FN20-04 | AC-FN20-04 | ST (system test) | Given Any data exists; When User taps Delete all data, confirms MSG-W-07 and types DELETE | All pages, media, settings, keys and purchases cache are erased; app restarts at SCR-02; a wrong typed word keeps the button disabled | test/acceptance/a004_fn_20_test.dart |
| TC-FN20-05 | AC-FN20-05 | ST (system test) | Given Any pages exist; When User taps Export as text and confirms MSG-W-06 | A plain .txt file with dates, moods and text is offered to the share sheet; no media; nothing is uploaded by the app | test/acceptance/a004_fn_20_test.dart |
| TC-FN21-01 | AC-FN21-01 | ST (system test) | Given New install assigned to the ad-free holdout cohort; When User uses the app for 7 days | No ad is requested; cohort flag (not user content) is attached to gss_* events so D1 can be compared | test/acceptance/a004_fn_21_test.dart |
| TC-FN22-01 | AC-FN22-01 | ST (system test) | Given User saved >= 5 pages on >= 3 days, last save just succeeded; When Save completes | In-app review sheet may show (store decides), max once per 60 days | test/acceptance/a004_fn_22_test.dart |
| TC-FN22-02 | AC-FN22-02 | ST (system test) | Given Last action was an error, an ad, or a mood 1-2 entry; When Any trigger | No rating prompt | test/acceptance/a004_fn_22_test.dart |
| TC-FN22-03 | AC-FN22-03 | ST (system test) | Given Offline; When Trigger met | Nothing shown; retried at next eligible save | test/acceptance/a004_fn_22_test.dart |
| TC-NFR-AVL-01 | NFR-AVL-01 | ST (non-functional) | Run every Must flow in airplane mode on the reference device | Mọi FN Must chạy ở chế độ máy bay (trừ tải gói khung, mua hàng) | manual + CI where possible |
| TC-NFR-AVL-02 | NFR-AVL-02 | ST (non-functional) | Android vitals in pre-launch report and soft launch (crash < 1.09%, ANR < 0.47%) | Crash < 1,09%, ANR < 0,47% | manual + CI where possible |
| TC-NFR-ENV-01 | NFR-ENV-01 | ST (non-functional) | Run smoke suite on Android 8.0 emulator and 360x640 dp screen | Android 8.0 trở lên, màn ≥ 360×640 dp, target API theo yêu cầu Play hiện hành | manual + CI where possible |
| TC-NFR-ENV-02 | NFR-ENV-02 | ST (non-functional) | Accessibility scanner + 200% font + TalkBack pass on every screen | Cỡ chữ 200%, tương phản AA, nhãn đọc màn hình, chạm ≥ 48 dp | manual + CI where possible |
| TC-NFR-ENV-03 | NFR-ENV-03 | ST (non-functional) | CI scan_copy and ARB lint: no Vietnamese, no ⟦…⟧, no hard-coded strings | Mọi chuỗi qua ARB, không chữ tiếng Việt hay ⟦…⟧ trong bản build | manual + CI where possible |
| TC-NFR-MIG-01 | NFR-MIG-01 | ST (non-functional) | Install N-2 and N-1 with seeded data, upgrade to N, compare row counts and media hashes | Không mất dữ liệu từ bản N-1, N-2 | manual + CI where possible |
| TC-NFR-PER-01 | NFR-PER-01 | ST (non-functional) | Cold start to first frame on a low-end reference device (2 GB RAM), median of 10 runs <= 2 s | Mở app ≤ 2 giây trên máy chuẩn cấu hình thấp | manual + CI where possible |
| TC-NFR-PER-03 | NFR-PER-03 | ST (non-functional) | Release AAB download size from Play Console <= 40 MB | Tải về ≤ 40 MB | manual + CI where possible |
| TC-NFR-PER-05 | NFR-PER-05 | ST (non-functional) | Usability timing: install to first saved page, median of 5 testers <= 30 s | Mở app tới lúc lưu một mục ≤ 30 giây | manual + CI where possible |
| TC-NFR-SEC-02 | NFR-SEC-02 | ST (non-functional) | Inspect DB file (unreadable without key) and grep logcat/Crashlytics for seeded text | Mã hóa dữ liệu khi lưu, không log dữ liệu cá nhân | manual + CI where possible |
| TC-TR-01 | AC-TR-01 | ITa (batch/job) | Given A page is in Trash for more than 30 days; When Daily purge job runs | Page, its photos and voice files are deleted for good | test/acceptance/a004_fn_01_test.dart |
| TC-TR-02 | AC-TR-02 | ST (system test) | Given A page is in Trash; When User taps Restore | Page returns to History on its original date with all media | test/acceptance/a004_fn_01_test.dart |
| TC-TR-03 | AC-TR-03 | ST (system test) | Given A page is in Trash; When User taps Delete now and confirms MSG-W-05 | Page and its photos and voice files are deleted at once; Cancel changes nothing | test/acceptance/a004_fn_01_test.dart |
