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

      expect(find.byType(WrCareerMemoryScreen), findsOneWidget);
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

    List<CareerMemoryEvent> daysAgo(List<int> days) => [
      for (final d in days)
        CareerMemoryEvent(
          id: 'a$d',
          userId: 'u1',
          behavior: 'decision',
          reflectionText: 'Cách đây $d ngày',
          createdAt: DateTime.now().subtract(Duration(days: d)),
        ),
    ];

    testWidgets('Premium: "7 ngày gần đây" và "Trước đó", mỗi nhóm tối đa 5', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(
          home: const WrCareerMemoryScreen(),
          events: daysAgo([0, 1, 7, 8, 9, 10, 11, 12, 13]),
        ),
      );

      expect(find.text('7 ngày gần đây'), findsOneWidget);
      expect(find.text('Trước đó'), findsOneWidget);
      final recent = find.byKey(const Key('wr_career_memory_recent'));
      final older = find.byKey(const Key('wr_career_memory_older'));
      Finder inside(Finder box, String text) =>
          find.descendant(of: box, matching: find.text(text));
      expect(inside(recent, 'Cách đây 7 ngày'), findsOneWidget);
      expect(inside(recent, 'Hôm qua'), findsOneWidget);
      expect(inside(older, 'Cách đây 8 ngày'), findsOneWidget);
      expect(inside(older, 'Cách đây 13 ngày'), findsNothing);
      expect(inside(older, 'Xem thêm 1 ghi nhận nữa'), findsOneWidget);
      expect(find.byKey(const Key('wr_career_memory_lock')), findsNothing);
      // Bản mẫu không có hàng lọc theo loại.
      expect(find.textContaining('Tất cả'), findsNothing);
    });

    testWidgets('Free: phần gần đây đọc đủ, "Trước đó" gom vào thẻ khoá', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(
          home: const WrCareerMemoryScreen(),
          events: daysAgo([0, 3, 8, 20, 40]),
          premium: false,
        ),
      );

      expect(find.text('Cách đây 3 ngày'), findsOneWidget);
      expect(find.text('Cách đây 8 ngày'), findsNothing);
      expect(find.textContaining('Còn 3 ghi nhận trước đó'), findsOneWidget);
      await tester.tap(find.byKey(const Key('wr_career_memory_unlock')));
      await tester.pumpAndSettle();
      expect(find.text('PaywallScreen'), findsOneWidget);
    });

    testWidgets('Free: ô riêng lẻ (Cột mốc) xem đủ, kể cả mục cũ', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(
          home: const WrCareerMemoryScreen(initialType: 'milestone'),
          premium: false,
          events: [
            for (final d in [1, 60])
              CareerMemoryEvent(
                id: 'm$d',
                userId: 'u1',
                behavior: kLearningBehavior,
                reflectionText: 'Cột mốc $d',
                createdAt: DateTime.now().subtract(Duration(days: d)),
              ),
          ],
        ),
      );

      expect(find.text('Cột mốc 1'), findsOneWidget);
      expect(find.text('Cột mốc 60'), findsOneWidget);
      expect(find.byKey(const Key('wr_career_memory_lock')), findsNothing);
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
        CareerMemoryEvent at(String name, int i, Duration ago) =>
            CareerMemoryEvent(
              id: '$name$i',
              userId: 'u1',
              behavior: 'insight',
              reflectionText: 'Ngày $name $i',
              createdAt: DateTime.now().subtract(ago - Duration(minutes: i)),
            );
        final events = [
          for (var i = 1; i <= 6; i++) at('A', i, const Duration(days: 2)),
          for (var i = 1; i <= 7; i++) at('B', i, const Duration(days: 20)),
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
