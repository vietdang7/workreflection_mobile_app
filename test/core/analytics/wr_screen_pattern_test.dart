import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workreflection_mobile/core/analytics/wr_analytics_providers.dart';

void main() {
  testWidgets('wrScreenPatternOf trả mẫu đường dẫn, kể cả màn push và tab', (
    tester,
  ) async {
    Widget page(String s) => Scaffold(body: Text(s));
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => shell,
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(path: '/home', builder: (_, __) => page('home')),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(path: '/wr/growth', builder: (_, __) => page('growth')),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/survey/report/:id',
          builder: (_, s) => page('report ${s.pathParameters['id']}'),
        ),
        GoRoute(path: '/wr/paywall', builder: (_, __) => page('paywall')),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    String? current() =>
        wrScreenPatternOf(router.routerDelegate.currentConfiguration);

    expect(current(), '/home');

    router.go('/wr/growth');
    await tester.pumpAndSettle();
    expect(current(), '/wr/growth');

    router.go('/survey/report/abc-123');
    await tester.pumpAndSettle();
    expect(current(), '/survey/report/:id');

    router.push('/wr/paywall');
    await tester.pumpAndSettle();
    expect(current(), '/wr/paywall');

    router.pop();
    await tester.pumpAndSettle();
    expect(current(), '/survey/report/:id');
  });

  // wrScreenPatternOf lấy `route.path` của màn cuối, chỉ đúng khi mọi route
  // khai đường dẫn tuyệt đối. Thêm route con dạng tương đối là test này đỏ.
  test('mọi route của app khai đường dẫn tuyệt đối', () {
    final src = File('lib/core/router/app_router.dart').readAsStringSync();
    final paths = RegExp(
      r"path: '([^']*)'",
    ).allMatches(src).map((m) => m.group(1)!).toList();
    expect(paths, isNotEmpty);
    expect(paths.where((p) => !p.startsWith('/')), isEmpty);
  });

  test('mã lỗi nào thì bỏ lô, mã nào thì thử lại', () {
    expect(wrAnalyticsIsRejection('23514'), isTrue);
    expect(wrAnalyticsIsRejection('42501'), isTrue);
    expect(wrAnalyticsIsRejection('22P02'), isTrue);
    expect(wrAnalyticsIsRejection('PGRST301'), isFalse);
    expect(wrAnalyticsIsRejection('57014'), isFalse);
    expect(wrAnalyticsIsRejection(null), isFalse);
  });
}
