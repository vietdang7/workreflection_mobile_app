# Tiến độ Super Swarm: Giao diện mới bản mẫu v568 (Việc 1 & 2)

Mục tiêu: Cập nhật giao diện WorkReflection mobile theo bản mẫu v568 (cả sáng và tối), giữ nguyên logic, dữ liệu, điều hướng và mốc kiểm thử.

---

## dieu-phoi-vien
Cập nhật: 2026-12-15 11:12 (+07)
Đã xong: Toàn bộ Giai đoạn A (`task-a-nen-mong`), Giai đoạn B (`task-b1`..`task-b6-v2`), hỗ trợ nền móng (`task-b0-nen-mong-support`), sửa lỗi font nút (`task-c0-fix-button-font`), sửa hồi quy (`task-c1-fix-test-regressions`) và Giai đoạn C (`task-c-kiem-tra-v2`) đều đã `verified` và đóng (`can_finish_swarm: true`).
Đang dở: Không.
Bước kế tiếp: Đã hoàn tất phiên Super Swarm.
Kiểm tra gần nhất: `fvm flutter analyze --no-pub` → `No issues found! (ran in 7.0s)`; `fvm flutter test --no-pub` → `3087 passed, 119 skipped, 0 failed`; `git log -1 --oneline` → `f10e636` (0 commit mới).
Chờ quyết định: Không.
Chỗ chưa nối dữ liệu: Tổng hợp ở mục 3 của Báo cáo cuối bên dưới.

## nen-mong
Cập nhật: 2026-12-15 10:11 (+07)
Đã xong:
- Giai đoạn A (`task-a-nen-mong`, `verified` ở `#7`): tạo `WrPalette`, `WrTokens`, `WrThemeModeNotifier`; cập nhật `lib/app.dart`, `lib/main.dart`, `wr_theme.dart`; chỉnh 22 widget cũ + tạo mới 9 widget dùng chung; cập nhật 4 cặp ảnh hero/bg và thêm `auth.webp`.
- Giai đoạn B/C (`task-b0-nen-mong-support`):
  - `lib/core/router/app_router.dart`: bổ sung `wrRoute(..., sheet: true)` (`CustomTransitionPage` `opaque: false`, nền mờ 45% + blur 3, trượt lên 280ms) cho 29 route tấm trượt theo yêu cầu của `hieu-minh`, `hanh-trinh`, `hom-nay`, `phat-trien`, `tai-khoan`; thêm `/wr/practice-options` và `/wr/growth/expand`; gắn `?type=` cho `/wr/career-memory`.
  - Sửa tràn bố cục `WrDateBadge` (`wr_expandable_text.dart`), `WrChip` (`wr_chip.dart`), `WrStepScreen` (`flow/wr_step_screen.dart:275`), bổ sung `Material` + `avoidKeyboard` cho `WrSheetFrame` (`wr_sheet.dart`).
  - Xoá `lib/core/theme/wr_colors.dart` (0 chỗ gọi còn lại trong `lib/` và `test/`).
  - Chuyển toàn bộ bảng màu mood/vệt màu nước (`kWrMoodBandPalettes`, `kWrWatercolorMoodBlobs`) và `sheetBarrier`/`dialogBarrier` vào `lib/core/theme/wr_palette.dart` / `wr_tokens.dart`; dọn sạch hằng `Color(0x` / `Color.from` tại `wr_hero_header.dart`, `wr_app_background.dart`, `wr_sheet.dart`, `wr_ai_consent_sheet.dart`, `app_router.dart`, `wr_skill_moment.dart`.
Đang dở: Không.
Bước kế tiếp: Chờ `verifier-2` nghiệm thu `task-b0-nen-mong-support`.
Kiểm tra gần nhất: `grep -rnE "WrColors|Color\(0x|Color\.from" lib/ | grep -v "^lib/core/theme/" | grep -v "^lib/core/pdf/"` → rỗng (0); `fvm flutter analyze` → `No issues found!`; `wr_tokens_test`, `wr_v568_widgets_test`, `router_test`, `theme_test`, `widgets_test`, `wr_hero_header_test`, `wr_profile_avatar_test` → `87/87` đạt.
Chờ quyết định: Không.
Chỗ chưa nối dữ liệu: Không.

## hom-nay
Cập nhật: 2026-12-15 09:37 (task-b1-hom-nay-v2 — hoàn thành chỉnh sửa, đã cập nhật test vùng, chuẩn bị nộp `submit-evidence`)
Đã xong:
- `lib/features/shell/shell_screen.dart`: thanh dưới 5 cột (`1fr 1fr auto 1fr 1fr`), nút tròn coral `50×50` ở giữa (`WrAskBubble`, `WrTokens.ctaBg`/`ctaFg`) mở Người đồng hành, 4 tab có nhãn chữ (`Hôm nay`, `Hiểu mình`, `Phát triển`, `Hành trình`).
- `lib/features/wr/presentation/wr_home_screen.dart`: dựng lại `/home` theo ảnh 01–02 (`WrHeroHeader.home`, lưới cảm xúc 3×2, thẻ nghe audio `WrMoodAudioPlayer(compact: true)` nối `mood_content_providers.dart`, khối "Ghi lại" với 3 lối vào Lưu lại khoảnh khắc / Ghi nhanh / Chiêm nghiệm sâu, khối Hôm nay và sheet xem thêm).
- `lib/features/wr/presentation/wr_mood_library_screen.dart` & `wr_mood_reader_screen.dart`: chuyển sang `WrTokens`, `WrPillBack`, `WrPillButton.coral`, tách `WrMoodAudioPlayer` dùng chung trên Home và màn đọc (giữ trình phát `just_audio` + `ttsServiceProvider` sẵn có).
- `lib/features/wr/presentation/flow/wr_quick_capture_sheet.dart`: tấm trượt Lưu lại khoảnh khắc / Ghi nhanh (ảnh 04–05) dùng `showWrSheet`, `WrVoiceField`, `sttServiceProvider`, `WrChip`.
- `lib/features/wr/presentation/flow/` (`wr_flow_scaffold.dart`, `wr_moment_screen.dart`, `wr_energy_screen.dart`, `wr_step_screen.dart`, `wr_detail_screen.dart`, `wr_meaning_screen.dart`, `wr_commit_screen.dart`, `wr_done_screen.dart`): đổi khung sang `WrSheetFrame(avoidKeyboard: true)` khớp ảnh 06, tiêu đề `Chiêm nghiệm sâu · X/4`, nút `Lưu nháp`, `WrStepBars`, `WrTokens`, giữ nguyên route & `Key`.
- `lib/features/wr/presentation/wr_story_flow_screen.dart` & `wr_story_screen.dart`: chuyển màu `WrTokens` và nút `WrPillButton.coral`.
Đang dở: Không.
Bước kế tiếp: Chạy `submit-evidence --id task-b1-hom-nay-v2` và bàn giao `@verifier`.
Kiểm tra gần nhất:
- `fvm flutter analyze` trên 7 mục sở hữu của `hom-nay`: `No issues found!`; toàn repo theo `#35` sạch (`No issues found!`), sẽ xác nhận lại qua cổng `submit-evidence`.
- 6 file test (`wr_mood_library_test.dart`, `wr_story_flow_screen_test.dart`, `shell_test.dart`, `wr_home_surface_test.dart`, `wr_home_profile_nudge_test.dart`, `home_test.dart`): **90 passed, 11 failed** (11 lỗi đều do đổi hình thức/nhãn v568, đã báo `@kiem-tra` ở `#32`; `home_test.dart` đạt 18/18, `wr_story_flow_screen_test.dart` đạt 10/10).
- 3 file test luồng (`wr_reflection_flow_test.dart`, `wr_flow_walkthrough_test.dart`, `wr_meeting_2026_07_29_test.dart`): **98 passed, 1 skipped, 24 failed** (các lỗi phía `hom-nay` do đổi câu hỏi Home, bỏ bước nhảy thẳng sang `WrStepScreen` khi chọn cảm xúc để hiện thẻ audio ảnh 02, và bỏ thẻ "Tiếp tục hôm nay" kiểu v47; 4 lỗi cuối thuộc vùng `phat-trien`).
- GitNexus `detect-changes --scope all`: `90 files, 555 symbols | Affected processes: 33 | Risk level: critical` (toàn workspace đang mở của nhiều worker).
Chờ quyết định: Không (đã được `@coordinator` duyệt các lớp HIGH ở `#25`).
Chỗ chưa nối dữ liệu:
- `openReflectionFromQuickCapture` (`lib/features/wr/presentation/flow/wr_quick_capture_sheet.dart`): nút chính `"Mang về Hôm nay"` của tấm trượt Lưu lại khoảnh khắc / Ghi nhanh chưa lưu bản ghi vào CSDL/repository; chỉ đóng sheet và điều hướng sang luồng nhìn lại sẵn có (`/wr/flow/step` nếu đã check-in trong ngày, hoặc `/wr/flow/energy` nếu chưa).
- Thẻ nghe audio trên Home (`WrMoodAudioPlayer(compact: true)`): link phải cuối thẻ `"Đọc góc nhìn ›"` và chạm thẻ cùng điều hướng tới `/wr/mood-content/:id` theo ảnh 02 (không giữ nút riêng mở `/wr/mood-library` ngay trong thẻ audio).

## hieu-minh
Cập nhật: 2026-12-15 09:24
Đã xong: Hoàn thành 9/9 màn hình thuộc vùng `hieu-minh` theo thiết kế v568 (ảnh 07–15, 40) và `WrTokens` (`WrColors`/`Color(0x...)` = 0):
- `wr_discover_screen.dart`: `WrHeroHeader`, thẻ khảo sát điều kiện (`WrMotif`, số câu động theo `kSelfCheckQuestions.length = 15`), `WrTileGrid`/`WrTile` (`1 · Điểm lặp lại`, `2 · Điều nhận ra`, `3 · Góc nhìn tổng thể` bản rộng), `WrPatternRow` và `WrCareerSnapshotCard`.
- `wr_patterns_screen.dart` & `wr_pattern_detail_screen.dart`: `WrHeroHeader.compact`, `WrPillBack`, `WrCappedList` (`kWrListMax = 5` + `WrListMoreButton`), giữ logic Free/Premium và ngưỡng `kInsightThreshold`.
- `wr_experience_interpret_screen.dart`: chuyển hoàn toàn sang `WrTokens`/`WrCard`/`WrCardNavy` và thêm `WrEmptyCard` khi thiếu dữ liệu.
- `wr_sca_deep_dive_screen.dart`: `WrHeroHeader.compact`, `WrPillBack`, `WrCard`, `WrEmptyCard`, `WrTokens` cho cả hai trạng thái chưa/đã khảo sát.
- `wr_self_check_screen.dart` & `wr_org_survey_{intro,flow,result}_screen.dart`: chuyển sang dạng tấm trượt `WrSheetFrame(avoidKeyboard: true)` kết hợp `WrTitleText`, `WrOptionRow`, `WrCard`, thanh tiến độ coral và `WrTokens`.
Đang dở: Không có.
Bước kế tiếp: Chờ `@verifier` nghiệm thu `task-b2-hieu-minh-v2` và `@kiem-tra` cập nhật các test cũ của v47.
Kiểm tra gần nhất:
- `fvm flutter analyze` (toàn repo): `No issues found! (ran in 20.1s)`.
- Test đạt 100% (73/73): `wr_self_check_questions_ui_test.dart`, `wr_self_check_premium_test.dart`, `wr_org_survey_test.dart`, `wr_sca_deep_dive_screen_test.dart`, `wr_i18n_journey_and_checkin_test.dart`.
- Test đỏ do đổi bố cục/nhãn/màu v47 -> v568 (đã báo `@kiem-tra`): `wr_discover_two_tier_test.dart` (bố cục tab `WrDiscoverScreen` cũ chuyển sang 3 `WrTile` + khảo sát, `WrPatternsScreen` mở `/wr/pattern/:code` thay cho xổ tại chỗ, và câu nhãn `3 lần trong 30 ngày qua` trên `WrPatternDetailScreen`); `wr_screens_test.dart` (nhãn `HIỂU MÌNH` của `WrDiscoverScreen`); `wr_understand_parity_test.dart` (2 case: dòng `549` kiểm tra màu cũ `0xFF94681A` thay vì `WrTokens.amber`, dòng `924` kiểm tra tiêu đề phụ cũ của `WrPatternsScreen`).
- `node .gitnexus/run.cjs detect-changes --scope all -r workreflection_mobile_app`: 94 files, 574 symbols (bao gồm thay đổi của toàn swarm trên working tree).
Chờ quyết định: Không có (đã được `@coordinator` duyệt 3 symbol HIGH risk ở `#23` và `@nen-mong` hoàn tất route sheet ở `#22`).
Chỗ chưa nối dữ liệu:
- `WrExperienceInterpretScreen` (ảnh 10, 11): bộ 22 mẫu câu giả thuyết chờ xác nhận chưa có trong `docs/spec-13-12-2026` nên giữ luồng Đọc trải nghiệm hiện có và hiển thị `WrEmptyCard` ở tab 0 khi chưa có đủ dữ liệu.
- `WrDiscoverScreen` ô `2 · Điều nhận ra`: huy hiệu coral tạm giữ `0` do chưa có nguồn dữ liệu giả thuyết chờ xác nhận.
- Thẻ khảo sát điều kiện hiện `15 câu` theo `kSelfCheckQuestions.length` thực tế trong app (thay vì viết cứng `20 câu` như ảnh mẫu).

## phat-trien
Cập nhật: 2026-12-15 09:42 (+07)
Đã xong: Hoàn thành toàn bộ 21 file vùng `phat-trien` theo thiết kế v568 (ảnh 16–27, 42, 43), `rules/display.json` và `WrTokens` (`WrColors.` và `Color(0x` = 0):
- `wr_growth_screen.dart` (ảnh 16): `WrHeroHeader`, thẻ bước đang thực hành (hoặc thẻ trống có `WrMotifKind.arcs` nối `/wr/patterns`), thẻ Premium `"Từ khoảng trống"` (giữ nguyên điều kiện Premium, nối `wrGrowthOpportunityProvider`/`wrSkillJdMatchProvider` khi đã mở khoá), lưới 2×2 `WrTileGrid` (`Chủ đề thực hành`, `Lựa chọn`, `Nhật ký thực hành`, `Mở rộng`); chuyển `WrPracticeThemeCard` và `WrKeepRow` sang `WrTokens` và `WrStepBars`.
- `wr_growth_themes_screen.dart` (ảnh 17): màn `Chủ đề thực hành` dùng `WrDetailScaffold`, danh sách chủ đề đang thực hành (`WrCappedList`, `WrStepBars`), thẻ đề xuất theo quota, `+ Tự thêm chủ đề`, và lối vào `Tải JD lên`, `Vừa học được`.
- `wr_step_options_screen.dart` (ảnh 18, 19, 42): chế độ không `themeId` (`/wr/practice-options`) dựng màn `Lựa chọn` accordion theo `rules/display.json` (`WrEmptyCard` với `choices_empty`, tìm kiếm khi `> 5` chủ đề, chủ đề đủ 4 bước xuống cuối kèm `"Đã đủ 4 bước"`, `WrCappedList`, `tradeoff`, thanh xác nhận chọn); chế độ có `themeId` giữ nguyên bộ chọn bước 3 cho `WrPracticeThemeScreen`.
- `wr_practice_theme_screen.dart` (ảnh 20): trình bày dạng tấm trượt `WrSheetFrame(avoidKeyboard: true)` trên route `sheet: true`, `WrStepBars` 4 bước, giữ nguyên luồng 4 bước, ghi chú, `WrPracticeStepCompletion` (`wr_practice_step_completion.dart`), `showPracticeNoteSheet` (`wr_practice_note_sheet.dart` chuyển sang `showWrSheet`).
- `wr_growth_journey_screen.dart` (ảnh 21, 22, 43) & `wr_stance_keep_screen.dart`: màn `Nhật ký thực hành` theo `rules/display.json` (tâm thế đang hình thành, `WrEmptyCard` khi chưa có chủ đề, ô tìm khi `> 5` chủ đề, sắp mới nhất trước, đủ 4 bước xuống cuối kèm `"Đã đủ 4 bước"`, thẻ thu gọn sẵn và mở nhiều thẻ cùng lúc được, `WrCappedList`, `"Ghi nhận một lần thử"`).
- `wr_learning_library_screen.dart` & `wr_tra_chieu_screen.dart` (ảnh 23, 24, 25): thêm `WrExpandScreen` (`/wr/growth/expand`), cập nhật `WrLearningLibraryScreen`, `WrLearningVideoScreen`, `WrTraChieuScreen`, `WrTraChieuCalendarScreen` dùng `WrTokens`, `WrCardDark`, `showWrSheet`, `WrPillBack`.
- `wr_context_doc_screen.dart`, `wr_jd_builder_screen.dart` (ảnh 26) & `wr_add_practice_theme_screen.dart` (ảnh 27): trình bày dạng tấm trượt `WrSheetFrame(avoidKeyboard: true)` trên route `sheet: true`, giữ nguyên `WrVoiceField`, `Key` test, quota/Premium và xử lý tải/xoá/phân tích tài liệu.
- Các file phụ (`wr_growth_skills_screen.dart`, `wr_skill_moment.dart`, `wr_owned_skill_sheet.dart`, `widgets/wr_owned_skills_section.dart`, `widgets/wr_user_actions_section.dart`, `wr_learning_capture_screen.dart`, `wr_work_info_screen.dart`, `wr_career_setup_screen.dart`): chuyển 100% sang `WrTokens` và thành phần dùng chung (`showWrSheet`, `WrCard`, `WrChip`, `WrOptionRow`, `WrPillButton`, `WrStepBars`).
Đang dở: Không có.
Bước kế tiếp: Chờ `@verifier-2` nghiệm thu `task-b3-phat-trien-v2` và `@kiem-tra` cập nhật các test v47 cũ.
Kiểm tra gần nhất:
- `grep -nE "WrColors|Color\(0x"` trên cả 21 file sở hữu: 0 kết quả.
- `fvm flutter analyze lib/features/wr/presentation/`: `No issues found!`.
- Test đạt 100% (**89/89**): `develop_test.dart`, `wr_career_setup_test.dart`, `wr_growth_opportunity_ui_test.dart`, `wr_jd_builder_screen_test.dart`, `wr_owned_skills_test.dart`, `wr_detail_screens_test.dart` (67/67); `wr_premium_surfaces_test.dart`, `wr_job_context_test.dart` (22/22).
- Test đỏ do đổi bố cục/nhãn/màu v47 -> v568 đã báo `@kiem-tra`: `wr_growth_keep_test.dart`, `wr_growth_link_test.dart`, `wr_growth_v47_test.dart`, `wr_habit_seniority_test.dart`, `wr_practice_theme_test.dart`, `wr_learning_library_test.dart` (phần card ở tab Phát triển), `wr_user_actions_test.dart` (màu/thẻ v47), `wr_screens_test.dart` (mục `WrGrowthScreen`), `wr_meeting_2026_07_29_test.dart` (mục `wr_growth_tra_chieu_card`), `wr_checkin_to_growth_chain_test.dart`.
- `npx gitnexus detect-changes --scope all -r workreflection_mobile_app`: `Changes: 104 files, 578 symbols | Affected processes: 37 | Risk level: critical` (do dùng chung working tree với toàn swarm; phần của `phat-trien` chỉ nằm trong 21 file sở hữu + mục `## phat-trien`).
Chờ quyết định: Không có (đã được `@coordinator` duyệt 4 symbol HIGH risk ở `#25` và `@nen-mong` thêm route tấm trượt & route mới ở `#22`, `#29`).
Chỗ chưa nối dữ liệu:
- Thẻ `"Từ khoảng trống"` trên `WrGrowthScreen` khi đã mở Premium (ảnh 16): app hiện nối `wrGrowthOpportunityProvider` và `wrSkillJdMatchProvider` (`gapThemes`), chưa có bộ 4 ô ma trận (`CELL` / `OPT2`) theo chiều của mockup JS nên hiện câu gợi ý từ `GrowthOpportunity` và danh sách `gapThemes` (hoặc lời nhắc bổ sung dữ liệu nếu chưa đủ).
- Nút `"Bàn với Người đồng hành về chủ đề này"` trong `WrPracticeThemeScreen` (ảnh 20): chưa gắn handler điều hướng riêng sang màn Người đồng hành có ngữ cảnh chủ đề.
- `WrExpandScreen` (ảnh 23): huy hiệu số `2` trên ô `Mở rộng` ở `WrGrowthScreen` hiện tương ứng 2 mục cố định (`Khoá học`, `Workshop`), chưa đếm động theo số mục mới chưa xem.

## hanh-trinh
Cập nhật: 2026-12-15 09:20 (+07)
Đã xong:
- `wr_journey_screen.dart` (ảnh 28, 29, 30, 31):
  - `WrJourneyScreen` (`/wr/journey`, ảnh 28): `WrHeroHeader` (`hanh`), lưới 2×2 `WrTileGrid` (`Câu chuyện`, `Cột mốc`, `Chủ đề đã gọi tên`, `Điều đã giữ lại`) + ô rộng cả hàng (`Ký ức nghề nghiệp`), thẻ `Diễn biến` (`Nhìn lại dòng thời gian`, `WrMotifKind.arcs`) và thẻ `Tiếp nối` (`WrMotifKind.ring`).
  - `WrCareerMemoryScreen` (`/wr/career-memory` & `?type=story|milestone|theme|insight`, ảnh 29–31): `WrHeroHeader.compact` + `WrPillBack` + `WrProfileAvatar`, ô tìm kiếm `Tìm theo từ khoá`, bộ lọc `WrChip`, dòng thời gian chấm màu + đường kẻ dọc giới hạn 5 thẻ + `WrListMoreButton`, giữ nguyên luật khoá Premium tuần cũ & Insight (gom tuần cũ thành 1 thẻ `_OlderWeeksLockCard` khớp ảnh 31).
  - Toàn bộ `WrColors.*` và `Color(0x...)` (kể cả `eventColor`, `buildJourneyEntries`) đã chuyển sang `WrTokens`.
- `wr_episode_detail_screen.dart` (ảnh 32): trình bày dạng tấm trượt `WrSheetFrame(avoidKeyboard: true)` trên route `sheet: true`, giữ nút chính `Hiểu lại chuyện này` (`wr_episode_reopen`) + thêm nút phụ `Hỏi Người đồng hành`, giữ `Key` test.
- `wr_timeline_read_screen.dart` (ảnh 33) & `wr_journey_narrative_screen.dart`: trình bày dạng tấm trượt `WrSheetFrame(avoidKeyboard: true)` kèm `_TimelineGeoBand` (ảnh 33), giữ nguyên `Key` test & cổng Premium/AI consent.
- `wr_chapters_screen.dart` & `wr_chapter_read_screen.dart`: chuyển hoàn toàn sang `WrTokens`, `WrCard`, `WrEmptyCard`, `WrMotif`, `WrPillButton`, `WrDetailScaffold` (`backLabel: 'Hành trình'`).
Đang dở: Không.
Bước kế tiếp: Chờ `@verifier-2` nghiệm thu `task-b4-hanh-trinh-v2` và `@kiem-tra` cập nhật các test hình thức/bố cục cũ.
Kiểm tra gần nhất:
- `fvm flutter analyze` trên 6 file sở hữu → `No issues found!`; `WrColors.`/`Color(0x` = 0.
- Test đạt: `wr_frozen_insight_text_test.dart`, `WrEpisodeDetailScreen` (4/4), `WrJourneyNarrativeScreen` (`Pattern Nâng cao` 7/7), `WrChapterReadScreen` (`Chặng` 3/3).
- Test đỏ do đổi bố cục/quy tắc mới (đã báo `@kiem-tra`): `wr_journey_v47_test.dart` (bố cục v47 cũ), `wr_career_memory_preview_test.dart` (nhóm tab cũ, không cắt 5 mục, thẻ khoá tuần cũ dạng mới), `wr_journey_discover_link_test.dart:775` (`'HÀNH TRÌNH'` → `'DIỄN BIẾN'`).
Chờ quyết định: Không.
Chỗ chưa nối dữ liệu:
- Thẻ `Tiếp nối` (`Điều bạn muốn nhìn lại →`, ảnh 28): mở tấm trượt `showWrSheet` chọn từ tối đa 5 ghi nhận hiện có (`WrOptionRow`), bấm chọn hiện điều hướng về `/home` (chưa có state lưu mục ghim "Mang về Hôm nay" trên tab Hôm nay).
- Tấm trượt `WrEpisodeDetailScreen` (ảnh 32): giữ nút chính `Hiểu lại chuyện này` (`wr_episode_reopen`) và nút phụ `Hỏi Người đồng hành` (`/wr/ask`); chưa nối nút xoá episode (`•••`) và ghim `Mang về Hôm nay` do app chưa có API/logic tương ứng.

## tai-khoan
Cập nhật: Xong (`task-b5-tai-khoan-v2`)
Đã xong:
- Chuyển màu toàn bộ 18 tệp `presentation/` thuộc `auth`, `onboarding`, `profile`, `splash`, `wr_ask_screen.dart`, `wr_ai_consent_screen.dart`, `wr_paywall_screen.dart`, `wr_payment_screen.dart` sang `WrTokens.*` (0 `WrColors.` / `Color(0x` / `Color.from`). Giữ nguyên toàn bộ logic nhạy cảm (auth, IAP, thanh toán, AI consent, giá động, chữ pháp lý, script/video onboarding).
- Đổi vỏ tấm trượt (`WrSheetFrame(avoidKeyboard: true)` + nền nhấn chạm để đóng, thay `showModalBottomSheet` bằng `showWrSheet`) cho: `WrAskScreen`, `WrAiConsentScreen`, `ProfileScreen`, `MyInfoScreen`, `ProfileEditScreen` (khi `!setupMode`; giữ toàn màn cho `setupMode == true`), `GuideScreen`, `VouchersScreen`, `InvitationsScreen`, `WrPaywallScreen`, `WrPaymentScreen`, `wr_save_journey_sheet.dart`.
- `ProfileScreen`: bổ sung bộ chọn chế độ Sáng / Tối / Theo máy dùng `appThemeModeProvider` (`profile_theme_light`, `profile_theme_dark`, `profile_theme_system`) cùng thẻ chọn nền giấy.
- `AuthScreen` & `WrSaveAccountScreen`: dùng ảnh nền `WrHeroArt.authAsset` và thẻ kính mờ `WrTokens.authGlass` / `authGlassSoft` + `WrPillButton`.
Đang dở: Không
Bước kế tiếp: Chờ `@verifier` nghiệm thu; phối hợp `@kiem-tra` cập nhật 3 bài test kỳ vọng nút back AppBar cũ (`profile_edit_test.dart:241`, `wr_payment_return_test.dart:150,163`).
Kiểm tra gần nhất:
- `fvm flutter analyze --no-pub` toàn repo: `No issues found!`.
- Test vùng 24 tệp (`wr_screens_test`, `wr_payment_screen_test`, `wr_iap_test`, `wr_store_policy_test`, `wr_iap_renewal_test`, `wr_ai_consent_test`, `wr_chat_starters_wiring_test`, `wr_my_info_screen_test`, `profile_test`, `guide_test`, `vouchers_test`, `invitations_test`, `wr_home_profile_nudge_test`, `wr_career_profile_test`, `wr_profile_avatar_test`, `auth_test`, `wr_guest_save_test`, `onboarding_test`, `onboarding_cta_regression_test`, `onboarding_once_only_test`, `wr_meeting_2026_07_29_test`, `wr_user_actions_test`, `wr_flow_walkthrough_test`, `wr_payment_test`): 479 passed, 1 skipped (pre-existing), 0 failed.
- 2 tệp kỳ vọng nút back AppBar cũ: `profile_edit_test.dart` (1 đỏ tại dòng 241 tìm `BackButton`), `wr_payment_return_test.dart` (2 đỏ tại dòng 150 & 163 gọi `tester.pageBack()`).
- `gitnexus detect-changes --scope all`: 158 files, 899 symbols, 42 processes, risk `critical` (trên working tree dùng chung nhiều worker; thay đổi của `tai-khoan` chỉ gồm 18 tệp giao diện sở hữu + mục `## tai-khoan`).
Chờ quyết định: Không
Chỗ chưa nối dữ liệu:
- `AuthScreen` (ảnh 44, 45): không thêm nút Google/Apple vì OAuth đã được gỡ khỏi UI; nút chuyển ngôn ngữ tròn & chuông thông báo trên nền hero chưa gắn trên `AuthScreen` (giữ phạm vi hiện có của `auth_test.dart`).

## phan-cu
Cập nhật: 2026-12-15 09:52 (+07)
Đã xong: Chuyển 100% `WrColors.*`, `Color(0x...)` và màu Material cố định sang `WrTokens.*` (riêng khung video nền tối giữ `WrPalette.dark.*` dễ đọc ở cả 2 chế độ) và dùng thẻ/nút/tấm trượt dùng chung (`WrCard`, `WrPillButton`, `showWrSheet`, `WrOptionRow`) trên toàn bộ 27 file giao diện trong 9 thư mục được giao, không đổi bố cục:
- `home/presentation/home_screen.dart`
- `develop/presentation/develop_screen.dart`
- `understand/presentation/{understand_screen,insights_screen}.dart`
- `journey/presentation/journey_screen.dart`
- `workshops/presentation/{workshops_screen,my_workshops_screen,workshop_detail_screen,checkin_screen,workshop_survey_screen,workshop_survey_results_screen}.dart`
- `coaching/presentation/{coaching_screen,coaching_schedule_screen,coaching_sessions_screen}.dart`
- `roadmap/presentation/roadmap_screen.dart`
- `video_report/presentation/{video_report_screen,video_subtitle_overlay,scenes/video_scene_frame,scenes/video_scene_view}.dart` (được `@coordinator` duyệt `VideoSceneView` HIGH risk ở `#53`)
- `survey/presentation/{survey_intro_screen,survey_guide_screen,survey_questions_screen,survey_processing_screen,survey_history_screen,report_screen,action_plan_screen,esi_analysis_screen,layer_detail_screen}.dart`
Đang dở: Không.
Bước kế tiếp: Chạy `submit-evidence --id task-b6-phan-cu-v2` và bàn giao `@verifier-2`.
Kiểm tra gần nhất:
- `grep -rnE "WrColors|Color\(0x|Color\.from"` trên 9 thư mục sở hữu = 0.
- `fvm flutter analyze --no-pub lib/features/{survey,workshops,coaching,roadmap,video_report,home,develop,understand,journey}` → `No issues found!`.
- Test vùng đạt **315/315** (0 lỗi): `home/develop/understand/insights/journey` (58/58), `workshops/coaching` (90/90), `roadmap/video_report` (59/59), `survey/ai_personalization` (88/88), `wr_intro_video_test` (20/20).
- `node .gitnexus/run.cjs detect-changes --scope all -r workreflection_mobile_app`: toàn repo `Changes: 153 files, 818 symbols | Affected processes: 41 | Risk level: critical` (working tree dùng chung với các worker khác; phần `phan-cu` chỉ nằm trong 27 file thuộc `owned_paths` + mục `## phan-cu`).
Chờ quyết định: Không (`VideoSceneView` đã được duyệt ở `#53`).
Chỗ chưa nối dữ liệu: Không (các màn cũ giữ nguyên dữ liệu/bố cục).

## kiem-tra
Cập nhật: 2026-12-15 11:00 (+07)
Đã xong:
- Claim `task-c-kiem-tra` / `task-c-kiem-tra-v2`.
- Nền móng (§9.1, §9.5): viết mới `test/core/theme/wr_tokens_test.dart` (`WrPalette.light`/`dark`, `WrTokens.setBrightness`, `WrThemeModeNotifier` mặc định `ThemeMode.system` & lưu/đọc `SharedPreferences`) và `test/core/widgets/wr_v568_widgets_test.dart` (`wr_sheet`, `wr_tile`, `wr_pill_back`, `wr_list_more` 5/6 mục, `wr_empty_card`, `wr_chip`, `wr_option_row`, `wr_step_bars`, `wr_motif`); cập nhật 4 file test nền móng (`theme_test.dart`, `widgets_test.dart`, `wr_hero_header_test.dart`, `wr_profile_avatar_test.dart`) → `67/67` đạt.
- Test canh gác (§9.4): viết mới `test/core/theme/wr_color_guard_test.dart` kiểm tra `0` lần xuất hiện `\bWrColors\.|Color\(0x|Color\.from(?:RGBO|ARGB)\(` trong `lib/` ngoài `lib/core/theme/` và ngoại lệ ghi rõ lý do (`lib/core/pdf/`).
- Cập nhật toàn bộ test vùng & hồi quy v568 (giữ nguyên toàn bộ kiểm tra logic, báo `@coordinator` sửa hồi quy thật ở `#80`/`#83`):
  - `hanh-trinh`: `wr_journey_v47_test.dart`, `wr_career_memory_preview_test.dart`, `wr_journey_discover_link_test.dart`.
  - `hom-nay`: `shell_test.dart`, `wr_mood_library_test.dart`, `wr_home_surface_test.dart`, `wr_home_profile_nudge_test.dart`, `wr_reflection_flow_test.dart`, `wr_flow_walkthrough_test.dart`, `wr_checkin_to_growth_chain_test.dart`, `wr_checkin_label_two_lines_test.dart`, `wr_end_to_end_test.dart`.
  - `hieu-minh`: `wr_understand_parity_test.dart`, `wr_discover_two_tier_test.dart`, `wr_screens_test.dart`, `wr_back_navigation_test.dart` (tiêu đề `'Hành trình'`).
  - `phat-trien`: `wr_user_actions_test.dart`, `wr_habit_seniority_test.dart`, `wr_growth_link_test.dart`, `wr_growth_keep_test.dart`, `wr_learning_library_test.dart`, `wr_growth_v47_test.dart`, `wr_practice_theme_test.dart`, `wr_meeting_2026_07_29_test.dart`.
  - `tai-khoan` & `core`: `profile_edit_test.dart`, `wr_payment_return_test.dart`, `profile_test.dart` (thêm test Sáng / Tối / Theo máy), `wr_title_text_usage_test.dart`.
- Ảnh kiểm tra `test/screenshots/` (§9.3): bổ sung `SharedPreferences.setMockInitialValues({})` ở `wr_customer_case_test.dart` và `wr_v1_6_screens_test.dart` (không đổi nội dung cảnh `app_store_test.dart` & `iap_review_test.dart`); chạy lại `--update-goldens` sau khi `task-c0-fix-button-font` sửa lỗi font nút → **28/28 đạt**, xác nhận trực quan hết ô vuông Ahem.
- Bộ ảnh app sáng & tối `docs/spec-13-12-2026/reference/app-shots/{light,dark}/` (§9.6): viết mới `test/screenshots/wr_v568_app_shots_test.dart` (opt-in `WR_APP_SHOTS=1`) và xuất đủ **45 ảnh sáng + 45 ảnh tối** (`01_hom-nay.png`..`45_tao-tai-khoan.png`) → **90/90 đạt**.
Đang dở: Không.
Bước kế tiếp: Chờ `@verifier` nghiệm thu `task-c-kiem-tra-v2`.
Kiểm tra gần nhất:
- `fvm flutter analyze --no-pub`: `No issues found!`.
- `fvm flutter test --no-pub`: **3087 passed, 119 skipped** (`28` `WR_SCREENSHOTS=1`, `90` `WR_APP_SHOTS=1`, `1` pre-existing), **0 failed** (`>= 3083` đạt mốc).
- `WR_SCREENSHOTS=1 fvm flutter test --no-pub test/screenshots/app_store_test.dart test/screenshots/wr_v1_6_screens_test.dart test/screenshots/wr_customer_case_test.dart test/screenshots/wr_guide_screen_test.dart test/screenshots/iap_review_test.dart --update-goldens`: **28/28 đạt**.
- `WR_APP_SHOTS=1 fvm flutter test --no-pub test/screenshots/wr_v568_app_shots_test.dart --update-goldens`: **90/90 đạt** (45 sáng + 45 tối).
- `grep -rn "WrColors" test/`: `0`.
- `node .gitnexus/run.cjs detect-changes --scope all -r workreflection_mobile_app`: `Changes: 162 files, 672 symbols | Affected processes: 30 | Risk level: critical` (working tree dùng chung nhiều worker).
Chờ quyết định: Không.
Chỗ chưa nối dữ liệu: Không.

## verifier
Cập nhật: 2026-12-15 11:06 (+07)
Đã xong: Hoàn tất kiểm duyệt toàn bộ 7/7 task thuộc phạm vi `verifier`:
- `task-a-nen-mong` (#7)
- `task-b2-hieu-minh-v2` (#40)
- `task-b1-hom-nay-v2` (#40)
- `task-b5-tai-khoan-v2` (#60)
- `task-c0-fix-button-font` (#73)
- `task-c1-fix-test-regressions` (#84)
- `task-c-kiem-tra-v2` (đối chiếu `#87`)
Đang dở: Không.
Bước kế tiếp: Chờ `@coordinator` tổng kết và đóng swarm.
Kiểm tra gần nhất:
- `HEAD` giữ nguyên `f10e636`, không có commit mới, các file cấm nguyên vẹn.
- `fvm flutter analyze --no-pub` → `No issues found! (5.2s)`.
- `fvm flutter test --no-pub` trọn bộ → **3087 passed, 119 skipped** (`28` `WR_SCREENSHOTS=1`, `90` `WR_APP_SHOTS=1`, `1` pre-existing), **0 failed** (đạt mốc `>= 3083`).
- `app-shots/{light,dark}/`: đủ 45 sáng + 45 tối, hết lỗi ô vuông Ahem trên nút.
Chờ quyết định: Không.
Chỗ chưa nối dữ liệu: Ghi nhận theo báo cáo của `hom-nay` (`#39`), `hieu-minh` (`#37`), `tai-khoan` (`#59`).

## verifier-2
Cập nhật: 2026-12-15 10:14 (+07)
Đã xong: Hoàn tất kiểm duyệt toàn bộ 4/4 task thuộc phạm vi `verifier-2`:
- Nghiệm thu đạt `task-b4-hanh-trinh-v2` (`#36`).
- Nghiệm thu đạt `task-b3-phat-trien-v2` (`#48`).
- Nghiệm thu đạt `task-b6-phan-cu-v2` (`#57`).
- Nghiệm thu đạt `task-b0-nen-mong-support` (`#63`).
Đang dở: Không.
Bước kế tiếp: Chờ điều phối viên đóng/tổng kết swarm.
Kiểm tra gần nhất:
- `task-b4-hanh-trinh-v2`: `fvm flutter analyze` trên 6 file → `No issues found!`; `WrColors.`/`Color(0x` = 0; test vùng Hành trình `99/99` đạt.
- `task-b3-phat-trien-v2`: `fvm flutter analyze` trên 21 file → `No issues found!`; `WrColors.`/`Color(0x` = 0; `HEAD` = `f10e636`; 8 file test vùng đạt `89/89`.
- `task-b6-phan-cu-v2`: `fvm flutter analyze --no-pub` 9 thư mục (28 file presentation) → `No issues found!`; `WrColors.`/`Color(0x`/`Color.from`/màu Material cứng = 0; `HEAD` = `f10e636`; 23 file test vùng đạt `315/315`.
- `task-b0-nen-mong-support`: `HEAD` = `f10e636`; đã xoá `lib/core/theme/wr_colors.dart`; `grep -rnE "WrColors|Color\(0x|Color\.from" lib/ | grep -v "^lib/core/theme/" | grep -v "^lib/core/pdf/"` → rỗng (0); `grep -rn "WrColors" lib/ test/` → rỗng (0); `fvm flutter analyze --no-pub` → `No issues found!`; 7 file test nền móng & router → `87/87` đạt; `wr_checkin_to_growth_chain_test` + `wr_owned_skills_test` → `12/12` đạt.
Chờ quyết định: Không.
Chỗ chưa nối dữ liệu: Ghi nhận theo báo cáo `#36` (`hanh-trinh`) và `#48` (`phat-trien`).

---

## Báo cáo cuối của điều phối viên (Mục 10)

### 1. Màn đã xong, màn chưa xong
- **Đã xong toàn bộ (45/45 màn bản mẫu v568 + các màn cũ):**
  - **Nền móng (`nen-mong`):** `WrPalette.light`/`WrPalette.dark`, `WrTokens`, `WrThemeModeNotifier` (Sáng / Tối / Theo máy lưu qua `SharedPreferences`, mặc định Theo máy), `wrTheme(brightness)`, `lib/app.dart`/`lib/main.dart`, 22 widget dùng chung được cập nhật + 9 thành phần mới (`wr_sheet.dart`, `wr_tile.dart`, `wr_pill_back.dart`, `wr_list_more.dart`, `wr_empty_card.dart`, `wr_chip.dart`, `wr_option_row.dart`, `wr_step_bars.dart`, `wr_motif.dart`), bộ ảnh `assets/images/hero/` (trích 4 ảnh tab từ `mockup-v568.html` + `auth.webp` từ `reference/img/`), 29 route `sheet: true` trong `lib/core/router/app_router.dart`, và đã xoá `lib/core/theme/wr_colors.dart`.
  - **Hôm nay (`hom-nay`, ảnh 01–06 + thanh dưới):** `ShellScreen` 5 cột với nút tròn coral `50×50` ở giữa, `WrHomeScreen`, `WrMoodLibraryScreen`, `WrMoodReaderScreen` (`WrMoodAudioPlayer`), `wr_quick_capture_sheet.dart` (04–05), luồng `flow/` 4 bước dạng tấm trượt (06), `WrStoryFlowScreen`, `WrStoryScreen`.
  - **Hiểu mình (`hieu-minh`, ảnh 07–15, 40):** `WrDiscoverScreen`, `WrPatternsScreen`, `WrPatternDetailScreen`, `WrExperienceInterpretScreen`, `WrScaDeepDiveScreen`, `WrSelfCheckScreen` (tấm trượt), `WrOrgSurvey{Intro,Flow,Result}Screen` (tấm trượt).
  - **Phát triển (`phat-trien`, ảnh 16–27, 42, 43):** `WrGrowthScreen`, `WrGrowthThemesScreen`, `WrStepOptionsScreen` (gồm chế độ Lựa chọn & `choices_empty`), `WrPracticeThemeScreen` (tấm trượt), `WrGrowthJourneyScreen` & `WrStanceKeepScreen` (quy tắc `display.json`), `WrLearningLibraryScreen` (+ `WrExpandScreen` `/wr/growth/expand`), `WrTraChieuScreen`, `WrContextDocScreen`, `WrJdBuilderScreen` (tấm trượt), `WrAddPracticeThemeScreen` (tấm trượt), và toàn bộ màn phụ vùng phát triển.
  - **Hành trình (`hanh-trinh`, ảnh 28–33):** `WrJourneyScreen`, `WrCareerMemoryScreen` (`?type=story|milestone|theme|insight`, giữ khoá Premium & quy tắc 5 thẻ), `WrEpisodeDetailScreen` (tấm trượt), `WrTimelineReadScreen` & `WrJourneyNarrativeScreen` (tấm trượt), `WrChaptersScreen`, `WrChapterReadScreen`.
  - **Tài khoản (`tai-khoan`, ảnh 34–39, 41, 44, 45):** `WrAskScreen`, `WrAiConsentScreen`, `ProfileScreen` (có bộ chọn Sáng / Tối / Theo máy), `MyInfoScreen`, `ProfileEditScreen`, `GuideScreen`, `VouchersScreen`, `InvitationsScreen`, `WrPaywallScreen`, `WrPaymentScreen`, `AuthScreen`, `WrSaveAccountScreen`, `WrSaveJourneySheet`, `OnboardingScreen`, `SplashScreen`.
  - **Phần cũ (`phan-cu`):** 27 file `presentation/` trong 9 thư mục (`home`, `develop`, `understand`, `journey`, `workshops`, `coaching`, `roadmap`, `video_report`, `survey`) chuyển 100% sang `WrTokens` / `WrPalette.dark` và thành phần dùng chung, giữ nguyên bố cục.
  - **Kiểm tra (`kiem-tra`):** `wr_tokens_test.dart`, `wr_v568_widgets_test.dart`, `wr_color_guard_test.dart`, cập nhật toàn bộ test bị ảnh hưởng (bao gồm 12 file mục 9.2), cập nhật 5 bộ ảnh `test/screenshots/` (28/28 đạt, đã sửa lỗi font nút `WrPillButton` ở `task-c0-fix-button-font`), và xuất đủ 45 sáng + 45 tối vào `docs/spec-13-12-2026/reference/app-shots/{light,dark}/` (`wr_v568_app_shots_test.dart`, 90/90 đạt).
- **Màn chưa xong:** Không có màn nào bị bỏ sót.

### 2. Chỗ còn lệch so với ảnh, kèm lý do
- `WrDiscoverScreen` (ảnh 07/15): thẻ khảo sát điều kiện hiện `15 câu` theo `kSelfCheckQuestions.length` thực tế của app thay vì `"20 câu"` trong ảnh mẫu (đúng quy tắc mục 3 & 8.4).
- `WrHomeScreen` thẻ nghe audio sau khi chọn cảm xúc (ảnh 02): chạm thẻ hoặc `"Đọc góc nhìn ›"` mở `/wr/mood-content/:id` dùng `WrMoodAudioPlayer(compact: true)` gắn trình phát `just_audio` + `ttsServiceProvider` hiện có.
- `WrGrowthScreen` thẻ `"Từ khoảng trống"` (ảnh 16): giữ logic Premium và nối `wrGrowthOpportunityProvider` / `wrSkillJdMatchProvider` (`gapThemes`) thay cho bộ 4 ô ma trận của mockup JS.
- `WrEpisodeDetailScreen` (ảnh 32): giữ nút chính `Hiểu lại chuyện này` (`wr_episode_reopen`) và thêm nút phụ `Hỏi Người đồng hành` (`/wr/ask`); chưa có nút menu xoá (`•••`) vì app chưa có luồng xoá episode.
- `AuthScreen` (ảnh 44, 45): không thêm nút Google/Apple (OAuth đã gỡ khỏi UI) và giữ phần đầu trang theo `auth_test.dart` (chưa gắn nút đổi ngôn ngữ tròn & chuông thông báo trên nền hero).

### 3. Chỗ chưa nối dữ liệu (Mục 8.4)
- **Ghi nhanh / Lưu lại khoảnh khắc (`wr_quick_capture_sheet.dart`, ảnh 04–05):** nút chính `"Mang về Hôm nay"` gọi hàm duy nhất `openReflectionFromQuickCapture`, chưa lưu vào CSDL/repository mà điều hướng sang `/wr/flow/step` (nếu đã check-in) hoặc `/wr/flow/energy` (nếu chưa).
- **Điều nhận ra (`WrExperienceInterpretScreen` & huy hiệu ô `2 · Điều nhận ra`, ảnh 07, 10–11):** bộ 22 mẫu câu giả thuyết chờ xác nhận chưa có trong đặc tả/dữ liệu nên huy hiệu coral trên ô `2 · Điều nhận ra` giữ `0` và dùng `WrEmptyCard` khi chưa đủ dữ liệu.
- **Thẻ `Tiếp nối` trên Hành trình (`WrJourneyScreen`, ảnh 28) & ghim `Mang về Hôm nay` (ảnh 32):** `Tiếp nối` mở tấm trượt chọn từ tối đa 5 ghi nhận hiện có rồi điều hướng `/home` (chưa có state lưu mục ghim).
- **Nút `"Bàn với Người đồng hành về chủ đề này"` (`WrPracticeThemeScreen`, ảnh 20):** chưa gắn handler điều hướng riêng mang theo ngữ cảnh chủ đề.
- **Ô `Mở rộng` (`WrGrowthScreen`, ảnh 16 & 23):** huy hiệu số `2` tương ứng 2 mục cố định (`Khoá học`, `Workshop`), chưa đếm động mục chưa xem.

### 4. Mọi lần gặp HIGH / CRITICAL ngoài danh sách 4.2 và cách xử lý
Toàn bộ ký hiệu HIGH / CRITICAL ngoài mục 4.2 đều được worker dừng báo điều phối viên, trình Duy phê duyệt qua `ask_question` trước khi sửa, kèm điều kiện giữ nguyên chữ ký public, `Key`, `Semantics` và logic:
1. **`nen-mong` (`#4`, đã được Duy duyệt):** 28 ký hiệu HIGH/CRITICAL thuộc `lib/core/theme/` & `lib/core/widgets/` (`wrColorScheme`, `WrTextStyles`, `WrCard`, `WrCardNavy`, `WrCardDark`, `WrMentorCard`, `WrPillButton`, `WrSmallButton`, `WrHeroHeader`, `WrHeroBackdrop`, `WrReflectBand`, `WrInnerBandBackdrop`, `WrNavCircle`, `WrBackCircle`, `WrCloseCircle`, `WrDetailScaffold`, `WrAppBackground`, `WrBackgroundScope`, `AppBackgroundNotifier`, `WrStatusBarStrip`, `WrEyebrow`, `WrProgressTrack`, `WrActionLink`, `WrTitleText`, `WrParagraph`, `WrPremiumLock`, `WrVoiceField`, `showWrAiConsentSheet`); giữ `wr_hero_scene.dart` và trích 4 ảnh tab từ `mockup-v568.html` + `auth.webp`.
2. **`hieu-minh` (`#16`, đã được Duy duyệt ở `#23`):** `WrDiscoverScreen` (15 direct / 41 impacted, HIGH), `WrPatternRow` (16/42, HIGH), `WrCareerSnapshotCard` (15/41, HIGH).
3. **`hom-nay` (`#20`, đã được Duy duyệt ở `#25`):** `WrHomeScreen` (20/39, HIGH), `WrProfileNudgeCard` (21/40, HIGH), `WrUnfinishedReflectionCard` (20/39, HIGH), `WrSystemNoticeCard` (20/39, HIGH).
4. **`phat-trien` (`#21`, đã được Duy duyệt ở `#25`):** `WrGrowthScreen` (16, HIGH), `WrPracticeThemeCard` (16, HIGH), `WrKeepRow` (18, HIGH), `WrPracticeThemeScreen` (12, HIGH).
5. **`hanh-trinh` (`#18`, đã được Duy duyệt ở `#25`):** `WrJourneyScreen` (16, HIGH), `WrCareerMemoryScreen` (16, HIGH), `buildJourneyEntries` (6, HIGH), `eventColor` (2, HIGH), cùng chốt giữ luật Premium hiện có cho 4 ô lọc và xử lý mục `Tiếp nối` / ảnh 32.
6. **`phan-cu` (`#51`, đã được Duy duyệt ở `#53`):** `VideoSceneView` (5 direct / 17 impacted, HIGH — giữ nguyên logic cảnh, đổi hằng màu sang `WrPalette.dark.*`).

### 5. Câu hỏi cần Duy hoặc khách trả lời
- Đề nghị Duy kiểm tra đối chiếu trực quan 45 cặp ảnh chụp thực tế của app tại `docs/spec-13-12-2026/reference/app-shots/{light,dark}/` cạnh `docs/spec-13-12-2026/reference/shots/{light,dark}/`.
- Các đầu mục ở mục 3 (nối lưu CSDL cho Ghi nhanh / Lưu lại khoảnh khắc, 22 mẫu câu Điều nhận ra, state ghim "Mang về Hôm nay" + xoá episode, điều hướng ngữ cảnh chủ đề sang Người đồng hành) cần chốt ở đợt logic/AI tiếp theo.
- `AuthScreen` (ảnh 44, 45): xác nhận lại với khách có cần khôi phục nút đổi ngôn ngữ tròn và chuông thông báo trên nền hero (và OAuth Google/Apple) hay giữ theo bản hiện tại.

### 6. Kết quả ba lệnh kiểm tra cuối
- **`fvm flutter analyze --no-pub`:** `No issues found! (ran in 7.0s)` (exit 0).
- **`fvm flutter test --no-pub`:** `3087 passed, 119 skipped (28 WR_SCREENSHOTS=1, 90 WR_APP_SHOTS=1, 1 pre-existing), 0 failed` (exit 0, vượt mốc `>= 3083`). Ngoài ra: `WR_SCREENSHOTS=1` (`5` file `test/screenshots/`) đạt `28/28`; `WR_APP_SHOTS=1` (`wr_v568_app_shots_test.dart`) đạt `90/90`; `wr_color_guard_test.dart` đạt `0` `WrColors.`/`Color(0x`/`Color.from(` ngoài `lib/core/theme/` & `lib/core/pdf/`.
- **`node .gitnexus/run.cjs detect-changes --scope all -r workreflection_mobile_app`:** `Changes: 166 files, 680 symbols | Affected processes: 33 | Risk level: critical`. Toàn bộ thay đổi chỉ nằm trong `lib/core/theme/`, `lib/core/widgets/`, `lib/core/router/`, `lib/app.dart`, `lib/main.dart`, `lib/features/**/presentation/`, `lib/features/shell/`, `lib/features/splash/`, `assets/images/hero/`, `test/`, `screenshots/`, `docs/` (và 5 file có sẵn mục 1 giữ nguyên nguyên trạng, `HEAD` giữ nguyên tại `f10e636`, không có commit mới).
