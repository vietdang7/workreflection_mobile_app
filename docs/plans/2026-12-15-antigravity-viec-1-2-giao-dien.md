# Giao việc cho Antigravity: giao diện mới theo bản mẫu v568 (Việc 1 và Việc 2)

Ngày viết: 15/12/2026. Người giao: Duy. Chạy bằng **Swarm** của Antigravity.

Bạn là điều phối viên của swarm. Đọc hết file này trước khi tạo worker. Worker không thấy cuộc trò chuyện của bạn, nên mỗi brief bạn giao phải chép đủ phần luật ở mục 4 và phần việc của worker đó.

---

## 1. Bối cảnh

WorkReflection là app Flutter giúp người đi làm nhìn lại trải nghiệm công việc. Khách vừa gửi gói đặc tả 13/12/2026 kèm một bản mẫu giao diện mới (v568). App phải đổi giao diện cho giống bản mẫu, ở cả chế độ sáng và chế độ tối.

Đợt này **chỉ làm giao diện**:
- Việc 1: bộ màu mới, chế độ sáng và tối, các thành phần dùng chung.
- Việc 2: dựng lại từng màn theo bản mẫu.

Cách tính toán, nội dung, dữ liệu và phần AI thuộc các đợt sau, không làm ở đây.

Trạng thái lúc giao:
- Nhánh: `feat/spec-13-12` (tách từ `main` tại `f10e636`). Làm trên nhánh này.
- `fvm flutter analyze`: không lỗi. `fvm flutter test`: 3083 đạt, 29 bỏ qua. Đây là mốc phải giữ.
- Flutter chạy qua fvm (bản 3.41.4, xem `.fvmrc`). Luôn gọi `fvm flutter ...`.
- Trong cây làm việc có sẵn vài thay đổi chưa commit không thuộc đợt này (`codemagic.yaml`, `pubspec.yaml`, `.gitignore`, `AGENTS.md`, `CLAUDE.md`, các file trong `.claude/skills/gitnexus/`, `.fvmrc`, `.vscode/`). **Không sửa, không hoàn tác, không dọn** các thay đổi đó.

## 2. Tài liệu phải đọc

| File | Dùng để |
|---|---|
| `docs/spec-13-12-2026/AGENTS.md` | 7 điều bất biến của sản phẩm. Đọc trước tiên. |
| `docs/spec-13-12-2026/reference/shots/light/*.webp` và `.../dark/*.webp` | Ảnh chụp 45 màn của bản mẫu ở mỗi chế độ. Đây là đích về hình thức. |
| `docs/spec-13-12-2026/reference/design-tokens.md` | Bảng màu sáng/tối, chữ, số đo từng thành phần. |
| `docs/spec-13-12-2026/reference/mockup-v568.html` | Bản mẫu tương tác. Mở bằng trình duyệt để bấm thử và đo. |
| `docs/spec-13-12-2026/rules/display.json` | Quy tắc hiển thị: danh sách tối đa 5 thẻ, trạng thái khi chưa có dữ liệu, câu chữ của các trạng thái đó. |
| `docs/spec-13-12-2026/rules/sca.json` → `labels` | Tên tiếng Việt của 10 tiểu cấu phần. |
| `docs/spec-13-12-2026/defects/known-defects.json` | Lỗi logic còn trong code của bản mẫu. |
| `AGENTS.md` (gốc repo) | Luật GitNexus của repo. |

Bản mẫu **chỉ đúng về hình thức**. Code JavaScript bên trong nó còn các lỗi D1 đến D9. Không chép cách tính, ngưỡng hay dữ liệu mẫu (tên "Yumi", các ghi nhận, chặng, dòng thời gian) từ bản mẫu sang app.

## 3. Phạm vi

**Trong phạm vi**
- Bộ màu theo vai trò, hai chế độ sáng và tối, có lựa chọn Sáng / Tối / Theo máy.
- Thành phần dùng chung: thẻ, nút, tấm trượt, đầu trang có ảnh, thanh dưới, ô lưới, nút quay lại, nút Xem thêm.
- Bố cục và hình thức của mọi màn theo ảnh chụp.
- Các phần bản mẫu mở dạng tấm trượt từ dưới lên thì app cũng mở dạng tấm trượt (danh sách ở mục 8.3).
- Cập nhật test bị ảnh hưởng bởi thay đổi hình thức.

**Ngoài phạm vi, không được làm**
- Không đổi cách tính, ngưỡng, luật chọn nội dung, luật Premium. Không sửa file trong `lib/core/logic/`, `lib/core/data/`, `lib/core/models/`, trừ khi chỉ để thay tên màu.
- Không đụng `supabase/`. Không viết migration. Không gọi cơ sở dữ liệu thật. (DB production dùng chung 3 app.)
- Không thay nội dung: 74 tình huống, 15 câu khảo sát hiện có giữ nguyên. Nếu ảnh ghi "20 câu" mà app đang có 15 thì hiển thị đúng con số app đang có.
- Không tự viết câu chữ mới cho hệ thống. Chữ trên màn hình lấy nguyên văn từ bản mẫu hoặc từ `rules/display.json`. Chuỗi mới viết bằng `tr('tiếng Việt', 'English')` như code hiện có (`lib/core/l10n/wr_tr.dart`).
- Không hiện mã `S1` đến `A4` ra màn hình. Không dùng dấu gạch ngang dài (—) trong chuỗi hiển thị.
- Không sửa hai file xuất PDF `lib/core/pdf/*` (PDF giữ màu cố định).
- Không nâng phiên bản thư viện. Không thêm thư viện mới khi chưa hỏi.
- **Không commit, không push, không mở PR, không đổi nhánh.** Duy tự quyết việc đó.

## 4. Luật bắt buộc cho mọi thành viên của swarm

Chép nguyên mục này vào brief của từng worker.

### 4.1. GitNexus là bắt buộc

Repo đã được GitNexus lập chỉ mục với tên `workreflection_mobile_app`. Nếu Antigravity có công cụ MCP của GitNexus thì dùng (`impact`, `context`, `query`, `detect_changes`). Nếu không có, dùng dòng lệnh, chạy từ gốc repo:

```bash
# Tìm code theo ý nghĩa, thay cho grep khi khảo sát
node .gitnexus/run.cjs query "màn Hôm nay check-in cảm xúc" -r workreflection_mobile_app

# Xem ai gọi, gọi ai, thuộc luồng nào
node .gitnexus/run.cjs context WrTabBar -r workreflection_mobile_app

# TRƯỚC KHI SỬA một hàm, class, method: xem sửa nó thì vỡ gì
node .gitnexus/run.cjs impact WrTabBar --direction upstream -r workreflection_mobile_app
node .gitnexus/run.cjs impact build -f lib/features/wr/presentation/wr_home_screen.dart -r workreflection_mobile_app

# TRƯỚC KHI BÁO XONG: thay đổi của mình chạm tới đâu
node .gitnexus/run.cjs detect-changes --scope all -r workreflection_mobile_app
```

Quy tắc:
1. Trước khi sửa bất kỳ hàm, class hay method nào, chạy `impact` hướng upstream trên chính nó. Ghi lên bảng tin một dòng: tên, số nơi gọi trực tiếp, mức rủi ro.
2. Mức **HIGH** hoặc **CRITICAL**: dừng, báo điều phối viên, chờ trả lời. Ngoại lệ là danh sách đã biết trước ở mục 4.2.
3. Khi khảo sát code lạ, dùng `query` và `context` trước, grep sau.
4. Đổi tên một hàm, class: dùng công cụ đổi tên của GitNexus hoặc của IDE (hiểu đồ thị gọi), không tìm và thay bằng văn bản.
5. Trước khi đăng `[done]`, chạy `detect-changes --scope all` và dán phần tóm tắt lên bảng tin. Thay đổi phải nằm trong các file mình sở hữu.
6. Không chạy `analyze` lại chỉ mục khi các worker khác đang làm. Chỉ điều phối viên chạy `node .gitnexus/run.cjs analyze`, vào cuối giai đoạn A và cuối giai đoạn B, khi không worker nào đang sửa file.

### 4.2. Các chỗ đã biết trước là CRITICAL

GitNexus xếp các ký hiệu nền móng sau ở mức CRITICAL vì gần như cả app dùng chúng. Sửa chúng là mục đích của đợt này, nên worker `nen-mong` được phép sửa mà không cần hỏi lại, **với điều kiện giữ đúng các ràng buộc bên cạnh**:

| Ký hiệu | Kết quả impact lúc giao | Ràng buộc khi sửa |
|---|---|---|
| `WrColors` (`lib/core/theme/wr_colors.dart`) | CRITICAL, 122 nơi dùng trực tiếp, 223 bị ảnh hưởng | Không xoá, không đổi tên trường nào trong đợt A. Chỉ đổi giá trị và đánh dấu sắp bỏ. |
| `wrTheme` (`lib/core/theme/wr_theme.dart`) | CRITICAL, 17 luồng | Giữ chữ ký gọi cũ chạy được (`wrTheme()` và `wrTheme(isWatercolor: ...)`); tham số mới phải có giá trị mặc định. |
| `WrCardMinimal` (`lib/core/widgets/wr_card.dart`) | CRITICAL, 87 nơi dùng trực tiếp, 25 luồng | Không đổi tham số bắt buộc. Tham số mới phải tuỳ chọn. |

Bất kỳ ký hiệu nào khác ra HIGH hoặc CRITICAL thì áp dụng quy tắc 2 ở trên: dừng và hỏi. Điều phối viên không tự cho phép; chuyển câu hỏi cho Duy.

### 4.3. Luật 51% cửa sổ ngữ cảnh

Áp dụng cho điều phối viên và từng worker:
1. Theo dõi mức đã dùng của cửa sổ ngữ cảnh. Kiểm tra sau mỗi gói việc nhỏ (một file hoặc một màn).
2. **Chạm 51% thì dừng nhận việc mới.** Hoàn tất thao tác đang dở tới điểm an toàn (file lưu xong, `fvm flutter analyze` trên file đó không lỗi).
3. Ghi tiến độ vào file tiến độ (mục 4.4).
4. **Compact** cuộc trò chuyện.
5. Sau khi compact: đọc lại mục của mình trong file tiến độ và mục 4 của file này, rồi mới làm tiếp.
6. Nếu compact xong mà mức dùng vẫn trên 51%, hoặc việc còn lại quá lớn cho phần ngữ cảnh còn trống: **mở phiên làm việc mới**. Phiên mới bắt đầu bằng việc đọc file này và file tiến độ. Với worker: báo điều phối viên để tạo worker thay thế (tên cũ thêm `-2`, `-3`) với cùng phần sở hữu, brief ghi rõ "tiếp tục từ file tiến độ".
7. Không được làm tiếp việc mới khi đang trên 51% mà chưa compact.

Để ít chạm ngưỡng: không dán cả file dài lên bảng tin; đọc file theo đoạn cần thiết; mỗi lần mở tối đa vài ảnh chụp; dùng `--summary-only` cho `impact` khi chỉ cần mức rủi ro.

### 4.4. File tiến độ

Đường dẫn: `docs/plans/antigravity-tien-do-viec-1-2.md`. Điều phối viên tạo file này ở bước đầu. Mỗi thành viên chỉ sửa mục mang tên mình, theo mẫu:

```markdown
## <tên worker>
Cập nhật: <ngày giờ>
Đã xong: <danh sách file hoặc màn, kèm ảnh chụp đối chiếu số mấy>
Đang dở: <file, bước đang làm>
Bước kế tiếp: <việc cụ thể>
Kiểm tra gần nhất: <lệnh và kết quả>
Chờ quyết định: <câu hỏi, nếu có>
Chỗ chưa nối dữ liệu: <màn, lý do>
```

Cập nhật khi: xong một màn, trước khi compact, trước khi đăng `[done]`.

### 4.5. Kiểm tra sau mỗi gói việc

```bash
fvm flutter analyze                      # phải: No issues found
fvm flutter test test/<file liên quan>   # test của vùng mình vừa sửa
```

Chạy cả bộ `fvm flutter test` mất khoảng 4 phút; chỉ worker `kiem-tra` và điều phối viên chạy cả bộ, vào cuối mỗi giai đoạn.

Worker giai đoạn B **không sửa file trong `test/`**. Test nào đỏ vì hình thức đã đổi theo chủ ý thì đăng lên bảng tin: tên test, lý do. Worker `kiem-tra` sẽ sửa.

---

## 5. Thiết kế màu sáng và tối (quyết định sẵn, làm theo)

### 5.1. Hiện trạng
- App chưa có chế độ tối.
- `WrColors` là lớp chứa hằng số `static const`, được gọi khoảng 2035 chỗ: `lib/features/wr` 1242, `profile` 215, `lib/core/widgets` 103, `survey` 102, `onboarding` 72, `coaching` 68, `workshops` 64, `roadmap` 54, `auth` 47, còn lại rải rác.
- Thêm khoảng 144 chỗ viết `Color(0x...)` trực tiếp ngoài `lib/core/theme` (`lib/core/widgets` 63, `lib/features/wr` 43, `video_report` 19).
- Tên cũ không nói vai trò: `navy` (608 chỗ) vừa là màu chữ vừa là màu nền; `white` (182 chỗ) vừa là nền thẻ vừa là chữ trên nền đậm. Vì vậy không thể chỉ đổi giá trị rồi có ngay chế độ tối: mỗi chỗ gọi phải được chuyển sang một tên theo vai trò.

### 5.2. Cấu trúc mới
1. `lib/core/theme/wr_palette.dart`: lớp `WrPalette` bất biến, mỗi trường là một vai trò (tên trường lấy ở cột "Tên Dart gợi ý" trong `design-tokens.md`: `bgApp`, `bgCard`, `bgSubtle`, `bgNav`, `textTitle`, `textPrimary`, `textSecondary`, `textMuted`, `ctaBg`, `ctaFg`, `accentCoral`, ...). Hai hằng: `WrPalette.light` và `WrPalette.dark`, giá trị chép đúng từ `design-tokens.md`. Thêm các vai trò app đang cần mà bản mẫu không có biến riêng: `destructive`, `success`, `successBg`, `amber`, `onDark` (chữ trên nền đậm cố định).
2. `lib/core/theme/wr_tokens.dart`: lớp `WrTokens` với các getter tĩnh cùng tên, trả về trường tương ứng của bảng màu đang dùng (`WrTokens.bgCard`, `WrTokens.textTitle`, ...). Bảng màu đang dùng nằm trong một biến tĩnh do lớp gốc của app đặt. Lý do chọn getter tĩnh thay vì đọc qua `context`: rất nhiều chỗ dùng màu nằm trong hàm dựng `TextStyle` và hàm thuần không có `context`.
3. Chế độ: một `StateNotifier` lưu lựa chọn Sáng / Tối / Theo máy bằng `shared_preferences`, viết theo đúng mẫu `AppBackgroundNotifier` trong `lib/core/widgets/wr_app_background.dart`. Mặc định: Theo máy.
4. `lib/app.dart`: tính độ sáng hiệu lực (lựa chọn của người dùng, hoặc độ sáng của máy khi chọn Theo máy), đặt bảng màu đang dùng **trước khi** dựng cây giao diện, và gắn `key` theo độ sáng cho cây con để cả app dựng lại khi đổi chế độ. Truyền `theme` và `darkTheme` cho `MaterialApp`.
5. `wrTheme()`: thêm tham số độ sáng có giá trị mặc định là sáng; lấy màu từ `WrPalette` tương ứng; đặt `brightness` của `ColorScheme` cho đúng để bàn phím, thanh trạng thái và các thành phần Material theo chế độ.
6. Chỗ đổi chế độ cho người dùng: trong Hồ sơ, cùng khối với lựa chọn nền giấy hiện có ("Giao diện và nền ứng dụng", xem ảnh `36_sheet_ho-so`).

### 5.3. Hệ quả với `const`
`WrTokens.x` là getter, không phải hằng số. Chỗ nào đang viết `const TextStyle(color: WrColors.navy)` hay `const Icon(..., color: WrColors.coral)` thì khi chuyển sang `WrTokens` phải bỏ `const` ở biểu thức đó và ở các lớp bao ngoài đang `const`. Sau khi chuyển một file, chạy `fvm flutter analyze` trên file đó và sửa hết lỗi `const`. Không dùng chú thích tắt cảnh báo để lách.

### 5.4. Giữ `WrColors` trong lúc chuyển
- Giai đoạn A: giữ nguyên mọi trường của `WrColors`, vẫn là `static const`, nhưng **đổi giá trị** sang màu tương ứng của bảng sáng mới và gắn `@Deprecated` kèm tên `WrTokens` nên dùng. Nhờ vậy cả app đổi sang tông màu mới ngay và vẫn biên dịch được.
- Giai đoạn B: từng worker chuyển các chỗ gọi trong file mình sở hữu sang `WrTokens`.
- Giai đoạn C: khi không còn chỗ gọi nào ngoài danh sách ngoại lệ, xoá `WrColors`.

### 5.5. Bảng quy đổi tên cũ sang vai trò

Đây là điểm xuất phát. Mỗi chỗ gọi phải được đọc trong ngữ cảnh rồi mới chọn; không thay hàng loạt bằng tìm và thay.

| Tên cũ | Số chỗ | Nếu chỗ đó là... | Thì dùng |
|---|---|---|---|
| `navy` | 608 | chữ tiêu đề | `textTitle` |
| | | chữ đậm, liên kết, biểu tượng nhấn | `accentNavy` |
| | | nền thẻ đậm, nền nút đậm | theo ảnh bản mẫu của màn đó (bản mẫu mới gần như không còn thẻ nền navy; thường chuyển thành thẻ thường) |
| `muted`, `text2` | 356 | chữ phụ | `textSecondary` |
| `text3`, `eyebrow` | 135 | chữ mờ, nhãn nhỏ | `textMuted` |
| `dark` | 60 | chữ thân bài | `textPrimary` |
| `coral` | 275 | nền nút chính, nút tròn | `ctaBg` (chữ trên nó: `ctaFg`) |
| | | chữ hoặc biểu tượng coral | `accentCoral` |
| | | hình trang trí, chấm, vạch tiến độ | `accentCoralMotif` |
| `pillCoralText` | 15 | chữ trên nền coral nhạt | `accentCoral` (nền: `accentCoralSoft`) |
| `teal` | 135 | hình, vạch, nền nhấn | `accentAqua` |
| `link`, `pillTealText` | 64 | chữ aqua | `accentAquaText` (nền nhạt: `accentAquaSoft`) |
| `white` | 182 | nền thẻ, nền tấm trượt | `bgCard` |
| | | chữ hoặc biểu tượng trên nền đậm cố định | `onDark`, hoặc `ctaFg` nếu nền là coral |
| `pageBg`, `creamBg` | 84 | nền màn hình | `bgApp` |
| `cream` | 43 | nền phụ, nền ô nhập | `bgSubtle` |
| | | chữ trên nền navy cũ | theo màu chữ của thành phần mới thay nó |
| `line` | 103 | viền thẻ, viền ô nhập, viền nút phụ | `borderControl` |
| `lineSoft` | 32 | đường phân cách trong thẻ | `divider` |
| `destructive`, `success`, `successBg`, `amber` | 40 | giữ vai trò | trường cùng tên trong `WrPalette` |

Lưu ý lớn nhất: **chữ trên nút coral là màu nâu đậm `ctaFg`, không phải trắng**, ở cả hai chế độ.

---

## 6. Cách chia swarm

Nguyên tắc của Swarm: hai worker không sửa cùng một file. Bảng dưới là phần sở hữu. Ngoài phần của mình, worker chỉ được đọc.

### Giai đoạn A (một worker, chạy trước, các worker khác chưa tạo)

| Worker | Sở hữu |
|---|---|
| `nen-mong` | `lib/core/theme/**`, `lib/core/widgets/**`, `lib/app.dart`, `lib/main.dart`, `assets/images/hero/**`, phần `assets:` và `fonts:` của `pubspec.yaml` |

### Giai đoạn B (song song, chỉ tạo sau khi A đạt điều kiện ở mục 7.4)

Mọi đường dẫn file dưới đây nằm trong `lib/features/wr/presentation/` trừ khi ghi khác.

| Worker | Ảnh đối chiếu | Sở hữu |
|---|---|---|
| `hom-nay` | 01 đến 06 | `lib/features/shell/shell_screen.dart`; `wr_home_screen.dart`; `wr_mood_library_screen.dart`; `wr_mood_reader_screen.dart`; cả thư mục `flow/`; `wr_story_flow_screen.dart`; `wr_story_screen.dart` |
| `hieu-minh` | 07 đến 15, 40 | `wr_discover_screen.dart`; `wr_patterns_screen.dart`; `wr_pattern_detail_screen.dart`; `wr_experience_interpret_screen.dart`; `wr_self_check_screen.dart`; `wr_sca_deep_dive_screen.dart`; `wr_org_survey_intro_screen.dart`; `wr_org_survey_flow_screen.dart`; `wr_org_survey_result_screen.dart` |
| `phat-trien` | 16 đến 27, 42, 43 | `wr_growth_screen.dart`; `wr_growth_themes_screen.dart`; `wr_growth_skills_screen.dart`; `wr_growth_journey_screen.dart`; `wr_practice_theme_screen.dart`; `wr_practice_note_sheet.dart`; `wr_practice_step_completion.dart`; `wr_step_options_screen.dart`; `wr_add_practice_theme_screen.dart`; `wr_stance_keep_screen.dart`; `wr_skill_moment.dart`; `wr_owned_skill_sheet.dart`; `widgets/wr_owned_skills_section.dart`; `widgets/wr_user_actions_section.dart`; `wr_learning_capture_screen.dart`; `wr_learning_library_screen.dart`; `wr_tra_chieu_screen.dart`; `wr_context_doc_screen.dart`; `wr_jd_builder_screen.dart`; `wr_work_info_screen.dart`; `wr_career_setup_screen.dart` |
| `hanh-trinh` | 28 đến 33 | `wr_journey_screen.dart` (chứa cả màn Ký ức nghề nghiệp); `wr_journey_narrative_screen.dart`; `wr_timeline_read_screen.dart`; `wr_episode_detail_screen.dart`; `wr_chapters_screen.dart`; `wr_chapter_read_screen.dart` |
| `tai-khoan` | 34 đến 39, 41, 44, 45 | `lib/features/auth/**`; `lib/features/onboarding/**`; `lib/features/profile/**`; `lib/features/splash/**`; `wr_ask_screen.dart`; `wr_ai_consent_screen.dart`; `wr_paywall_screen.dart`; `wr_payment_screen.dart` |
| `phan-cu` | không có ảnh | `lib/features/survey/**`; `workshops/**`; `coaching/**`; `roadmap/**`; `video_report/**`; `home/**`; `develop/**`; `understand/**`; `journey/**` (các thư mục này nằm trong `lib/features/`) |
| `kiem-tra` | tất cả | `test/**`. Không sửa `lib/`. |

File dùng chung không ai trong giai đoạn B được sửa: `lib/core/**`, `lib/core/router/app_router.dart`, các file provider `lib/features/wr/*.dart`, `pubspec.yaml`. Cần thay đổi ở đó thì đăng yêu cầu lên bảng tin gửi `nen-mong` (giữ `nen-mong` sống suốt giai đoạn B để phục vụ các yêu cầu này). `nen-mong` cũng là người duy nhất được sửa `app_router.dart` trong giai đoạn B.

Số worker: 1 ở giai đoạn A; 6 worker màn hình cộng `nen-mong` và `kiem-tra` ở giai đoạn B. Swarm tốn hạn mức theo số worker. Nếu hạn mức thấp, chạy giai đoạn B làm hai lượt: lượt 1 gồm `hom-nay`, `hieu-minh`, `phat-trien`, `hanh-trinh`; lượt 2 gồm `tai-khoan`, `phan-cu`.

**Thứ tự ưu tiên** nếu không kịp hết: bốn tab chính (`hom-nay`, `hieu-minh`, `phat-trien`, `hanh-trinh`) trước, `tai-khoan` sau, `phan-cu` cuối cùng.

---

## 7. Giai đoạn A: nền móng (worker `nen-mong`)

### 7.1. Màu và chế độ
Làm đúng mục 5.2 đến 5.4. Worker này không sở hữu `test/`, nên đăng lên bảng tin danh sách test cần có để `kiem-tra` viết: bảng sáng và tối đủ mọi trường; đổi chế độ thì `WrTokens` trả giá trị mới; lựa chọn chế độ được lưu và đọc lại.

### 7.2. Thành phần dùng chung
Sửa cái đang có trước, chỉ tạo mới khi chưa có. Số đo lấy ở `design-tokens.md` mục 5. Mọi màu lấy từ `WrTokens`.

Đang có, cần chỉnh:
| File trong `lib/core/widgets/` | Việc |
|---|---|
| `wr_card.dart` (`WrCardMinimal`, thẻ navy) | Thẻ chuẩn: nền `bgCard`, viền `borderControl`, bo 18, bóng theo bảng. Hiện file này bo 20 còn `wr_list_card.dart` bo 18; thống nhất về 18. |
| `wr_list_card.dart` (`WrListCard`, `kWrCardRadius`) | Dùng chung hằng bo góc với thẻ chuẩn. |
| `pill_button.dart`, `wr_small_button.dart` | Nút chính và nút phụ theo bảng: bo 14, cao tối thiểu 44, chữ đậm 600. |
| `wr_hero_header.dart` | Đầu trang tab cao 224 và đầu trang màn con cao 184 (cộng vùng an toàn), lớp phủ mờ dần lấy theo chế độ (`heroOverlay`, `heroOverlayC`). Giữ cách đặt tên file ảnh hiện có. |
| `wr_hero_scene.dart` | Có màu viết cứng (`_kNavy`, `_kCoral`); chuyển sang `WrTokens` hoặc bỏ nếu bản mẫu không còn dùng cảnh này. Hỏi điều phối viên trước khi bỏ. |
| `wr_back_circle.dart` (`WrNavCircle`) | Nút tròn góc trên 42 × 42 theo bảng. |
| `tab_back_link.dart`, `wr_detail_scaffold.dart` | Dùng nút quay lại dạng viên thuốc mới. |
| `wr_app_background.dart` | Nền `bgApp` kèm 4 vệt màu nước theo trạng thái cảm xúc và đường kẻ ngang nhạt; có bản tối. Giữ lựa chọn nền giấy trơn / nền màu nước đang có. |
| `wr_premium_lock.dart`, `wr_voice_field.dart`, `wr_ai_consent_sheet.dart`, `wr_profile_avatar.dart`, `wr_renewal_notice_card.dart`, `eyebrow.dart`, `progress_track.dart`, `section_divider.dart`, `action_link.dart`, `wr_link_row.dart`, `wr_title_text.dart`, `wr_paragraph.dart`, `wr_expandable_text.dart`, `wr_status_bar_strip.dart` | Chuyển màu sang `WrTokens`, chỉnh số đo theo bảng. |

Tạo mới (đặt trong `lib/core/widgets/`):
| Thành phần | Mô tả | Ảnh |
|---|---|---|
| Tấm trượt chuẩn | Hàm mở tấm trượt dùng chung: bo hai góc trên 26, thanh kéo, hàng đầu gồm nhãn nhỏ bên trái và nút chữ bên phải (chữ nút truyền vào), nội dung cuộn được, cao tối đa 90% màn, nền sau tối 45% kèm làm mờ, tránh bàn phím. Thay cho 11 chỗ đang gọi `showModalBottomSheet` mỗi nơi một kiểu. | 04, 13, 20, 36 |
| Ô lưới | Ô có biểu tượng trong ô vuông bo tròn, tiêu đề, mô tả, huy hiệu số góc trên phải (huy hiệu có hai kiểu: thường và nhấn coral). Có bản rộng cả hàng. | 07, 16, 28 |
| Nút quay lại viên thuốc | Mũi tên kèm tên màn cha. | 08, 17 |
| Nút Xem thêm / Thu gọn | Hiện khi danh sách quá 5 mục; chữ "Xem thêm N <danh từ> nữa" và "Thu gọn"; mỗi danh sách giữ trạng thái riêng. Luật ở `rules/display.json` → `list_rule`. | |
| Thẻ trạng thái trống | Nhãn nhỏ, đoạn chữ, hình trang trí góc, tối đa hai nút. | 42 |
| Chip | Viên thuốc chọn được. | 04 |
| Lựa chọn dạng hàng | Hàng bấm được có viền, dùng cho danh sách câu trả lời. | 06, 13 |
| Vạch tiến độ nhiều bước | 4 vạch ngang. | 01, 17 |
| Hình trang trí | Các cung tròn ở góc thẻ (xem `MOTIF` trong bản mẫu). | 01, 07 |

### 7.3. Ảnh đầu trang
Nguồn: `docs/spec-13-12-2026/reference/img/` (`homnay.webp`, `hieu.webp`, `phat.webp`, `hanh.webp`, `auth.webp`). App đang dùng `assets/images/hero/hero_<tab>.webp` và `bg_<tab>.webp`. So ảnh mới với ảnh đang có; nếu khác thì thay, giữ tên file cũ để không phải sửa chỗ gọi; `auth.webp` thêm mới cho màn đăng nhập. Ảnh mới phải được khai trong `pubspec.yaml` nếu thư mục chưa được khai.

### 7.4. Điều kiện để mở giai đoạn B
- `fvm flutter analyze` không lỗi.
- App chạy được ở cả sáng và tối; đổi chế độ trong lúc chạy thì cả app đổi theo.
- Bốn tab mở lên đã mang tông màu mới (nhờ `WrColors` đã đổi giá trị), dù bố cục chưa đổi.
- `nen-mong` đăng lên bảng tin danh sách thành phần dùng chung kèm tên lớp, tham số, ví dụ gọi. Các worker giai đoạn B dùng đúng danh sách này.
- Điều phối viên chạy lại `node .gitnexus/run.cjs analyze` để chỉ mục có các ký hiệu mới, rồi mới tạo worker giai đoạn B.

---

## 8. Giai đoạn B: từng màn

### 8.1. Việc phải làm với mỗi file sở hữu
1. Xác nhận file ứng với màn nào bằng `query` / `context`; đọc route trong `lib/core/router/app_router.dart`.
2. Mở ảnh sáng và ảnh tối của màn đó.
3. Chạy `impact` cho từng lớp, hàm sắp sửa.
4. Chuyển mọi `WrColors.*` và `Color(0x...)` sang `WrTokens` theo mục 5.5. Bỏ `const` ở nơi cần.
5. Dựng lại bố cục theo ảnh bằng thành phần dùng chung. Không tự vẽ lại thẻ, nút, tấm trượt riêng.
6. Giữ nguyên: dữ liệu hiển thị, provider đang đọc, điều hướng, khoá Premium, các `Key` mà test đang tìm, nhãn `Semantics`.
7. Chạy app, xem màn ở sáng và tối, cỡ chữ hệ thống 1,0 và 1,3. Không tràn, không cắt chữ.
8. `fvm flutter analyze`, chạy test của vùng, cập nhật file tiến độ.

### 8.2. Bảng màn hình

Tên ảnh là phần đầu của tên file trong `shots/light/` và `shots/dark/`.

| Ảnh | Màn trong bản mẫu | Lớp và route hiện có | Worker |
|---|---|---|---|
| 01, 02 | Hôm nay; sau khi chọn cảm xúc hiện thẻ nghe audio | `WrHomeScreen` `/home` | hom-nay |
| 03 | Thư viện theo cảm xúc | `WrMoodLibraryScreen` `/wr/mood-library`; `WrMoodReaderScreen` `/wr/mood-content/:id` | hom-nay |
| 04, 05 | Tấm trượt Lưu lại khoảnh khắc / Ghi nhanh | Chưa có. Xem mục 8.4 | hom-nay |
| 06 | Tấm trượt Chiêm nghiệm sâu, 4 bước | Luồng `/wr/flow/*` (`WrMomentScreen`, `WrStepScreen`, `WrDetailScreen`, `WrMeaningScreen`, `WrCommitScreen`, `WrDoneScreen`) với khung `flow/wr_flow_scaffold.dart` | hom-nay |
| thanh dưới | 4 tab có nhãn chữ, nút tròn coral ở giữa mở Người đồng hành | `ShellScreen`, `WrTabBar`, `WrTabItem`, `WrAskBubble`. Hiện tab chỉ có biểu tượng và nút tròn nổi ở góc phải; đổi thành 5 cột, nút tròn nằm giữa, tab có nhãn | hom-nay |
| 07, 15 | Hiểu mình | `WrDiscoverScreen` `/wr/discover` | hieu-minh |
| 08, 09 | Điểm lặp lại và chi tiết | `WrPatternsScreen` `/wr/patterns`; `WrPatternDetailScreen` `/wr/pattern/:code` | hieu-minh |
| 10, 11 | Điều nhận ra và chi tiết | Gần nhất: `WrExperienceInterpretScreen` `/wr/experience-interpret`. Xác nhận bằng GitNexus; xem mục 8.4 | hieu-minh |
| 12, 14 | Góc nhìn tổng thể | `WrScaDeepDiveScreen` `/wr/sca-deep-dive` | hieu-minh |
| 13 | Tấm trượt khảo sát điều kiện | `WrSelfCheckScreen` `/wr/self-check` | hieu-minh |
| 40 | Tấm trượt khảo sát tổ chức | `WrOrgSurveyIntroScreen`, `WrOrgSurveyFlowScreen`, `WrOrgSurveyResultScreen` | hieu-minh |
| 16 | Phát triển | `WrGrowthScreen` `/wr/growth` | phat-trien |
| 17 | Chủ đề thực hành | `WrGrowthThemesScreen` `/wr/growth/themes` | phat-trien |
| 18, 19, 42 | Lựa chọn; mở một chủ đề; khi chưa có chủ đề | `WrStepOptionsScreen` `/wr/practice-options/:themeId`. Xem mục 8.4 | phat-trien |
| 20 | Tấm trượt thực hành 4 bước | `WrPracticeThemeScreen` `/wr/growth/theme/:id` | phat-trien |
| 21, 22, 43 | Nhật ký thực hành; mở một thẻ; khi chưa có chủ đề | `WrGrowthJourneyScreen` `/wr/growth/journey`; `WrStanceKeepScreen` | phat-trien |
| 23, 24, 25 | Mở rộng; khoá học; workshop | `WrLearningLibraryScreen` `/wr/learning-library`; `WrTraChieuScreen` `/wr/tra-chieu` | phat-trien |
| 26 | Tấm trượt tải JD | `WrContextDocScreen` `/wr/context-docs`; `WrJdBuilderScreen` `/wr/jd-builder` | phat-trien |
| 27 | Tấm trượt tự thêm chủ đề | `WrAddPracticeThemeScreen` `/wr/growth/add-theme` | phat-trien |
| 28 | Hành trình | `WrJourneyScreen` `/wr/journey` | hanh-trinh |
| 29, 30 | Câu chuyện, Cột mốc (danh sách dạng dòng thời gian có ô tìm) | các phần trong `wr_journey_screen.dart` | hanh-trinh |
| 31 | Ký ức nghề nghiệp | `WrCareerMemoryScreen` `/wr/career-memory` (trong `wr_journey_screen.dart`) | hanh-trinh |
| 32 | Tấm trượt chi tiết một ghi nhận | `WrEpisodeDetailScreen` `/wr/episode/:id` | hanh-trinh |
| 33 | Tấm trượt Nhìn lại dòng thời gian | `WrTimelineReadScreen`, `WrJourneyNarrativeScreen` | hanh-trinh |
| 34, 35 | Người đồng hành: giới thiệu, trò chuyện | `WrAskScreen` `/wr/ask`; `WrAiConsentScreen` | tai-khoan |
| 36, 37, 38 | Hồ sơ; Thông tin của bạn; quyền đọc dữ liệu | `ProfileScreen` `/profile`; `MyInfoScreen`; `ProfileEditScreen` | tai-khoan |
| 39 | Tấm trượt Premium | paywall `/wr/paywall`; `wr_payment_screen.dart` | tai-khoan |
| 41 | Hướng dẫn sử dụng | `GuideScreen` `/profile/guide` | tai-khoan |
| 44, 45 | Đăng nhập; tạo tài khoản | `lib/features/auth/presentation/auth_screen.dart`; `OnboardingScreen`; `WrSaveAccountScreen` | tai-khoan |

Màn không có ảnh trong bản mẫu (khảo sát kiểu cũ, workshop, coaching, lộ trình, báo cáo video, các màn kỹ năng, chặng...): **không đổi bố cục**. Chỉ chuyển màu sang `WrTokens`, thay thẻ, nút bằng thành phần dùng chung, và bảo đảm đọc được ở chế độ tối. Đó là toàn bộ việc của `phan-cu`.

### 8.3. Chuyển sang tấm trượt

Bản mẫu mở các phần sau dạng tấm trượt từ dưới lên, nền phía sau làm mờ. Làm giống vậy:

Lưu lại khoảnh khắc / Ghi nhanh (04, 05) · Chiêm nghiệm sâu (06) · Khảo sát điều kiện (13) · Thực hành 4 bước (20) · Tải JD (26) · Tự thêm chủ đề (27) · Chi tiết ghi nhận (32) · Nhìn lại dòng thời gian (33) · Người đồng hành (34, 35) · Hồ sơ và các mục con (36, 37, 38) · Premium (39) · Khảo sát tổ chức (40) · Hướng dẫn (41).

Cách làm, để không vỡ điều hướng:
- **Giữ nguyên mọi route và đường dẫn** trong `app_router.dart`. Nhiều nơi trong app, thông báo đẩy và test đang mở các route này.
- Tách thân màn thành một widget nội dung dùng lại được. Route cũ dựng widget đó bên trong khung tấm trượt chuẩn, trình bày như một tấm trượt phủ lên màn trước (nền trong suốt, nền sau làm mờ, trượt từ dưới lên, kéo xuống hoặc bấm nút đóng thì quay lại). Việc đổi kiểu chuyển trang của route nằm trong `app_router.dart` (hàm `wrRoute`), do `nen-mong` làm theo yêu cầu của worker: worker đăng lên bảng tin danh sách route cần trình bày dạng tấm trượt.
- Với luồng nhiều bước (Chiêm nghiệm sâu, khảo sát): giữ các bước và route, chỉ đổi khung (`wr_flow_scaffold.dart`) để mỗi bước trông như tấm trượt có thanh tiến độ 4 vạch, nút "Lưu nháp" / "Lưu & đóng" ở góc phải.
- **Không đụng vào logic bên trong** các phần nhạy cảm: thanh toán và mua trong ứng dụng (`wr_paywall_screen.dart`, `wr_payment_screen.dart`, `iap_providers.dart`), đăng nhập, xin phép AI (`wr_ai_consent_*`). Chỉ đổi lớp vỏ trình bày. Mọi nút, điều kiện, thông báo lỗi, chữ pháp lý của các màn này giữ nguyên.
- Tấm trượt dài (Hồ sơ, Premium) phải cuộn được và không bị bàn phím che ô nhập.

### 8.4. Chỗ bản mẫu có mà app chưa có dữ liệu hoặc chưa có luồng

Đợt này không thêm logic. Xử lý như sau và ghi vào mục "Chỗ chưa nối dữ liệu" của file tiến độ:

| Chỗ | Làm gì |
|---|---|
| Ghi nhanh / Lưu lại khoảnh khắc (04, 05) | Dựng tấm trượt đúng ảnh: ô nhập, nút "Chạm để nói" (dùng `WrVoiceField` và `lib/core/logic/stt_service.dart` sẵn có), các chip gợi ý, nút chính. Nút chính **chưa lưu gì**: gọi một hàm duy nhất, đặt tên rõ ràng, hiện đang mở luồng nhìn lại sẵn có. Không tự viết đường lưu mới. Luồng thật sẽ được nối ở đợt sau (lỗi D1 của đặc tả). |
| Nghe audio ngay sau khi chọn cảm xúc (02) | Nối vào nội dung cảm xúc đang có (`mood_content_providers.dart`) và trình phát đang dùng trong `wr_mood_reader_screen.dart`. Không thêm trình phát mới. |
| Điều nhận ra (10, 11) | Dựng theo ảnh trên dữ liệu màn hiện có nếu khớp ý nghĩa. Nếu không có dữ liệu tương ứng: hiện trạng thái "còn ít dữ liệu", không bịa mục mẫu. |
| Màn Lựa chọn kiểu mới (18, 19, 42) | Danh sách chỉ gồm chủ đề người dùng đang có. Chưa có chủ đề thì hiện đúng thẻ trạng thái trống với chữ trong `rules/display.json` → `items` → `choices_empty`. Không hiện danh mục chủ đề viết sẵn. |
| Số "20 câu" trên thẻ khảo sát | Hiện theo số câu app đang có. |
| Giá "499.000đ / năm" | Lấy từ cấu hình giá hiện có của app, không viết cứng theo ảnh. |
| Tên người dùng, số đếm, ngày tháng trong ảnh | Là dữ liệu mẫu của bản mẫu. Dùng dữ liệu thật của app. |

Quy tắc chung khi chưa có dữ liệu (`rules/display.json` → `empty_states`): không đổ nội dung mẫu ra lấp chỗ, không hiện cùng một nội dung cho mọi người dùng; hiện trạng thái khởi đầu nói rõ dữ liệu sinh từ đâu.

### 8.5. Quy tắc danh sách
Mọi danh sách thẻ: sắp mới nhất trước, hiện tối đa 5, phần còn lại sau nút "Xem thêm". Từ 5 mục trở xuống không có nút. Thẻ ở Nhật ký thực hành thu gọn sẵn, mở nhiều thẻ cùng lúc được. Chủ đề đã đủ 4 bước xuống cuối danh sách kèm nhãn "Đã đủ 4 bước". Ô tìm chỉ hiện khi quá 5 chủ đề. Chi tiết: `rules/display.json`.

---

## 9. Giai đoạn C: kiểm tra (worker `kiem-tra`)

Tạo `kiem-tra` cùng lúc với giai đoạn B để sửa test dần, không dồn về cuối.

1. Test cho nền móng: bảng sáng và tối đủ trường; đổi chế độ; lưu lựa chọn.
2. 12 file test đang so màu trực tiếp phải cập nhật theo màu mới: `test/core/theme_test.dart`, `test/core/widgets_test.dart`, `test/core/widgets/wr_hero_header_test.dart`, `test/core/widgets/wr_profile_avatar_test.dart`, `test/features/shell_test.dart`, `test/features/profile_test.dart`, `test/features/wr_journey_v47_test.dart`, `test/features/wr_understand_parity_test.dart`, `test/features/wr_user_actions_test.dart`, `test/features/wr_habit_seniority_test.dart`, `test/features/wr_home_profile_nudge_test.dart`, `test/features/wr_meeting_2026_07_29_test.dart`.
3. Test ảnh trong `test/screenshots/` (5 file): chạy lại, xem ảnh mới, cập nhật ảnh chuẩn khi thay đổi đúng chủ ý. `app_store_test.dart` và `iap_review_test.dart` sinh ảnh nộp kho ứng dụng: chỉ cập nhật, không đổi nội dung cảnh.
4. Test canh gác mới: đếm số lần xuất hiện `WrColors.` và `Color(0x` trong `lib/` ngoài `lib/core/theme/`; kết quả phải bằng 0, trừ một danh sách ngoại lệ ghi rõ lý do trong test (`lib/core/pdf/`, màu logo thương hiệu bên thứ ba như Google).
5. Test giao diện cho thanh dưới mới, tấm trượt chuẩn, nút Xem thêm (đúng 5 mục thì không có nút, 6 mục thì có).
6. Chụp từng màn của app ở sáng và tối bằng test ảnh, lưu vào `docs/spec-13-12-2026/reference/app-shots/` với cùng số thứ tự như ảnh bản mẫu, để Duy đặt cạnh nhau so.
7. **Không được sửa test theo hướng làm yếu kiểm tra logic.** Test đỏ vì hành vi đổi (không phải vì màu, bố cục) là lỗi của worker màn hình: báo lên bảng tin, không sửa test.

---

## 10. Điều kiện hoàn thành

- [ ] `fvm flutter analyze`: No issues found.
- [ ] `fvm flutter test`: đạt hết, số test không ít hơn mốc 3083.
- [ ] Mọi màn trong bảng 8.2 khớp ảnh ở cả sáng và tối.
- [ ] Đổi Sáng / Tối / Theo máy trong Hồ sơ có hiệu lực ngay và được nhớ sau khi mở lại app.
- [ ] Không còn `WrColors.` và `Color(0x` ngoài danh sách ngoại lệ.
- [ ] Mọi route cũ vẫn mở được.
- [ ] Luồng đăng nhập, mua Premium, xin phép AI chạy như trước (test hiện có đạt).
- [ ] `node .gitnexus/run.cjs detect-changes --scope all -r workreflection_mobile_app`: thay đổi chỉ nằm trong `lib/core/theme`, `lib/core/widgets`, `lib/core/router`, `lib/app.dart`, `lib/features/**/presentation`, `lib/features/shell`, `assets/`, `test/`, `docs/`. Có file `lib/core/logic`, `lib/core/data`, `supabase/` bị đổi thì phải giải thích từng file.
- [ ] Không có commit mới nào do swarm tạo.

Báo cáo cuối của điều phối viên, viết vào cuối file tiến độ:
1. Màn đã xong, màn chưa xong.
2. Chỗ còn lệch so với ảnh, kèm lý do.
3. Chỗ chưa nối dữ liệu (mục 8.4).
4. Mọi lần gặp HIGH / CRITICAL ngoài danh sách 4.2 và cách xử lý.
5. Câu hỏi cần Duy hoặc khách trả lời.
6. Kết quả ba lệnh: analyze, test, detect-changes.

---

## 11. Mẫu brief cho worker

```text
Bạn là worker <tên> của swarm "giao diện v568".

ĐỌC TRƯỚC: docs/plans/2026-12-15-antigravity-viec-1-2-giao-dien.md
(mục 2, 3, 4, 5 và mục <7 | 8 | 9> của bạn), rồi docs/spec-13-12-2026/AGENTS.md.

BẠN SỞ HỮU: <danh sách file>. Ngoài các file này bạn chỉ được đọc.
ẢNH ĐỐI CHIẾU: docs/spec-13-12-2026/reference/shots/{light,dark}/<số>_*.webp
VIỆC: <chép phần việc từ mục 7, 8 hoặc 9>

LUẬT (chép từ mục 4):
- GitNexus bắt buộc: impact trước mỗi lần sửa ký hiệu; HIGH/CRITICAL thì dừng và hỏi;
  detect-changes trước khi báo xong. Lệnh ở mục 4.1.
- Chạm 51% cửa sổ ngữ cảnh: dừng, ghi file tiến độ, compact, đọc lại rồi làm tiếp.
  Không đủ chỗ thì báo để mở phiên mới.
- Ghi tiến độ vào mục của bạn trong docs/plans/antigravity-tien-do-viec-1-2.md.
- Không commit, không push, không đụng supabase/, không đổi logic, không sửa test/
  (trừ worker kiem-tra), không sửa lib/core/** (trừ worker nen-mong).
- Sau mỗi màn: fvm flutter analyze sạch.

XONG KHI: <điều kiện>. Đăng [done] kèm: danh sách file đã sửa, kết quả analyze,
kết quả test của vùng, tóm tắt detect-changes, chỗ còn lệch ảnh.
```

## 12. Trình tự cho điều phối viên

1. Đọc file này và `docs/spec-13-12-2026/AGENTS.md`. Xem lướt vài ảnh sáng và tối.
2. Kiểm tra mốc: `git status` (đúng nhánh `feat/spec-13-12`), `fvm flutter analyze`.
3. Tạo file tiến độ theo mẫu 4.4.
4. Đặt tên swarm, tạo `nen-mong`. Chờ đạt mục 7.4.
5. Chạy lại chỉ mục GitNexus. Tạo các worker giai đoạn B và `kiem-tra`; giữ `nen-mong`.
6. Theo dõi bảng tin. Câu hỏi HIGH / CRITICAL ngoài danh sách 4.2 thì hỏi Duy, không tự quyết.
7. Khi các worker xong: chạy cả bộ test, `detect-changes`, viết báo cáo cuối.
8. Chính bạn cũng theo luật 51%: tới ngưỡng thì ghi tình trạng swarm vào file tiến độ, compact, đọc lại bảng tin và file tiến độ rồi tiếp tục.
