// Màn Hôm nay dựng từ dữ liệu thật — không có chuỗi minh hoạ nào cứng trong mã.
//   • "Hệ thống nhận ra" đọc lại số lần lặp thật của người dùng
//   • "Gợi ý khi …" chọn story theo trụ SCA / nhu cầu đang nổi
//   • "Insight gần nhất" là câu người dùng đã xác nhận
// Run: flutter test test/features/wr_home_surface_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/core/widgets/wr_title_text.dart'
    show wrKeepTitleTail;
import 'package:go_router/go_router.dart';
import 'package:workreflection_mobile/core/data/wr_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_intelligence_repository.dart';
import 'package:workreflection_mobile/core/data/wr_mood_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workreflection_mobile/core/widgets/wr_app_background.dart'
    show wrAppMoodProvider;
import 'package:workreflection_mobile/core/logic/vn_date.dart';
import 'package:workreflection_mobile/core/logic/wr_home_surface.dart';
import 'package:workreflection_mobile/core/logic/wr_thresholds.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';
import 'package:workreflection_mobile/core/data/wr_episode_repository.dart';
import 'package:workreflection_mobile/core/models/checkin.dart';
import 'package:workreflection_mobile/core/models/wr_intelligence.dart';
import 'package:workreflection_mobile/core/models/wr_mood_content.dart';
import 'package:workreflection_mobile/features/wr/carry_provider.dart';
import 'package:workreflection_mobile/features/wr/episode_flow_controller.dart';
import 'package:workreflection_mobile/features/wr/presentation/widgets/wr_after_save.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_home_screen.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';
import 'package:workreflection_mobile/l10n/app_localizations.dart';

import '../support/fake_repository.dart';
import '../support/fake_wr_content_repository.dart';
import '../support/fake_wr_episode_repository.dart';
import '../support/fake_wr_intelligence_repository.dart';
import '../support/fake_wr_mood_content_repository.dart';
import '../support/fake_wr_user_action_repository.dart';
import 'package:workreflection_mobile/core/data/wr_user_action_repository.dart';
import 'package:workreflection_mobile/core/models/wr_user_action.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

WrSituation _sit(
  String code,
  String text, {
  ScaDimension dim = ScaDimension.c1,
  HumanNeed? need,
}) => WrSituation(
  code: code,
  text: text,
  scaDimension: dim,
  wave: 1,
  humanNeed: need,
);

/// [count] lần xuất hiện của [code] trong recentSituationIds.
List<String> _pattern(String code, int count) => List.filled(count, code);

/// [count] Episode đã chọn tình huống [code] — nguồn thật của
/// recentSituationIds (v2.0 §4.3). Trước đây các test này gieo
/// `wr_pattern_counts`; màn hình không còn đọc bảng đó nữa.
List<ReflectionEpisode> _episodes(String code, int count) => [
  for (var i = 0; i < count; i++)
    ReflectionEpisode(
      id: '\$code-\$i',
      userId: 'u1',
      humanMoment: HumanMoment.confusion,
      state: ExperienceState.integrated,
      situationCode: code,
      openedAt: DateTime(2026, 7, 1).add(Duration(hours: i)),
    ),
];

WrStory _story(
  String id,
  String title, {
  ScaDimension dim = ScaDimension.c1,
  HumanNeed? need,
  String content = 'một hai ba bốn năm',
}) => WrStory(
  storyId: id,
  title: title,
  scaDimension: dim,
  humanNeed: need,
  storyContent: content,
  emotionTags: const [],
  behaviorTags: const [],
  careerStages: const [],
);

CareerMemoryEvent _readEvent(String storyId) => CareerMemoryEvent(
  id: 'e-$storyId',
  userId: 'u1',
  storyId: storyId,
  createdAt: DateTime(2026, 7, 21),
);

Widget _wrap({
  FakeWrContentRepository? content,
  FakeWrIntelligenceRepository? intel,
  FakeWrMoodContentRepository? moodContent,
  FakeWrRepository? repo,
  FakeWrEpisodeRepository? episodes,
  FakeWrUserActionRepository? userActions,
  DateTime Function() today = todayVn,
}) {
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(
        path: '/home',
        builder: (_, __) => WrHomeScreen(today: today),
      ),
      GoRoute(
        path: '/wr/pattern/:code',
        builder: (_, s) =>
            Scaffold(body: Text('PATTERN ${s.pathParameters['code']}')),
      ),
      GoRoute(
        path: '/wr/mood-library',
        builder: (_, s) =>
            Scaffold(body: Text('THƯ VIỆN ${s.uri.queryParameters['mood']}')),
      ),
      GoRoute(
        path: '/wr/mood-content/:id',
        builder: (_, s) =>
            Scaffold(body: Text('ĐỌC ${s.pathParameters['id']}')),
      ),
      GoRoute(
        path: '/wr/flow/moment',
        builder: (_, __) => const Scaffold(body: Text('MOMENT')),
      ),
      GoRoute(
        path: '/wr/flow/step',
        builder: (_, __) => const Scaffold(body: Text('STEP_1')),
      ),
      GoRoute(
        path: '/wr/flow/energy',
        builder: (_, __) => const Scaffold(body: Text('ENERGY')),
      ),
      GoRoute(
        path: '/wr/experience-interpret',
        builder: (_, __) => const Scaffold(body: Text('INSIGHTS')),
      ),
      GoRoute(
        path: '/wr/patterns',
        builder: (_, __) => const Scaffold(body: Text('PATTERNS')),
      ),
      GoRoute(
        path: '/wr/career-memory',
        builder: (_, __) => const Scaffold(body: Text('CAREER_MEMORY')),
      ),
      GoRoute(
        path: '/wr/growth',
        builder: (_, __) => const Scaffold(body: Text('PHÁT TRIỂN')),
      ),
      GoRoute(path: '/profile', builder: (_, __) => const Scaffold()),
    ],
  );
  return ProviderScope(
    overrides: [
      wrContentRepositoryProvider.overrideWithValue(
        content ?? FakeWrContentRepository(),
      ),
      wrIntelligenceRepositoryProvider.overrideWithValue(
        intel ?? FakeWrIntelligenceRepository(),
      ),
      wrMoodContentRepositoryProvider.overrideWithValue(
        moodContent ?? FakeWrMoodContentRepository(),
      ),
      wrRepositoryProvider.overrideWithValue(repo ?? FakeWrRepository()),
      wrEpisodeRepositoryProvider.overrideWithValue(
        episodes ?? FakeWrEpisodeRepository(),
      ),
      wrUserActionRepositoryProvider.overrideWithValue(
        userActions ?? FakeWrUserActionRepository(),
      ),
      currentUserIdProvider.overrideWithValue('u1'),
    ],
    child: MaterialApp.router(
      builder: wrTextScaleBuilder,
      routerConfig: router,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('vi'),
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget app) async {
  tester.view.physicalSize = const Size(1080, 3000);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

void main() {
  // -------------------------------------------------------------------------
  // Logic thuần
  // -------------------------------------------------------------------------

  group('systemNotice', () {
    final situations = [_sit('s1', 'Ngại phản biện với đồng nghiệp')];

    test('chưa lặp lại thì hệ thống chưa nhận ra gì', () {
      expect(
        systemNotice(recent: [..._pattern('s1', 1)], situations: situations),
        isNull,
      );
    });

    test('đủ ngưỡng thì đọc lại đúng con số', () {
      final n = systemNotice(
        recent: [..._pattern('s1', 5)],
        situations: situations,
      );
      expect(n, isNotNull);
      expect(n!.count, 5);
      expect(
        n.sentence,
        'Bạn đã gặp tình huống “ngại phản biện với đồng nghiệp” 5 lần',
      );
    });

    test('tình huống vừa chọn chưa đủ ngưỡng thì lấy cái lặp nhiều nhất', () {
      final n = systemNotice(
        // s1 đứng đầu = vừa chọn, nhưng mới một lần.
        recent: ['s1', ..._pattern('s2', 7)],
        situations: [...situations, _sit('s2', 'Bị giao việc gấp')],
      );
      expect(n!.situationCode, 's2');
      expect(n.count, 7);
    });

    // Khách 2026-08-22: check-in xong, ghi tiếp một tình huống, mà thẻ vẫn đọc
    // tình huống của tuần trước chỉ vì nó nhiều lần hơn.
    test('tình huống vừa chọn đủ ngưỡng thì được ưu tiên dù ít lần hơn', () {
      final n = systemNotice(
        recent: ['s1', ..._pattern('s1', 1), ..._pattern('s2', 7)],
        situations: [...situations, _sit('s2', 'Bị giao việc gấp')],
      );
      expect(n!.situationCode, 's1');
      expect(n.count, 2);
    });

    // Khách 2026-08-22: check-in "căng thẳng" mà thẻ đọc chuyện nhóm P tuần
    // trước. Từ 16/12 thẻ không lọc theo cảm xúc nữa, nên luật bỏ hai nhóm
    // ngoài khung SCA (`rules/sca.json` → outside_framework) giữ lỗi đó không
    // quay lại.
    group('chỉ xét tình huống thuộc khung SCA', () {
      final khach = [
        _sit(
          'C2-03',
          'Tôi đồng ý dù trong lòng không đồng ý',
          dim: ScaDimension.c2,
        ),
        _sit(
          'P-08',
          'Tôi vừa học được một điều nhỏ nhưng hữu ích',
          dim: ScaDimension.pSteady,
        ),
      ];

      test('nhóm P lặp nhiều cũng không lên thẻ', () {
        expect(
          systemNotice(
            recent: ['C2-03', ..._pattern('P-08', 3)],
            situations: khach,
          ),
          isNull,
        );
      });

      test('tình huống SCA đủ ngưỡng thì đọc, bất kể nhóm P nhiều hơn', () {
        final n = systemNotice(
          recent: [..._pattern('C2-03', 2), ..._pattern('P-08', 5)],
          situations: khach,
        );
        expect(n!.situationCode, 'C2-03');
        expect(n.count, 2);
      });

      test('nhóm N (định hướng nghề nghiệp) không lên thẻ', () {
        final n = systemNotice(
          recent: _pattern('A1-01', 4),
          situations: [
            WrSituation(
              code: 'A1-01',
              text: 'Tôi chưa rõ mình muốn đi tiếp hướng nào',
              scaDimension: ScaDimension.a1,
              wave: 1,
              groupCode: 'N',
            ),
          ],
        );
        expect(n, isNull);
      });
    });
  });

  group('lastWrittenForMood', () {
    final today = DateTime(2026, 10, 13);
    Checkin ck(DateTime day, Mood mood) => Checkin(
      id: 'c',
      userId: 'u1',
      mood: mood,
      checkinDate: day,
      createdAt: day,
    );
    ReflectionEpisode ep(DateTime utc, String? text) => ReflectionEpisode(
      userId: 'u1',
      humanMoment: HumanMoment.confusion,
      notes: {if (text != null) 'explore': text},
      openedAt: utc,
    );

    test('lấy lần gần nhất cùng cảm xúc, ngày theo giờ Việt Nam', () {
      // 18:00 UTC ngày 4/10 = 01:00 sáng 5/10 giờ Việt Nam.
      final r = lastWrittenForMood(
        episodes: [
          ep(DateTime.utc(2026, 10, 4, 18), 'Dòng ngày 5/10'),
          ep(DateTime.utc(2026, 10, 1, 3), 'Dòng ngày 1/10'),
        ],
        checkins: [
          ck(DateTime(2026, 10, 5), Mood.stressed),
          ck(DateTime(2026, 10, 1), Mood.stressed),
        ],
        mood: Mood.stressed,
        todayVn: today,
      );
      expect(r?.text, 'Dòng ngày 5/10');
      expect(r?.date, DateTime(2026, 10, 5));
    });

    test('bỏ qua lần nhìn lại của chính hôm nay và lần không viết gì', () {
      final r = lastWrittenForMood(
        episodes: [
          ep(DateTime.utc(2026, 10, 13, 3), 'Vừa viết hôm nay'),
          ep(DateTime.utc(2026, 10, 10, 3), '   '),
          ep(DateTime.utc(2026, 10, 9, 3), null),
        ],
        checkins: [
          ck(DateTime(2026, 10, 13), Mood.tired),
          ck(DateTime(2026, 10, 10), Mood.tired),
          ck(DateTime(2026, 10, 9), Mood.tired),
        ],
        mood: Mood.tired,
        todayVn: today,
      );
      expect(r, isNull);
    });

    test('ngày không có check-in thì không đoán cảm xúc', () {
      final r = lastWrittenForMood(
        episodes: [ep(DateTime.utc(2026, 10, 10, 3), 'Có chữ')],
        checkins: const [],
        mood: Mood.okay,
        todayVn: today,
      );
      expect(r, isNull);
    });
  });

  group('readingMinutes', () {
    test('tối thiểu một phút', () {
      expect(readingMinutes('ngắn'), 1);
    });

    test('ước lượng theo số từ thật', () {
      final content = List.filled(kWordsPerMinute * 3, 'từ').join(' ');
      expect(readingMinutes(content), 3);
    });
  });

  group('suggestStory', () {
    test('không có story thì không gợi ý', () {
      expect(
        suggestStory(
          stories: const [],
          recent: const [],
          situations: const [],
          events: const [],
        ),
        isNull,
      );
    });

    test('ưu tiên story cùng trụ với tình huống đang lặp', () {
      final s = suggestStory(
        stories: [
          _story('st-a', 'Khác trụ', dim: ScaDimension.s1),
          _story('st-b', 'Cùng trụ', dim: ScaDimension.a2),
        ],
        recent: [..._pattern('s1', 4)],
        situations: [_sit('s1', 'Tình huống', dim: ScaDimension.a2)],
        events: const [],
      );
      expect(s!.story.storyId, 'st-b');
      expect(s.alreadyRead, isFalse);
    });

    test('bỏ qua story đã đọc', () {
      final s = suggestStory(
        stories: [
          _story('st-a', 'Đã đọc', dim: ScaDimension.a2),
          _story('st-b', 'Chưa đọc', dim: ScaDimension.a2),
        ],
        recent: [..._pattern('s1', 4)],
        situations: [_sit('s1', 'Tình huống', dim: ScaDimension.a2)],
        events: [_readEvent('st-a')],
      );
      expect(s!.story.storyId, 'st-b');
    });

    test('đọc hết rồi thì vẫn gợi lại, kèm dấu đã đọc', () {
      final s = suggestStory(
        stories: [_story('st-a', 'Đã đọc')],
        recent: const [],
        situations: const [],
        events: [_readEvent('st-a')],
      );
      expect(s!.story.storyId, 'st-a');
      expect(s.alreadyRead, isTrue);
    });
  });

  // -------------------------------------------------------------------------
  // Màn Hôm nay
  // -------------------------------------------------------------------------

  group('Home — bố cục theo giao diện chính', () {
    testWidgets('chưa có dữ liệu thì ba khối dưới im lặng', (tester) async {
      await _pump(tester, _wrap());

      expect(
        find.text(wrKeepTitleTail('Hôm nay bạn thế nào?')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('wr_home_system_notice')), findsNothing);
      expect(find.byKey(const Key('wr_home_mood_content')), findsNothing);
      expect(find.byKey(const Key('wr_home_latest_insight')), findsNothing);
    });

    testWidgets('chưa check-in thì Hệ thống nhận ra chưa xuất hiện', (
      tester,
    ) async {
      // Họp khách 2026-07-29: màn Home lúc mở ra chỉ có ba việc. "Hệ thống nhận
      // ra" và "Gợi ý hôm nay" là hai thứ hiện SAU khi check-in xong.
      final content = FakeWrContentRepository()
        ..seedSituations([_sit('s1', 'Ngại phản biện với đồng nghiệp')]);
      final episodes = FakeWrEpisodeRepository()..seed(_episodes('s1', 5));

      await _pump(tester, _wrap(content: content, episodes: episodes));

      expect(find.byKey(const Key('wr_home_system_notice')), findsNothing);
    });

    // Mockup Sprint 2 §screenHome chỉ còn: cảm xúc hôm nay → Thư viện cảm xúc
    // → "Lần gần nhất bạn thấy như vậy" → "Tiếp tục hôm nay". Bản mẫu v574 đưa
    // bản nháp về lại Hôm nay ("Chiêm nghiệm đang dở"); chuyện của mấy tháng
    // trước thì không còn được nhắc ở đây.
    testWidgets('Bản nháp dở hiện lại, tình huống cũ quá 30 ngày thì không', (
      tester,
    ) async {
      final content = FakeWrContentRepository()
        ..seedSituations([
          _sit('s1', 'Ngại phản biện với đồng nghiệp', dim: ScaDimension.c2),
        ]);
      final repo = FakeWrRepository()
        ..seedTodayCheckin(_checkin(Mood.stressed));
      final episodes = FakeWrEpisodeRepository()
        ..seed([
          ..._episodes('s1', 5),
          ReflectionEpisode(
            id: 'hom-qua',
            userId: 'u1',
            humanMoment: HumanMoment.confusion,
            state: ExperienceState.exploring,
            situationCode: 's1',
            openedAt: DateTime.now().toUtc().subtract(const Duration(days: 1)),
            updatedAt: DateTime.now().toUtc().subtract(const Duration(days: 1)),
          ),
        ]);

      await _pump(
        tester,
        _wrap(content: content, episodes: episodes, repo: repo),
      );

      expect(
        find.byKey(const Key('wr_home_unfinished_reflection')),
        findsOneWidget,
      );
      expect(find.text('Chiêm nghiệm đang dở'), findsOneWidget);
      expect(find.text('ĐANG BỎ NGỎ'), findsNothing);
      expect(find.text('CÒN DỞ'), findsNothing);
      expect(find.byKey(const Key('wr_home_system_notice')), findsNothing);
      expect(find.text('HỆ THỐNG NHẬN RA'), findsNothing);
    });

    testWidgets('chưa check-in thì khối Thư viện Cảm xúc im lặng', (
      tester,
    ) async {
      // §8.3: thẻ bám vào cảm xúc vừa check-in. Không có cảm xúc thì không có
      // gì để gợi ý — bịa một mục mặc định là sai tinh thần "đúng cảm giác
      // lúc này".
      final moodContent = FakeWrMoodContentRepository()
        ..seedContent([
          fakeMoodContent(id: 'm1', mood: Mood.stressed, title: 'Ba nhịp thở'),
        ]);

      await _pump(tester, _wrap(moodContent: moodContent));

      expect(find.byKey(const Key('wr_home_mood_content')), findsNothing);
    });

    testWidgets('khối gợi ý lấy đúng mục đầu tiên theo cảm xúc đã check-in', (
      tester,
    ) async {
      final repo = FakeWrRepository()
        ..seedTodayCheckin(_checkin(Mood.stressed));
      final moodContent = FakeWrMoodContentRepository()
        ..seedContent([
          // sortOrder 2 nạp trước để chắc chắn thẻ chọn theo THỨ TỰ chứ không
          // phải theo thứ tự trả về của kho.
          fakeMoodContent(
            id: 'm2',
            mood: Mood.stressed,
            sortOrder: 2,
            title: 'Bài thứ hai',
          ),
          fakeMoodContent(
            id: 'm1',
            mood: Mood.stressed,
            sortOrder: 1,
            title: 'Ba nhịp thở trước khi phản hồi',
            kind: 'HEALING AUDIO',
            duration: '3 phút',
            type: MoodContentType.audio,
          ),
          fakeMoodContent(id: 'm9', mood: Mood.happy, title: 'Bài của vui'),
        ]);

      await _pump(tester, _wrap(moodContent: moodContent, repo: repo));

      expect(find.byKey(const Key('wr_home_mood_content')), findsOneWidget);
      expect(find.text('Ba nhịp thở trước khi phản hồi'), findsOneWidget);
      expect(find.text('Dành cho lúc Căng thẳng'), findsOneWidget);
      expect(find.text('3 phút'), findsOneWidget);
      expect(find.text('Điểm dừng 3 phút'), findsOneWidget);
      // Không được lấy nhầm mục của cảm xúc khác.
      expect(find.text('Bài của vui'), findsNothing);
      expect(find.text('Bài thứ hai'), findsNothing);
    });

    testWidgets('mở lại app sang ngày mới thì cảm xúc hôm qua không còn', (
      tester,
    ) async {
      var day = DateTime(2026, 12, 28);
      final repo = FakeWrRepository();
      await _pump(tester, _wrap(repo: repo, today: () => day));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(WrHomeScreen)),
      );
      void resume() {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
      }

      container.read(pendingMoodProvider.notifier).state = Mood.stressed;
      resume();
      await tester.pumpAndSettle();
      // Cùng ngày thì giữ nguyên.
      expect(container.read(pendingMoodProvider), Mood.stressed);

      day = DateTime(2026, 12, 29);
      resume();
      await tester.pumpAndSettle();
      expect(container.read(pendingMoodProvider), isNull);
    });

    testWidgets('nhãn thẻ đổi theo từng cảm xúc', (tester) async {
      // Người vừa chọn "đang vui" mà thấy "Dành cho lúc Căng thẳng" thì thẻ mất
      // hết ý nghĩa.
      const expected = {
        Mood.stressed: 'Căng thẳng',
        Mood.tired: 'Mệt mỏi',
        Mood.foggy: 'Mơ hồ',
        Mood.outofsync: 'Lệch nhịp',
        Mood.okay: 'Khá ổn',
        Mood.happy: 'Đang vui',
      };

      for (final entry in expected.entries) {
        final repo = FakeWrRepository()..seedTodayCheckin(_checkin(entry.key));
        final moodContent = FakeWrMoodContentRepository()
          ..seedContent([fakeMoodContent(id: 'c', mood: entry.key)]);

        await _pump(tester, _wrap(moodContent: moodContent, repo: repo));
        expect(
          find.text('Dành cho lúc ${entry.value}'),
          findsOneWidget,
          reason: 'sai nhãn cho ${entry.key.name}',
        );
      }
    });

    testWidgets('thẻ nghe audio gọn: không nhãn Nháp, có nút Nghe ngay', (
      tester,
    ) async {
      final repo = FakeWrRepository()..seedTodayCheckin(_checkin(Mood.okay));
      final moodContent = FakeWrMoodContentRepository()
        ..seedContent([
          fakeMoodContent(id: 'm1', mood: Mood.okay, placeholder: true),
        ]);

      await _pump(tester, _wrap(moodContent: moodContent, repo: repo));
      // Phông của môi trường test rộng hơn phông thật; khung thường sẽ đẩy
      // link xuống dòng dù trên máy hai nút vừa một hàng.
      tester.view.physicalSize = const Size(1800, 3000);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('wr_home_mood_content')), findsOneWidget);
      expect(find.text('Nháp'), findsNothing);
      expect(find.byIcon(Icons.headphones_outlined), findsOneWidget);
      final listen = find.byKey(const Key('wr_home_mood_listen'));
      expect(listen, findsOneWidget);
      // Ảnh "Chỉnh" mục D6: hai nút cùng một hàng, nút nghe bên trái.
      final link = find.byKey(const Key('wr_home_mood_library_link'));
      expect(
        tester.getCenter(listen).dy,
        moreOrLessEquals(tester.getCenter(link).dy, epsilon: 1),
      );
      expect(tester.getRect(listen).right, lessThan(tester.getRect(link).left));
      expect(find.byKey(const Key('wr_home_mood_content_image')), findsNothing);
    });

    testWidgets('chạm thẻ mở Thư viện của đúng cảm xúc', (tester) async {
      final repo = FakeWrRepository()..seedTodayCheckin(_checkin(Mood.tired));
      final moodContent = FakeWrMoodContentRepository()
        ..seedContent([fakeMoodContent(id: 'abc', mood: Mood.tired)]);

      await _pump(tester, _wrap(moodContent: moodContent, repo: repo));
      await tester.tap(find.byKey(const Key('wr_home_mood_content_card')));
      await tester.pumpAndSettle();

      expect(find.text('THƯ VIỆN tired'), findsOneWidget);
    });

    testWidgets('link Đọc góc nhìn mở Thư viện của đúng cảm xúc', (
      tester,
    ) async {
      final repo = FakeWrRepository()..seedTodayCheckin(_checkin(Mood.happy));
      final moodContent = FakeWrMoodContentRepository()
        ..seedContent([fakeMoodContent(id: 'm1', mood: Mood.happy)]);

      await _pump(tester, _wrap(moodContent: moodContent, repo: repo));
      await tester.tap(find.byKey(const Key('wr_home_mood_library_link')));
      await tester.pumpAndSettle();

      expect(find.text('THƯ VIỆN happy'), findsOneWidget);
    });

    group('Lần gần nhất bạn thấy như vậy', () {
      // Ngày quá khứ theo giờ Việt Nam, và một mốc UTC rơi đúng vào ngày đó
      // (10:00 sáng giờ Việt Nam).
      DateTime pastDay(int daysAgo) =>
          todayVnFrom(DateTime.now().toUtc()).subtract(Duration(days: daysAgo));
      DateTime utcOn(DateTime day) =>
          DateTime.utc(day.year, day.month, day.day, 3);
      String ddmm(DateTime d) =>
          '${d.day.toString().padLeft(2, '0')}/'
          '${d.month.toString().padLeft(2, '0')}';

      ReflectionEpisode written(String id, DateTime day, String? text) =>
          ReflectionEpisode(
            id: id,
            userId: 'u1',
            humanMoment: HumanMoment.confusion,
            state: ExperienceState.integrated,
            // Mỗi lần một tình huống: lặp lại thì thẻ "Thử để ý hôm nay" đứng
            // trước và khối này lùi vào "Xem thêm".
            situationCode: id,
            notes: {if (text != null) 'explore': text},
            openedAt: utcOn(day),
          );

      Checkin pastCheckin(DateTime day, Mood mood) => Checkin(
        id: 'ck-${day.toIso8601String()}',
        userId: 'u1',
        mood: mood,
        checkinDate: day,
        createdAt: day,
      );

      testWidgets('hiện dòng người dùng viết ở lần gần nhất cùng cảm xúc', (
        tester,
      ) async {
        final d3 = pastDay(3);
        final d5 = pastDay(5);
        final d8 = pastDay(8);
        final repo = FakeWrRepository()
          ..seedTodayCheckin(_checkin(Mood.stressed))
          ..seedPastCheckin(pastCheckin(d3, Mood.happy))
          ..seedPastCheckin(pastCheckin(d5, Mood.stressed))
          ..seedPastCheckin(pastCheckin(d8, Mood.stressed));
        final episodes = FakeWrEpisodeRepository()
          ..seed([
            written('vui', d3, 'Hôm đó vui.'),
            written('gan', d5, 'Mình nhận thêm việc dù biết là không kịp.'),
            written('xa', d8, 'Một lần căng thẳng cũ hơn.'),
          ]);

        await _pump(tester, _wrap(repo: repo, episodes: episodes));

        expect(find.byKey(const Key('wr_home_latest_insight')), findsOneWidget);
        expect(
          find.text('“Mình nhận thêm việc dù biết là không kịp.”'),
          findsOneWidget,
        );
        expect(find.text(ddmm(d5)), findsOneWidget);
        expect(find.textContaining('Hôm đó vui'), findsNothing);
      });

      testWidgets('không có lần nào cùng cảm xúc thì ẩn khối, không câu mẫu', (
        tester,
      ) async {
        final d3 = pastDay(3);
        final repo = FakeWrRepository()
          ..seedTodayCheckin(_checkin(Mood.okay))
          ..seedPastCheckin(pastCheckin(d3, Mood.stressed));
        final episodes = FakeWrEpisodeRepository()
          ..seed([written('a', d3, 'Chuyện hôm căng thẳng.')]);

        await _pump(tester, _wrap(repo: repo, episodes: episodes));

        expect(find.byKey(const Key('wr_home_latest_insight')), findsNothing);
        // Câu mẫu `MOOD_LAST_ENTRY` của mockup không bao giờ lộ ra.
        expect(find.textContaining('làm xong được việc đã hoãn'), findsNothing);
      });

      testWidgets('Insight đã lưu không còn là nguồn của khối này', (
        tester,
      ) async {
        final intel = FakeWrIntelligenceRepository()
          ..seedInsights([
            WrInsight(
              userId: 'u1',
              content: 'Tôi thường im lặng vì sợ phán xét.',
              createdAt: DateTime(2026, 6, 20),
            ),
          ]);
        final repo = FakeWrRepository()
          ..seedTodayCheckin(_checkin(Mood.stressed));

        await _pump(tester, _wrap(intel: intel, repo: repo));

        expect(find.byKey(const Key('wr_home_latest_insight')), findsNothing);
      });
    });

    testWidgets(
      'Việc tự rèn luyện chưa làm hôm nay KHÔNG còn hiện trên Home: "Việc bạn tự đặt" đã ẩn khỏi Phát triển (06/10)',
      (tester) async {
        final now = DateTime.now();
        final actionsRepo = FakeWrUserActionRepository()
          ..seed([
            WrUserAction(
              id: 'act-1',
              title: 'Lắng nghe trọn vẹn khi họp',
              createdAt: now.subtract(const Duration(days: 3)),
              doneDays: [
                now.subtract(const Duration(days: 2)),
                now.subtract(const Duration(days: 1)),
              ],
            ),
          ]);

        await _pump(tester, _wrap(userActions: actionsRepo));

        expect(find.byKey(const Key('wr_home_user_action_card')), findsNothing);
        expect(find.textContaining('Việc tự rèn luyện'), findsNothing);
      },
    );

    testWidgets(
      'Việc tự rèn luyện đã làm hôm nay hoặc đã hoàn thành thì không hiện thẻ nhắc trên Home',
      (tester) async {
        final now = DateTime.now();
        final actionsRepo = FakeWrUserActionRepository()
          ..seed([
            WrUserAction(
              id: 'act-1',
              title: 'Đã làm hôm nay',
              createdAt: now.subtract(const Duration(days: 2)),
              doneDays: [now],
            ),
            WrUserAction(
              id: 'act-2',
              title: 'Đã đóng hoàn tất',
              createdAt: now.subtract(const Duration(days: 5)),
              completedAt: now.subtract(const Duration(days: 1)),
            ),
          ]);

        await _pump(tester, _wrap(userActions: actionsRepo));

        expect(find.byKey(const Key('wr_home_user_action_card')), findsNothing);
      },
    );

    test(
      'noticeWindowSituationIds dùng cửa sổ 30 ngày và loại nhãn bị từ chối',
      () {
        expect(kSystemNoticeThreshold, kWrNeedMin);
        final now = DateTime(2026, 12, 28, 10);
        final eps = [
          ReflectionEpisode(
            id: 'ok1',
            userId: 'u1',
            humanMoment: HumanMoment.confusion,
            situationCode: 'C2-01',
            openedAt: now.subtract(const Duration(days: 5)),
          ),
          ReflectionEpisode(
            id: 'rej',
            userId: 'u1',
            humanMoment: HumanMoment.confusion,
            situationCode: 'C2-01',
            notes: const {'label_rejected': 'true'},
            openedAt: now.subtract(const Duration(days: 3)),
          ),
          ReflectionEpisode(
            id: 'old',
            userId: 'u1',
            humanMoment: HumanMoment.confusion,
            situationCode: 'C2-01',
            openedAt: now.subtract(
              const Duration(days: kWrRepeatWindowDays + 2),
            ),
          ),
        ];
        expect(noticeWindowSituationIds(eps, now: now), ['C2-01']);
      },
    );

    testWidgets(
      'Chiêm nghiệm sâu từ Hôm nay truyền mood và bỏ qua màn năng lượng',
      (tester) async {
        final repo = FakeWrRepository()
          ..seedTodayCheckin(
            Checkin(
              id: 'ck-1',
              userId: 'u1',
              energy: CheckinEnergy.low,
              mood: Mood.stressed,
              checkinDate: DateTime(2026, 12, 28),
              createdAt: DateTime(2026, 12, 28),
            ),
          );
        final container = ProviderContainer(
          overrides: [
            wrRepositoryProvider.overrideWithValue(repo),
            currentUserIdProvider.overrideWithValue('u1'),
          ],
        );
        addTearDown(container.dispose);

        final router = GoRouter(
          initialLocation: '/home',
          routes: [
            GoRoute(path: '/home', builder: (_, __) => const WrHomeScreen()),
            GoRoute(
              path: '/wr/flow/step',
              builder: (_, __) => const Scaffold(body: Text('STEP_1')),
            ),
            GoRoute(
              path: '/wr/flow/energy',
              builder: (_, __) => const Scaffold(body: Text('ENERGY')),
            ),
          ],
        );

        await _pump(
          tester,
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              builder: wrTextScaleBuilder,
              routerConfig: router,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('vi'),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('wr_home_deep_reflect')));
        await tester.pumpAndSettle();

        expect(find.text('STEP_1'), findsOneWidget);
        expect(find.text('ENERGY'), findsNothing);
        expect(container.read(pendingMoodProvider), Mood.stressed);
        expect(container.read(pendingEnergyProvider), CheckinEnergy.low);
        expect(container.read(wrAppMoodProvider), 'stress');
      },
    );

    testWidgets('Thử để ý hôm nay ẩn khi lần lặp thứ 2 bị từ chối nhãn', (
      tester,
    ) async {
      final now = DateTime.now();
      final content = FakeWrContentRepository()
        ..seedSituations([_sit('C2-01', 'Bị ngắt lời khi họp')]);
      final repo = FakeWrRepository()
        ..seedTodayCheckin(_checkin(Mood.stressed));

      final rejectedEpisodes = FakeWrEpisodeRepository()
        ..seed([
          ReflectionEpisode(
            id: 'a',
            userId: 'u1',
            humanMoment: HumanMoment.confusion,
            state: ExperienceState.integrated,
            situationCode: 'C2-01',
            openedAt: now.subtract(const Duration(days: 2)),
          ),
          ReflectionEpisode(
            id: 'b',
            userId: 'u1',
            humanMoment: HumanMoment.confusion,
            state: ExperienceState.integrated,
            situationCode: 'C2-01',
            notes: const {'label_rejected': 'true'},
            openedAt: now.subtract(const Duration(days: 1)),
          ),
        ]);
      await _pump(
        tester,
        _wrap(content: content, repo: repo, episodes: rejectedEpisodes),
      );
      expect(find.byKey(const Key('wr_home_system_notice')), findsNothing);
    });

    testWidgets('Thử để ý hôm nay hiện khi đủ 2 lần hợp lệ trong 30 ngày', (
      tester,
    ) async {
      final now = DateTime.now();
      final content = FakeWrContentRepository()
        ..seedSituations([_sit('C2-01', 'Bị ngắt lời khi họp')]);
      final repo = FakeWrRepository()
        ..seedTodayCheckin(_checkin(Mood.stressed));

      final validEpisodes = FakeWrEpisodeRepository()
        ..seed([
          ReflectionEpisode(
            id: 'a',
            userId: 'u1',
            humanMoment: HumanMoment.confusion,
            state: ExperienceState.integrated,
            situationCode: 'C2-01',
            openedAt: now.subtract(const Duration(days: 2)),
          ),
          ReflectionEpisode(
            id: 'b',
            userId: 'u1',
            humanMoment: HumanMoment.confusion,
            state: ExperienceState.integrated,
            situationCode: 'C2-01',
            openedAt: now.subtract(const Duration(days: 1)),
          ),
        ]);
      await _pump(
        tester,
        _wrap(content: content, repo: repo, episodes: validEpisodes),
      );
      expect(find.byKey(const Key('wr_home_system_notice')), findsOneWidget);
    });

    testWidgets(
      'WrAfterSave dọn thẻ Mang về Hôm nay sau phản chiếu và có đủ liên kết không tiền tố cấm',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          wrCarryKey('u1'): 'Điều mang về',
        });
        final now = DateTime.now();
        final ep = ReflectionEpisode(
          id: 's1',
          userId: 'u1',
          humanMoment: HumanMoment.confusion,
          state: ExperienceState.integrated,
          situationCode: 'C2-01',
          tinyAction: 'Hỏi lại rõ phạm vi',
          openedAt: now,
          closedAt: now,
        );
        final epsRepo = FakeWrEpisodeRepository()
          ..seed([
            ep,
            ReflectionEpisode(
              id: 's2',
              userId: 'u1',
              humanMoment: HumanMoment.confusion,
              state: ExperienceState.integrated,
              situationCode: 'C2-01',
              openedAt: now.subtract(const Duration(days: 2)),
              closedAt: now.subtract(const Duration(days: 2)),
            ),
          ]);
        final container = ProviderContainer(
          overrides: [
            wrEpisodeRepositoryProvider.overrideWithValue(epsRepo),
            currentUserIdProvider.overrideWithValue('u1'),
          ],
        );
        addTearDown(container.dispose);
        // Nạp trước carry.
        expect(await container.read(wrCarryProvider.future), 'Điều mang về');

        final router = GoRouter(
          initialLocation: '/done',
          routes: [
            GoRoute(
              path: '/done',
              builder: (_, __) => Scaffold(
                body: SingleChildScrollView(
                  child: WrAfterSave(episode: ep, onLeave: () {}),
                ),
              ),
            ),
            GoRoute(
              path: '/wr/experience-interpret',
              builder: (_, __) => const Scaffold(body: Text('INSIGHTS')),
            ),
            GoRoute(
              path: '/wr/patterns',
              builder: (_, __) => const Scaffold(body: Text('PATTERNS')),
            ),
            GoRoute(
              path: '/wr/career-memory',
              builder: (_, __) => const Scaffold(body: Text('CAREER_MEMORY')),
            ),
          ],
        );

        await _pump(
          tester,
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              builder: wrTextScaleBuilder,
              routerConfig: router,
            ),
          ),
        );

        expect(container.read(wrCarryProvider).valueOrNull, isNull);
        expect(find.byKey(const Key('wr_after_save_practice')), findsOneWidget);
        expect(find.byKey(const Key('wr_after_save_repeat')), findsOneWidget);
        expect(find.byKey(const Key('wr_after_save_insight')), findsOneWidget);
        expect(find.byKey(const Key('wr_after_save_journey')), findsOneWidget);
        for (final forbidden in const [
          'Lần nhìn lại: ',
          'Lần đầu thử một cách khác: ',
          'Bắt đầu thực hành: ',
          'Thử khác đi: ',
        ]) {
          expect(find.textContaining(forbidden), findsNothing);
        }
      },
    );
  });
}

/// Check-in hôm nay với [mood] — chỉ cần đúng trường `mood` cho các test thẻ
/// Thư viện Nội dung Cảm xúc.
Checkin _checkin(Mood mood) => Checkin(
  id: 'ck-1',
  userId: 'u1',
  mood: mood,
  checkinDate: DateTime(2026, 7, 28),
  createdAt: DateTime(2026, 7, 28),
);
