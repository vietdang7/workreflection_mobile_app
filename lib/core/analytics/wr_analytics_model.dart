// Thống kê hành vi người dùng — phần dữ liệu thuần, không đụng Flutter UI.
//
// App tự ghi lại người dùng đi qua màn nào, lúc nào, rồi gửi về bảng
// `wr_app_events` trên Supabase của chính mình. KHÔNG có SDK thống kê của bên
// thứ ba — chính sách quyền riêng tư cam kết điều đó (docs/privacy_policy.md).
//
// Chỉ ghi tên màn (mẫu đường dẫn, không chứa mã thật), tên việc, thời gian.
// KHÔNG BAO GIỜ ghi nội dung người dùng viết ra: ghi chép, đáp án khảo sát,
// tin nhắn với trợ lý AI.

import 'dart:math';

/// Phiên bản app gửi kèm mỗi sự kiện, để admin so trước và sau một lần sửa.
///
/// Phải khớp dòng `version:` trong pubspec.yaml (phần trước dấu `+`).
/// `test/core/analytics/wr_analytics_model_test.dart` đối chiếu hai chỗ này,
/// nâng pubspec mà quên ở đây thì test đỏ.
const String kWrAppVersion = '1.3.0';

/// Rời app quá lâu thì lần mở lại tính là một phiên mới.
const Duration kWrSessionTimeout = Duration(minutes: 30);

/// Công tắc tổng cho môi trường test.
///
/// `test/flutter_test_config.dart` đặt false để các widget test dựng cả
/// `WrApp` không phải gặp hẹn giờ gửi sự kiện hay gọi Supabase. Test riêng
/// của phần thống kê tự bật lại.
bool wrAnalyticsRuntimeEnabled = true;

/// Các loại sự kiện. Danh sách này phải khớp ràng buộc `event_name` trong
/// migration `wr_app_events`: gửi một tên lạ là cả lô bị máy chủ từ chối.
enum WrAnalyticsEventName {
  screenView('screen_view'),
  appOpen('app_open'),
  appBackground('app_background'),
  surveyAnswer('survey_answer'),
  surveyComplete('survey_complete'),
  purchaseStart('purchase_start'),
  purchaseResult('purchase_result');

  const WrAnalyticsEventName(this.wire);

  /// Tên lưu trong cơ sở dữ liệu.
  final String wire;
}

/// Một sự kiện đã xảy ra, chờ gửi.
class WrAnalyticsEvent {
  const WrAnalyticsEvent({
    required this.name,
    required this.sessionId,
    required this.occurredAt,
    this.screen,
    this.props = const {},
  });

  final WrAnalyticsEventName name;
  final String sessionId;
  final DateTime occurredAt;
  final String? screen;
  final Map<String, Object?> props;

  /// Một hàng của bảng `wr_app_events`.
  ///
  /// Không gửi `user_id`: cột đó mặc định là `auth.uid()` phía máy chủ, nên
  /// không ai gửi được sự kiện dưới tên người khác.
  Map<String, Object?> toRow({
    required String deviceId,
    required String platform,
    required String locale,
    String appVersion = kWrAppVersion,
  }) {
    return {
      'device_id': deviceId,
      'session_id': sessionId,
      'event_name': name.wire,
      'screen': screen,
      'props': props,
      'app_version': appVersion,
      'platform': platform,
      'locale': locale,
      'occurred_at': occurredAt.toUtc().toIso8601String(),
    };
  }
}

/// Giữ mã phiên hiện tại và quyết định khi nào mở phiên mới.
class WrSessionClock {
  WrSessionClock({String Function()? newId, this.timeout = kWrSessionTimeout})
    : _newId = newId ?? wrRandomUuid {
    _sessionId = _newId();
  }

  final String Function() _newId;
  final Duration timeout;
  late String _sessionId;
  DateTime? _backgroundedAt;

  String get sessionId => _sessionId;

  /// App vừa bị đưa xuống nền.
  void background(DateTime now) {
    _backgroundedAt ??= now;
  }

  /// App vừa được mở lại. Trả true khi đã sang phiên mới.
  bool resume(DateTime now) {
    final since = _backgroundedAt;
    _backgroundedAt = null;
    if (since == null) return false;
    if (now.difference(since) < timeout) return false;
    _sessionId = _newId();
    return true;
  }
}

final Random _uuidRandom = Random.secure();

/// UUID phiên bản 4 ngẫu nhiên. Tự viết để khỏi thêm gói chỉ vì một hàm.
String wrRandomUuid() {
  final b = List<int>.generate(16, (_) => _uuidRandom.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

/// Kết quả một lượt mua, suy ra từ hai trạng thái liên tiếp của luồng mua.
///
/// Đặt ở đây (thuần, không phụ thuộc Riverpod) để test được mà không cần
/// dựng `WrIapController` — lớp đó có phạm vi ảnh hưởng rất rộng nên phần
/// thống kê chỉ đứng ngoài nghe, không sửa vào.
enum WrPurchaseOutcome { start, success, pending, failed, canceled }

/// [previous] và [next] là tên giai đoạn của `WrIapPhase`
/// (`idle`, `buying`, `awaitingApproval`, `verifying`, `done`).
/// [buyInFlight] cho biết đã thấy người dùng bấm mua mà chưa có kết quả —
/// để tách lượt mua khỏi lượt "khôi phục giao dịch" (đi thẳng idle → verifying).
WrPurchaseOutcome? wrPurchaseOutcome({
  required String previous,
  required String next,
  required bool buyInFlight,
  required bool hasError,
}) {
  if (previous == next) return null;
  if (next == 'buying') return WrPurchaseOutcome.start;
  if (!buyInFlight) return null;
  switch (next) {
    case 'done':
      return WrPurchaseOutcome.success;
    case 'awaitingApproval':
      return WrPurchaseOutcome.pending;
    case 'idle':
      return hasError ? WrPurchaseOutcome.failed : WrPurchaseOutcome.canceled;
  }
  return null;
}
