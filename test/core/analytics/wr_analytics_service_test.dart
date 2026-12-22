import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/analytics/wr_analytics_model.dart';
import 'package:workreflection_mobile/core/analytics/wr_analytics_service.dart';

class _FakeSink implements WrAnalyticsSink {
  final batches = <List<Map<String, Object?>>>[];
  bool fail = false;
  bool reject = false;
  int calls = 0;

  @override
  Future<void> insert(List<Map<String, Object?>> rows) async {
    calls++;
    if (reject) throw const WrAnalyticsRejected();
    if (fail) throw Exception('offline');
    batches.add(rows);
  }

  List<Map<String, Object?>> get rows => [for (final b in batches) ...b];
}

void main() {
  setUp(() => wrAnalyticsRuntimeEnabled = true);
  tearDown(() => wrAnalyticsRuntimeEnabled = false);

  late _FakeSink sink;
  late DateTime now;
  late WrAnalyticsService service;

  WrAnalyticsService make({int threshold = 20}) {
    var n = 0;
    return WrAnalyticsService(
      sink: sink,
      platform: 'ios',
      locale: () => 'vi',
      clock: WrSessionClock(newId: () => 'sess-${n++}'),
      now: () => now,
      flushInterval: const Duration(milliseconds: 5),
      flushThreshold: threshold,
    );
  }

  setUp(() {
    sink = _FakeSink();
    now = DateTime.utc(2026, 12, 16, 2);
    service = make();
  });

  tearDown(() => service.dispose());

  test('chưa có mã máy thì giữ lại, chưa gửi', () async {
    service.screen('/home');
    await service.flush();
    expect(sink.calls, 0);
    expect(service.pendingCount, 1);

    service.deviceId = 'dev-1';
    await service.flush();
    expect(sink.rows, hasLength(1));
    expect(sink.rows.single['device_id'], 'dev-1');
    expect(service.pendingCount, 0);
  });

  test('chuyển màn ghi màn trước vào "from", trùng màn thì bỏ qua', () async {
    service.deviceId = 'dev';
    service.screen('/home');
    service.screen('/home');
    service.screen('/wr/flow/step');
    await service.flush();
    expect(sink.rows.map((r) => r['screen']), ['/home', '/wr/flow/step']);
    expect(sink.rows[0]['props'], isEmpty);
    expect(sink.rows[1]['props'], {'from': '/home'});
  });

  test('sự kiện riêng mang màn đang đứng', () async {
    service.deviceId = 'dev';
    service.screen('/survey/questions');
    service.track(WrAnalyticsEventName.surveyAnswer, props: {'answered': 3});
    await service.flush();
    expect(sink.rows.last['event_name'], 'survey_answer');
    expect(sink.rows.last['screen'], '/survey/questions');
    expect(sink.rows.last['props'], {'answered': 3});
  });

  test('tắt chia sẻ: bỏ hàng đợi và không ghi thêm', () async {
    service.screen('/home');
    service.enabled = false;
    expect(service.pendingCount, 0);
    service.screen('/wr/growth');
    service.deviceId = 'dev';
    await service.flush();
    expect(sink.calls, 0);
  });

  test('công tắc tổng tắt (môi trường test): không ghi gì', () async {
    wrAnalyticsRuntimeEnabled = false;
    service.deviceId = 'dev';
    service.screen('/home');
    expect(service.pendingCount, 0);
  });

  test('gửi hỏng: giữ lại, lần sau gửi tiếp, không gửi dồn liên tục', () async {
    service = make(threshold: 2);
    service.deviceId = 'dev';
    sink.fail = true;
    service.screen('/a');
    service.screen('/b');
    service.screen('/c');
    await Future<void>.delayed(const Duration(milliseconds: 1));
    final callsWhileOffline = sink.calls;
    expect(callsWhileOffline, lessThanOrEqualTo(2));
    expect(service.pendingCount, 3);

    sink.fail = false;
    await service.flush();
    expect(sink.rows.map((r) => r['screen']), ['/a', '/b', '/c']);
  });

  test('hàng đợi có giới hạn, bỏ sự kiện cũ nhất', () {
    service = WrAnalyticsService(
      sink: sink,
      platform: 'ios',
      locale: () => 'vi',
      now: () => now,
      maxQueue: 3,
      flushThreshold: 100,
    );
    for (var i = 0; i < 5; i++) {
      service.screen('/s$i');
    }
    expect(service.pendingCount, 3);
  });

  test('tự gửi sau một nhịp hẹn giờ', () async {
    service.deviceId = 'dev';
    service.screen('/home');
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(sink.rows, hasLength(1));
  });

  test(
    'xuống nền rồi quay lại nhanh: cùng phiên, ghi lại màn với resumed',
    () async {
      service.deviceId = 'dev';
      service.screen('/home');
      service.onBackground();
      now = now.add(const Duration(minutes: 5));
      service.onResume();
      // Lúc xuống nền đã tự gửi một lô; chờ nó xong và tới nhịp gửi kế tiếp.
      await Future<void>.delayed(const Duration(milliseconds: 30));
      final names = sink.rows.map((r) => r['event_name']).toList();
      expect(names, ['screen_view', 'app_background', 'screen_view']);
      expect(sink.rows.last['props'], {'resumed': true});
      expect(sink.rows.map((r) => r['session_id']).toSet(), {'sess-0'});
    },
  );

  test(
    'xuống nền lâu: phiên mới bắt đầu bằng app_open và màn đang đứng',
    () async {
      service.deviceId = 'dev';
      service.screen('/home');
      service.onBackground();
      now = now.add(const Duration(minutes: 45));
      service.onResume();
      await Future<void>.delayed(const Duration(milliseconds: 30));
      final last2 = sink.rows.sublist(sink.rows.length - 2);
      expect(last2.map((r) => r['event_name']), ['app_open', 'screen_view']);
      expect(last2.map((r) => r['session_id']).toSet(), {'sess-1'});
      expect(last2.last['props'], {'resumed': false});
    },
  );

  test('máy chủ từ chối lô: bỏ lô đó, sự kiện sau vẫn gửi được', () async {
    service.deviceId = 'dev';
    sink.reject = true;
    service.screen('/a');
    await service.flush();
    expect(service.pendingCount, 0);

    sink.reject = false;
    service.screen('/b');
    await service.flush();
    expect(sink.rows.map((r) => r['screen']), ['/b']);
  });

  test('đang mất mạng: chuyển màn tiếp không gửi dồn', () async {
    service = make(threshold: 1);
    service.deviceId = 'dev';
    sink.fail = true;
    service.screen('/a');
    await Future<void>.delayed(const Duration(milliseconds: 1));
    final calls = sink.calls;
    for (var i = 0; i < 10; i++) {
      service.screen('/s$i');
    }
    await Future<void>.delayed(const Duration(milliseconds: 1));
    expect(sink.calls, calls);
    expect(service.pendingCount, 11);
  });
}
