# A004 Pagebloom · Gói mẫu UI P-KQ6X (29 mẫu): mẫu nào hợp, gắn vào đâu

- Ngày 21/12/2026. Nguồn: UI Gallery, packs/P-KQ6X (Owner sửa 14:43: gói dành cho Pagebloom).
- Đã mở phiếu từng mẫu: dấu Mobile (ok / nặng / desktop) và mức chuyển động (v1–v3).
- Luật áp dụng: loại app mobile-offline-ads, chỉ Mobile ✓, chuyển động tối đa mức 2, không chuyển động liên tục cạnh quảng cáo.

## A · Đã có trong Pagebloom (7)
| Mẫu | Phiếu | Ở đâu trong app |
|---|---|---|
| diary3d/lat-trang-cong-co-bong-do | ok, v2 | Kiểu Notebook mở trang bằng lật trang (CR-035 đợt 2) |
| diary3d/viet-nhat-ky-bang-but-may | ok, v2 | Bàn viết giấy Notebook có ngòi bút máy (CR-035 đợt 2) |
| diary3d/dan-sticker-va-bang-washi | ok, v2 | Khay sticker, washi, ảnh polaroid (CR-038) |
| diary3d/trang-hoa-ep-duoi-giay-can | ok, v2 | Hoa ép dưới giấy can, kiểu Keepsake (CR-035 đợt 2) |
| diary3d/lich-tam-trang-3d | nặng, v3 | Đã làm bản phẳng cho điện thoại: lịch khối tâm trạng ở Stats (CR-035 đợt 3) |
| w26-text/bo-dem-so-cuon | ok, v2 | Số lăn ở Stats (CR-030) |
| w26-bg/mua-tren-kinh | ok, v3 | Bàn viết "Rainy window", tối đa 12 giọt, dừng khi gõ (CR-035 đợt 2) |

## B · Làm thêm ngay (CR-039, 6)
| Mẫu | Phiếu | Gắn vào đâu | Ghi chú |
|---|---|---|---|
| diary3d/dong-dau-ngay-thang | ok, v2 | Dấu ngày mực đỏ trên trang (Notebook, Keepsake, Bullet), dập xuống một lần khi lưu | Chuyển động 1 lần, tắt khi giảm hiệu ứng |
| diary3d/lo-tam-trang-bang-bi-thuy-tinh | ok, v2 | Lọ bi tâm trạng của tháng ở Today/Stats: mỗi trang một viên bi màu tâm trạng; chạm để lắc | Chỉ chạy khi chạm, không chạy nền |
| diary3d/trang-tuan-kieu-bullet-journal | ok, v2 | Kiểu Bullet: History có trang tuần hai mặt chấm bi, mỗi ngày một dòng ký hiệu tâm trạng + tên trang | Tĩnh, chạm mở trang |
| pay/bien-lai-in-ra | ok, v2 | "Biên lai tháng" ở Stats: số trang, số chữ, ngày dài nhất, tâm trạng nhiều nhất; chia sẻ được | KHÔNG dùng cho mua hàng (không chạm tiền) |
| cards/ve-may-bay-xe-cuong | ok, v2 | Sticker giấy "vé" (vé đi chơi, vé xem phim) trong khay sticker, miễn phí | Bản tĩnh, không xé |
| cards/the-thoi-tiet | ok, v3 | Chip thời tiết tự chọn trên trang (nắng, mây, mưa, tuyết, gió) | Người dùng tự chọn, KHÔNG gọi mạng, bản tĩnh |

## C · Đã có kế hoạch (1)
| diary3d/ban-do-giay-ghim-ky-niem | nặng, v3 | Đợt 5 (Owner duyệt 05:41): gõ tên nơi + chọn điểm trên bản đồ vẽ sẵn, không GPS, không quyền vị trí; cần đổi lược đồ dữ liệu |

## D · Không dùng cho Pagebloom (15)
| Mẫu | Phiếu | Lý do |
|---|---|---|
| w26-cursor (3 mẫu) | desktop | Theo con trỏ chuột; điện thoại không có |
| nav/hang-hat-kinh-bat-thanh-panel | desktop, v3 | Mở khi rê chuột |
| w26-bg/giot-chat-long-nhap-nhau | desktop, v3 | Không chạy được trên điện thoại |
| w26-bg/luoi-o-chap-chon, anh-nang-day-ho-boi | v3 | Quá mức chuyển động 2 |
| w26-bg/den-bokeh-troi, dom-dom-tren-dong-co | ok, v2 | Nền chạy liên tục; Spaces đã có Firefly Forest và hạt bay (giới hạn, dừng khi có quảng cáo) nên không thêm lớp nền thứ hai |
| w26-text/chu-chay-vong-tron, dong-ho-cham-led, bang-chu-lat-san-bay, bien-neon-chap-chon | ok, v2 | Phiếu ghi dùng cho landing/brand-splash; chạy liên tục, không mang thông tin nhật ký |
| nav/menu-den-long | ok, v2 | Thanh tab hiện đã ổn; đèn lồng bay khi đổi tab là chuyển động thêm cạnh vùng quảng cáo dưới |
| feedback/hop-dong-y-quyen-rieng-tu | ok, v1 | Hộp đồng ý quảng cáo đi qua gss_core + Google UMP (form của Google). Đề xuất gửi G-001/gss_core xem cho trang "Quản lý quyền riêng tư" chung, không làm riêng trong app |

© 2026 G-SS CO.,LTD | Labs · DRAFT
