// Tab Hành trình & Ký ức nghề nghiệp theo bản mẫu v568.
//
// Trên tab: hero → lưới 2×2 + thẻ rộng Ký ức nghề nghiệp (WrTileGrid) →
// thẻ Diễn biến (Nhìn lại dòng thời gian) → thẻ Tiếp nối (Mang về Hôm nay).
//
// Run: flutter test test/features/wr_journey_v47_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workreflection_mobile/core/data/wr_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_episode_repository.dart';
import 'package:workreflection_mobile/core/data/wr_intelligence_repository.dart';
import 'package:workreflection_mobile/core/l10n/wr_tr.dart';
import 'package:workreflection_mobile/core/logic/wr_career_memory_rules.dart';
import 'package:workreflection_mobile/core/logic/wr_dominant_need.dart';
import 'package:workreflection_mobile/core/logic/wr_gap_matrix.dart'
    show kWrDimensionQuestion;
import 'package:workreflection_mobile/core/logic/wr_thresholds.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';
import 'package:workreflection_mobile/core/models/wr_intelligence.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/core/theme/wr_tokens.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_journey_screen.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';

import '../support/fake_wr_content_repository.dart';
import '../support/fake_wr_episode_repository.dart';
import '../support/fake_wr_intelligence_repository.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

/// Một thời điểm chắc chắn nằm trong tuần hiện tại (tuần bắt đầu Thứ Hai).
DateTime _thisWeek() {
  final now = DateTime.now();
  final back = now.subtract(const Duration(hours: 1));
  return back.weekday == DateTime.sunday && now.weekday == DateTime.monday
      ? now
      : back;
}

/// Một thời điểm chắc chắn nằm ở tuần cũ.
DateTime _olderWeek() => DateTime.now().subtract(const Duration(days: 14));

CareerMemoryEvent _event({
  required String id,
  String? behavior,
  String? reflectionText,
  String? themeId,
  DateTime? createdAt,
}) => CareerMemoryEvent(
  id: id,
  userId: 'u1',
  behavior: behavior,
  reflectionText: reflectionText,
  themeId: themeId,
  createdAt: createdAt ?? _thisWeek(),
);

CareerMemoryEvent _learning(String id, String text, {DateTime? at}) => _event(
  id: id,
  behavior: kLearningBehavior,
  reflectionText: text,
  createdAt: at,
);

Widget _wrap({
  Widget home = const WrJourneyScreen(),
  List<CareerMemoryEvent> events = const [],
  List<ReflectionEpisode> episodes = const [],
  List<PracticeTheme> themes = const [],
  bool premium = false,
}) {
  final content = FakeWrContentRepository()..seedMemoryEvents(events);
  final episodeRepo = FakeWrEpisodeRepository()..seed(episodes);
  final intel = FakeWrIntelligenceRepository()..seedPracticeThemes(themes);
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
        path: '/home',
        builder: (_, __) => const Scaffold(body: Text('HOME')),
      ),
      GoRoute(
        path: '/wr/paywall',
        builder: (_, s) =>
            Scaffold(body: Text('PAYWALL ${s.uri.queryParameters['trigger']}')),
      ),
      GoRoute(
        path: '/wr/career-memory',
        builder: (_, s) {
          final type = s.uri.queryParameters['type'];
          return Scaffold(
            body: Text(type == null ? 'CAREER_MEMORY' : 'CAREER_MEMORY $type'),
          );
        },
      ),
      GoRoute(
        path: '/wr/ask',
        builder: (_, __) => const Scaffold(body: Text('ASK')),
      ),
      GoRoute(
        path: '/wr/chapters',
        builder: (_, __) => const Scaffold(body: Text('NARRATIVE')),
      ),
      GoRoute(
        path: '/wr/timeline-read',
        builder: (_, __) => const Scaffold(body: Text('NARRATIVE')),
      ),
      GoRoute(
        path: '/wr/episode/:id',
        builder: (_, s) =>
            Scaffold(body: Text('EPISODE ${s.pathParameters['id']}')),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, __) => const Scaffold(body: Text('PROFILE')),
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
  tester.view.physicalSize = const Size(1080, 6000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(widget);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

double _top(WidgetTester tester, Finder f) => tester.getTopLeft(f).dy;

void main() {
  setUp(() {
    WrTokens.setBrightness(Brightness.light);
  });

  // ───────────────────────────────────────────────────────────────────────────
  // Bố cục v568
  // ───────────────────────────────────────────────────────────────────────────

  group('Bố cục v568', () {
    testWidgets('hero → lưới 5 ô → Diễn biến → Tiếp nối', (tester) async {
      await _pumpTall(
        tester,
        _wrap(events: [_learning('l1', 'Hỏi rõ trước khi nhận việc')]),
      );

      final hero = _top(tester, find.byKey(const Key('wr_journey_hero')));
      final grid = _top(tester, find.byKey(const Key('wr_journey_tile_story')));
      final memory = _top(
        tester,
        find.byKey(const Key('wr_journey_tile_memory')),
      );
      final narrative = _top(
        tester,
        find.byKey(const Key('wr_journey_chapters_card')),
      );
      final carry = _top(
        tester,
        find.byKey(const Key('wr_journey_continue_card')),
      );

      expect(hero, lessThan(grid));
      expect(grid, lessThan(memory));
      expect(memory, lessThan(narrative));
      expect(narrative, lessThan(carry));

      expect(find.text('Hành trình'), findsOneWidget);
      expect(
        find.text('Nhìn lại để thấy bạn đã thực sự đi qua những điều gì.'),
        findsOneWidget,
      );
      expect(find.text('Câu chuyện'), findsOneWidget);
      expect(find.text('Cột mốc'), findsOneWidget);
      expect(find.text('Chủ đề đã gọi tên'), findsOneWidget);
      expect(find.text('Điều đã giữ lại'), findsOneWidget);
      expect(find.text('Ký ức nghề nghiệp'), findsOneWidget);
      expect(find.text('Nhìn lại dòng thời gian'), findsOneWidget);
      expect(find.text('TIẾP NỐI'), findsOneWidget);
    });

    for (final premium in const [false, true]) {
      testWidgets(
        '${premium ? 'Premium' : 'Free'}: các khối cũ đã bỏ không còn trên tab',
        (tester) async {
          await _pumpTall(
            tester,
            _wrap(
              premium: premium,
              events: [
                for (var i = 0; i < 6; i++)
                  _event(id: 'e$i', reflectionText: 'Ghi chú $i'),
              ],
            ),
          );

          for (final key in const [
            'wr_journey_growth_opportunity',
            'wr_journey_growth_opportunity_lock',
            'wr_journey_discover_row',
            'wr_journey_memory_breakdown',
            'wr_journey_work_info_row',
            'wr_journey_memory_lock',
            'wr_journey_ask_card',
            'wr_journey_memory_see_all',
          ]) {
            expect(
              find.byKey(Key(key), skipOffstage: false),
              findsNothing,
              reason: '$key đã bỏ',
            );
          }
          expect(find.text('Xem trong Hiểu mình'), findsNothing);
          expect(find.text('CAREER MEMORY'), findsNothing);
        },
      );
    }

    testWidgets('bấm từng ô trên lưới mở đúng màn lọc / Ký ức nghề nghiệp', (
      tester,
    ) async {
      final cases = <(String key, String expected)>[
        ('wr_journey_tile_story', 'CAREER_MEMORY story'),
        ('wr_journey_tile_milestone', 'CAREER_MEMORY milestone'),
        ('wr_journey_tile_theme', 'CAREER_MEMORY theme'),
        ('wr_journey_tile_insight', 'CAREER_MEMORY insight'),
        ('wr_journey_tile_memory', 'CAREER_MEMORY'),
      ];

      for (final (key, expected) in cases) {
        await _pumpTall(tester, _wrap());
        await _tap(tester, find.byKey(Key(key)));
        expect(find.text(expected), findsOneWidget, reason: key);
      }
    });
  });

  // ───────────────────────────────────────────────────────────────────────────
  // Ký ức nghề nghiệp & loại mốc
  // ───────────────────────────────────────────────────────────────────────────

  group('Ký ức nghề nghiệp', () {
    testWidgets('huy hiệu trên lưới đếm mọi ghi nhận; màn chi tiết hiện đủ', (
      tester,
    ) async {
      final base = _thisWeek();
      final events = [
        for (var i = 0; i < 6; i++)
          _event(
            id: 'e$i',
            reflectionText: 'Ghi chú $i',
            createdAt: base.subtract(Duration(minutes: i)),
          ),
      ];
      await _pumpTall(tester, _wrap(events: events));
      expect(
        find.descendant(
          of: find.byKey(const Key('wr_journey_tile_memory')),
          matching: find.text('6'),
        ),
        findsOneWidget,
      );

      await _pumpTall(
        tester,
        _wrap(
          home: const WrCareerMemoryScreen(),
          events: events,
          premium: true,
        ),
      );
      expect(
        find.text('Bạn đã để lại 6 ghi nhận trên hành trình sự nghiệp.'),
        findsOneWidget,
      );
      expect(find.text('Ghi chú 0'), findsOneWidget);
      expect(find.text('Xem thêm 1 ghi nhận nữa'), findsOneWidget);
    });

    testWidgets('chưa có gì: thẻ trống trên màn Ký ức nghề nghiệp', (
      tester,
    ) async {
      await _pumpTall(tester, _wrap(home: const WrCareerMemoryScreen()));

      expect(find.byKey(const Key('wr_career_memory_empty')), findsOneWidget);
      expect(
        find.textContaining('Nhật ký sự nghiệp của bạn chưa có ghi nhận nào'),
        findsOneWidget,
      );
    });

    testWidgets('mốc Episode mở ra có lối xem chi tiết lần nhìn lại đó', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(
          home: const WrCareerMemoryScreen(),
          premium: true,
          episodes: [
            ReflectionEpisode(
              id: 'ep-1',
              userId: 'u1',
              humanMoment: HumanMoment.confusion,
              state: ExperienceState.integrated,
              draftMeaning: 'Mình cần hỏi rõ hơn.',
              openedAt: _thisWeek(),
              closedAt: _thisWeek(),
            ),
          ],
        ),
      );

      expect(find.text('Mình cần hỏi rõ hơn.'), findsOneWidget);
      expect(find.text('Xem chi tiết'), findsNothing);
      await _tap(tester, find.text('Mình cần hỏi rõ hơn.'));
      expect(find.text('Xem chi tiết'), findsOneWidget);

      await _tap(tester, find.text('Xem chi tiết'));
      expect(find.text('EPISODE ep-1'), findsOneWidget);
    });
  });

  // ───────────────────────────────────────────────────────────────────────────
  // Nội dung các loại mốc mới trên dòng thời gian
  // ───────────────────────────────────────────────────────────────────────────

  group('Nội dung các loại mốc mới', () {
    testWidgets('Cột mốc lần đầu thử: tên chủ đề lấy từ thư viện chủ đề', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(
          home: const WrCareerMemoryScreen(),
          premium: true,
          themes: const [
            PracticeTheme(themeId: 'pt-x', title: 'Dám lên tiếng'),
          ],
          events: [
            _event(
              id: 'm1',
              behavior: kMilestoneBehavior,
              themeId: 'pt-x',
              reflectionText: 'Tên cũ đã đóng băng',
            ),
          ],
        ),
      );

      expect(find.text('Dám lên tiếng'), findsOneWidget);
      expect(
        find.textContaining('Lần đầu thử một cách khác: '),
        findsNothing,
      );
      expect(find.textContaining('Tên cũ đã đóng băng'), findsNothing);
    });

    testWidgets('bài học vừa ghi: tiêu đề cố định và nội dung người dùng', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(
          home: const WrCareerMemoryScreen(),
          premium: true,
          events: [_learning('l1', 'Hỏi rõ trước khi nhận việc')],
        ),
      );

      expect(find.text('Bạn vừa học được điều hữu ích'), findsOneWidget);
      expect(find.text('Hỏi rõ trước khi nhận việc'), findsOneWidget);
    });

    testWidgets('bước thực hành xong: tiêu đề sạch, chủ đề ở phụ đề, nhãn THỰC HÀNH', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(
          home: const WrCareerMemoryScreen(),
          premium: true,
          events: [
            _event(
              id: 'p1',
              behavior: 'practice_step_done',
              reflectionText:
                  'Dám lên tiếng · Nhận diện: Quan sát lúc muốn im lặng',
            ),
          ],
        ),
      );

      expect(find.text('Quan sát lúc muốn im lặng'), findsOneWidget);
      expect(find.text('Dám lên tiếng'), findsOneWidget);
      expect(find.text('THỰC HÀNH'), findsOneWidget);
      expect(find.textContaining('Thực hành: '), findsNothing);
      expect(find.textContaining('Bạn đã thử: '), findsNothing);
      expect(find.textContaining('Nhận diện:'), findsNothing);
    });

    test('practice_step_done không lặp hành động và legacy career_theme bỏ tiền tố', () {
      final entries = buildJourneyEntries(
        episodes: const [],
        situationLabels: const {},
        events: [
          _event(
            id: 'p-theme',
            behavior: 'practice_step_done',
            reflectionText:
                'Dám lên tiếng · Nhận diện: Quan sát lúc muốn im lặng',
          ),
          _event(
            id: 'p-single',
            behavior: 'practice_step_done',
            reflectionText: 'Hỏi rõ kỳ vọng',
          ),
          _event(
            id: 'p-same',
            behavior: 'practice_step_done',
            reflectionText: 'Hỏi rõ · Thử: Hỏi rõ',
          ),
          CareerMemoryEvent(
            id: 't-legacy',
            userId: 'u1',
            behavior: kThemeBehavior,
            humanNeed: HumanNeed.ketNoi,
            createdAt: _thisWeek(),
          ),
        ],
      );

      final withTheme = entries.firstWhere((e) => e.title == 'Quan sát lúc muốn im lặng');
      expect(withTheme.subtitle, 'Dám lên tiếng');
      expect(withTheme.title, isNot(contains('Thực hành: ')));

      final single = entries.firstWhere((e) => e.title == 'Hỏi rõ kỳ vọng');
      expect(single.subtitle, isNull);

      final same = entries.firstWhere((e) => e.title == 'Hỏi rõ');
      expect(same.subtitle, isNull);

      final legacyTheme = entries.firstWhere((e) => e.kind == JourneyEntryKind.theme);
      expect(legacyTheme.title, isNot(startsWith('Chủ đề mới xuất hiện: ')));
      expect(legacyTheme.title, needSeekingLabel(HumanNeed.ketNoi));
    });

    test('emotionLabel map đủ 6 Mood, 6 mã spec, 3 energy và không lộ mã thô', () {
      final prevEn = wrEnglish;
      addTearDown(() => wrEnglish = prevEn);

      const moodCases = <(String raw, String vi, String en)>[
        ('stressed', 'Căng thẳng', 'Tense'),
        ('cang_thang', 'Căng thẳng', 'Tense'),
        ('tired', 'Mệt mỏi', 'Drained'),
        ('can_pin', 'Mệt mỏi', 'Drained'),
        ('foggy', 'Mơ hồ', 'Unclear'),
        ('chenh_venh', 'Mơ hồ', 'Unclear'),
        ('outofsync', 'Lệch nhịp', 'Out of sync'),
        ('lech_nhip', 'Lệch nhịp', 'Out of sync'),
        ('okay', 'Khá ổn', 'Doing okay'),
        ('on_ap', 'Khá ổn', 'Doing okay'),
        ('happy', 'Đang vui', 'Feeling good'),
        ('hao_hung', 'Đang vui', 'Feeling good'),
        ('low', 'Mệt mỏi', 'Drained'),
        ('ok', 'Ổn', 'Okay'),
        ('good', 'Vui', 'Good'),
      ];

      wrEnglish = false;
      for (final (raw, vi, _) in moodCases) {
        final label = emotionLabel(raw);
        expect(label, vi, reason: 'VI $raw');
        expect(label, isNot(raw), reason: 'VI leak $raw');
      }
      expect(emotionLabel('unknown_token'), 'Ghi chú');
      expect(emotionLabel(null), 'Ghi chú');
      expect(emotionLabel(''), 'Ghi chú');

      wrEnglish = true;
      for (final (raw, _, en) in moodCases) {
        final label = emotionLabel(raw);
        expect(label, en, reason: 'EN $raw');
        expect(label, isNot(raw), reason: 'EN leak $raw');
      }
      expect(emotionLabel('unknown_token'), 'Note');
      expect(emotionLabel(null), 'Note');
      expect(emotionLabel(''), 'Note');

      // Không rò rỉ trong buildJourneyEntries khi không có reflectionText.
      wrEnglish = false;
      final leaked = buildJourneyEntries(
        episodes: const [],
        situationLabels: const {},
        events: [
          CareerMemoryEvent(
            id: 'em-1',
            userId: 'u1',
            emotion: 'stressed',
            createdAt: _thisWeek(),
          ),
          CareerMemoryEvent(
            id: 'em-2',
            userId: 'u1',
            emotion: 'on_ap',
            createdAt: _thisWeek(),
          ),
          CareerMemoryEvent(
            id: 'em-3',
            userId: 'u1',
            emotion: 'unknown_token',
            createdAt: _thisWeek(),
          ),
        ],
      );
      expect(leaked.map((e) => e.title), containsAll(['Căng thẳng', 'Khá ổn', 'Ghi chú']));
      expect(leaked.map((e) => e.title), isNot(contains('stressed')));
      expect(leaked.map((e) => e.title), isNot(contains('on_ap')));
      expect(leaked.map((e) => e.title), isNot(contains('unknown_token')));
    });
  });

  // ───────────────────────────────────────────────────────────────────────────
  // INSIGHT chỉ Premium & STORY
  // ───────────────────────────────────────────────────────────────────────────

  group('Khoá INSIGHT & nhãn STORY trên Ký ức nghề nghiệp', () {
    CareerMemoryEvent insight() => _event(
      id: 'i1',
      behavior: kInsightBehavior,
      reflectionText: 'Câu insight bí mật',
    );

    testWidgets(
      'Free: INSIGHT khoá, có nhãn Premium, bấm mở paywall ai_insight',
      (tester) async {
        await _pumpTall(
          tester,
          _wrap(home: const WrCareerMemoryScreen(), events: [insight()]),
        );

        expect(
          find.byKey(const Key('wr_journey_insight_premium_tag')),
          findsOneWidget,
        );
        expect(find.text('Nội dung đã khoá'), findsOneWidget);
        await _tap(tester, find.text('Nội dung đã khoá'));
        expect(find.text('PAYWALL ai_insight'), findsOneWidget);
        expect(find.textContaining('Câu insight bí mật'), findsNothing);
      },
    );

    testWidgets('Premium: INSIGHT đọc được, vẫn mang nhãn Premium', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(
          home: const WrCareerMemoryScreen(),
          events: [insight()],
          premium: true,
        ),
      );

      expect(find.text('Điều đang lặp lại'), findsOneWidget);
      expect(
        find.byKey(const Key('wr_journey_insight_premium_tag')),
        findsOneWidget,
      );
      expect(find.text('Câu insight bí mật'), findsOneWidget);
    });

    testWidgets('STORY mang nhãn "CÂU CHUYỆN" ở Ký ức nghề nghiệp', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(
          home: const WrCareerMemoryScreen(),
          premium: true,
          episodes: [
            for (final (id, at) in [
              ('ep1', _olderWeek()),
              ('ep2', _thisWeek()),
            ])
              ReflectionEpisode(
                id: id,
                userId: 'u1',
                humanMoment: HumanMoment.confusion,
                state: ExperienceState.integrated,
                situationCode: 'C1-sit-01',
                openedAt: at,
                closedAt: at,
              ),
          ],
        ),
      );
      expect(find.text('CÂU CHUYỆN'), findsOneWidget);
    });
  });

  // ───────────────────────────────────────────────────────────────────────────
  // Diễn biến & Tiếp nối (ảnh 28)
  // ───────────────────────────────────────────────────────────────────────────

  group('Diễn biến và Tiếp nối', () {
    for (final premium in const [false, true]) {
      testWidgets(
        '${premium ? 'Premium' : 'Free'}: thẻ Diễn biến mở Nhìn lại dòng thời gian',
        (tester) async {
          await _pumpTall(tester, _wrap(premium: premium));

          expect(find.text('Nhìn lại dòng thời gian'), findsOneWidget);
          // Màn chặng là Premium: bản miễn phí thấy nhãn ngay trên thẻ,
          // bản Premium thì 0 chữ Premium.
          expect(
            find.byKey(const Key('wr_journey_chapters_premium')),
            premium ? findsNothing : findsOneWidget,
          );
          if (premium) {
            expect(
              find.textContaining(RegExp('premium', caseSensitive: false)),
              findsNothing,
            );
          } else {
            expect(
              find.descendant(
                of: find.byKey(const Key('wr_journey_chapters_card')),
                matching: find.text('Premium'),
              ),
              findsOneWidget,
            );
          }
          await _tap(tester, find.byKey(const Key('wr_journey_chapters_card')));
          expect(find.text('NARRATIVE'), findsOneWidget);
        },
      );
    }

    testWidgets(
      'thẻ Tiếp nối mở tấm trượt Mang về Hôm nay, chọn mục về /home',
      (tester) async {
        await _pumpTall(
          tester,
          _wrap(events: [_learning('l1', 'Hỏi rõ trước khi nhận việc')]),
        );

        await _tap(tester, find.byKey(const Key('wr_journey_continue_card')));
        expect(find.text('Mang về Hôm nay'), findsOneWidget);
        expect(find.text('Bạn vừa học được điều hữu ích'), findsOneWidget);

        await _tap(tester, find.text('Bạn vừa học được điều hữu ích'));
        expect(find.text('HOME'), findsOneWidget);
      },
    );
  });

  // ───────────────────────────────────────────────────────────────────────────
  // Luật thuần
  // ───────────────────────────────────────────────────────────────────────────

  group('buildJourneyEntries / groupJourneyByWeekAndDay', () {
    test(
      'Cột mốc không tra được tên chủ đề thì không để dấu hai chấm treo',
      () {
        final entries = buildJourneyEntries(
          episodes: const [],
          events: [
            _event(id: 'm1', behavior: kMilestoneBehavior, themeId: 'pt-gone'),
          ],
          situationLabels: const {},
        );
        expect(entries.single.title, 'Lần đầu thử một cách khác');
      },
    );

    test('mốc giờ UTC được xếp theo ngày giờ máy', () {
      final utc = DateTime.utc(2026, 10, 4, 22);
      JourneyEntry entry(DateTime at) => JourneyEntry(
        at: at,
        label: 'X',
        title: 'T',
        color: const Color(0xFF000000),
      );
      final now = DateTime(2026, 10, 20);
      final fromUtc = groupJourneyByWeekAndDay([entry(utc)], now: now);
      final fromLocal = groupJourneyByWeekAndDay([
        entry(utc.toLocal()),
      ], now: now);
      expect(fromUtc.single.label, fromLocal.single.label);
      expect(
        fromUtc.single.weeks.single.label,
        fromLocal.single.weeks.single.label,
      );
      expect(
        fromUtc.single.weeks.single.days.single.label,
        fromLocal.single.weeks.single.days.single.label,
      );
    });

    test('JRN-2: loại bỏ toàn bộ tiền tố bị cấm khỏi tiêu đề', () {
      expect(cleanJourneyTitle('Lần nhìn lại: Họp bị ngắt lời'), 'Họp bị ngắt lời');
      expect(
        cleanJourneyTitle('Lần đầu thử một cách khác: Dám lên tiếng'),
        'Dám lên tiếng',
      );
      expect(
        cleanJourneyTitle('Bắt đầu thực hành: Hỏi rõ kỳ vọng'),
        'Hỏi rõ kỳ vọng',
      );
      expect(
        cleanJourneyTitle('Thử khác đi: bị ngắt lời giữa chừng'),
        'bị ngắt lời giữa chừng',
      );
    });

    test(
      'Chủ đề đã gọi tên gồm đủ 3 đường sinh (lặp >= 3 trong 30 ngày, khoảng trống ma trận, tự thêm) và không nhân đôi event',
      () {
        final now = DateTime(2026, 12, 28, 10);
        const sitRepeat = WrSituation(
          code: 'C2-01',
          text: 'Tôi bị ngắt lời giữa cuộc họp',
          ptitle: 'Lên tiếng khi bị ngắt lời',
          scaDimension: ScaDimension.c2,
          wave: 1,
        );
        const sitP = WrSituation(
          code: 'P-01',
          text: 'Tôi hoàn thành việc khó',
          scaDimension: ScaDimension.pAchieve,
          groupCode: 'P',
          wave: 1,
        );
        const sitN = WrSituation(
          code: 'N-01',
          text: 'Tôi đang nghĩ về hướng đi',
          scaDimension: ScaDimension.a1,
          groupCode: 'N',
          wave: 1,
        );

        ReflectionEpisode ep(
          String id,
          String code,
          int daysAgo, {
          Map<String, String> notes = const {},
        }) => ReflectionEpisode(
          id: id,
          userId: 'u1',
          humanMoment: HumanMoment.confusion,
          state: ExperienceState.integrated,
          situationCode: code,
          notes: notes,
          openedAt: now.subtract(Duration(days: daysAgo)),
          closedAt: now.subtract(Duration(days: daysAgo)),
        );

        final entries = buildJourneyEntries(
          now: now,
          situations: const [sitRepeat, sitP, sitN],
          situationLabels: const {
            'C2-01': 'Tôi bị ngắt lời giữa cuộc họp',
            'P-01': 'Tôi hoàn thành việc khó',
            'N-01': 'Tôi đang nghĩ về hướng đi',
          },
          episodes: [
            // Đường 1: đủ kWrThemeNameMin (3) trong 30 ngày
            for (var i = 0; i < kWrThemeNameMin; i++) ep('r$i', 'C2-01', i + 1),
            // Nhóm P và N đủ 3 lần nhưng KHÔNG sinh chủ đề
            for (var i = 0; i < kWrThemeNameMin; i++) ep('p$i', 'P-01', i + 1),
            for (var i = 0; i < kWrThemeNameMin; i++) ep('n$i', 'N-01', i + 1),
            // Ghi nhận bị từ chối nhãn cũng KHÔNG tính
            ep('rej', 'C2-01', 4, notes: const {'label_rejected': 'true'}),
          ],
          practiceThemes: [
            // Đường 2: khoảng trống ma trận ô 1/2 (legacy chưa có event)
            PracticeTheme(
              themeId: 'u-gap',
              title: 'Nói rõ vai trò từ đầu',
              scaDimension: ScaDimension.s1,
              source: PracticeThemeSource.user,
              ownerId: 'u1',
              intake: PracticeIntake(
                situation: kWrDimensionQuestion[ScaDimension.s1]!,
                goal: 'Làm rõ phạm vi',
              ),
              createdAt: now.subtract(const Duration(days: 2)),
            ),
            // Đường 3: người dùng tự thêm (legacy chưa có event)
            PracticeTheme(
              themeId: 'u-self',
              title: 'Chủ động hỏi phản hồi',
              source: PracticeThemeSource.user,
              ownerId: 'u1',
              createdAt: now.subtract(const Duration(days: 1)),
            ),
            // Đã có event từ task-04 -> KHÔNG được nhân đôi
            PracticeTheme(
              themeId: 'u-evt',
              title: 'Thử khác đi: Giữ nhịp làm việc',
              scaDimension: ScaDimension.a2,
              source: PracticeThemeSource.user,
              ownerId: 'u1',
              createdAt: now,
            ),
          ],
          themeTitles: const {'u-evt': 'Thử khác đi: Giữ nhịp làm việc'},
          events: [
            _event(
              id: 'ev-theme',
              behavior: kThemeBehavior,
              themeId: 'u-evt',
              reflectionText: 'Bắt đầu thực hành · Từ ghi nhận 28/12',
              createdAt: now,
            ),
          ],
        );

        final themes = entries
            .where((e) => e.kind == JourneyEntryKind.theme)
            .toList();
        expect(themes, hasLength(4));
        expect(
          themes.map((t) => t.title),
          containsAll([
            'Lên tiếng khi bị ngắt lời',
            'Nói rõ vai trò từ đầu',
            'Chủ động hỏi phản hồi',
            'Giữ nhịp làm việc',
          ]),
        );
        for (final t in themes) {
          expect(t.subtitle, startsWith('Bắt đầu thực hành · '));
          expect(t.title, isNot(startsWith('Lần nhìn lại: ')));
          expect(t.title, isNot(startsWith('Lần đầu thử một cách khác: ')));
          expect(t.title, isNot(startsWith('Bắt đầu thực hành: ')));
          expect(t.title, isNot(startsWith('Thử khác đi: ')));
        }
      },
    );
  });
}
