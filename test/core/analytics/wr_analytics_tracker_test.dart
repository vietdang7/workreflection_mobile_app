// Chạy thật wrAnalyticsTrackerProvider: router và vòng đời app → sự kiện.
// Các test khác tắt phần này (flutter_test_config.dart), nên nếu không có test
// ở đây thì phần nối vào app không được kiểm ở đâu cả.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workreflection_mobile/core/analytics/wr_analytics_model.dart';
import 'package:workreflection_mobile/core/analytics/wr_analytics_providers.dart';
import 'package:workreflection_mobile/core/analytics/wr_analytics_service.dart';
import 'package:workreflection_mobile/core/router/app_router.dart';

class _Sink implements WrAnalyticsSink {
  final rows = <Map<String, Object?>>[];
  @override
  Future<void> insert(List<Map<String, Object?>> r) async => rows.addAll(r);
}

void main() {
  testWidgets('đổi tab, push, đóng tấm trượt, xuống nền và mở lại', (
    tester,
  ) async {
    wrAnalyticsRuntimeEnabled = true;
    addTearDown(() => wrAnalyticsRuntimeEnabled = false);
    Widget page(String s) => Scaffold(body: Text(s));
    late StatefulNavigationShell shellRef;
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, __, shell) => shellRef = shell,
          branches: [
            StatefulShellBranch(
              routes: [GoRoute(path: '/home', builder: (_, __) => page('h'))],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(path: '/wr/growth', builder: (_, __) => page('g')),
              ],
            ),
          ],
        ),
        wrRoute(
          path: '/wr/theme/:id',
          sheet: true,
          builder: (_, __) => const Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(height: 100, child: Text('sheet')),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    final sink = _Sink();
    final service = WrAnalyticsService(
      sink: sink,
      platform: 'ios',
      locale: () => 'vi',
      flushThreshold: 1000,
    )..deviceId = 'dev';

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          wrAnalyticsServiceProvider.overrideWithValue(service),
          appRouterProvider.overrideWithValue(router),
        ],
        child: Consumer(
          builder: (_, ref, __) {
            ref.watch(wrAnalyticsTrackerProvider);
            return MaterialApp.router(routerConfig: router);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    shellRef.goBranch(1); // đúng cách ShellScreen đổi tab
    await tester.pumpAndSettle();
    router.push('/wr/theme/abc-123');
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10)); // chạm ra ngoài để đóng
    await tester.pumpAndSettle();
    expect(find.text('sheet'), findsNothing);

    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
    await service.flush();
    service.dispose();

    expect(sink.rows.map((r) => '${r['event_name']} ${r['screen']}'), [
      'screen_view /home',
      'screen_view /wr/growth',
      'screen_view /wr/theme/:id',
      'screen_view /wr/growth',
      'app_background /wr/growth',
      'screen_view /wr/growth',
    ]);
    expect(sink.rows.last['props'], {'resumed': true});
  });
}
