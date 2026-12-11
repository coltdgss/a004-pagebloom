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
| AC-FN01-01 | FN-01 | Đang ở Hôm nay, máy ở chế độ máy bay | Bấm +, chọn tâm trạng, gõ 1 dòng, bấm Lưu | Mục xuất hiện đầu Hôm nay trong ≤ 1 giây, chuỗi ngày +1, ghi sự kiện gss_core_action | PROVISIONAL | — |
| AC-FN01-02 | FN-01 | Đang soạn, chưa chọn tâm trạng | Bấm Lưu | Không lưu, hàng tâm trạng rung nhẹ và hiện MSG-V-01 "Pick a mood to save." | CONFIRMED | CR-005 |
| AC-FN01-03 | FN-01 | Mục đã lưu | Kiểm tra file DB và log | Nội dung được mã hóa; log và Crashlytics không chứa chữ của mục | PROVISIONAL | — |
| AC-FN02-01 | FN-02 | Quyền micro đã cấp | Hold the record button in the voice panel, then release | Đoạn ghi gắn vào trang, hiện thời lượng, phát lại được | CONFIRMED | CR-005 |
| AC-FN02-02 | FN-02 | Đang ghi | Chạm mốc 3 phút | Tự dừng, giữ phần đã ghi, báo "3-minute limit" | PROVISIONAL | — |
| AC-FN02-03 | FN-02 | Quyền micro bị từ chối | Bấm Voice | Hiện giải thích và lối mở Cài đặt; viết chữ vẫn dùng bình thường | PROVISIONAL | — |
| AC-FN03-01 | FN-03 | Quyền camera đã cấp | Chụp một trang giấy | Ảnh được cắt góc, làm phẳng, gắn nhãn "Scan" và ngày | PROVISIONAL | — |
| AC-FN03-02 | FN-03 | Không tìm thấy mép trang | Chụp | Scanner UI lets the user crop manually; the original photo is kept if no edge is found | PROVISIONAL | CR-003 |
| AC-FN03-03 | FN-03 | ML Kit scanner unavailable (no Play services module or unsupported device) | User taps Scan | MSG-E-04 shown and Photo opens instead; the app never requests CAMERA | PROVISIONAL | CR-003 |
| AC-FN04-01 | FN-04 | Trang có khung 3 ô ảnh | Chọn 3 ảnh | Mỗi ảnh vào một ô, nén còn ≤ 300 KB | PROVISIONAL | — |
| AC-FN04-02 | FN-04 | Trang đã có 6 ảnh | Thêm ảnh thứ 7 | Từ chối và báo "Up to 6 photos per page" | PROVISIONAL | — |
| AC-FN04-03 | FN-04 | Bất kỳ | Thêm ảnh | Ảnh lưu trong vùng riêng của app, mã hóa, không xuất hiện trong thư viện ảnh của máy | PROVISIONAL | — |
| AC-FN05-01 | FN-05 | Chế độ Công việc | Mở danh sách bố cục | Thấy đủ 6 bố cục, chọn một cái được trang mới trong ≤ 1 giây | PROVISIONAL | — |
| AC-FN05-02 | FN-05 | Trang Công việc đã có nội dung | Đổi sang bố cục khác | Nội dung được giữ; phần không vừa đưa vào mục Notes, không mất chữ | PROVISIONAL | — |
| AC-FN05-03 | FN-05 | Cỡ chữ hệ thống 200% | Mở bất kỳ bố cục nào | Không có chữ bị cắt, vùng chạm ≥ 48 dp | PROVISIONAL | — |
| AC-FN06-01 | FN-06 | Chế độ Cá nhân | Chọn họ khung, đổi màu, thêm sticker | Trang đổi ngay, lưu cùng mục, mở lại y nguyên | PROVISIONAL | — |
| AC-FN06-02 | FN-06 | Gói khung chưa tải, máy offline | Chọn khung trong gói | Báo cần mạng; 10 họ khung có sẵn vẫn dùng được | PROVISIONAL | — |
| AC-FN06-03 | FN-06 | Bất kỳ | Màu tâm trạng hiển thị | Luôn kèm chữ, tương phản đạt WCAG AA | PROVISIONAL | — |
| AC-FN07-01 | FN-07 | Một trang đã lưu | Bấm Export hoặc Share page | Tạo ảnh PNG 1080 px chiều ngang và mở share sheet | PROVISIONAL | — |
| AC-FN07-02 | FN-07 | Trang có ghi âm | Xuất ảnh | Ảnh ghi "voice 0:32" thay cho file âm; không kèm file âm | PROVISIONAL | — |
| AC-FN07-03 | FN-07 | Người dùng chưa mua Bỏ QC | Xuất xong và quay lại | Có thể hiện interstitial theo RULE-05; không bao giờ hiện trước khi xuất xong | PROVISIONAL | — |
| AC-FN08-01 | FN-08 | Đang mở app lần đầu | Chọn avatar hệ thống | Avatar hiện ở Hôm nay và trên trang Cá nhân | PROVISIONAL | — |
| AC-FN08-02 | FN-08 | Người dùng bỏ qua | Bấm Skip | Dùng avatar mặc định, sửa được trong Cài đặt | PROVISIONAL | — |
| AC-FN08-03 | FN-08 | Người dùng dùng ảnh riêng | Chọn ảnh | Ảnh chỉ lưu trên máy; trang Công việc xuất ra không có avatar | PROVISIONAL | — |
| AC-FN09-01 | FN-09 | Có mục trong 30 ngày | Mở Thống kê | Biểu đồ 7 và 30 ngày đúng số mục theo từng mức tâm trạng | PROVISIONAL | — |
| AC-FN09-02 | FN-09 | Bỏ lỡ đúng 1 ngày | Mở Hôm nay | Chuỗi giữ nguyên và hiện "1 skip day used" (RULE-02) | PROVISIONAL | — |
| AC-FN09-03 | FN-09 | Chưa có mục nào | Mở Lịch sử | Trạng thái rỗng có nút viết mục đầu, không có quảng cáo | PROVISIONAL | — |
| AC-FN10-01 | FN-10 | Khóa đang bật | Mở app hoặc quay lại sau 1 phút | Hiện màn khóa; mở bằng sinh trắc học hoặc PIN | PROVISIONAL | — |
| AC-FN10-02 | FN-10 | Nhập sai PIN 5 lần | Nhập lần thứ 6 | Chờ 30 giây, tăng dần; không xóa dữ liệu | PROVISIONAL | — |
| AC-FN10-03 | FN-10 | Khóa đang bật | Mở danh sách app gần đây | Ảnh xem trước của app bị che (FLAG_SECURE) | PROVISIONAL | — |
| AC-FN11-01 | FN-11 | Reminder set for 20:00 and no entry today | Device clock reaches 20:00 | A local notification shows a fixed prompt ("Time for today's page") with no diary text, mood or tag | PROVISIONAL | — |
| AC-FN11-02 | FN-11 | Notification permission denied | User turns on the reminder | Explanation plus a link to system settings; the app keeps working without reminders | PROVISIONAL | — |
| AC-FN11-03 | FN-11 | Home-screen widget added and device locked | Widget is shown | Widget shows only the streak count and a + button, never entry text (RULE-07) | PROVISIONAL | — |
| AC-FN12-01 | FN-12 | Chưa mua | Mua Bỏ quảng cáo thành công | Mọi quảng cáo biến mất ngay, không cần mở lại app | PROVISIONAL | — |
| AC-FN12-02 | FN-12 | Thanh toán lỗi hoặc bị hủy | Quay lại app | Không thay đổi gì, báo lỗi ngắn | PROVISIONAL | — |
| AC-FN12-03 | FN-12 | Đã mua, cài lại app | Bấm Restore purchase | Quyền Bỏ QC được khôi phục từ Play | PROVISIONAL | — |
| AC-FN12-04 | FN-12 | Age group is under 13 | User opens Settings or a locked frame pack | No Remove ads row, no purchase button and SCR-15 cannot be opened (RULE-11) | PROVISIONAL | CR-004 |
| AC-FN13-01 | FN-13 | Online, ad consent resolved, frame pack locked | User taps 'Watch an ad to unlock' and finishes the rewarded ad | Pack unlocks permanently, Entitlement saved, gss_feature_use logged | PROVISIONAL | — |
| AC-FN13-02 | FN-13 | Offline or no fill | User taps unlock | Message 'No ad available right now', no empty ad space, pack stays locked, the 10 built-in frame families stay usable | PROVISIONAL | — |
| AC-FN13-03 | FN-13 | User aged 13-17 or under 13 | A rewarded unlock is offered | 13-17: request is non-personalized (RULE-08). Under 13: no ad request is made and the pack is already free (RULE-11) | CONFIRMED | CR-005 |
| AC-FN17-01 | FN-17 | Có mục trong tháng | Mở Lịch | Mỗi ngày có mục được tô màu của mức tâm trạng cao nhất trong ngày | PROVISIONAL | — |
| AC-FN17-02 | FN-17 | Ngày không có mục | Chạm vào ô | Mở trình soạn cho ngày đó (ghi bù) | PROVISIONAL | — |
| AC-FN17-03 | FN-17 | Người dùng mù màu | Xem Lịch | Mỗi ô có ký hiệu mức (1–5) khi bật chế độ tiếp cận | PROVISIONAL | — |
| AC-FN19-01 | FN-19 | Người dùng ở EEA/UK/CH | Mở app lần đầu | Form UMP hiện trước khi khởi tạo SDK quảng cáo | PROVISIONAL | — |
| AC-FN19-02 | FN-19 | Tín hiệu tuổi hoặc tự khai < 18 | Bất kỳ lần hiện quảng cáo | Chỉ quảng cáo không cá nhân hóa, nội dung tối đa PG | PROVISIONAL | — |
| AC-FN19-03 | FN-19 | Bất kỳ | Mở Cài đặt | Có mục Privacy options mở lại form UMP | PROVISIONAL | — |
| AC-FN19-04 | FN-19 | No age signal from the store | First app open | Ask birth year with a neutral question and place the user in 1 of 4 age groups | PROVISIONAL | — |
| AC-FN19-05 | FN-19 | User in the US or device sends GPC | Open Privacy options | 'Do not sell or share my info' button shown and ads switch to non-personalized | PROVISIONAL | — |
| AC-FN20-01 | FN-20 | Xuất file sao lưu với mật khẩu | Nhập file đó trên máy mới | All entries, photos, voice notes, profile, unlocks and settings return (except consent, age, PIN; asked again) | PROVISIONAL | CR-002 |
| AC-FN20-02 | FN-20 | Sai mật khẩu | Nhập file | Từ chối, không ghi đè dữ liệu hiện có | PROVISIONAL | — |
| AC-FN20-03 | FN-20 | Bất kỳ | Kiểm tra luồng mạng khi sao lưu | Nothing is sent to GSS, ad or analytics partners; only the Android system backup leaves the device, end-to-end encrypted (ADR-0002) | PROVISIONAL | CR-004 |
| AC-FN20-04 | FN-20 | Any data exists | User taps Delete all data, confirms MSG-W-07 and types DELETE | All pages, media, settings, keys and purchases cache are erased; app restarts at SCR-02; a wrong typed word keeps the button disabled | CONFIRMED | CR-006 |
| AC-FN20-05 | FN-20 | Any pages exist | User taps Export as text and confirms MSG-W-06 | A plain .txt file with dates, moods and text is offered to the share sheet; no media; nothing is uploaded by the app | CONFIRMED | CR-006 |
| AC-FN21-01 | FN-21 | New install assigned to the ad-free holdout cohort | User uses the app for 7 days | No ad is requested; cohort flag (not user content) is attached to gss_* events so D1 can be compared | PROVISIONAL | — |
| AC-FN22-01 | FN-22 | User saved >= 5 pages on >= 3 days, last save just succeeded | Save completes | In-app review sheet may show (store decides), max once per 60 days | PROVISIONAL | CR-001 |
| AC-FN22-02 | FN-22 | Last action was an error, an ad, or a mood 1-2 entry | Any trigger | No rating prompt | PROVISIONAL | CR-001 |
| AC-FN22-03 | FN-22 | Offline | Trigger met | Nothing shown; retried at next eligible save | PROVISIONAL | CR-001 |
| AC-TR-01 | FN-01 | A page is in Trash for more than 30 days | Daily purge job runs | Page, its photos and voice files are deleted for good | PROVISIONAL | CR-002 |
| AC-TR-02 | FN-01 | A page is in Trash | User taps Restore | Page returns to History on its original date with all media | PROVISIONAL | CR-002 |
| AC-TR-03 | FN-01 | A page is in Trash | User taps Delete now and confirms MSG-W-05 | Page and its photos and voice files are deleted at once; Cancel changes nothing | CONFIRMED | CR-006 |
