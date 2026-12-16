# Bảng màu và số đo của bản mẫu v568

Trích từ CSS của `mockup-v568.html` ngày 15/12/2026. Khi số ở đây và bản mẫu khác nhau thì **bản mẫu đúng**: mở file bằng trình duyệt và đo lại.

Ảnh chụp từng màn: `shots/light/` và `shots/dark/` (45 màn mỗi chế độ, chụp ở khổ 430 × 932, tỉ lệ điểm ảnh 2).

## 1. Bộ màu theo vai trò (sáng và tối)

Cột "Tên Dart gợi ý" là tên trường nên dùng trong `WrPalette`.

| Biến CSS | Tên Dart gợi ý | Sáng | Tối |
|---|---|---|---|
| `--bg-app` | `bgApp` | `#FBF3EA` | `#1B2038` |
| `--bg-card` | `bgCard` | `#FFFDF9` | `#252C4C` |
| `--bg-subtle` | `bgSubtle` | `#F4EAE0` | `#313961` |
| `--bg-nav` | `bgNav` | `#FFFDF9` | `#161A30` |
| `--text-title` | `textTitle` | `#1B3563` | `#FFF3E6` |
| `--text-primary` | `textPrimary` | `#22305A` | `#F3EFEA` |
| `--text-secondary` | `textSecondary` | `#4D5778` | `#C3CBDA` |
| `--text-muted` | `textMuted` | `#58617F` | `#A4AEC4` |
| `--cta-bg` | `ctaBg` | `#EB8375` | `#EB8375` |
| `--cta-fg` | `ctaFg` | `#3D1814` | `#3D1814` |
| `--accent-coral` | `accentCoral` | `#A84A3F` | `#F09386` |
| `--accent-coral-motif` | `accentCoralMotif` | `#EB8375` | `#EB8375` |
| `--accent-coral-soft` | `accentCoralSoft` | `#FAE8E4` | `rgba(235, 131, 117, 0.18)` |
| `--accent-aqua` | `accentAqua` | `#85CED1` | `#85CED1` |
| `--accent-aqua-text` | `accentAquaText` | `#197076` | `#85CED1` |
| `--accent-aqua-soft` | `accentAquaSoft` | `#E1F5F6` | `rgba(133, 206, 209, 0.18)` |
| `--accent-navy` | `accentNavy` | `#1B3563` | `#9DBBEE` |
| `--accent-navy-soft` | `accentNavySoft` | `#EAEFF6` | `rgba(157, 187, 238, 0.14)` |
| `--divider` | `divider` | `rgba(27, 53, 99, 0.10)` | `rgba(243, 239, 234, 0.10)` |
| `--border-control` | `borderControl` | `rgba(27, 53, 99, 0.22)` | `rgba(243, 239, 234, 0.20)` |
| `--shadow-card` | `shadowCard` | `0 4px 20px rgba(27, 53, 99, 0.045)` | `0 8px 28px rgba(7, 9, 20, 0.42)` |
| `--shadow-nav` | `shadowNav` | `0 -6px 26px rgba(44, 51, 93, 0.08)` | `0 -6px 26px rgba(0, 0, 0, 0.45)` |
| `--auth-glass` | `authGlass` | `rgba(255, 253, 248, 0.93)` | `rgba(32, 36, 66, 0.93)` |
| `--auth-glass-soft` | `authGlassSoft` | `rgba(255, 253, 248, 0.84)` | `rgba(32, 36, 66, 0.86)` |
| `--grid-ln` | `gridLn` | `rgba(27, 54, 93, 0.05)` | `rgba(243, 239, 234, 0.045)` |
| `--bench-bar` | `benchBar` | `#A9B0C4` | `#5A6486` |
| `--hero-overlay` | `heroOverlay` | `linear-gradient(180deg, rgba(251,243,234,0) 0%, rgba(251,243,234,0.05) 32%, rgba(251,243,234,0.46) 54%, rgba(251,243,234,0.90) 68%, rgba(251,243,234,1) 80%)` | `linear-gradient(180deg, rgba(27,32,56,0.04) 0%, rgba(27,32,56,0.22) 26%, rgba(27,32,56,0.76) 46%, rgba(27,32,56,0.96) 60%, rgba(27,32,56,1) 74%)` |
| `--hero-overlay-c` | `heroOverlayC` | `linear-gradient(180deg, rgba(251,243,234,0) 0%, rgba(251,243,234,0.04) 34%, rgba(251,243,234,0.38) 58%, rgba(251,243,234,0.90) 74%, rgba(251,243,234,1) 86%)` | `linear-gradient(180deg, rgba(27,32,56,0.06) 0%, rgba(27,32,56,0.20) 26%, rgba(27,32,56,0.70) 48%, rgba(27,32,56,0.96) 66%, rgba(27,32,56,1) 80%)` |

Ghi chú:
- `--cta-bg` và `--cta-fg` giống nhau ở hai chế độ: nút chính luôn là coral với chữ nâu đậm, không bao giờ là chữ trắng.
- `--accent-coral` là màu **chữ** coral (đủ tương phản). `--accent-coral-motif` là màu **hình trang trí** coral.
- `--accent-aqua` là màu hình; `--accent-aqua-text` là màu chữ.

## 2. Tên cũ trong CSS trỏ về biến nào

Bản mẫu còn dùng tên cũ ở nhiều chỗ. Khi đọc CSS gặp tên bên trái thì hiểu là biến bên phải.

| Tên cũ | Trỏ về |
|---|---|
| `--bg-surface` | `var(--bg-card)` |
| `--bg-surface-solid` | `var(--bg-card)` |
| `--bg-elevated` | `var(--bg-card)` |
| `--nav-bg` | `var(--bg-nav)` |
| `--search-bg` | `var(--bg-subtle)` |
| `--chip-bg` | `var(--bg-subtle)` |
| `--geo-bg` | `var(--bg-subtle)` |
| `--geo-fg` | `var(--text-title)` |
| `--geo-sub` | `var(--text-secondary)` |
| `--geo-line` | `var(--divider)` |
| `--border-soft` | `var(--border-control)` |
| `--border-strong` | `var(--border-control)` |
| `--accent-coral-pure` | `var(--accent-coral-motif)` |
| `--accent-teal` | `var(--accent-aqua-text)` |
| `--accent-teal-pure` | `var(--accent-aqua)` |
| `--accent-teal-soft` | `var(--accent-aqua-soft)` |
| `--accent-gold-soft` | `var(--accent-coral-soft)` |
| `--wc-1` | `var(--accent-coral-soft)` |
| `--wc-2` | `var(--accent-aqua-soft)` |
| `--wc-3` | `var(--accent-coral-soft)` |

## 3. Màu nước theo trạng thái cảm xúc

Nền app có 4 vệt màu nước rất nhạt (radial-gradient) đổi theo trạng thái đã chọn. Giá trị ở chế độ sáng:

| Trạng thái | `--wc-1` | `--wc-2` | `--wc-3` |
|---|---|---|---|
| `cang_thang` | `rgba(255,104,89, 0.3)` | `rgba(156,126,170, 0.2)` | `rgba(214,158,76, 0.16)` |
| `can_pin` | `rgba(88,110,160, 0.26)` | `rgba(168,154,136, 0.22)` | `rgba(21,181,176, 0.14)` |
| `chenh_venh` | `rgba(120,140,185, 0.26)` | `rgba(176,142,168, 0.2)` | `rgba(21,181,176, 0.15)` |
| `on_ap` | `rgba(21,181,176, 0.24)` | `rgba(142,176,132, 0.22)` | `rgba(214,178,106, 0.18)` |
| `lech_nhip` | `rgba(224,154,68, 0.28)` | `rgba(255,104,89, 0.2)` | `rgba(21,181,176, 0.18)` |
| `hao_hung` | `rgba(196,109,138, 0.26)` | `rgba(226,162,86, 0.24)` | `rgba(120,150,200, 0.16)` |

Chế độ tối dùng lại cùng bộ này trên nền tối; kiểm tra bằng mắt trên ảnh `shots/dark/`.

Vị trí 4 vệt: `ellipse 85% 42% at 10% 8%` (wc-1), `75% 38% at 92% 18%` (wc-2), `70% 42% at 15% 62%` (wc-3), `80% 40% at 88% 88%` (wc-2).

## 4. Chữ

- Chữ thường: **Be Vietnam Pro** (400, 500, 600, 700). Cỡ gốc 15, giãn dòng 1,55.
- Tiêu đề: **Lora** (500, 600; nghiêng 400, 500). Giãn dòng 1,35 đến 1,4.

| Vai trò | Họ chữ | Cỡ | Đậm | Màu |
|---|---|---|---|---|
| Tiêu đề đầu trang (`.hero2 h1`) | Lora | 24 | 600 | `--text-title` |
| Tiêu đề thẻ (`.title`) | Lora | 17 | 600 | `--text-title` |
| Chữ mô tả (`.sub`) | Be Vietnam Pro | 15, giãn 1,55 | 400 | `--text-secondary` |
| Nhãn nhỏ phía trên (`.eyebrow`) | Be Vietnam Pro | 13 | 600 | `--text-secondary`, không viết hoa |
| Chữ nhỏ (`.tiny`) | Be Vietnam Pro | 13 | 400 | `--text-muted` |
| Huy hiệu số (`.badge`) | Be Vietnam Pro | 11,5 | 700 | `--text-secondary` trên `--bg-subtle` |
| Nhãn tab dưới | Be Vietnam Pro | 11,5 | 500, đang chọn 600 | `--text-muted`, đang chọn `--accent-coral` |
| Liên kết chữ (`.link`) | Be Vietnam Pro | 15 | 600 | `--accent-navy` |

App đang có `WrTextScaler` (`lib/core/theme/wr_text_scale.dart`) tự nới cỡ chữ nhỏ. Giữ nguyên cơ chế đó; đặt cỡ gốc theo bảng này rồi kiểm tra bằng mắt.

## 5. Thành phần

| Thành phần | Số đo |
|---|---|
| Thẻ (`.card`) | nền `--bg-card`, viền 1 `--border-control`, bo 18, bóng `0 1px 2px rgba(44,51,93,.07), 0 6px 18px -10px rgba(44,51,93,.14)`, đệm trong 18 |
| Thẻ nền phụ (`.card-subtle`) | nền `--bg-subtle`, viền 1 `--border-control`, bo 14 |
| Nút chính (`.btn-primary`) | nền `--cta-bg`, chữ `--cta-fg` đậm 600, bo 14, đệm 12 × 16, cao tối thiểu 44, viền trong 1 `--accent-coral-motif`, bóng `0 6px 16px -8px rgba(248,112,104,.7)` |
| Nút phụ (`.btn-secondary`) | nền `--bg-subtle`, chữ `--text-primary` đậm 600, viền 1 `--border-control`, bo 14, cao tối thiểu 44 |
| Lựa chọn trong danh sách (`.opt`) | nền `--bg-card`, viền 1 `--border-control`, bo 14, đệm 13 × 16, chữ 15 |
| Ô nhập (`.field-input`) | nền `--bg-subtle`, viền 1 `--border-control`, bo 14, đệm 12 × 14, chữ 15 |
| Chip (`.tag-pill`) | nền `--bg-subtle`, viền 1 `--border-control`, bo tròn hẳn, đệm 7 × 13, chữ 13 đậm 500 |
| Ô lưới (`.tile`) | lưới 2 cột cách 12; nền `--bg-card`, viền 1, bo 18, đệm 16, cao tối thiểu 140; biểu tượng trong ô vuông bo tròn ở góc trên trái, huy hiệu số ở góc trên phải |
| Tấm trượt (`.sheet-panel`) | nền `--bg-card`, bo hai góc trên 26, đệm 14 × 20, cao tối đa 90% màn, trượt lên trong 0,28 giây; nền sau `rgba(18,20,24,.45)` kèm làm mờ 3 |
| Thanh kéo của tấm trượt | vạch ngắn bo tròn ở giữa mép trên |
| Đầu tấm trượt | nhãn nhỏ bên trái, nút chữ bên phải ("Đóng", "Để sau", "Lưu nháp", "Lưu & đóng") |
| Thanh dưới (`.bottom-nav`) | nền `--bg-nav`, viền trên 1, bóng `--shadow-nav`, 5 cột `1fr 1fr auto 1fr 1fr`, mỗi mục cao tối thiểu 58, biểu tượng nét 1,7 |
| Nút tròn giữa (`.nav-fab`) | 50 × 50, tròn, nền `--cta-bg`, biểu tượng `--cta-fg`, nhô lên 13 so với thanh, bóng `0 8px 20px -6px rgba(175,81,70,.55)` |
| Đầu trang tab (`.hero2`) | cao 224 cộng vùng an toàn phía trên; ảnh màu nước phủ lớp `--hero-overlay` mờ dần xuống nền |
| Đầu trang màn con (`.hero2.compact`) | cao 184 cộng vùng an toàn; lớp phủ `--hero-overlay-c` |
| Nút quay lại (`.back`) | viên thuốc nền `--bg-card`, viền 1, cao 42, mũi tên và tên màn cha, chữ 17 đậm 600 màu `--accent-navy`, bóng `0 3px 14px rgba(27,53,99,.26)` |
| Nút tròn góc trên (`.icon-btn`) | 42 × 42, tròn, nền `--bg-card`, viền 1 |
| Khoảng cách trang (`.pad`) | lề ngang 20, các khối cách nhau 16 đến 20 |
| Danh sách dọc (`.stack`) | các mục cách nhau 12 đến 14 |
| Vạch tiến độ 4 bước (`.steps i`) | cao 4, bo 6, nền `--bg-subtle`, bước đã xong tô màu |
| Thanh phần trăm (`.bar`) | cao 7, bo 6, nền `--bg-subtle` |
| Thông báo nổi (`.toast-box`) | viên thuốc ở phía trên, nền `--text-primary`, chữ `--bg-app`, 13 đậm 500 |

Nền trang có đường kẻ ngang rất nhạt (`--grid-ln`) như vân giấy; đó là trang trí, không phải đường phân cách.
