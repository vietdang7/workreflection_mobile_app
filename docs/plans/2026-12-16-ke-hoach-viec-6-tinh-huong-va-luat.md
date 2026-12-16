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
- Cơ sở dữ liệu chỉ thêm, không sửa, không xoá dòng đang dùng. Bản nháp: `docs/plans/2026-12-16-nhap-them-tinh-huong.sql` (12 mã mới, mở lại 7 mã cũ trùng câu). **Chưa chạy.**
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

## Câu hỏi cho chị
1. Còn lọc tình huống theo cảm xúc đã chọn ở màn Hôm nay không? Nếu còn, mỗi cảm xúc ứng với những tiểu cấu phần nào?
2. Nhóm N (định hướng nghề nghiệp) hiện ra ở đâu trong Hành trình và Chiêm nghiệm sâu?
3. Báo chị việc đổi 3 mã: S1-06 → S1-N1, S1-09 → S1-N2, S2-09 → S2-N1.

## Ước lượng
Khoảng 4–6 ngày làm, chưa tính thời gian chờ chị trả lời và thời gian làm khảo sát 20 câu.
