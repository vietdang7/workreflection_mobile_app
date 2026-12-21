import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/analytics/wr_analytics_model.dart';

void main() {
  test('kWrAppVersion khớp version trong pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(
      r'^version:\s*([^+\s]+)',
      multiLine: true,
    ).firstMatch(pubspec);
    expect(match, isNotNull);
    expect(kWrAppVersion, match!.group(1));
  });

  test('tên sự kiện khớp ràng buộc event_name trong migration', () {
    final sql = File(
      'supabase/migrations/20261216100000_wr_app_events.sql',
    ).readAsStringSync();
    final check = RegExp(
      r"event_name\s+text not null check \(event_name in \(([^)]*)\)\)",
    ).firstMatch(sql);
    expect(check, isNotNull);
    final allowed = RegExp(
      r"'([a-z_]+)'",
    ).allMatches(check!.group(1)!).map((m) => m.group(1)).toSet();
    expect(WrAnalyticsEventName.values.map((e) => e.wire).toSet(), allowed);
  });

  group('WrSessionClock', () {
    var n = 0;
    WrSessionClock make() => WrSessionClock(newId: () => 's${n++}');
    final t0 = DateTime(2026, 12, 16, 9);

    test('quay lại trong 30 phút: cùng phiên', () {
      final c = make();
      final first = c.sessionId;
      c.background(t0);
      expect(c.resume(t0.add(const Duration(minutes: 29))), isFalse);
      expect(c.sessionId, first);
    });

    test('quay lại sau 30 phút: phiên mới', () {
      final c = make();
      final first = c.sessionId;
      c.background(t0);
      expect(c.resume(t0.add(const Duration(minutes: 30))), isTrue);
      expect(c.sessionId, isNot(first));
    });

    test('mở lại mà chưa từng xuống nền: không đổi phiên', () {
      final c = make();
      final first = c.sessionId;
      expect(c.resume(t0), isFalse);
      expect(c.sessionId, first);
    });

    test('xuống nền nhiều lần: tính từ lần đầu', () {
      final c = make();
      c.background(t0);
      c.background(t0.add(const Duration(minutes: 20)));
      expect(c.resume(t0.add(const Duration(minutes: 31))), isTrue);
    });
  });

  test('wrRandomUuid là UUID v4 hợp lệ và không trùng', () {
    final re = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    final ids = List.generate(200, (_) => wrRandomUuid());
    for (final id in ids) {
      expect(re.hasMatch(id), isTrue, reason: id);
    }
    expect(ids.toSet().length, ids.length);
  });

  test('toRow không gửi user_id, giờ ở dạng UTC', () {
    final e = WrAnalyticsEvent(
      name: WrAnalyticsEventName.screenView,
      sessionId: 'sess',
      occurredAt: DateTime.utc(2026, 12, 16, 2),
      screen: '/home',
      props: const {'from': '/splash'},
    );
    final row = e.toRow(deviceId: 'dev', platform: 'ios', locale: 'vi');
    expect(row.containsKey('user_id'), isFalse);
    expect(row['event_name'], 'screen_view');
    expect(row['screen'], '/home');
    expect(row['props'], {'from': '/splash'});
    expect(row['app_version'], kWrAppVersion);
    expect(row['occurred_at'], '2026-12-16T02:00:00.000Z');
  });

  group('wrPurchaseOutcome', () {
    WrPurchaseOutcome? o(
      String a,
      String b, {
      bool inFlight = true,
      bool err = false,
    }) => wrPurchaseOutcome(
      previous: a,
      next: b,
      buyInFlight: inFlight,
      hasError: err,
    );

    test(
      'bấm mua',
      () =>
          expect(o('idle', 'buying', inFlight: false), WrPurchaseOutcome.start),
    );
    test(
      'mua xong',
      () => expect(o('verifying', 'done'), WrPurchaseOutcome.success),
    );
    test(
      'chờ duyệt',
      () => expect(o('buying', 'awaitingApproval'), WrPurchaseOutcome.pending),
    );
    test('huỷ', () => expect(o('buying', 'idle'), WrPurchaseOutcome.canceled));
    test(
      'lỗi',
      () => expect(o('verifying', 'idle', err: true), WrPurchaseOutcome.failed),
    );
    test('khôi phục giao dịch không tính là mua', () {
      expect(o('idle', 'verifying', inFlight: false), isNull);
      expect(o('verifying', 'done', inFlight: false), isNull);
      expect(o('verifying', 'idle', inFlight: false), isNull);
    });
    test(
      'không đổi giai đoạn: không có gì',
      () => expect(o('buying', 'buying'), isNull),
    );
    test(
      'đang mua mà sang verifying: chưa có kết quả',
      () => expect(o('buying', 'verifying'), isNull),
    );
  });
}
