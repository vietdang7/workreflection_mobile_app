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
