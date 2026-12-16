# Kế hoạch Việc 6: bộ tình huống mới và luật tính mới

Ngày: 16/12/2026. Nhánh: `feat/spec-13-12`. Trạng thái: **chờ Duy duyệt, chưa sửa code.**

## Vì sao gộp chung
Bộ 81 tình huống trong `docs/spec-13-12-2026/content/situations.json` không chỉ thêm câu mới. Nó đổi cách app hiểu tình huống:
- 36 tình huống cũ đổi tiểu cấu phần (ví dụ S1-02: S1 → S2).
- Thêm nhóm **N, Định hướng nghề nghiệp cá nhân** (7 mục, như A1-01 "Tôi đang đi rất nhanh, nhưng đi đâu?"). Nhóm này đứng ngoài khung SCA: không đếm nhu cầu, không vào ma trận, chỉ thuộc Hành trình và Chiêm nghiệm sâu (`rules/sca.json`).
- S2-10 và C1-10 chuyển sang nhóm **P** (trạng thái tích cực).
- Bộ mới không còn trường `subgroup` và `mood` cho từng tình huống.
- Bảng tình huống sang tiểu cấu phần là bảng cứng (`AGENTS.md` của spec, dòng 79).

Luật ma trận 4 ô (`rules/matrix.json`) chạy trên chính các tiểu cấu phần này, nên phải làm cùng một đợt. Làm riêng sẽ khiến số liệu lệch giữa các màn.

## Đã quyết
- Cơ sở dữ liệu chỉ thêm, không sửa, không xoá dòng đang dùng. Bản nháp: `docs/plans/2026-12-16-nhap-them-tinh-huong.sql` (12 mã mới, mở lại 7 mã cũ trùng câu). **Đã chạy trên database thật ngày 16/12/2026**: 92 tình huống đang dùng (trước là 73).
- 3 mã trong file khách dùng lại mã cũ khác nghĩa, đổi thành: S1-06 → **S1-N1**, S1-09 → **S1-N2**, S2-09 → **S2-N1**. Câu chữ giữ nguyên. Cần báo chị để file gốc khớp.
- Việc xếp lại tiểu cấu phần làm **trong app**, theo bảng của khách. Không sửa cột `sca_dimension` của dòng cũ trong cơ sở dữ liệu.

## GitNexus: mức ảnh hưởng (chạy 16/12, hướng upstream)
| Thành phần | File | Mức | Số chỗ bị ảnh hưởng |
|---|---|---|---|
| `WrSituation` | lib/core/models/wr_content.dart | **CRITICAL** | 752 (130 trực tiếp) |
| `pillarOfSituation` | lib/core/logic/wr_career_health.dart | **CRITICAL** | 452 |
| `WrStory` | lib/core/models/wr_content.dart | **CRITICAL** | 281 |
| `WrEpisodeRepository` | lib/core/data/wr_episode_repository.dart | **CRITICAL** | 196 |
| `WrCanonicalCatalog` | lib/core/data/wr_canonical_catalog.dart | HIGH | 123 |
| `pickSituationChoices` | lib/core/logic/wr_situation_picker.dart | MEDIUM | 6 |

GitNexus không dò được enum `ScaDimension` (wr_content.dart dòng 79). Phải dò thêm bằng `rg`: `.scaDimension` được đọc ở khoảng 40 chỗ ngoài thư mục models.

Điểm cần chú ý từ việc dò:
- **Hai cách lấy tiểu cấu phần đang lẫn nhau.** Một số chỗ đọc cột `sca_dimension` đã lưu trong ghi nhận (`episode_flow_controller.dart`, `wr_career_memory_rules.dart`). Một số chỗ tra theo mã tình huống trong danh sách (`wr_practice_match.dart`, `wr_growth_opportunity.dart`, `wr_self_check_narrative.dart`). Sau khi đổi bảng, cách thứ nhất vẫn ra tiểu cấu phần cũ.
- **Chọn tình huống** (`pickSituationChoices`) chỉ nhận tình huống có đủ `subgroup` và `mood` (`hasV2Classification`). Nó lọc theo tiền tố mã (S1, S2, C1, C2, A1, A3), không theo tiểu cấu phần. Tình huống mới thiếu hai trường này nên sẽ không bao giờ được gợi ý.
- **Ghi nhận lưu `sca_dimension`** (`wr_episode_repository.dart` dòng 229, 369). Ràng buộc cơ sở dữ liệu không nhận giá trị N.

## Các bước (mỗi bước xong thì analyze và test đạt mới sang bước sau)

### Bước 1: danh sách tình huống trong app
- Sinh lại `assets/seed/wr_situations.json` và `wr_stories.json` từ 81 mục của khách, bằng một script trong `scripts/` (theo kiểu `scripts/import_situations_v2.js`). Không gõ tay.
- 3 mã đổi tên như trên.
- P-12 đến P-23 giữ trong danh sách, đánh dấu đã nghỉ (vẫn hiện nhãn cho ghi nhận cũ, không gợi ý nữa).
- Lưu thêm `ptitle` (tên ngắn của phép thử).
- Thêm nhóm N vào `ScaDimension` (ví dụ `career`). Khi lưu ghi nhận thuộc nhóm N thì ghi `sca_dimension = null`, vì cơ sở dữ liệu không nhận N. Cần kiểm tra ràng buộc của `wr_reflection_episodes` trước.
- Cập nhật script kiểm tra `scripts/audit_retired_situation_ids.js`: 7 mã được mở lại phải ra khỏi danh sách đã nghỉ.

**Trạng thái 16/12: đã làm, chưa commit.**
- Script `scripts/import_situations_spec_13_12.js` (chạy `--check` để soát asset có khớp nguồn không). Asset có thêm trường `dim` (S1…A4, P, N) và `ptitle`. App chưa đọc hai trường này: Bước 2 sẽ thêm vào model.
- Không sửa code Dart ở bước này. Nhóm N giữ `sca_dimension` tương thích (A1) để ghi nhận vẫn lưu được; phép đếm phải chuyển sang đọc `dim` ở Bước 2. Vì vậy chưa thêm giá trị mới vào `ScaDimension`.
- P-12 đến P-23 bỏ khỏi asset, giống cách đã làm với các mã nghỉ trước đây. Nhãn của ghi nhận cũ vẫn lấy từ bảng trên máy chủ (`mergeSituations` giữ chúng làm dòng chỉ để đọc lịch sử).
- S2-10 chuyển sang nhóm tích cực: dùng P-STEADY và cảm xúc "ok", giống C1-10. Đây là mình tự suy ra, chưa hỏi chị.
- 21 tình huống chưa có `mood` nên chưa được gợi ý cho tới Bước 3. Trong đó có 2 tình huống cũ trước đây vẫn được gợi ý: S2-06 và S2-07, vì chúng chuyển sang A2 mà nhóm con cũ không có A2.
- Tiếng Anh: chỉ giữ bản dịch cũ ở chỗ câu tiếng Việt không đổi (60/80 tên tình huống; nội dung câu chuyện gần như đều đã đổi). Test "đủ tiếng Anh" tạm bỏ qua, chờ quyết định dịch.
- `flutter analyze` sạch. Toàn bộ test: 3126 đạt, 126 bỏ qua (thêm 1 test tiếng Anh ở trên). GitNexus `detect-changes` báo rủi ro thấp, không có luồng nào bị ảnh hưởng.

### Bước 2: một cách duy nhất để lấy tiểu cấu phần
- Mọi chỗ đếm và tính đều tra theo **mã tình huống → bảng mới**, không đọc cột đã lưu. Như vậy ghi nhận cũ tự được tính theo bảng mới, không phải sửa dữ liệu.
- Nhóm P và N không vào phép đếm nhu cầu và không vào ma trận.
- Chạy `impact` cho từng hàm trước khi sửa. Các hàm đã biết: `EpisodeFlowController`, `wr_career_memory_rules`, `wr_home_surface`, `wr_career_profile`, `wr_skill_jd_match`.

**Trạng thái 16/12: đã làm, chưa commit.**
- Dò lại: các phép đếm đã tra theo mã tình huống từ trước (đọc danh sách gần đây, không đọc cột đã lưu), nên sau Bước 1 phần lớn tự tính theo bảng mới. Cột `sca_dimension` lưu trong ghi nhận chỉ còn được GHI kèm (insight, memory event, `wr_pattern_counts`), không còn được đọc để đếm.
- `WrSituation` có thêm `groupCode` (đọc trường `dim`), `isCareerOrientation` và `needDimension`. Mọi phép đếm theo tiểu cấu phần đi qua `needDimension`: null với nhóm P, nhóm N và ô "Điều khác".
- Đã chuyển sang `needDimension`: `_dimensionRanking` (wr_practice_match), `deriveGrowthOpportunity`, `patternsForPillar`.
- `pillarOfSituation` trả null cho nhóm N. Hệ quả: nhóm N không còn trong các bảng đếm theo trụ và màn Diễn giải sâu. Nhóm N hiện ở đâu thì chờ chị trả lời (câu hỏi số 4).
- Màn Hôm nay (`systemNotice`, `suggestStory`): vẫn lọc theo cảm xúc bằng `scaDimension`, vì cụm cảm xúc gồm cả nhóm tích cực. Chỉ bỏ nhóm N.
- GitNexus trước khi sửa: `WrSituation` CRITICAL, `pillarOfSituation` CRITICAL, `deriveGrowthOpportunity` HIGH, `systemNotice` HIGH, còn lại LOW. Chỉ thêm trường mới, không đổi trường cũ.
- Test mới: `test/core/wr_need_dimension_test.dart` (8 test). Sửa 2 test QA đang dùng A1-01 làm tình huống trụ A.
- `flutter analyze` sạch. Toàn bộ test: 3134 đạt, 126 bỏ qua. `detect-changes` báo HIGH như dự kiến, vì có `WrSituation` và màn tài liệu JD chưa commit.

### Bước 3: chọn tình huống để gợi ý
- Bỏ điều kiện bắt buộc có `subgroup` và `mood`. Lọc theo tiểu cấu phần mới.
- Chưa rõ: bảng cảm xúc → tiểu cấu phần (`kMoodDimensions`) có giữ không. `content/moods.json` không nói. Cần hỏi chị.

### Bước 4: ma trận 4 ô (`rules/matrix.json`)
- Trục nhu cầu: số ghi nhận hợp lệ của tiểu cấu phần trong 30 ngày, so với `need_min = 2` (`rules/thresholds.json`).
- Trục điều kiện: trung bình 2 câu khảo sát của tiểu cấu phần, so với 3,4.
  - **Phụ thuộc khảo sát 20 câu** (`content/survey-conditions.json`). Chưa có khảo sát thì ô hiện "chưa đủ dữ liệu", không đoán.
- Mọi ngưỡng đọc từ một chỗ, không viết số rải rác trong code.
- Ô 1: phép thử lấy từ `options-cell1.json`. Ô 2: hỏi câu ba nhánh rồi lấy từ `options-cell2.json`; riêng Văn hoá (C1–C3) dùng bộ của Ô 1. Ô 3 và Ô 4 không gợi ý phép thử.
- Thứ tự: Ô 1 trước Ô 2. Trong cùng một ô, nhu cầu cao hơn trước, rồi điều kiện yếu hơn trước.
- Cờ JD (đã làm ở Đợt 2) chỉ chỉnh phép thử được gợi ý, không đổi ô.

### Bước 5: giới hạn bản miễn phí
- Tối đa 2 chủ đề thực hành đang mở (`free_active_themes`).

### Bước 6: kiểm tra cuối
- `fvm flutter analyze` sạch, `fvm flutter test` đạt hết.
- Chạy `docs/spec-13-12-2026/checks/verify.py` của khách.
- Chạy `node .gitnexus/run.cjs detect-changes` trước khi commit, đối chiếu với bảng ảnh hưởng ở trên.

## Thứ tự phát hành (quan trọng)
File thêm tình huống vào cơ sở dữ liệu **phải chạy trước** khi phát hành bản app có tình huống mới. Nếu làm ngược lại, người dùng chọn tình huống mới sẽ lưu ghi nhận không được. Chạy file đó cần Duy duyệt riêng.

## Chị trả lời (16/12, 09:28–09:30)
- Cập nhật tất cả theo logic mới. Phần cũ thì dựng lại trên bảng mới, không dựng đè, không vá khoảng giữa hai bản.
  - Khảo sát: người làm từ giờ dùng bộ 20 câu. Người đã làm bộ 15 câu **giữ và vẫn xem được kết quả cũ** (Duy nhắc lại 16/12, khớp câu chị chốt 15/12).
  - Tình huống: Bước 3 dựng lại phần gợi ý theo bảng mới, bỏ `mood`/`subgroup` cũ. Không gợi ý theo cảm xúc nữa.
- Tiếng Anh: bên mình tự dịch và cập nhật. Chưa dùng tới nên làm nhanh.
- Đọc JD: mở cho cả bản miễn phí, bằng AI máy chủ (`wr-doc-analyze`). Mục đích là lấy từ khoá và bối cảnh để gợi ý phép thử. Việc cần làm:
  - sửa lời dặn cho AI để trả về 7 mảng và từ khoá;
  - bỏ tên công ty;
  - gỡ phần dò từ khoá trên điện thoại (commit 3470267);
  - bật `WR_DOC_ANALYSIS_FREE` trên máy chủ thật. Việc này cần Duy duyệt riêng.
- Còn chờ chị: câu 2 (JD có nhắc hay không nhắc thì phép thử khác thế nào) và câu 4 (nhóm N hiện ở đâu). Câu 6 bỏ, vì tình huống không còn gắn với cảm xúc.

## Khảo sát 20 câu (đã làm 16/12, chưa commit)
- Bộ 20 câu (`cs-01`..`cs-20`) thay bộ 15 câu ở màn khảo sát. Bản trả lời cũ (`scq-*`) đọc bằng bộ câu cũ qua `surveyQuestionsOf`.
- `conditionScoreOf`: trung bình 2 câu của một tiểu cấu phần, đầu vào cho ma trận 4 ô. Null với kết quả 15 câu cũ, nên người chưa làm bộ 20 câu chưa có ô ma trận.
- Xu hướng chỉ so các lần cùng bộ câu hỏi.
- Nhóm "cản trở nhiều nhất" so theo tỉ lệ câu (sửa lỗi D5), vì bộ mới có nhóm 6 câu và nhóm 8 câu.
- Không cần migration. Tiếng Anh là bản dịch nháp.

## Gợi ý tình huống theo bảng mới (Bước 3, đã làm 16/12, chưa commit)
- Người dùng chọn trong cả bộ 80 tình huống, không lọc theo cảm xúc (sơ đồ của chị và bản mẫu v568). Bỏ nút "Xem tất cả" và việc chèn P-11 ngẫu nhiên; giữ chống lặp 30 mã gần nhất.
- `hasV2Classification` nay đọc nhóm của bảng mới (`dim`), không đòi `subgroup` và `mood`. Trước đó 20 tình huống mới bị loại khỏi mọi phép đếm (Điểm lặp lại, đếm theo trụ, Diễn giải sâu).
- Diễn giải sâu gom cụm R2 theo nhóm của bảng mới. Tên chủ đề của cụm chỉ còn giữ cho S1, S2 và nhóm P; nhóm khác tạm dùng tên trụ (khách chỉ có tên dạng câu hỏi).
- Thẻ "Ghi nhận từ hệ thống" ở Hôm nay vẫn lọc theo cảm xúc (`kMoodDimensions`), chưa đổi.

## Ma trận 4 ô (Bước 4, phần luật, đã làm 16/12, chưa commit)
- `lib/core/logic/wr_gap_matrix.dart`: xếp ô 10 tiểu cấu phần, thứ tự ưu tiên, chọn phép thử từ bộ của chị (`assets/spec/options-cell1.json`, `options-cell2.json`, chép nguyên văn, test so từng ký tự).
- Nhu cầu đếm trong 30 ngày theo `rules/thresholds.json` (bản mẫu đếm toàn bộ lịch sử, theo luật thì đúng là 30 ngày).
- Đã nối lên màn hình (16/12, chưa commit), theo bản mẫu:
  - Phát triển, thẻ "Từ khoảng trống" (Premium): tên là câu hỏi của khách (`rules/sca.json` → labels), câu mô tả của ô; ô 1 bày 2 phép thử, ô 2 của Cấu trúc và Hoạt động hỏi ba nhánh trước. Chạm là tạo chủ đề thực hành (dùng đường tạo chủ đề tự thêm, ghi kèm tiểu cấu phần, không cần bảng mới). Thẻ cũ (gợi ý chung và đối chiếu JD) bỏ khỏi đây.
  - Tổng quan, "Chỗ đáng bắt đầu trước": tiểu cấu phần đứng đầu ma trận, kèm "Những chỗ còn lại". Kết quả 15 câu cũ không chia theo tiểu cấu phần nên thẻ nói chưa đủ dữ liệu. Trường `startPillar`/`startReason` của Tổng quan không còn hiện ra.
  - Cờ JD chưa nối (chờ phần đọc JD bằng AI máy chủ).

## Chặng theo `rules/chapters.json` (đã làm 16/12, chưa commit)
- Chặng đầu hình thành khi có 8 ghi nhận hợp lệ trải trong ít nhất 6 tuần. Chặng mới mở khi một tiểu cấu phần khác tiểu cấu phần chiếm ưu thế của chặng xuất hiện ở 3 ghi nhận liên tiếp; chưa đủ thì giữ chặng hiện tại. Chặng đang mở được hiện ra (nhãn "Đang mở"). Bỏ luật cũ "khép sau mỗi 8 lần và 6 tuần".
- Ghi nhận hợp lệ = có thời điểm và có tình huống tra được tên. Ghi nhận nhóm P, N không có tiểu cấu phần nên không tính vào chuỗi 3 lần (app tự suy, cần hỏi chị).
- Còn thiếu: đưa chặng vừa khép vào Ký ức nghề nghiệp; ghi chú chặng do AI viết (Premium).

## Việc tiếp theo (Duy chốt 16/12 trưa)
- Chưa build Android. Chưa commit phần ma trận lên màn hình và phần chặng (chờ Duy duyệt commit).
- Làm các việc không cần duyệt, theo thứ tự, mỗi việc chạy GitNexus `impact` trước khi sửa và `detect-changes` sau khi sửa:
  1. Đọc JD bằng AI máy chủ, phần code: lời dặn AI trả về cờ 7 tiểu cấu phần + từ khoá, bỏ tên công ty; gỡ phần dò JD trên điện thoại (commit 3470267). KHÔNG đưa lên máy chủ, KHÔNG bật `WR_DOC_ANALYSIS_FREE`.
  2. Cờ JD vào ma trận: chỉ chỉnh phép thử, không đổi ô.
  3. Chặng vừa khép ghi vào Ký ức nghề nghiệp (kiểm bảng sẵn có trước; cần bảng mới thì dừng hỏi).
  4. Tổng quan bỏ câu mở ở mức 3 trụ (D4).
  5. Thẻ "Ghi nhận từ hệ thống" ở Hôm nay bỏ lọc theo cảm xúc.
  6. Dịch nháp tiếng Anh cho 20 câu khảo sát và tình huống mới.

## Tiến độ "Việc tiếp theo" (16/12 chiều, chưa commit)
1. **Xong (phần code).** `wr-doc-analyze` trả `dim_flags` cho 7 mảng (Văn hoá luôn "chưa đủ dữ liệu"; CV hay tài liệu không phải JD thì không có cờ thật), bỏ trường tên công ty, nhận `companyName` người dùng gõ để xoá khỏi chữ trước khi gửi AI (khớp nguyên từ, chịu được xuống dòng và dấu tách rời) và khỏi `extracted_text` lưu lại, vì trợ lý trò chuyện đọc cột đó. Gỡ phần dò JD trên điện thoại (bỏ gói pdfrx, archive, xml). App: bản miễn phí gửi được 1 tài liệu cho AI đọc; màn Tải JD hiện "JD của bạn có nói rõ / chưa nói tới". Chưa deploy, chưa bật `WR_DOC_ANALYSIS_FREE`: **trước khi phát hành phải deploy hàm và bật biến này**, nếu không bản miễn phí bấm đọc sẽ nhận câu "nằm trong gói Premium".
2. **Xong phần nối dây.** Cờ JD đi kèm từng tiểu cấu phần trong ma trận, không đổi ô, không đổi thứ tự. Thẻ "Từ khoảng trống" thêm một dòng "JD của bạn có nói rõ / chưa nói tới điều này". **Chưa đổi phép thử**: hai bộ phép thử của khách không đánh dấu lựa chọn nào là "tiếp cận cái đã có", lựa chọn nào là "tạo mới", nên phải hỏi chị (câu 4 bên dưới).
3. **Xong.** Chặng đã khép hiện trong Ký ức nghề nghiệp (nhãn "CHẶNG ĐÃ KHÉP", tính lúc hiển thị, không cộng vào ô Cột mốc). Không ghi thêm hàng vào database, không cần bảng mới.
4. **Xong.** Tổng quan bỏ câu mở ở mức 3 trụ. Hai nút "Khớp với tôi / Chưa đúng lắm" giữ lại, giờ xác nhận chính thẻ "Chỗ đáng bắt đầu trước" (`thresholds.json` → reread_after_disagree áp dụng cho mọi bản đọc): chưa khớp thì giữ bản cũ tới khi có thêm 3 lần nhìn lại. Lưu vào bảng `wr_reading_feedback` sẵn có, không cần migration. Còn để nguyên: Tổng quan vẫn đòi 15 lần nhìn lại, trong khi ai-layers.json ghi "khảo sát đủ 20 câu và ít nhất 1 tiểu cấu phần đạt ngưỡng" (khách đánh dấu chưa chốt) → câu hỏi 5.
5. **Xong (16/12, Duy chọn làm theo đề xuất, chưa chờ chị).** Thẻ "Ghi nhận từ hệ thống" bỏ lọc cảm xúc, như bản mẫu v568 (`repeats()[0]`). Bỏ bảng `kMoodDimensions`. Để lỗi chị báo 22/08 không quay lại, thẻ bỏ nhóm P ("chỉ ghi nhận") và nhóm N ("chỉ thuộc Hành trình và Chiêm nghiệm sâu") theo `rules/sca.json`.

## Làm theo đề xuất, chưa chờ chị (16/12)
Duy chọn làm luôn, gửi tin nhắn cho chị song song. Chị không đồng ý điểm nào thì sửa lại điểm đó.
- **Tổng quan mở khi nào:** theo `ai-layers.json`: cần khảo sát 20 câu, bỏ mốc 15 lần nhìn lại. Vế "ít nhất 1 tiểu cấu phần đạt ngưỡng" đếm trong 30 ngày nên không dùng làm cổng (người nghỉ ghi một tháng sẽ thấy Tổng quan tự khoá); thiếu vế này thì thẻ "Chỗ đáng bắt đầu trước" nói chưa đủ dữ liệu, như bản mẫu. Người làm bộ 15 câu cũ được mời làm bộ 20 câu.
- **Nhóm N:** `rules/sca.json` đã trả lời: chỉ thuộc Hành trình và Chiêm nghiệm sâu. Code đã đúng; thêm `test/core/logic/wr_need_group_scope_test.dart` để giữ luật.
- **JD → phép thử ô 1:** theo `ai-layers.json` (điều kiện chưa thiết kế cần phép thử khác điều kiện đã có mà chưa tới tay). JD có nói tới: lựa chọn "tiếp cận" lên trước; chưa nói tới: lựa chọn "tạo mới" lên trước. Không thêm, không bỏ lựa chọn. Ô 2 không đổi. Bảng phân loại nháp `kPracticeApproachDraft` (`lib/core/logic/wr_gap_matrix.dart`), **chờ chị duyệt**:

| Mảng | Tiếp cận cái đã có | Tạo mới | Không rõ (giữ chỗ) |
|---|---|---|---|
| S1 | Hỏi ai là người chốt; Hỏi thế nào là xong | | Chọn điểm cần làm rõ |
| S2 | Hỏi người đã làm trước | Hẹn trước cách làm thử; Ghi lại cách mình đã làm | |
| S3 | Hỏi nên theo kênh nào; Xác nhận trước khi làm theo | Gửi lại bản tóm tắt | |
| A1 | Cả ba | | |
| A2 | Hỏi mốc bắt đầu chung | Hẹn một mốc trao đổi tiến độ | Đặt hai lịch cạnh nhau |
| A3 | Hỏi về buổi nhìn lại | Dừng mười phút cuối ngày | Tìm điểm chung giữa các lần |
| A4 | Hỏi điều chỉnh đã tới đâu | | Chọn một điểm để cải thiện; Áp dụng một bài học |
6. **Xong bản nháp.** `docs/plans/2026-12-16-ban-dich-nhap-tinh-huong-moi.md`: 21 tình huống mới chưa có tiếng Anh. 20 câu khảo sát đã có tiếng Anh sẵn.

## Sơ đồ logic chị gửi (16/12, 09:35)
Hai file zip gửi kèm giống hệt bản trong repo. Theo `defects/known-defects.json`, bản mẫu chỉ mới sửa D10.
- JD: có trong JD thì gợi ý tiếp cận điều kiện đã có; không có trong JD thì gợi ý tạo mới điều kiện. Không đổi ô.
- JD: Duy chốt 16/12 theo tin nhắn 09:30 của chị: **AI hệ thống đọc** (`wr-doc-analyze`), mở cho cả bản miễn phí, xin phép người dùng và xoá tên công ty, email, số điện thoại trước khi gửi. Sơ đồ ghi "AI trên máy" là bản cũ hơn. Bật trên máy chủ thật vẫn cần Duy duyệt riêng.
- Còn thiếu trong app: luật chuyển chặng sau 3 ghi nhận liên tiếp (`kWrChapterSwitchConsecutive` chưa được dùng); phần Tổng quan ở mức tiểu cấu phần (D4) và chuẩn hoá theo số tình huống (D6); Điều nhận ra (chờ 22 mẫu câu).

## Câu hỏi cho chị
1. Còn lọc tình huống theo cảm xúc đã chọn ở màn Hôm nay không? Nếu còn, mỗi cảm xúc ứng với những tiểu cấu phần nào?
2. Nhóm N (định hướng nghề nghiệp) hiện ra ở đâu trong Hành trình và Chiêm nghiệm sâu?
3. Báo chị việc đổi 3 mã: S1-06 → S1-N1, S1-09 → S1-N2, S2-09 → S2-N1.
4. JD có nhắc / không nhắc một mảng thì phép thử đổi thế nào? Trong bộ phép thử ô 1 và ô 2, lựa chọn nào là "tiếp cận điều kiện đã có", lựa chọn nào là "tạo mới điều kiện"? Hiện app chỉ nói "JD của bạn có nói rõ / chưa nói tới điều này", chưa đổi lựa chọn.
5. Tổng quan mở khi nào: giữ mức 15 lần nhìn lại như cũ, hay theo điều kiện mới (đủ 20 câu khảo sát và ít nhất 1 tiểu cấu phần có từ 2 ghi nhận)?

## Ước lượng
Khoảng 4–6 ngày làm, chưa tính thời gian chờ chị trả lời và thời gian làm khảo sát 20 câu.
