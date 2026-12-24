// Giờ Việt Nam cho các sự kiện tổ chức tại Việt Nam.
//
// Bảng `cc_workshops` lưu `starts_at`/`ends_at` theo giờ quốc tế (UTC). Buổi
// diễn ra tại Việt Nam nên luôn hiện giờ Việt Nam, không theo múi giờ của máy.
//
// Pure Dart, không phụ thuộc Flutter.

/// Việt Nam ở UTC+7 quanh năm, không đổi giờ mùa hè.
const Duration kVietnamUtcOffset = Duration(hours: 7);

/// [instant] theo giờ Việt Nam. Chỉ dùng kết quả để hiện ngày giờ, không dùng
/// để so sánh thời điểm.
DateTime toVietnamTime(DateTime instant) =>
    instant.toUtc().add(kVietnamUtcOffset);
