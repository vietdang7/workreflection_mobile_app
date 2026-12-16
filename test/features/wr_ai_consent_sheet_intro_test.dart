// Tấm xin phép AI lần đầu: mở từ Người đồng hành thì có phần giới thiệu theo
// bản mẫu v568; mở từ chỗ khác thì giữ tiêu đề chung.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/widgets/wr_ai_consent_sheet.dart';

Future<void> _open(WidgetTester tester, {required bool companion}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  showWrAiConsentSheet(context, companion: companion),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('mở từ Người đồng hành: có phần giới thiệu và nút bắt đầu', (
    tester,
  ) async {
    await _open(tester, companion: true);
    expect(find.byType(WrCompanionIntro), findsOneWidget);
    expect(find.text('Một trợ lý AI để nghĩ cùng bạn'), findsOneWidget);
    expect(find.text('Hiểu rồi, bắt đầu'), findsOneWidget);
    expect(find.byKey(const Key('wr_ai_consent_accept')), findsOneWidget);
    expect(find.byKey(const Key('wr_ai_consent_decline')), findsOneWidget);
  });

  testWidgets('mở từ chỗ khác: không có phần giới thiệu Người đồng hành', (
    tester,
  ) async {
    await _open(tester, companion: false);
    expect(find.byType(WrCompanionIntro), findsNothing);
    expect(find.text('Bật phần đọc hiểu bằng AI'), findsOneWidget);
    expect(find.text('Bạn đang khó ở chỗ nào (tab Hiểu mình)'), findsNothing);
  });
}
