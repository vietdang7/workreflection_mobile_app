// Luồng nhiều bước chỉ có một tấm trượt trên màn (mockup v586).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workreflection_mobile/core/router/app_router.dart';

void main() {
  Widget app(GoRouter router) => MaterialApp.router(routerConfig: router);

  double opacityOver(WidgetTester tester, String text) => tester
      .widgetList<FadeTransition>(
        find.ancestor(
          of: find.text(text, skipOffstage: false),
          matching: find.byType(FadeTransition),
        ),
      )
      .fold(1, (v, f) => v * f.opacity.value);

  testWidgets('mở bước sau thì bước trước ẩn, lùi lại thì hiện', (
    tester,
  ) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Text('NỀN')),
        for (final s in ['a', 'b'])
          wrRoute(
            path: '/$s',
            sheet: true,
            stepSheet: true,
            builder: (_, _) => Text('BƯỚC $s'),
          ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(app(router));
    router.push('/a');
    await tester.pumpAndSettle();
    expect(opacityOver(tester, 'BƯỚC a'), 1);

    router.push('/b');
    await tester.pumpAndSettle();
    expect(opacityOver(tester, 'BƯỚC a'), 0);
    expect(opacityOver(tester, 'BƯỚC b'), 1);

    router.pop();
    await tester.pumpAndSettle();
    expect(opacityOver(tester, 'BƯỚC a'), 1);
  });
}
