// Hiểu mình + Điểm lặp lại + Chi tiết điều lặp lại — ranh giới GHI NHẬN / DIỄN GIẢI (v568).
//
// Yêu cầu khách 2026-07-27:
//   • tích lũy đủ (5 lần) mới đọc ra nguyên nhân sâu
//   • phần đọc ra nguyên nhân là Premium
//   • bản miễn phí chỉ xem thông tin ghi nhận hành trình đã làm
//
// Bố cục v568:
//   • WrDiscoverScreen: hero → thẻ Khảo sát điều kiện làm việc → WrTileGrid 3 ô
//     (1 · Điểm lặp lại, 2 · Điều nhận ra, 3 · Góc nhìn tổng thể).
//   • WrPatternsScreen (/wr/patterns): danh sách tình huống lặp lại, chạm dòng
//     mở WrPatternDetailScreen (/wr/pattern/:code).
//   • WrPatternDetailScreen: ghi chép từng lần, xác nhận "Điều này có đúng với
//     bạn không?", phần diễn giải (ngưỡng 5 lần + Premium).
//
// Run: flutter test test/features/wr_discover_two_tier_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workreflection_mobile/core/data/wr_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_episode_repository.dart';
import 'package:workreflection_mobile/core/data/wr_intelligence_repository.dart';
import 'package:workreflection_mobile/core/data/wr_reading_feedback_repository.dart';
import 'package:workreflection_mobile/core/logic/wr_insight_rules.dart';
import 'package:workreflection_mobile/core/logic/wr_thresholds.dart';
import 'package:workreflection_mobile/core/logic/wr_sca_deep_dive.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';
import 'package:workreflection_mobile/core/logic/wr_self_check_questions.dart';
import 'package:workreflection_mobile/core/models/wr_intelligence.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/core/theme/wr_tokens.dart';
import 'package:workreflection_mobile/features/wr/insight_providers.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_discover_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_insights_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_pattern_detail_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_patterns_screen.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';

import '../support/fake_reading_feedback_repository.dart';
import '../support/fake_wr_content_repository.dart';
import '../support/fake_wr_episode_repository.dart';
import '../support/fake_wr_intelligence_repository.dart';

const _sit = WrSituation(
  code: 'sit-01',
  text: 'Không được lắng nghe trong họp',
  scaDimension: ScaDimension.c1,
  groupCode: 'C1',
  wave: 1,
  humanNeed: HumanNeed.ketNoi,
  pillarCode: 'C',
  subgroup: 'C1',
  mood: 'stress',
  valence: WrValence.thachThuc,
);

WrSituation _sitOf(String code, ScaDimension dim) {
  final pillar = switch (dim) {
    ScaDimension.s1 || ScaDimension.s2 || ScaDimension.s3 => 'S',
    ScaDimension.c1 || ScaDimension.c2 || ScaDimension.c3 => 'C',
    _ => 'A',
  };
  final subgroup = switch (dim) {
    ScaDimension.s1 || ScaDimension.s3 => 'S1',
    ScaDimension.s2 => 'S2',
    ScaDimension.c1 || ScaDimension.c3 => 'C1',
    ScaDimension.c2 => 'C2',
    ScaDimension.a3 => 'A3',
    _ => 'A1',
  };
  return WrSituation(
    code: code,
    text: code,
    scaDimension: dim,
    groupCode: dim.isPositive ? 'P' : dim.dbValue,
    pillarCode: pillar,
    subgroup: subgroup,
    mood: 'stress',
    valence: WrValence.thachThuc,
    wave: 1,
  );
}

PatternCount _pattern(int count) => PatternCount(
  id: 'p1',
  userId: 'u1',
  situationCode: 'sit-01',
  scaDimension: ScaDimension.c1,
  occurrenceCount: count,
  lastSeenAt: DateTime(2026, 7, 26),
);

List<ReflectionEpisode> _episodes(
  Map<String, int> countByCode, {
  DateTime? from,
}) {
  // Điểm lặp lại đếm trong 30 ngày tính từ hôm nay, nên ngày mẫu cũng vậy.
  final base = from ?? DateTime.now().subtract(const Duration(days: 5));
  final list = <ReflectionEpisode>[];
  var i = 0;
  countByCode.forEach((code, times) {
    for (var k = 0; k < times; k++) {
      i++;
      list.add(
        ReflectionEpisode(
          id: 'e${base.month}${base.day}-$i',
          userId: 'u1',
          humanMoment: HumanMoment.confusion,
          state: ExperienceState.integrated,
          situationCode: code,
          openedAt: base.add(Duration(hours: i)),
          closedAt: base.add(Duration(hours: i)),
        ),
      );
    }
  });
  return list;
}

Widget _wrap(
  Widget child, {
  required FakeWrIntelligenceRepository intel,
  required FakeWrContentRepository content,
  FakeWrEpisodeRepository? episodes,
  FakeReadingFeedbackRepository? feedback,
}) {
  final router = GoRouter(
    initialLocation: '/test',
    routes: [
      GoRoute(path: '/test', builder: (_, __) => child),
      GoRoute(
        path: '/wr/pattern/:code',
        builder: (_, s) => WrPatternDetailScreen(
          situationCode: s.pathParameters['code'] ?? '',
        ),
      ),
      GoRoute(
        path: '/wr/patterns',
        builder: (_, __) => const WrPatternsScreen(),
      ),
      GoRoute(
        path: '/wr/insights',
        builder: (_, __) => const WrInsightsScreen(),
      ),
      GoRoute(
        path: '/wr/self-check',
        builder: (_, __) => const Scaffold(body: Text('SELFCHECK')),
      ),
      GoRoute(
        path: '/wr/growth',
        builder: (_, __) => const Scaffold(body: Text('GROWTH')),
      ),
      GoRoute(
        path: '/wr/experience-interpret',
        builder: (_, __) => const Scaffold(body: Text('EXPERIENCE')),
      ),
      GoRoute(
        path: '/wr/sca-deep-dive',
        builder: (_, __) => const Scaffold(body: Text('DEEP DIVE')),
      ),
      GoRoute(
        path: '/wr/episode/:id',
        builder: (_, s) =>
            Scaffold(body: Text('EPISODE:${s.pathParameters['id'] ?? ''}')),
      ),
      GoRoute(
        path: '/wr/paywall',
        builder: (_, s) => Scaffold(
          body: Text('PAYWALL:${s.uri.queryParameters['trigger'] ?? ''}'),
        ),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      wrIntelligenceRepositoryProvider.overrideWithValue(intel),
      wrContentRepositoryProvider.overrideWithValue(content),
      wrReadingFeedbackRepositoryProvider.overrideWithValue(
        feedback ?? FakeReadingFeedbackRepository(),
      ),
      wrEpisodeRepositoryProvider.overrideWithValue(
        episodes ?? FakeWrEpisodeRepository(),
      ),
      wrInsightTemplatesProvider.overrideWith(
        (_) async => WrInsightTemplateSet.fromJson(
          jsonDecode(
                File('assets/spec/insight-templates.json').readAsStringSync(),
              )
              as Map<String, dynamic>,
        ),
      ),
      currentUserIdProvider.overrideWithValue('u1'),
    ],
    child: MaterialApp.router(
      builder: wrTextScaleBuilder,
      routerConfig: router,
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget app) async {
  tester.view.physicalSize = const Size(1080, 3000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  final f = find.byKey(Key(key));
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final f = find.text(text);
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _openDetail(WidgetTester tester, String code) =>
    _tapKey(tester, 'wr_patterns_row_$code');

void main() {
  setUp(() {
    WrTokens.setBrightness(Brightness.light);
    SharedPreferences.setMockInitialValues({});
  });

  group('Hiểu mình — chỉ ghi nhận', () {
    testWidgets(
      'ô Điểm lặp lại đếm đúng số điều lặp, không diễn giải trên tab',
      (tester) async {
        final intel = FakeWrIntelligenceRepository()
          ..seedPatternCounts([_pattern(3)]);
        final content = FakeWrContentRepository()..seedSituations([_sit]);
        final episodes = FakeWrEpisodeRepository()
          ..seed(_episodes({'sit-01': 3}));

        await _pump(
          tester,
          _wrap(
            const WrDiscoverScreen(),
            intel: intel,
            content: content,
            episodes: episodes,
          ),
        );

        expect(find.byKey(const Key('wr_discover_hero')), findsOneWidget);
        expect(find.text('1 · Điểm lặp lại'), findsOneWidget);
        expect(find.text('2 · Điều nhận ra'), findsOneWidget);
        expect(find.text('3 · Góc nhìn tổng thể'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);

        // Không còn khối đọc vị nhu cầu hay diễn giải ngay trên tab.
        expect(find.byKey(const Key('wr_discover_need_lock')), findsNothing);
        expect(find.byKey(const Key('wr_discover_need_reading')), findsNothing);
        expect(find.byKey(const Key('wr_discover_seeking')), findsNothing);
        expect(find.text('Mở phần đọc vị'), findsNothing);
        expect(find.text('KẾT NỐI · Nhu cầu chủ đạo'), findsNothing);
        expect(find.textContaining('ĐIỀU ĐỨNG SAU'), findsNothing);

        await _tapText(tester, '1 · Điểm lặp lại');
        expect(find.byType(WrPatternsScreen), findsOneWidget);
        expect(find.text('Không được lắng nghe trong họp'), findsOneWidget);
        expect(find.textContaining('3 lần trong 30 ngày'), findsOneWidget);
      },
    );

    testWidgets(
      'chưa có dữ liệu thì huy hiệu 0 và màn danh sách mời nhìn lại',
      (tester) async {
        await _pump(
          tester,
          _wrap(
            const WrDiscoverScreen(),
            intel: FakeWrIntelligenceRepository(),
            content: FakeWrContentRepository(),
          ),
        );

        expect(find.text('0'), findsNWidgets(2));
        await _tapText(tester, '1 · Điểm lặp lại');
        expect(find.byType(WrPatternsScreen), findsOneWidget);
        expect(
          find.textContaining('Sau vài lần nhìn lại có chọn tình huống'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'premium cũng chỉ thấy ghi nhận trên tab, không câu nhu cầu hay '
      'câu aha nào',
      (tester) async {
        final intel = FakeWrIntelligenceRepository()
          ..seedEntitlement(
            WrEntitlementRecord(userId: 'u1', plan: WrPlan.premium),
          );
        final content = FakeWrContentRepository()
          ..seedSituations([
            const WrSituation(
              code: 'sit-01',
              text: 'Không được lắng nghe trong họp',
              scaDimension: ScaDimension.c1,
              groupCode: 'C1',
              wave: 1,
              humanNeed: HumanNeed.ketNoi,
              expectedOutcome: 'Tôi muốn nói ra mà vẫn thấy an toàn',
              pillarCode: 'C',
              subgroup: 'C1',
              mood: 'stress',
              valence: WrValence.thachThuc,
            ),
          ])
          ..seedStories([
            const WrStory(
              storyId: 'sit-01',
              title: 'Không được lắng nghe trong họp',
              scaDimension: ScaDimension.c1,
              storyContent: 'nội dung',
              emotionTags: [],
              behaviorTags: [],
              careerStages: [],
              ahaMessage: 'Im lặng không phải vì bạn\nkhông có gì để nói.',
            ),
          ]);
        final episodes = FakeWrEpisodeRepository()
          ..seed(_episodes({'sit-01': 3}));

        await _pump(
          tester,
          _wrap(
            const WrDiscoverScreen(),
            intel: intel,
            content: content,
            episodes: episodes,
          ),
        );

        expect(find.byKey(const Key('wr_discover_need_reading')), findsNothing);
        expect(
          find.textContaining('Được lắng nghe và thể hiện quan điểm'),
          findsNothing,
        );
        expect(find.textContaining('Tôi muốn nói ra mà vẫn'), findsNothing);
        expect(find.textContaining('Im lặng không phải vì bạn'), findsNothing);
        expect(find.text('MONG ĐỢI KẾT QUẢ'), findsNothing);
        expect(find.text('NHU CẦU CỐT LÕI'), findsNothing);
        expect(find.textContaining('GÓC NHÌN'), findsNothing);
        expect(find.textContaining('SCA'), findsNothing);
        expect(find.textContaining('sit-01'), findsNothing);
      },
    );

    testWidgets('mẫu số đếm số lần chọn tình huống trong 30 ngày', (
      tester,
    ) async {
      final episodes = FakeWrEpisodeRepository()
        ..seed([
          ..._episodes({'sit-01': 2}),
          const ReflectionEpisode(
            id: 'free-text',
            userId: 'u1',
            humanMoment: HumanMoment.recovery,
            state: ExperienceState.integrated,
          ),
        ]);

      await _pump(
        tester,
        _wrap(
          const WrPatternsScreen(),
          intel: FakeWrIntelligenceRepository(),
          content: FakeWrContentRepository()..seedSituations([_sit]),
          episodes: episodes,
        ),
      );

      expect(find.textContaining('2 lần trong 30 ngày'), findsOneWidget);
      await _openDetail(tester, 'sit-01');
      expect(find.text('2 lần trong 30 ngày qua'), findsOneWidget);
      expect(find.text('Có gì đó chưa ổn'), findsNWidgets(2));
    });

    testWidgets(
      'số trong danh sách và số mục ở màn chi tiết khớp Episode thật, không '
      'đọc bảng pattern_counts bị lệch',
      (tester) async {
        final intel = FakeWrIntelligenceRepository()
          ..seedPatternCounts([_pattern(5)]);
        final content = FakeWrContentRepository()..seedSituations([_sit]);
        final episodes = FakeWrEpisodeRepository()
          ..seed(_episodes({'sit-01': 4}));

        await _pump(
          tester,
          _wrap(
            const WrDiscoverScreen(),
            intel: intel,
            content: content,
            episodes: episodes,
          ),
        );

        expect(find.text('1'), findsOneWidget);
        expect(find.textContaining('5 lần'), findsNothing);

        await _tapText(tester, '1 · Điểm lặp lại');
        expect(find.byType(WrPatternsScreen), findsOneWidget);
        expect(find.textContaining('4 lần trong 30 ngày'), findsOneWidget);
        expect(find.textContaining('5 lần'), findsNothing);

        await _openDetail(tester, 'sit-01');
        expect(find.byType(WrPatternDetailScreen), findsOneWidget);
        expect(find.text('4 lần trong 30 ngày qua'), findsOneWidget);
        expect(find.textContaining('5 lần'), findsNothing);
        expect(find.text('Có gì đó chưa ổn'), findsNWidgets(4));
      },
    );
  });

  group('Những điều đang lặp lại — màn danh sách', () {
    List<WrSituation> manySituations(int n) => [
      for (var i = 0; i < n; i++)
        WrSituation(
          code: 'sit-0$i',
          text: 'Tình huống số $i',
          scaDimension: ScaDimension.c1,
          groupCode: 'C1',
          wave: 1,
          humanNeed: HumanNeed.ketNoi,
          pillarCode: 'C',
          subgroup: 'C1',
          mood: 'stress',
          valence: WrValence.thachThuc,
        ),
    ];

    testWidgets('tab đếm đúng số điều lặp và mở ra màn danh sách đủ cả bốn', (
      tester,
    ) async {
      final content = FakeWrContentRepository()
        ..seedSituations(manySituations(6));
      final episodes = FakeWrEpisodeRepository()
        ..seed(_episodes({'sit-00': 4, 'sit-01': 4, 'sit-02': 3, 'sit-03': 3}));

      await _pump(
        tester,
        _wrap(
          const WrDiscoverScreen(),
          intel: FakeWrIntelligenceRepository(),
          content: content,
          episodes: episodes,
        ),
      );

      expect(find.text('4'), findsOneWidget);
      for (var i = 1; i < 4; i++) {
        expect(find.textContaining('Tình huống số $i'), findsNothing);
      }

      await _tapText(tester, '1 · Điểm lặp lại');
      expect(find.byType(WrPatternsScreen), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        expect(
          find.byKey(Key('wr_patterns_row_sit-0$i')),
          findsOneWidget,
          reason: 'thiếu dòng $i ở màn danh sách',
        );
        expect(find.text('Tình huống số $i'), findsOneWidget);
      }
      expect(find.byKey(const Key('wr_patterns_row_sit-04')), findsNothing);
      expect(find.textContaining('ĐIỀU ĐỨNG SAU'), findsNothing);
      expect(find.byType(WrPatternRow), findsNothing);
    });

    testWidgets('dưới ngưỡng lặp thì chưa lên bảng', (tester) async {
      final content = FakeWrContentRepository()
        ..seedSituations(manySituations(3));
      final episodes = FakeWrEpisodeRepository()
        ..seed(_episodes({'sit-00': 3, 'sit-01': 1, 'sit-02': 1}));

      await _pump(
        tester,
        _wrap(
          const WrDiscoverScreen(),
          intel: FakeWrIntelligenceRepository(),
          content: content,
          episodes: episodes,
        ),
      );

      expect(find.text('1'), findsOneWidget);
      await _tapText(tester, '1 · Điểm lặp lại');
      expect(find.byKey(const Key('wr_patterns_row_sit-00')), findsOneWidget);
      expect(find.byKey(const Key('wr_patterns_row_sit-01')), findsNothing);
      expect(find.byKey(const Key('wr_patterns_row_sit-02')), findsNothing);
      expect(find.text('Tình huống số 1'), findsNothing);
      expect(find.text('Tình huống số 2'), findsNothing);
    });

    testWidgets('đã ghi lại nhưng chưa điều nào tới ngưỡng: nói rõ, '
        'không báo rỗng như chưa từng ghi', (tester) async {
      final content = FakeWrContentRepository()
        ..seedSituations(manySituations(2));
      final episodes = FakeWrEpisodeRepository()
        ..seed(_episodes({'sit-00': 1, 'sit-01': 1}));

      await _pump(
        tester,
        _wrap(
          const WrPatternsScreen(),
          intel: FakeWrIntelligenceRepository(),
          content: content,
          episodes: episodes,
        ),
      );

      expect(
        find.textContaining('Chưa điều nào trở lại đủ 2 lần'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Sau vài lần nhìn lại có chọn tình huống'),
        findsNothing,
      );
    });

    testWidgets('chỉ đếm trong 30 ngày gần nhất', (tester) async {
      final content = FakeWrContentRepository()
        ..seedSituations(manySituations(3));
      final episodes = FakeWrEpisodeRepository()
        ..seed([
          ..._episodes({
            'sit-02': 3,
          }, from: DateTime.now().subtract(const Duration(days: 40))),
          ..._episodes({'sit-00': 3, 'sit-01': 2}),
        ]);

      await _pump(
        tester,
        _wrap(
          const WrDiscoverScreen(),
          intel: FakeWrIntelligenceRepository(),
          content: content,
          episodes: episodes,
        ),
      );

      expect(find.text('2'), findsOneWidget);

      await _tapText(tester, '1 · Điểm lặp lại');
      expect(find.text('Tình huống số 0'), findsOneWidget);
      expect(find.text('Tình huống số 1'), findsOneWidget);
      expect(find.text('Tình huống số 2'), findsNothing);
      expect(
        find.text('Điều đang quay lại trong 30 ngày qua.'),
        findsOneWidget,
      );
    });

    testWidgets('chạm một dòng mở màn chi tiết với đúng số ghi chép', (
      tester,
    ) async {
      final content = FakeWrContentRepository()..seedSituations([_sit]);
      final episodes = FakeWrEpisodeRepository()
        ..seed(_episodes({'sit-01': 3}));

      await _pump(
        tester,
        _wrap(
          const WrPatternsScreen(),
          intel: FakeWrIntelligenceRepository(),
          content: content,
          episodes: episodes,
        ),
      );

      await _openDetail(tester, 'sit-01');
      expect(find.byType(WrPatternDetailScreen), findsOneWidget);
      expect(find.text('3 lần trong 30 ngày qua'), findsOneWidget);
      expect(find.text('Có gì đó chưa ổn'), findsNWidgets(3));
    });

    testWidgets('mỗi lần hiện ngày và đúng câu người dùng đã kể ở bước 2', (
      tester,
    ) async {
      final now = DateTime.now();
      final d1 = DateTime(now.year, now.month, now.day - 4, 9);
      final d2 = DateTime(now.year, now.month, now.day - 16, 9);
      final content = FakeWrContentRepository()..seedSituations([_sit]);
      final episodes = FakeWrEpisodeRepository()
        ..seed([
          ReflectionEpisode(
            id: 'n1',
            userId: 'u1',
            humanMoment: HumanMoment.confusion,
            state: ExperienceState.integrated,
            situationCode: 'sit-01',
            notes: const {'explore': 'Sếp cắt lời khi tôi vừa mở miệng'},
            openedAt: d1,
          ),
          ReflectionEpisode(
            id: 'n2',
            userId: 'u1',
            humanMoment: HumanMoment.confusion,
            state: ExperienceState.integrated,
            situationCode: 'sit-01',
            notes: const {'explore': '   '},
            openedAt: d2,
          ),
        ]);

      await _pump(
        tester,
        _wrap(
          const WrPatternsScreen(),
          intel: FakeWrIntelligenceRepository(),
          content: content,
          episodes: episodes,
        ),
      );

      await _openDetail(tester, 'sit-01');
      expect(find.text('“Sếp cắt lời khi tôi vừa mở miệng”'), findsOneWidget);
      expect(find.text('Có gì đó chưa ổn'), findsOneWidget);
      expect(find.text('4 ngày trước'), findsOneWidget);
      expect(find.text('16 ngày trước'), findsOneWidget);
    });

    testWidgets('mọi dòng mở được, số mục mở ra khớp con số trên thẻ', (
      tester,
    ) async {
      final episodes = FakeWrEpisodeRepository()
        ..seed(_episodes({'sit-01': 5, 'sit-02': 4, 'sit-03': 3, 'sit-04': 3}));
      final content = FakeWrContentRepository()
        ..seedSituations([
          _sit,
          _sitOf('sit-02', ScaDimension.c2),
          _sitOf('sit-03', ScaDimension.a1),
          _sitOf('sit-04', ScaDimension.s1),
        ]);

      const expected = {'sit-01': 5, 'sit-02': 4, 'sit-03': 3, 'sit-04': 3};
      for (final MapEntry(key: code, value: n) in expected.entries) {
        await _pump(
          tester,
          _wrap(
            const WrPatternsScreen(),
            intel: FakeWrIntelligenceRepository(),
            content: content,
            episodes: episodes,
          ),
        );
        final row = find.byKey(Key('wr_patterns_row_$code'));
        expect(
          find.descendant(
            of: row,
            matching: find.textContaining('$n lần trong 30 ngày'),
          ),
          findsOneWidget,
          reason: 'dòng của $code',
        );
        await _openDetail(tester, code);
        expect(
          find.text('Có gì đó chưa ổn'),
          findsNWidgets(n),
          reason: 'số mục của $code lệch với thẻ',
        );
      }
    });
  });

  group('Chi tiết điều lặp lại — hỏi "Điều này có đúng với bạn không?"', () {
    FakeWrContentRepository twoSituations() =>
        FakeWrContentRepository()
          ..seedSituations([_sit, _sitOf('sit-02', ScaDimension.c2)]);

    FakeWrEpisodeRepository threeAndTwo() =>
        FakeWrEpisodeRepository()..seed(_episodes({'sit-01': 3, 'sit-02': 2}));

    Widget detailApp(FakeWrEpisodeRepository episodes) => _wrap(
      const WrPatternDetailScreen(situationCode: 'sit-01'),
      intel: FakeWrIntelligenceRepository(),
      content: twoSituations(),
      episodes: episodes,
    );

    testWidgets('hiện câu hỏi và hai lựa chọn xác nhận', (tester) async {
      await _pump(tester, detailApp(threeAndTwo()));

      expect(find.text('Không được lắng nghe trong họp'), findsOneWidget);
      expect(find.text('3 lần trong 30 ngày qua'), findsOneWidget);
      expect(find.text('Điều này có đúng với bạn không?'), findsOneWidget);
      expect(find.text('Đúng với mình'), findsOneWidget);
      expect(find.text('Chưa hẳn vậy'), findsOneWidget);
    });

    testWidgets('trả lời Đúng: mời đưa thành chủ đề thực hành', (tester) async {
      await _pump(tester, detailApp(threeAndTwo()));

      await _tapText(tester, 'Đúng với mình');

      expect(
        find.text('Đây có thể là chỗ đáng thử một cách khác.'),
        findsOneWidget,
      );
      expect(find.text('Đúng với mình'), findsNothing);
      expect(find.text('Chưa hẳn vậy'), findsNothing);
      expect(find.text('Đưa phép thử vào Phát triển'), findsOneWidget);
    });

    testWidgets('trả lời Chưa hẳn vậy: cảm ơn, không mời thực hành', (
      tester,
    ) async {
      await _pump(tester, detailApp(threeAndTwo()));

      await _tapText(tester, 'Chưa hẳn vậy');

      expect(
        find.text(
          'Đã ghi nhận góc nhìn của bạn. Quan sát này sẽ được đọc lại sau $kWrRereadAfterDisagree lần nhìn lại nữa.',
        ),
        findsOneWidget,
      );
      expect(find.text('Đúng với mình'), findsNothing);
      expect(find.text('Đưa phép thử vào Phát triển'), findsNothing);
    });

    testWidgets('câu trả lời cũ còn lưu trong máy không còn được đọc', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'wr_pattern_feedback_u1_sit-01': 'yes',
      });
      await _pump(tester, detailApp(threeAndTwo()));

      expect(find.text('Điều này có đúng với bạn không?'), findsOneWidget);
      expect(find.text('Đưa phép thử vào Phát triển'), findsNothing);
    });
  });

  group('Hiểu mình — cỡ chữ lớn 1.0–1.3 không tràn trên khổ 360', () {
    for (final scale in [1.0, 1.15, 1.3]) {
      testWidgets('cỡ chữ $scale, khổ 360', (tester) async {
        tester.view.physicalSize = const Size(360, 3000);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(
          _wrap(
            const WrDiscoverScreen(),
            intel: FakeWrIntelligenceRepository(),
            content: FakeWrContentRepository()
              ..seedSituations([_sit, _sitOf('sit-02', ScaDimension.a1)]),
            episodes: FakeWrEpisodeRepository()
              ..seed(_episodes({'sit-01': 3, 'sit-02': 2})),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Khảo sát điều kiện làm việc'), findsOneWidget);
        expect(find.text('1 · Điểm lặp lại'), findsOneWidget);
        expect(find.text('2 · Điều nhận ra'), findsOneWidget);
        expect(find.text('3 · Góc nhìn tổng thể'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Hiểu mình — không phơi mã kỹ thuật', () {
    testWidgets(
      'thiếu thư viện tình huống thì hiện nhãn chung, không hiện mã',
      (tester) async {
        final intel = FakeWrIntelligenceRepository()
          ..seedPatternCounts([_pattern(3)]);
        final content = FakeWrContentRepository();
        final episodes = FakeWrEpisodeRepository()
          ..seed(_episodes({'sit-01': 3}));

        await _pump(
          tester,
          _wrap(
            const WrDiscoverScreen(),
            intel: intel,
            content: content,
            episodes: episodes,
          ),
        );

        expect(find.textContaining('sit-01'), findsNothing);
        await _tapText(tester, '1 · Điểm lặp lại');
        expect(find.textContaining('sit-01'), findsNothing);
        expect(find.text('Tình huống'), findsOneWidget);
        expect(find.textContaining('3 lần trong 30 ngày'), findsOneWidget);
      },
    );

    testWidgets('màn chi tiết cũng không rơi về mã', (tester) async {
      final intel = FakeWrIntelligenceRepository()
        ..seedPatternCounts([_pattern(3)]);

      await _pump(
        tester,
        _wrap(
          const WrPatternDetailScreen(situationCode: 'sit-01'),
          intel: intel,
          content: FakeWrContentRepository(),
        ),
      );

      expect(find.textContaining('sit-01'), findsNothing);
      expect(find.text('Tình huống'), findsOneWidget);
    });
  });

  group('Hiểu mình — nhãn trạng thái trụ (hàm thuần)', () {
    test('ngưỡng trạng thái trụ giữ đúng như màn Tự đánh giá', () {
      expect(pillarStatusLabel(null), 'Chưa đánh giá');
      expect(pillarStatusLabel(0), 'Chưa đánh giá');
      expect(pillarStatusLabel(1.8), 'Đang cản trở');
      expect(pillarStatusLabel(2.5), 'Đang cản trở');
      // Ngưỡng theo condition_bands của gói đặc tả 13/12/2026: 4.2 / 3.4.
      expect(pillarStatusLabel(3.0), 'Đang cản trở');
      expect(pillarStatusLabel(3.4), 'Nâng đỡ nhưng chưa đều');
      expect(pillarStatusLabel(4.0), 'Nâng đỡ nhưng chưa đều');
      expect(pillarStatusLabel(4.2), 'Đang nâng đỡ bạn');
    });

    test('lấy thẳng từ ScaPillarStatus, không chép lại', () {
      for (final score in [1.0, 2.5, 3.0, 3.8, 4.6, 5.0]) {
        expect(pillarStatusLabel(score), scaPillarStatus(score).label);
      }
      expect(pillarStatusIsReassuring(pillarStatusLabel(4.2)), isTrue);
      expect(pillarStatusIsReassuring(pillarStatusLabel(4.19)), isFalse);
      expect(pillarStatusIsReassuring('Chưa đánh giá'), isFalse);
    });

    test('bản ghi thiếu điểm một trụ thì coi như chưa tự đánh giá', () {
      expect(snapshotHasSelfCheck(null), isFalse);
      expect(
        snapshotHasSelfCheck(
          ScaSelfCheckResponse(
            userId: 'u1',
            answers: const {},
            structureScore: 4.2,
            cultureScore: 3.0,
            takenAt: DateTime(2026, 7, 26),
          ),
        ),
        isFalse,
      );
      expect(
        snapshotHasSelfCheck(
          ScaSelfCheckResponse(
            userId: 'u1',
            answers: const {},
            structureScore: 4.2,
            cultureScore: 3.0,
            activityScore: 1.8,
            takenAt: DateTime(2026, 7, 26),
          ),
        ),
        isTrue,
      );
    });
  });

  group('Hiểu mình — ô Điều nhận ra & lời mời khảo sát', () {
    testWidgets('chưa làm lần nào thì mời bắt đầu, không có dòng tiến độ', (
      tester,
    ) async {
      await _pump(
        tester,
        _wrap(
          const WrDiscoverScreen(),
          intel: FakeWrIntelligenceRepository(),
          content: FakeWrContentRepository(),
        ),
      );

      expect(
        find.byKey(const Key('wr_discover_self_check_invite')),
        findsOneWidget,
      );
      expect(find.text('Khảo sát điều kiện làm việc'), findsOneWidget);
      expect(
        find.textContaining('20 câu hỏi nhanh (khoảng 4 phút)'),
        findsOneWidget,
      );
      expect(find.text('Bắt đầu ngay'), findsOneWidget);
      expect(find.text('Cập nhật khảo sát'), findsNothing);
      expect(
        find.byKey(const Key('wr_discover_self_check_progress')),
        findsNothing,
      );
    });

    testWidgets(
      'đã làm đủ 15 câu cũ thì vẫn giữ kết quả, kèm lời mời làm bộ 20 câu',
      (tester) async {
        final intel = FakeWrIntelligenceRepository()
          ..seedSelfCheckHistory([
            ScaSelfCheckResponse(
              userId: 'u1',
              answers: {for (final q in kLegacySelfCheckQuestions) q.id: 4},
              structureScore: 4,
              cultureScore: 4,
              activityScore: 4,
              takenAt: DateTime(2026, 7, 26),
            ),
          ]);

        await _pump(
          tester,
          _wrap(
            const WrDiscoverScreen(),
            intel: intel,
            content: FakeWrContentRepository(),
          ),
        );

        expect(find.textContaining('Đã trả lời đủ 15 câu'), findsOneWidget);
        // Giữ kết quả cũ, nhưng nói rõ bộ đã đổi và mời làm bộ 20 câu.
        expect(
          find.byKey(const Key('wr_discover_self_check_new_set')),
          findsOneWidget,
        );
        expect(find.text('Làm khảo sát 20 câu'), findsOneWidget);
        expect(find.text('Cập nhật khảo sát'), findsNothing);
      },
    );

    testWidgets('bấm là mở bộ câu hỏi', (tester) async {
      await _pump(
        tester,
        _wrap(
          const WrDiscoverScreen(),
          intel: FakeWrIntelligenceRepository(),
          content: FakeWrContentRepository(),
        ),
      );

      await _tapKey(tester, 'wr_discover_self_check_start');

      expect(find.text('SELFCHECK'), findsOneWidget);
    });

    testWidgets('bản ghi thiếu câu thì nói đúng số thật, không làm tròn', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository()
        ..seedSelfCheckHistory([
          ScaSelfCheckResponse(
            userId: 'u1',
            answers: {for (final q in kSelfCheckQuestions.take(12)) q.id: 3},
            structureScore: 3,
            cultureScore: 3,
            activityScore: 3,
            takenAt: DateTime(2026, 7, 30),
          ),
        ]);

      await _pump(
        tester,
        _wrap(
          const WrDiscoverScreen(),
          intel: intel,
          content: FakeWrContentRepository(),
        ),
      );

      expect(find.text('Bạn đã trả lời 12/20 câu.'), findsOneWidget);
      expect(find.text('Làm tiếp (12/20)'), findsOneWidget);
    });

    testWidgets('bản 15 câu cũ còn dở thì mời bắt đầu bộ 20 câu', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository()
        ..seedSelfCheckHistory([
          ScaSelfCheckResponse(
            userId: 'u1',
            answers: {
              for (final q in kLegacySelfCheckQuestions.take(12)) q.id: 3,
            },
            takenAt: DateTime(2026, 7, 30),
          ),
        ]);
      await _pump(
        tester,
        _wrap(
          const WrDiscoverScreen(),
          intel: intel,
          content: FakeWrContentRepository(),
        ),
      );
      expect(find.textContaining('20 câu hỏi nhanh'), findsOneWidget);
      expect(find.text('Bắt đầu ngay'), findsOneWidget);
    });

    testWidgets('các con số cũ đếm trùng không quay lại', (tester) async {
      final episodes = FakeWrEpisodeRepository()
        ..seed(_episodes({'sit-01': 5}));
      final intel = FakeWrIntelligenceRepository()
        ..seedSelfCheckHistory([
          ScaSelfCheckResponse(
            userId: 'u1',
            answers: {for (var i = 1; i <= 15; i++) 'q$i': 3},
            structureScore: 3,
            cultureScore: 3,
            activityScore: 3,
            takenAt: DateTime(2026, 7, 26),
          ),
        ]);

      await _pump(
        tester,
        _wrap(
          const WrDiscoverScreen(),
          intel: intel,
          content: FakeWrContentRepository()..seedSituations([_sit]),
          episodes: episodes,
        ),
      );

      expect(find.text('Bạn đã nhìn lại 5 lần.'), findsNothing);
      expect(find.text('HÀNH TRÌNH ĐÃ ĐI'), findsNothing);
      expect(find.textContaining('Đã tự đánh giá'), findsNothing);
      expect(find.textContaining(RegExp(r'\bReflection')), findsNothing);
    });

    for (final premium in [false, true]) {
      testWidgets('ô Điều nhận ra luôn dẫn sang màn Điều nhận ra miễn phí '
          '(${premium ? 'premium' : 'free'})', (tester) async {
        final intel = FakeWrIntelligenceRepository();
        if (premium) {
          intel.seedEntitlement(
            WrEntitlementRecord(userId: 'u1', plan: WrPlan.premium),
          );
        }

        await _pump(
          tester,
          _wrap(
            const WrDiscoverScreen(),
            intel: intel,
            content: FakeWrContentRepository(),
          ),
        );

        expect(find.text('2 · Điều nhận ra'), findsOneWidget);
        expect(find.text('Mở khoá'), findsNothing);
        expect(
          find.byKey(const Key('wr_discover_self_check_invite')),
          findsOneWidget,
        );

        await _tapText(tester, '2 · Điều nhận ra');
        expect(find.byType(WrInsightsScreen), findsOneWidget);
        expect(find.textContaining('PAYWALL'), findsNothing);
      });
    }
  });

  group('Chi tiết điều lặp lại — ngưỡng dữ liệu và Premium', () {
    testWidgets('dưới 5 lần: nói còn thiếu bao nhiêu, chưa mời trả tiền', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository()
        ..seedPatternCounts([_pattern(99)]);
      final content = FakeWrContentRepository()..seedSituations([_sit]);
      final episodes = FakeWrEpisodeRepository()
        ..seed(_episodes({'sit-01': 3}));

      await _pump(
        tester,
        _wrap(
          const WrPatternDetailScreen(situationCode: 'sit-01'),
          intel: intel,
          content: content,
          episodes: episodes,
        ),
      );

      expect(find.text('3 lần trong 30 ngày qua'), findsOneWidget);
      expect(
        find.byKey(const Key('wr_pattern_not_enough_data')),
        findsOneWidget,
      );
      expect(find.textContaining('Cần thêm 2 lần nữa'), findsOneWidget);
      expect(find.byKey(const Key('wr_pattern_premium_lock')), findsNothing);
    });

    testWidgets('đủ 5 lần nhưng miễn phí: khoá phần diễn giải', (tester) async {
      final intel = FakeWrIntelligenceRepository();
      final content = FakeWrContentRepository()..seedSituations([_sit]);
      final episodes = FakeWrEpisodeRepository()
        ..seed(_episodes({'sit-01': 5}));

      await _pump(
        tester,
        _wrap(
          const WrPatternDetailScreen(situationCode: 'sit-01'),
          intel: intel,
          content: content,
          episodes: episodes,
        ),
      );

      expect(find.byKey(const Key('wr_pattern_premium_lock')), findsOneWidget);
      expect(find.byKey(const Key('wr_pattern_narrative')), findsNothing);
    });

    testWidgets('đủ 5 lần và premium: hiện phần diễn giải', (tester) async {
      final intel = FakeWrIntelligenceRepository()
        ..seedEntitlement(
          WrEntitlementRecord(userId: 'u1', plan: WrPlan.premium),
        )
        ..seedPatternNarratives([
          const PatternNarrative(
            id: 'n1',
            userId: 'u1',
            narrative: 'Điều lặp lại này thường xuất hiện khi bạn ở nhóm mới.',
          ),
        ]);
      final content = FakeWrContentRepository()..seedSituations([_sit]);
      final episodes = FakeWrEpisodeRepository()
        ..seed(_episodes({'sit-01': 6}));

      await _pump(
        tester,
        _wrap(
          const WrPatternDetailScreen(situationCode: 'sit-01'),
          intel: intel,
          content: content,
          episodes: episodes,
        ),
      );

      expect(find.byKey(const Key('wr_pattern_narrative')), findsOneWidget);
      expect(find.byKey(const Key('wr_pattern_premium_lock')), findsNothing);
    });

    testWidgets('những lần đã nhìn lại luôn hiện, kể cả bản miễn phí', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository()
        ..seedPatternCounts([_pattern(2)]);
      final content = FakeWrContentRepository()..seedSituations([_sit]);
      final episodes = FakeWrEpisodeRepository()
        ..seed([
          ReflectionEpisode(
            id: 'e1',
            userId: 'u1',
            humanMoment: HumanMoment.confusion,
            state: ExperienceState.integrated,
            situationCode: 'sit-01',
            draftMeaning: 'Mình hay im lặng khi chưa chắc chắn',
            closedAt: DateTime(2026, 7, 20),
          ),
        ]);

      await _pump(
        tester,
        _wrap(
          const WrPatternDetailScreen(situationCode: 'sit-01'),
          intel: intel,
          content: content,
          episodes: episodes,
        ),
      );

      expect(find.text('Có gì đó chưa ổn'), findsOneWidget);
      expect(find.text('20/07/2026'), findsOneWidget);
      expect(find.text('Mình hay im lặng khi chưa chắc chắn'), findsNothing);
    });
  });
}
