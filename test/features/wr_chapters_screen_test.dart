// Nhìn lại dòng thời gian, theo chặng: bốn trạng thái của `rules/chapters.json`
// và thẻ gộp trên tab Hành trình (21/12/2026).

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/logic/wr_entitlement.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';
import 'package:workreflection_mobile/core/models/wr_intelligence.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_chapters_screen.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';

const _sits = [
  WrSituation(
    code: 'c1-01',
    text: 'Bạn có ý kiến nhưng không nói ra',
    scaDimension: ScaDimension.c2,
    wave: 1,
  ),
];

final _now = DateTime.now();

ReflectionEpisode _ep(int i, int dayGap) => ReflectionEpisode(
  id: 'e$i',
  userId: 'u1',
  humanMoment: HumanMoment.arrival,
  situationCode: 'c1-01',
  openedAt: _now.subtract(Duration(days: i * dayGap)),
);

WrEntitlement _plan(bool premium) =>
    WrEntitlement(plan: premium ? WrPlan.premium : WrPlan.free);

Future<void> _pump(
  WidgetTester tester,
  List<ReflectionEpisode> eps, {
  bool premium = true,
  Future<WrEntitlement> Function()? entitlement,
}) async {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        wrEpisodeHistoryProvider.overrideWith((_) async => eps),
        wrSituationsProvider.overrideWith((_) async => _sits),
        wrEntitlementProvider.overrideWith(
          (_) => entitlement?.call() ?? Future.value(_plan(premium)),
        ),
      ],
      child: const MaterialApp(home: WrChaptersScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('chưa có ghi nhận: giải thích, không bịa chặng', (tester) async {
    await _pump(tester, const []);
    expect(find.text('Nhìn lại dòng thời gian'), findsOneWidget);
    expect(find.byKey(const Key('wr_chapters_empty')), findsOneWidget);
    expect(find.byKey(const Key('wr_chapters_record')), findsOneWidget);
    expect(find.byKey(const Key('wr_chapters_narrative')), findsNothing);
  });

  testWidgets('đang tích luỹ: nói đủ cả hai điều kiện còn thiếu', (
    tester,
  ) async {
    await _pump(tester, [for (var i = 0; i < 3; i++) _ep(i, 7)]);
    expect(find.byKey(const Key('wr_chapters_accumulating')), findsOneWidget);
    expect(find.text('3 trên 8'), findsOneWidget);
    expect(
      find.textContaining(RegExp(r'2\s+tuần\s+trên\s+6\s+tuần')),
      findsOneWidget,
    );
    expect(
      find.textContaining(RegExp(r'Còn\s+5\s+ghi\s+nhận\s+nữa')),
      findsOneWidget,
    );
  });

  testWidgets('đủ ngưỡng: thẻ chặng nói nhóm và chuyện quay lại nhiều nhất', (
    tester,
  ) async {
    await _pump(tester, [for (var i = 0; i < 9; i++) _ep(i, 7)]);
    expect(find.byKey(const Key('wr_chapters_accumulating')), findsNothing);
    expect(find.textContaining('đang ở đây', findRichText: true), findsNothing);
    expect(find.textContaining('ĐANG Ở ĐÂY'), findsOneWidget);
    expect(find.text('9 ghi nhận'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('wr_chapters_card_ch1')),
        matching: find.textContaining('Quay lại nhiều nhất'),
      ),
      findsOneWidget,
    );
  });

  // Khách chốt 22/12/2026: cả màn là Premium.
  group('bản miễn phí', () {
    final lock = find.byKey(const Key('wr_chapters_locked'));

    testWidgets(
      'đủ chặng: chỉ thấy thẻ khoá, 0 chữ Chặng N và không lộ số liệu',
      (tester) async {
        await _pump(tester, [
          for (var i = 0; i < 9; i++) _ep(i, 7),
        ], premium: false);
        expect(lock, findsOneWidget);
        for (final k in [
          'card_ch1',
          'lead',
          'agree',
          'rule_note',
          'narrative',
          'accumulating',
          'empty',
        ]) {
          expect(find.byKey(Key('wr_chapters_$k')), findsNothing, reason: k);
        }
        expect(
          find.textContaining(RegExp(r'Chặng\s+\d+', caseSensitive: false)),
          findsNothing,
        );
        expect(find.textContaining('9 ghi nhận'), findsNothing);
      },
    );

    testWidgets('chưa đủ ghi nhận: chỉ thấy thẻ khoá, không lộ tiến độ', (
      tester,
    ) async {
      await _pump(tester, [
        for (var i = 0; i < 3; i++) _ep(i, 7),
      ], premium: false);
      expect(find.byKey(const Key('wr_chapters_accumulating')), findsNothing);
      expect(find.text('3 trên 8'), findsNothing);
      expect(
        find.textContaining(RegExp(r'Chặng\s+\d+', caseSensitive: false)),
        findsNothing,
      );
      expect(lock, findsOneWidget);
    });

    testWidgets('chưa có ghi nhận: chỉ thấy thẻ khoá', (tester) async {
      await _pump(tester, const [], premium: false);
      expect(find.byKey(const Key('wr_chapters_empty')), findsNothing);
      expect(
        find.textContaining(RegExp(r'Chặng\s+\d+', caseSensitive: false)),
        findsNothing,
      );
      expect(lock, findsOneWidget);
    });

    testWidgets('đang tải quyền: chưa hiện thẻ khoá lẫn bản đọc', (
      tester,
    ) async {
      final c = Completer<WrEntitlement>();
      await _pump(tester, [
        for (var i = 0; i < 9; i++) _ep(i, 7),
      ], entitlement: () => c.future);
      expect(lock, findsNothing);
      expect(find.byKey(const Key('wr_chapters_card_ch1')), findsNothing);
      c.complete(_plan(true));
      await tester.pumpAndSettle();
      expect(lock, findsNothing);
      expect(find.byKey(const Key('wr_chapters_card_ch1')), findsOneWidget);
    });
  });

  group('bản Premium', () {
    testWidgets('không xuất hiện chữ Premium ở bất kỳ đâu trên màn Chặng', (
      tester,
    ) async {
      await _pump(tester, [for (var i = 0; i < 9; i++) _ep(i, 7)]);
      expect(find.byKey(const Key('wr_chapters_card_ch1')), findsOneWidget);
      expect(find.byKey(const Key('wr_chapters_locked')), findsNothing);
      expect(
        find.textContaining(RegExp('premium', caseSensitive: false)),
        findsNothing,
      );
    });

    testWidgets('bấm "Chưa đúng lắm" gọi onFixRequested', (tester) async {
      var called = 0;
      tester.view.physicalSize = const Size(1080, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            wrEpisodeHistoryProvider.overrideWith(
              (_) async => [for (var i = 0; i < 9; i++) _ep(i, 7)],
            ),
            wrSituationsProvider.overrideWith((_) async => _sits),
            wrEntitlementProvider.overrideWith(
              (_) => Future.value(_plan(true)),
            ),
          ],
          child: MaterialApp(
            home: WrChaptersScreen(onFixRequested: () => called++),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('wr_chapters_not_quite')));
      await tester.pumpAndSettle();

      expect(called, 1);
    });
  });
}
