// Màn Trà chiều và thẻ Workshop ở Mở rộng: đọc lịch của web, nói đúng khi đang
// tải, khi lỗi và khi chưa có buổi nào (khách chốt 22/12/2026).

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:workreflection_mobile/core/data/wr_learning_repository.dart';
import 'package:workreflection_mobile/core/data/wr_session_transfer_repository.dart';
import 'package:workreflection_mobile/core/models/workshop_models.dart';
import 'package:workreflection_mobile/features/auth/guest_session.dart';
import 'package:workreflection_mobile/features/workshops/workshops_providers.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_learning_library_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_tra_chieu_screen.dart';

WorkshopDetail _buoi(String id) {
  final d = DateTime.now().toUtc().add(const Duration(days: 9));
  final start = DateTime.utc(d.year, d.month, d.day, 8);
  return WorkshopDetail(
    id: id,
    title: 'Buổi $id',
    category: 'Trà chiều Nghề nghiệp',
    date: DateTime(d.year, d.month, d.day, 15),
    startsAt: start,
    endsAt: start.add(const Duration(hours: 2)),
    price: 219000,
    currency: 'VND',
    maxParticipants: 30,
    currentParticipants: 0,
    status: 'active',
    isActive: true,
  );
}

Widget _app(
  Widget home,
  Future<List<WorkshopDetail>> Function() load, {
  List<Override> extraOverrides = const [],
}) => ProviderScope(
  overrides: [
    activeWorkshopsProvider.overrideWith((_) => load()),
    wrLearningResourcesProvider.overrideWith((_) async => const []),
    ...extraOverrides,
  ],
  child: MaterialApp(home: home),
);

class _FakeTransferRepo implements WrSessionTransferRepository {
  _FakeTransferRepo(this._handler);

  final Future<String?> Function(String workshopKey) _handler;
  final calls = <String>[];

  @override
  Future<String?> mintTraChieuToken(String workshopKey) {
    calls.add(workshopKey);
    return _handler(workshopKey);
  }
}

class _FakeLauncher extends UrlLauncherPlatform {
  final opened = <(String, PreferredLaunchMode)>[];

  @override
  Null get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    opened.add((url, options.mode));
    return true;
  }
}

void main() {
  testWidgets('đang tải: không nói là chưa có buổi', (tester) async {
    final c = Completer<List<WorkshopDetail>>();
    await tester.pumpWidget(_app(const WrTraChieuScreen(), () => c.future));
    await tester.pump();
    expect(find.byKey(const Key('wr_tra_chieu_loading')), findsOneWidget);
    expect(find.byKey(const Key('wr_tra_chieu_empty')), findsNothing);
    c.complete(const []);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('wr_tra_chieu_empty')), findsOneWidget);
  });

  testWidgets('lỗi mạng: báo lỗi, bấm Thử lại thì hiện lịch', (tester) async {
    var fail = true;
    await tester.pumpWidget(
      _app(const WrTraChieuScreen(), () async {
        if (fail) throw Exception('offline');
        return [_buoi('a')];
      }),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('wr_tra_chieu_error')), findsOneWidget);
    expect(find.byKey(const Key('wr_tra_chieu_empty')), findsNothing);

    fail = false;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('wr_tra_chieu_session_a')), findsOneWidget);
    expect(find.textContaining('15:00 – 17:00'), findsOneWidget);

    await tester.tap(find.byKey(const Key('wr_tra_chieu_session_a')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining(RegExp(r'Tối\s+đa\s+30\s+người')),
      findsOneWidget,
    );
  });

  testWidgets('chi tiết buổi: nút Đăng ký mở đúng trang của buổi, trong tab', (
    tester,
  ) async {
    final launcher = _FakeLauncher();
    UrlLauncherPlatform.instance = launcher;
    await tester.pumpWidget(
      _app(const WrTraChieuScreen(), () async => [_buoi('a')]),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wr_tra_chieu_session_a')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wr_tra_chieu_zalo_button')), findsOneWidget);
    // Chưa có mã chuyển phiên thì không được hứa là khỏi đăng nhập.
    expect(find.textContaining('không phải đăng nhập lại'), findsNothing);

    final register = find.byKey(const Key('wr_tra_chieu_register_button'));
    await tester.ensureVisible(register);
    await tester.pumpAndSettle();
    await tester.tap(register);
    await tester.pumpAndSettle();
    expect(launcher.opened, [
      (
        'https://www.workreflection.app/services/workshops/a',
        PreferredLaunchMode.inAppBrowserView,
      ),
    ]);
  });

  testWidgets('đã đăng nhập: nút Đăng ký xin token và mở URL kèm ?t=', (
    tester,
  ) async {
    final launcher = _FakeLauncher();
    UrlLauncherPlatform.instance = launcher;
    final repo = _FakeTransferRepo((_) async => 'tok_signed_in_1');
    await tester.pumpWidget(
      _app(
        const WrTraChieuScreen(),
        () async => [_buoi('a')],
        extraOverrides: [
          isGuestProvider.overrideWithValue(false),
          wrSessionTransferRepositoryProvider.overrideWithValue(repo),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wr_tra_chieu_session_a')));
    await tester.pumpAndSettle();

    final register = find.byKey(const Key('wr_tra_chieu_register_button'));
    await tester.ensureVisible(register);
    await tester.pumpAndSettle();
    await tester.tap(register);
    await tester.pumpAndSettle();

    expect(repo.calls, ['a']);
    expect(launcher.opened, [
      (
        'https://www.workreflection.app/services/workshops/a?t=tok_signed_in_1',
        PreferredLaunchMode.inAppBrowserView,
      ),
    ]);
  });

  testWidgets('guest: bỏ qua xin token và mở URL thường', (tester) async {
    final launcher = _FakeLauncher();
    UrlLauncherPlatform.instance = launcher;
    final repo = _FakeTransferRepo((_) async => 'should_not_be_used');
    await tester.pumpWidget(
      _app(
        const WrTraChieuScreen(),
        () async => [_buoi('a')],
        extraOverrides: [
          isGuestProvider.overrideWithValue(true),
          wrSessionTransferRepositoryProvider.overrideWithValue(repo),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wr_tra_chieu_session_a')));
    await tester.pumpAndSettle();

    final register = find.byKey(const Key('wr_tra_chieu_register_button'));
    await tester.ensureVisible(register);
    await tester.pumpAndSettle();
    await tester.tap(register);
    await tester.pumpAndSettle();

    expect(repo.calls, isEmpty);
    expect(launcher.opened, [
      (
        'https://www.workreflection.app/services/workshops/a',
        PreferredLaunchMode.inAppBrowserView,
      ),
    ]);
  });

  testWidgets('lỗi xin token: lùi về mở URL thường trong inAppBrowserView', (
    tester,
  ) async {
    final launcher = _FakeLauncher();
    UrlLauncherPlatform.instance = launcher;
    final repo = _FakeTransferRepo((_) async => throw Exception('timeout'));
    await tester.pumpWidget(
      _app(
        const WrTraChieuScreen(),
        () async => [_buoi('a')],
        extraOverrides: [
          isGuestProvider.overrideWithValue(false),
          wrSessionTransferRepositoryProvider.overrideWithValue(repo),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wr_tra_chieu_session_a')));
    await tester.pumpAndSettle();

    final register = find.byKey(const Key('wr_tra_chieu_register_button'));
    await tester.ensureVisible(register);
    await tester.pumpAndSettle();
    await tester.tap(register);
    await tester.pumpAndSettle();

    expect(repo.calls, ['a']);
    expect(launcher.opened, [
      (
        'https://www.workreflection.app/services/workshops/a',
        PreferredLaunchMode.inAppBrowserView,
      ),
    ]);
  });

  testWidgets('kéo xuống thì đọc lại lịch', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _app(const WrTraChieuScreen(), () async => [_buoi('n${calls++}')]),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('wr_tra_chieu_session_n0')), findsOneWidget);
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('wr_tra_chieu_session_n1')), findsOneWidget);
  });

  testWidgets('mở từ Mở rộng thì đọc lại lịch, không dùng bản cũ', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      _app(const WrExpandScreen(), () async => [_buoi('n${calls++}')]),
    );
    await tester.pumpAndSettle();
    expect(calls, 1);
    Navigator.of(
      tester.element(find.byType(WrExpandScreen)),
    ).push(MaterialPageRoute<void>(builder: (_) => const WrTraChieuScreen()));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.byKey(const Key('wr_tra_chieu_session_n1')), findsOneWidget);
  });

  testWidgets('thẻ Workshop không bịa số buổi khi chưa có lịch', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const WrExpandScreen(), () async => const []));
    await tester.pumpAndSettle();
    final card = find.byKey(const Key('wr_expand_workshop_card'));
    expect(
      find.descendant(of: card, matching: find.textContaining('buổi')),
      findsNothing,
    );
  });
}
