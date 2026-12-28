// Tab Hành trình dẫn sang các màn theo loại và màn /wr/career-memory đầy đủ.
// Trong WrCareerMemoryScreen, mỗi nhóm danh sách áp dụng list_rule (tối đa 5 mục
// + nút Xem thêm/Thu gọn), bản miễn phí gom các tuần cũ vào một thẻ khoá.
//
// Run: flutter test test/features/wr_career_memory_preview_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workreflection_mobile/core/data/wr_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_episode_repository.dart';
import 'package:workreflection_mobile/core/data/wr_intelligence_repository.dart';
import 'package:workreflection_mobile/core/logic/wr_career_memory_rules.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';
import 'package:workreflection_mobile/core/models/wr_intelligence.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/core/theme/wr_tokens.dart';
import 'package:workreflection_mobile/core/widgets/wr_list_more.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_journey_screen.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';

import '../support/fake_wr_content_repository.dart';
import '../support/fake_wr_episode_repository.dart';
import '../support/fake_wr_intelligence_repository.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

List<CareerMemoryEvent> _events(int n) => [
  for (var i = 1; i <= n; i++)
    CareerMemoryEvent(
      id: 'e$i',
      userId: 'u1',
      behavior: 'insight',
      reflectionText: 'Mảnh ký ức số $i',
      createdAt: DateTime(2026, 7, 1).add(Duration(days: i)),
    ),
];

List<CareerMemoryEvent> _sameDayEvents(int n) => [
  for (var i = 1; i <= n; i++)
    CareerMemoryEvent(
      id: 'd$i',
      userId: 'u1',
      behavior: 'insight',
      reflectionText: 'Ghi nhận cùng ngày $i',
      createdAt: DateTime(2026, 7, 15, 9, i),
    ),
];

List<CareerMemoryEvent> _mixedEvents() => [
  for (var i = 1; i <= 5; i++)
    CareerMemoryEvent(
      id: 'i$i',
      userId: 'u1',
      behavior: 'insight',
      reflectionText: 'Nhận ra $i',
      createdAt: DateTime(2026, 7, 1).add(Duration(days: i)),
    ),
  for (var i = 1; i <= 2; i++)
    CareerMemoryEvent(
      id: 'd$i',
      userId: 'u1',
      behavior: 'decision',
      reflectionText: 'Quyết định $i',
      createdAt: DateTime(2026, 7, 10).add(Duration(days: i)),
    ),
];

Widget _wrap({
  required Widget home,
  required List<CareerMemoryEvent> events,
  bool premium = true,
  List<ReflectionEpisode> episodes = const [],
}) {
  final content = FakeWrContentRepository()..seedMemoryEvents(events);
  final episodeRepo = FakeWrEpisodeRepository()..seed(episodes);
  final intel = FakeWrIntelligenceRepository();
  if (premium) {
    intel.seedEntitlement(
      WrEntitlementRecord(userId: 'u1', plan: WrPlan.premium),
    );
  }

  final router = GoRouter(
    initialLocation: '/test',
    routes: [
      GoRoute(path: '/test', builder: (_, __) => home),
      GoRoute(
        path: '/wr/career-memory',
        builder: (_, s) =>
            WrCareerMemoryScreen(initialType: s.uri.queryParameters['type']),
      ),
      GoRoute(
        path: '/wr/paywall',
        builder: (_, __) => const Scaffold(body: Text('PaywallScreen')),
      ),
      GoRoute(
        path: '/wr/journey/narrative',
        builder: (_, __) => const Scaffold(body: Text('Narrative')),
      ),
      GoRoute(
        path: '/wr/discover',
        builder: (_, __) => const Scaffold(body: Text('DiscoverScreen')),
      ),
      GoRoute(
        path: '/wr/ask',
        builder: (_, __) => const Scaffold(body: Text('AskScreen')),
      ),
      GoRoute(
        path: '/wr/work-info',
        builder: (_, __) => const Scaffold(body: Text('WorkInfo')),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, __) => const Scaffold(body: Text('Profile')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      wrContentRepositoryProvider.overrideWithValue(content),
      wrIntelligenceRepositoryProvider.overrideWithValue(intel),
      wrEpisodeRepositoryProvider.overrideWithValue(episodeRepo),
      currentUserIdProvider.overrideWithValue('u1'),
    ],
    child: MaterialApp.router(
      builder: wrTextScaleBuilder,
      routerConfig: router,
    ),
  );
}

Future<void> _pumpTall(WidgetTester tester, Widget widget) async {
  tester.view.physicalSize = const Size(1080, 8000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(widget);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    WrTokens.setBrightness(Brightness.light);
  });

  group('Mảnh ký ức tự giải thích con số của mình', () {
    List<ReflectionEpisode> episodesFor({
      required int total,
      required int closed,
    }) => [
      for (var i = 1; i <= total; i++)
        ReflectionEpisode(
          id: 'ep$i',
          userId: 'u1',
          humanMoment: HumanMoment.confusion,
          state: i <= closed
              ? ExperienceState.integrated
              : ExperienceState.exploring,
          situationCode: 'C1-sit-01',
          openedAt: DateTime(2026, 8, 1).add(Duration(hours: i)),
          closedAt: DateTime(2026, 8, 1).add(Duration(hours: i)),
        ),
    ];

    testWidgets('cộng đúng Episode đã khép và dấu mốc thực hành', (
      tester,
    ) async {
      // 13 Episode đã khép + 8 dấu mốc = 21.
      await _pumpTall(
        tester,
        _wrap(
          home: const WrJourneyScreen(),
          events: _events(8),
          episodes: episodesFor(total: 15, closed: 13),
        ),
      );

      expect(
        find.descendant(
          of: find.byKey(const Key('wr_journey_tile_memory')),
          matching: find.text('21'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('wr_journey_tile_story')),
          matching: find.text('12'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('wr_journey_tile_milestone')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('wr_journey_tile_memory')));
      await tester.pumpAndSettle();

      expect(
        find.text('Bạn đã để lại 21 ghi nhận trên hành trình sự nghiệp.'),
        findsOneWidget,
        reason: 'phép cộng phải khớp dữ liệu thật của khách',
      );
      expect(
        find.byKey(const Key('wr_journey_memory_breakdown')),
        findsNothing,
      );
      expect(find.textContaining('Gồm 13 lần nhìn lại đã khép'), findsNothing);
    });

    testWidgets('chưa có dấu mốc nào thì không bịa vế thứ hai', (tester) async {
      await _pumpTall(
        tester,
        _wrap(
          home: const WrJourneyScreen(),
          events: const [],
          episodes: episodesFor(total: 6, closed: 6),
        ),
      );

      expect(
        find.descendant(
          of: find.byKey(const Key('wr_journey_tile_memory')),
          matching: find.text('6'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('dấu mốc thực hành'), findsNothing);
    });

    testWidgets('chưa có gì thì huy hiệu bằng 0', (tester) async {
      await _pumpTall(
        tester,
        _wrap(home: const WrJourneyScreen(), events: const []),
      );

      expect(
        find.byKey(const Key('wr_journey_memory_breakdown')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('wr_journey_tile_memory')),
          matching: find.text('0'),
        ),
        findsOneWidget,
      );
    });
  });

  group('Tab Hành trình — lối sang Ký ức nghề nghiệp', () {
    testWidgets('ô Ký ức nghề nghiệp đếm đủ 38 và mở màn đầy đủ', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(home: const WrJourneyScreen(), events: _events(38)),
      );

      expect(
        find.descendant(
          of: find.byKey(const Key('wr_journey_tile_memory')),
          matching: find.text('38'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('wr_journey_tile_memory')));
      await tester.pumpAndSettle();

      expect(
        find.text('Bạn đã để lại 38 ghi nhận trên hành trình sự nghiệp.'),
        findsOneWidget,
      );
    });

    testWidgets('bản miễn phí: tab vẫn mở sang màn Ký ức nghề nghiệp', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(
          home: const WrJourneyScreen(),
          events: _events(38),
          premium: false,
        ),
      );

      await tester.tap(find.byKey(const Key('wr_journey_tile_memory')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('wr_career_memory_lock')), findsOneWidget);
    });
  });

  group('WrCareerMemoryScreen', () {
    testWidgets('mỗi nhóm áp dụng list_rule 5 mục + Xem thêm / Thu gọn', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(home: const WrCareerMemoryScreen(), events: _sameDayEvents(8)),
      );

      expect(find.text('Ghi nhận cùng ngày 8'), findsOneWidget);
      expect(find.text('Ghi nhận cùng ngày 4'), findsOneWidget);
      expect(find.text('Ghi nhận cùng ngày 3'), findsNothing);
      expect(find.byType(WrListMoreButton), findsOneWidget);
      expect(find.text('Xem thêm 3 ghi nhận nữa'), findsOneWidget);

      await tester.tap(find.text('Xem thêm 3 ghi nhận nữa'));
      await tester.pumpAndSettle();

      expect(find.text('Ghi nhận cùng ngày 1'), findsOneWidget);
      expect(find.text('Thu gọn'), findsOneWidget);
    });

    testWidgets('đúng 5 mục cùng ngày thì không có nút Xem thêm', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(home: const WrCareerMemoryScreen(), events: _sameDayEvents(5)),
      );

      expect(find.text('Ghi nhận cùng ngày 1'), findsOneWidget);
      expect(find.byType(WrListMoreButton), findsNothing);
    });

    testWidgets('mỗi tuần một tiêu đề, rồi tới ngày', (tester) async {
      await _pumpTall(
        tester,
        _wrap(home: const WrCareerMemoryScreen(), events: _events(10)),
      );

      expect(find.text('THÁNG 7, 2026'), findsNothing);
      expect(find.textContaining('TUẦN 1 · '), findsOneWidget);
      expect(find.textContaining('TUẦN 2 · '), findsOneWidget);
      expect(find.text('Thứ Năm, 02/07'), findsOneWidget);
      expect(find.text('Thứ Bảy, 11/07'), findsOneWidget);
    });

    testWidgets('ngày không bị in lại trên từng dòng dưới tiêu đề ngày', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(home: const WrCareerMemoryScreen(), events: _events(1)),
      );

      expect(find.text('Thứ Năm, 02/07'), findsOneWidget);
      expect(find.text('02/07'), findsNothing);
    });

    testWidgets('hàng chip dựng từ loại thật có trong dữ liệu, nhiều trước', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(home: const WrCareerMemoryScreen(), events: _mixedEvents()),
      );

      expect(
        find.byKey(const Key('wr_career_memory_filter_bar')),
        findsOneWidget,
      );
      // Tìm trong hàng chip: tiêu đề mẫu cũng là "Nhận ra 5".
      Finder chip(String text) => find.descendant(
        of: find.byKey(const Key('wr_career_memory_filter_bar')),
        matching: find.text(text),
      );
      expect(chip('Tất cả 7'), findsOneWidget);
      expect(chip('Nhận ra 5'), findsOneWidget);
      expect(chip('Quyết định 2'), findsOneWidget);
      expect(find.textContaining('KỸ NĂNG'), findsNothing);
    });

    testWidgets('chọn một loại thì chỉ còn mục thuộc loại đó', (tester) async {
      await _pumpTall(
        tester,
        _wrap(home: const WrCareerMemoryScreen(), events: _mixedEvents()),
      );

      await tester.tap(
        find.byKey(const Key('wr_career_memory_filter_QUYẾT ĐỊNH')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Quyết định 1'), findsOneWidget);
      expect(find.text('Nhận ra 1'), findsNothing);
      expect(find.text('2 ghi nhận · quyết định'), findsOneWidget);
    });

    testWidgets('mọi chip vẫn còn sau khi lọc — luôn có đường quay lại', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(home: const WrCareerMemoryScreen(), events: _mixedEvents()),
      );

      await tester.tap(
        find.byKey(const Key('wr_career_memory_filter_QUYẾT ĐỊNH')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nhận ra 5'), findsOneWidget);
      expect(find.text('Tất cả 7'), findsOneWidget);
    });

    testWidgets('bấm lại chip đang chọn thì bỏ lọc', (tester) async {
      await _pumpTall(
        tester,
        _wrap(home: const WrCareerMemoryScreen(), events: _mixedEvents()),
      );

      final chip = find.byKey(const Key('wr_career_memory_filter_QUYẾT ĐỊNH'));
      await tester.tap(chip);
      await tester.pumpAndSettle();
      await tester.tap(chip);
      await tester.pumpAndSettle();

      expect(
        find.text('Bạn đã để lại 7 ghi nhận trên hành trình sự nghiệp.'),
        findsOneWidget,
      );
      expect(find.text('Nhận ra 1'), findsOneWidget);
    });

    testWidgets('chỉ một loại thì không dựng hàng chip', (tester) async {
      await _pumpTall(
        tester,
        _wrap(home: const WrCareerMemoryScreen(), events: _events(6)),
      );

      expect(
        find.byKey(const Key('wr_career_memory_filter_bar')),
        findsNothing,
      );
    });

    testWidgets('bản miễn phí: tuần cũ gom vào thẻ khoá, vẫn giữ tổng số', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(
          home: const WrCareerMemoryScreen(),
          events: _events(38),
          premium: false,
        ),
      );

      expect(find.byKey(const Key('wr_career_memory_lock')), findsOneWidget);
      expect(find.byKey(const Key('wr_career_memory_unlock')), findsOneWidget);
      expect(
        find.textContaining('ghi nhận trước đó trong hành trình của bạn.'),
        findsOneWidget,
      );
      expect(find.textContaining('Bản đầy đủ mở lại'), findsNothing);
      expect(
        find.text('Bạn đã để lại 38 ghi nhận trên hành trình sự nghiệp.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('wr_career_memory_unlock')));
      await tester.pumpAndSettle();
      expect(find.text('PaywallScreen'), findsOneWidget);
    });

    testWidgets('bản miễn phí: INSIGHT tuần này vẫn khoá, có nhãn Premium', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(
          home: const WrCareerMemoryScreen(),
          premium: false,
          events: [
            CareerMemoryEvent(
              id: 'ci1',
              userId: 'u1',
              behavior: kInsightBehavior,
              reflectionText: 'Câu insight bí mật',
              createdAt: DateTime.now(),
            ),
          ],
        ),
      );

      expect(find.textContaining('Câu insight bí mật'), findsNothing);
      expect(find.text('Nội dung đã khoá'), findsOneWidget);
      expect(
        find.byKey(const Key('wr_journey_insight_premium_tag')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('wr_career_memory_lock')), findsOneWidget);
    });

    testWidgets('chưa có mảnh nào thì nói rõ, không để trang trắng', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(home: const WrCareerMemoryScreen(), events: const []),
      );

      expect(find.byKey(const Key('wr_career_memory_empty')), findsOneWidget);
    });

    testWidgets(
      'JRN-1: danh sách đã lọc theo loại ẩn nhãn loại, chỉ hiện ngày; danh sách trộn giữ nhãn loại',
      (tester) async {
        final now = DateTime.now();
        final ep = ReflectionEpisode(
          id: 'ep-jrn1',
          userId: 'u1',
          humanMoment: HumanMoment.confusion,
          state: ExperienceState.integrated,
          situationCode: 'C2-01',
          openedAt: now,
          closedAt: now,
        );

        // Đã lọc theo 1 loại (Cột mốc — lượt đầu tiên)
        await _pumpTall(
          tester,
          _wrap(
            home: const WrCareerMemoryScreen(initialType: 'milestone'),
            events: const [],
            episodes: [ep],
          ),
        );
        expect(find.text('CỘT MỐC'), findsNothing);
        expect(find.text('Hôm nay'), findsOneWidget);

        // Đã lọc theo Chủ đề
        await _pumpTall(
          tester,
          _wrap(
            home: const WrCareerMemoryScreen(initialType: 'theme'),
            events: [
              CareerMemoryEvent(
                id: 'th1',
                userId: 'u1',
                behavior: kThemeBehavior,
                themeId: 'u-1',
                reflectionText: 'Bắt đầu thực hành · Chủ đề bạn tự thêm',
                createdAt: now,
              ),
            ],
          ),
        );
        expect(find.text('CHỦ ĐỀ'), findsNothing);
        expect(find.text('Hôm nay'), findsOneWidget);

        // Đã lọc theo Câu chuyện (lượt thứ 2)
        await _pumpTall(
          tester,
          _wrap(
            home: const WrCareerMemoryScreen(initialType: 'story'),
            events: const [],
            episodes: [
              ReflectionEpisode(
                id: 'ep-old',
                userId: 'u1',
                humanMoment: HumanMoment.confusion,
                state: ExperienceState.integrated,
                openedAt: now.subtract(const Duration(days: 1)),
                closedAt: now.subtract(const Duration(days: 1)),
              ),
              ep,
            ],
          ),
        );
        expect(find.text('CÂU CHUYỆN'), findsNothing);
        expect(find.text('Hôm nay'), findsOneWidget);

        // Danh sách trộn (Ký ức nghề nghiệp): VẪN hiện nhãn loại
        await _pumpTall(
          tester,
          _wrap(
            home: const WrCareerMemoryScreen(),
            events: [
              CareerMemoryEvent(
                id: 'th1',
                userId: 'u1',
                behavior: kThemeBehavior,
                themeId: 'u-1',
                reflectionText: 'Bắt đầu thực hành · Chủ đề bạn tự thêm',
                createdAt: now,
              ),
            ],
            episodes: [ep],
          ),
        );
        expect(find.text('CỘT MỐC'), findsOneWidget);
        expect(find.text('CHỦ ĐỀ'), findsOneWidget);
      },
    );

    testWidgets(
      'hai nhóm thời gian giữ trạng thái mở rộng độc lập (list_max = 5)',
      (tester) async {
        final events = [
          for (var i = 1; i <= 6; i++)
            CareerMemoryEvent(
              id: 'a$i',
              userId: 'u1',
              behavior: 'insight',
              reflectionText: 'Ngày A $i',
              createdAt: DateTime(2026, 7, 20, 9, i),
            ),
          for (var i = 1; i <= 7; i++)
            CareerMemoryEvent(
              id: 'b$i',
              userId: 'u1',
              behavior: 'insight',
              reflectionText: 'Ngày B $i',
              createdAt: DateTime(2026, 7, 10, 9, i),
            ),
        ];

        await _pumpTall(
          tester,
          _wrap(home: const WrCareerMemoryScreen(), events: events),
        );

        expect(find.text('Xem thêm 1 ghi nhận nữa'), findsOneWidget);
        expect(find.text('Xem thêm 2 ghi nhận nữa'), findsOneWidget);
        expect(find.text('Ngày A 1'), findsNothing);
        expect(find.text('Ngày B 1'), findsNothing);

        await tester.tap(find.text('Xem thêm 1 ghi nhận nữa'));
        await tester.pumpAndSettle();

        expect(find.text('Ngày A 1'), findsOneWidget);
        expect(find.text('Ngày B 1'), findsNothing);
        expect(find.text('Thu gọn'), findsOneWidget);
        expect(find.text('Xem thêm 2 ghi nhận nữa'), findsOneWidget);
      },
    );
  });
}
