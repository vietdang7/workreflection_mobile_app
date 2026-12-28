// Mọi con số ngưỡng của hệ thống, chép đúng từ
// `docs/spec-13-12-2026/rules/thresholds.json` (gói đặc tả 13/12/2026).
//
// Đặc tả: "KHÔNG được viết số trực tiếp trong code ở bất kỳ chỗ nào khác.
// Bản cũ có hai ngưỡng lặp lại khác nhau ở hai chỗ chính vì lý do này."
//
// Các hằng cũ (`kRepeatedSituationsMinCount`, `kThemeMinCount`, …) vẫn còn
// để không phải đổi tên khắp nơi, nhưng giá trị của chúng phải trỏ về đây.
// `test/core/logic/wr_thresholds_test.dart` kiểm hai việc: số ở đây khớp
// file JSON, và các hằng cũ trỏ đúng về đây.

/// `need_min`: số ghi nhận hợp lệ tối thiểu để một điều được coi là "lặp lại"
/// (xếp ô ma trận, danh sách đang quay lại).
const int kWrNeedMin = 2;

/// `repeat_window_days`: cửa sổ của Điểm lặp lại.
const int kWrRepeatWindowDays = 30;

/// `condition_weak_threshold`: dưới mức này là điều kiện yếu (thang 1 đến 5).
const double kWrConditionWeak = 3.4;

/// `condition_bands`: ngưỡng dưới của từng dải, trên trung bình điểm.
const double kWrBandNangDo = 4.2;
const double kWrBandChuaDeu = 3.4;
const double kWrBandThatThuong = 2.6;
const double kWrBandCanTro = 0;

/// `reread_after_disagree`: người dùng bấm "chưa đúng" thì đọc lại sau ngần
/// này lần nhìn lại.
const int kWrRereadAfterDisagree = 3;

/// `survey_stale_months`: khảo sát cũ hơn mức này thì thêm dòng nhắc cập nhật,
/// không xoá kết quả, không khoá phần đọc.
const int kWrSurveyStaleMonths = 3;

/// `stance_sentence_min`: câu tâm thế cần ít nhất ngần này lần thử, trên ngần
/// này chủ đề khác nhau.
const int kWrStanceMinPractices = 3;
const int kWrStanceMinThemes = 2;

/// `chapter_create`: mở chặng khi có đủ ghi nhận hợp lệ và đủ số tuần.
const int kWrChapterValidEntries = 8;
const int kWrChapterMinWeeks = 6;

/// `chapter_switch`: chặng mới chỉ được coi là ổn định sau ngần này ghi nhận
/// hợp lệ liên tiếp.
const int kWrChapterSwitchConsecutive = 3;

/// `free_active_themes`: số chủ đề thực hành cùng lúc của bản miễn phí.
const int kWrFreeActiveThemes = 2;

/// `maintain_log_per_day`.
const int kWrMaintainLogPerDay = 1;

/// `theme_name_min`: số ghi nhận hợp lệ cùng một tình huống trong cửa sổ 30
/// ngày để hệ thống gọi tên một chuyện đang quay lại (mục THEME trong Hành
/// trình). Chốt 24/12/2026: cao hơn [kWrNeedMin] vì gọi tên là lời khẳng định.
const int kWrThemeNameMin = 3;

/// `insight_refresh_min`: số ghi nhận hợp lệ kể từ nhận định trước trước khi
/// sinh lại "Điều nhận ra" khi ô ma trận và tiểu cấu phần đứng đầu chưa đổi.
const int kWrInsightRefreshMin = 3;

/// `label_confidence.auto_suggest_from`: ngưỡng tự gợi ý nhãn tình huống cho
/// Ghi nhanh (giả thuyết khởi đầu, đo lại trên dữ liệu thật trước khi chốt).
const double kWrLabelAutoSuggest = 0.85;

/// `label_confidence.queue_from`: ngưỡng đưa nhãn tình huống vào hàng chờ xác
/// nhận (`no_label_below` cũng bằng mức này — dưới 0.60 thì lưu không nhãn).
const double kWrLabelQueueFrom = 0.60;

/// `PILLAR_SHAPE_MIN` (spec 25/12/2026, `content/ui-copy.json` >
/// `PILLAR_DIFFICULTY`): số câu chuyện tối thiểu thuộc một trụ để hiện câu mô
/// tả hình dạng khó khăn ở Góc nhìn tổng thể > Phía 1.
const int kWrPillarShapeMin = 2;
