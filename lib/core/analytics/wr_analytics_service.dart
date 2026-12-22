// Hàng đợi và việc gửi sự kiện thống kê.
//
// Nguyên tắc: phần này KHÔNG BAO GIỜ được làm chậm hay làm hỏng app. Mọi lỗi
// (mất mạng, máy chủ từ chối, chưa khởi tạo Supabase) đều bị nuốt; cái giá tệ
// nhất là mất vài dòng nhật ký.

import 'dart:async';

import 'wr_analytics_model.dart';

/// Máy chủ từ chối hẳn một lô (vi phạm ràng buộc, không có quyền…).
///
/// Gửi lại cũng hỏng y như vậy, nên lô đó bị bỏ. Nếu cứ trả về hàng đợi thì
/// một lô hỏng — ví dụ máy có đồng hồ sai — chặn mọi sự kiện phía sau mãi mãi.
class WrAnalyticsRejected implements Exception {
  const WrAnalyticsRejected();
}

/// Nơi nhận các lô sự kiện. Bản thật ghi vào Supabase; test dùng bản giả.
///
/// Ném [WrAnalyticsRejected] khi máy chủ từ chối dữ liệu; ném lỗi khác (mất
/// mạng…) khi nên thử lại sau.
abstract class WrAnalyticsSink {
  Future<void> insert(List<Map<String, Object?>> rows);
}

class WrAnalyticsService {
  WrAnalyticsService({
    required WrAnalyticsSink sink,
    required this.platform,
    required String Function() locale,
    WrSessionClock? clock,
    DateTime Function()? now,
    this.flushInterval = const Duration(seconds: 10),
    this.retryInterval = const Duration(seconds: 60),
    this.flushThreshold = 20,
    this.maxQueue = 200,
    this.batchSize = 50,
  }) : _sink = sink,
       _locale = locale,
       _clock = clock ?? WrSessionClock(),
       _now = now ?? DateTime.now;

  final WrAnalyticsSink _sink;
  final String platform;
  final String Function() _locale;
  final WrSessionClock _clock;
  final DateTime Function() _now;
  final Duration flushInterval;

  /// Lần gửi trước hỏng (mất mạng): chờ lâu hơn rồi mới thử lại.
  final Duration retryInterval;
  final int flushThreshold;
  final int maxQueue;
  final int batchSize;

  final List<WrAnalyticsEvent> _queue = [];
  Timer? _timer;
  bool _flushing = false;
  bool _backingOff = false;
  bool _disposed = false;
  bool _enabled = true;
  String? _deviceId;
  String? _currentScreen;

  /// Số sự kiện đang chờ gửi (cho test).
  int get pendingCount => _queue.length;

  String get sessionId => _clock.sessionId;

  /// Người dùng tắt "Chia sẻ dữ liệu sử dụng": bỏ luôn những gì đang chờ.
  set enabled(bool value) {
    _enabled = value;
    if (!value) {
      _queue.clear();
      _timer?.cancel();
      _timer = null;
    }
  }

  bool get enabled => _enabled;

  /// Mã ngẫu nhiên của lần cài app này. Chưa có thì sự kiện vẫn được giữ, chỉ
  /// chưa gửi.
  set deviceId(String? value) {
    _deviceId = value;
    _scheduleFlush();
  }

  /// Ghi một sự kiện.
  void track(
    WrAnalyticsEventName name, {
    String? screen,
    Map<String, Object?> props = const {},
  }) {
    if (_disposed || !_enabled || !wrAnalyticsRuntimeEnabled) return;
    _queue.add(
      WrAnalyticsEvent(
        name: name,
        sessionId: _clock.sessionId,
        occurredAt: _now(),
        screen: screen ?? _currentScreen,
        props: props,
      ),
    );
    if (_queue.length > maxQueue) {
      _queue.removeRange(0, _queue.length - maxQueue);
    }
    if (_queue.length >= flushThreshold && !_backingOff) {
      unawaited(flush());
    } else {
      _scheduleFlush();
    }
  }

  /// Người dùng sang màn [screen] (mẫu đường dẫn).
  void screen(String screen) {
    if (screen == _currentScreen) return;
    final from = _currentScreen;
    _currentScreen = screen;
    track(
      WrAnalyticsEventName.screenView,
      screen: screen,
      props: {if (from != null) 'from': from},
    );
  }

  /// App mở lần đầu trong tiến trình này.
  void appStarted() => track(WrAnalyticsEventName.appOpen);

  /// App bị đưa xuống nền: đánh dấu, rồi gửi ngay những gì còn chờ — có thể hệ
  /// điều hành sẽ tắt app luôn sau đó.
  void onBackground() {
    track(WrAnalyticsEventName.appBackground);
    _clock.background(_now());
    unawaited(flush());
  }

  /// App mở lại từ nền.
  ///
  /// Sang phiên mới thì ghi `app_open` và ghi lại màn đang đứng làm màn đầu
  /// phiên. Cùng phiên thì vẫn ghi lại màn đang đứng (đánh dấu `resumed`) để
  /// thời gian ở màn sau khi quay lại được tính tiếp, nhưng không đếm thành
  /// một lượt xem mới.
  void onResume() {
    final newSession = _clock.resume(_now());
    final current = _currentScreen;
    if (newSession) track(WrAnalyticsEventName.appOpen);
    if (current != null) {
      track(
        WrAnalyticsEventName.screenView,
        screen: current,
        props: {'resumed': !newSession},
      );
    }
  }

  void _scheduleFlush() {
    if (_disposed || _timer != null || _queue.isEmpty) return;
    _timer = Timer(_backingOff ? retryInterval : flushInterval, () {
      _timer = null;
      unawaited(flush());
    });
  }

  /// Gửi những gì đang chờ, mỗi lần tối đa [batchSize] sự kiện.
  Future<void> flush() async {
    final deviceId = _deviceId;
    if (_flushing || _queue.isEmpty || deviceId == null || !_enabled) return;
    _flushing = true;
    _timer?.cancel();
    _timer = null;
    final batch = _queue.take(batchSize).toList();
    _queue.removeRange(0, batch.length);
    var failed = false;
    try {
      final locale = _locale();
      await _sink.insert([
        for (final e in batch)
          e.toRow(deviceId: deviceId, platform: platform, locale: locale),
      ]);
    } on WrAnalyticsRejected {
      // Máy chủ không nhận lô này: bỏ, để các sự kiện sau còn đi được.
    } catch (_) {
      // Gửi hỏng: trả lô về đầu hàng đợi để lần sau thử lại, vẫn giữ giới hạn.
      failed = true;
      if (_enabled && !_disposed) {
        _queue.insertAll(0, batch);
        if (_queue.length > maxQueue) {
          _queue.removeRange(maxQueue, _queue.length);
        }
      }
    } finally {
      _flushing = false;
    }
    _backingOff = failed;
    // Vừa hỏng thì chờ tới lượt hẹn giờ sau, không gửi dồn ngay — mất mạng mà
    // thử liên tục chỉ tốn pin.
    if (!failed && _queue.length >= flushThreshold) {
      unawaited(flush());
    } else {
      _scheduleFlush();
    }
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
  }
}
