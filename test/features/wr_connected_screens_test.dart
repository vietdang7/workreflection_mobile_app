// Dữ liệu nhập ở một màn phải đi tiếp sang màn sau (góp ý của khách
// 24/12/2026): ghi nhanh → Hành trình, phép thử → Phát triển, điểm lặp lại →
// chủ đề, Hành trình → Hôm nay, chủ đề → Người đồng hành.
//
// Run: flutter test test/features/wr_connected_screens_test.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workreflection_mobile/core/data/wr_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_episode_repository.dart';
import 'package:workreflection_mobile/core/data/wr_intelligence_repository.dart';
import 'package:workreflection_mobile/core/data/wr_mood_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_reading_feedback_repository.dart';
import 'package:workreflection_mobile/core/data/wr_repository.dart';
import 'package:workreflection_mobile/core/data/wr_user_action_repository.dart';
import 'package:workreflection_mobile/core/logic/wr_quick_capture.dart';
import 'package:workreflection_mobile/core/logic/wr_skill_formation.dart';
import 'package:workreflection_mobile/core/logic/wr_story_practice.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/features/wr/carry_provider.dart';
import 'package:workreflection_mobile/features/wr/presentation/flow/wr_detail_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/flow/wr_step_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/widgets/wr_after_save.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_growth_journey_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_home_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_journey_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_pattern_detail_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_practice_theme_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_skill_moment.dart';
import 'package:workreflection_mobile/features/wr/story_practice_service.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';
import 'package:workreflection_mobile/l10n/app_localizations.dart';

import '../support/fake_reading_feedback_repository.dart';
import '../support/fake_repository.dart';
import '../support/fake_wr_content_repository.dart';
import '../support/fake_wr_episode_repository.dart';
import '../support/fake_wr_intelligence_repository.dart';
import '../support/fake_wr_mood_content_repository.dart';
import '../support/fake_wr_user_action_repository.dart';
import '../support/practice_try.dart';

const _sit = WrSituation(
  code: 'C2-01',
  text: 'Tôi bị ngắt lời giữa chừng',
  scaDimension: ScaDimension.c2,
  wave: 1,
);

ReflectionEpisode _ep(String id, {String? action, int daysAgo = 1}) =>
    ReflectionEpisode(
      id: id,
      userId: 'u1',
      humanMoment: HumanMoment.confusion,
      state: ExperienceState.integrated,
      situationCode: 'C2-01',
      scaDimension: ScaDimension.c2,
      notes: {'explore': 'Chuyện $id'},
      tinyAction: action,
      openedAt: DateTime.now().subtract(Duration(days: daysAgo)),
      closedAt: DateTime.now().subtract(Duration(days: daysAgo)),
    );

class _H {
  final content = FakeWrContentRepository()..seedSituations([_sit]);
  final intel = FakeWrIntelligenceRepository();
  final episodes = FakeWrEpisodeRepository();
  final feedback = FakeReadingFeedbackRepository();
  Object? askExtra;

  Widget app(String initial, {Widget? home}) {
    final router = GoRouter(
      initialLocation: initial,
      routes: [
        GoRoute(path: '/test', builder: (_, __) => home!),
        GoRoute(path: '/home', builder: (_, __) => const WrHomeScreen()),
        GoRoute(
          path: '/wr/growth',
          builder: (_, __) => const Scaffold(body: Text('GROWTH')),
        ),
        GoRoute(
          path: '/wr/growth/theme/:id',
          builder: (_, s) =>
              WrPracticeThemeScreen(themeId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/wr/pattern/:code',
          builder: (_, s) =>
              WrPatternDetailScreen(situationCode: s.pathParameters['code']!),
        ),
        GoRoute(
          path: '/wr/patterns',
          builder: (_, __) => const Scaffold(body: Text('PATTERNS')),
        ),
        GoRoute(
          path: '/wr/career-memory',
          builder: (_, __) => const Scaffold(body: Text('MEMORY')),
        ),
        GoRoute(
          path: '/wr/paywall',
          builder: (_, __) => const Scaffold(body: Text('PAYWALL')),
        ),
        GoRoute(
          path: '/wr/episode/:id',
          builder: (_, s) =>
              Scaffold(body: Text('EPISODE ${s.pathParameters['id']}')),
        ),
        GoRoute(
          path: '/wr/ask',
          builder: (_, s) {
            askExtra = s.extra;
            return const Scaffold(body: Text('ASK'));
          },
        ),
        GoRoute(
          path: '/wr/flow/step',
          builder: (_, __) => const WrStepScreen(),
        ),
        GoRoute(
          path: '/wr/flow/detail',
          builder: (_, __) => const WrDetailScreen(),
        ),
      ],
    );
    return ProviderScope(
      overrides: [
        wrContentRepositoryProvider.overrideWithValue(content),
        wrIntelligenceRepositoryProvider.overrideWithValue(intel),
        wrEpisodeRepositoryProvider.overrideWithValue(episodes),
        wrRepositoryProvider.overrideWithValue(FakeWrRepository()),
        wrMoodContentRepositoryProvider.overrideWithValue(
          FakeWrMoodContentRepository(),
        ),
        wrUserActionRepositoryProvider.overrideWithValue(
          FakeWrUserActionRepository(),
        ),
        wrReadingFeedbackRepositoryProvider.overrideWithValue(feedback),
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
}

Future<void> _pump(WidgetTester tester, Widget app) async {
  tester.view.physicalSize = const Size(1080, 6000);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

Widget _afterSave(ReflectionEpisode e) => Scaffold(
  body: SingleChildScrollView(
    child: WrAfterSave(episode: e, onLeave: () {}),
  ),
);

void main() {
  setUp(() {
    rootBundle.clear();
    SharedPreferences.setMockInitialValues({});
  });

  group('Chủ đề dựng từ ghi nhận', () {
    test('tên theo tình huống, phép thử đã chọn đứng đầu, đủ bốn bước', () {
      final built = buildStoryPracticeTheme(
        themeId: 'u-1',
        userId: 'u1',
        episode: _ep('a', action: 'Nói nốt ý của mình'),
        situation: _sit,
        options: const [(title: 'Cách khác', detail: 'x')],
      );
      expect(built.theme.title, 'Nói nốt ý của mình');
      expect(built.theme.mentorOptions.map((o) => o.title), [
        'Nói nốt ý của mình',
        'Cách khác',
      ]);
      expect(built.steps, hasLength(4));
      expect(themeIsAbout(built.theme, _sit), isTrue);
    });
  });

  testWidgets('Đưa phép thử vào Phát triển: tạo chủ đề rồi mở đúng chủ đề', (
    tester,
  ) async {
    final h = _H();
    final e = _ep('a', action: 'Nói nốt ý của mình');
    h.episodes.seed([e]);
    await _pump(tester, h.app('/test', home: _afterSave(e)));
    await _tap(tester, 'wr_after_save_practice');

    expect(h.intel.createUserThemeCalls, hasLength(1));
    final theme = h.intel.createUserThemeCalls.single.theme;
    // Máy chủ chỉ nhận mã bắt đầu bằng `u-`.
    expect(theme.themeId, startsWith('u-'));
    expect(find.byType(WrPracticeThemeScreen), findsOneWidget);
    final enrolled = await h.intel.fetchEnrollments('u1');
    expect(enrolled.single.pendingChoice, '${theme.themeId}-o1');

    // Ghi nhận gốc nằm ngay trong chủ đề, bấm vào là đọc lại được.
    await _tap(tester, 'wr_practice_evidence');
    await tester.tap(find.text('“Chuyện a”').last);
    await tester.pumpAndSettle();
    expect(find.text('EPISODE a'), findsOneWidget);
  });

  testWidgets('cùng tình huống lần nữa: mở lại chủ đề cũ, không tạo thêm', (
    tester,
  ) async {
    final h = _H();
    final built = buildStoryPracticeTheme(
      themeId: 'u-cu',
      userId: 'u1',
      episode: _ep('a', action: 'Nói nốt ý của mình'),
      situation: _sit,
      options: const [],
    );
    await h.intel.createUserTheme(
      userId: 'u1',
      theme: built.theme,
      steps: built.steps,
    );
    h.intel.createUserThemeCalls.clear();
    final e = _ep('b', action: 'Nói nốt ý của mình');
    h.episodes.seed([e]);
    await _pump(tester, h.app('/test', home: _afterSave(e)));
    await _tap(tester, 'wr_after_save_practice');

    expect(h.intel.createUserThemeCalls, isEmpty);
    expect(find.byType(WrPracticeThemeScreen), findsOneWidget);
  });

  testWidgets('chủ đề → Người đồng hành: mang theo tên chủ đề', (tester) async {
    final h = _H();
    final built = buildStoryPracticeTheme(
      themeId: 'u-1',
      userId: 'u1',
      episode: _ep('a'),
      situation: _sit,
      options: const [],
    );
    await h.intel.createUserTheme(
      userId: 'u1',
      theme: built.theme,
      steps: built.steps,
    );
    await _pump(tester, h.app('/wr/growth/theme/u-1'));
    await _tap(tester, 'wr_practice_theme_ask');
    expect(h.askExtra, contains(built.theme.title));
  });

  testWidgets('Điểm lặp lại: câu trả lời được lưu và còn đó khi mở lại', (
    tester,
  ) async {
    final h = _H();
    h.episodes.seed([_ep('a'), _ep('b', daysAgo: 2)]);
    await _pump(tester, h.app('/wr/pattern/C2-01'));
    await _tap(tester, 'wr_pattern_disagree');
    expect(h.feedback.rows.single.kind, 'pattern:C2-01');
    expect(h.feedback.rows.single.fb.match, isFalse);

    await tester.pumpWidget(const SizedBox());
    await _pump(tester, h.app('/wr/pattern/C2-01'));
    expect(find.byKey(const Key('wr_pattern_disagreed')), findsOneWidget);
    expect(find.byKey(const Key('wr_pattern_agree')), findsNothing);
  });

  testWidgets('Điểm lặp lại: đúng với mình → thành chủ đề thực hành', (
    tester,
  ) async {
    final h = _H();
    h.episodes.seed([_ep('a'), _ep('b', action: 'Nói nốt', daysAgo: 2)]);
    await _pump(tester, h.app('/wr/pattern/C2-01'));
    await _tap(tester, 'wr_pattern_agree');
    await _tap(tester, 'wr_pattern_to_practice');
    expect(
      h.intel.createUserThemeCalls.single.theme.mentorOptions.first.title,
      'Nói nốt',
    );
    expect(find.byType(WrPracticeThemeScreen), findsOneWidget);
  });

  testWidgets('mang về Hôm nay: hiện thẻ, ghi lại xong thì thẻ cất đi', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({wrCarryKey('u1'): 'Điều mang về'});
    final h = _H();
    await _pump(tester, h.app('/home'));
    expect(find.text('Điều mang về'), findsOneWidget);

    await _tap(tester, 'wr_home_carry_write');
    expect(find.text('Chuyện đó diễn ra thế nào?'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('wr_quick_capture_field')),
      'Hôm nay lại gặp',
    );
    await _tap(tester, 'wr_quick_capture_submit');
    // TF-IDF không đủ chắc trên câu ngắn -> lưu thẳng không nhãn (SnackBar),
    // và vẫn cất thẻ "Mang về Hôm nay".
    expect(find.byKey(const Key('wr_quick_capture_saved')), findsOneWidget);
    expect(find.byKey(const Key('wr_home_carry')), findsNothing);
    final sp = await SharedPreferences.getInstance();
    expect(sp.getString(wrCarryKey('u1')), isNull);
  });

  testWidgets('đào sâu một ghi nhanh: giữ chữ đã viết, không tạo bản thứ hai', (
    tester,
  ) async {
    final h = _H();
    h.content.seedSituations([
      _sit,
      const WrSituation(
        code: 'S1-01',
        text: 'Mục tiêu dự án thay đổi liên tục',
        scaDimension: ScaDimension.s1,
        wave: 1,
      ),
    ]);
    await _pump(tester, h.app('/home'));
    await _tap(tester, 'wr_home_save_moment');
    const note = 'Tôi bị ngắt lời giữa chừng hôm nay';
    await tester.enterText(
      find.byKey(const Key('wr_quick_capture_field')),
      note,
    );
    await _tap(tester, 'wr_quick_capture_submit');
    // Tầng 1 TF-IDF gợi ý đúng tình huống -> bấm "Đúng rồi".
    await _tap(tester, 'wr_label_confirm_yes');
    await _tap(tester, 'wr_after_save_deepen');

    expect(h.episodes.episodes, hasLength(1));
    expect(find.byType(WrDetailScreen), findsOneWidget);
    expect(find.text(note), findsOneWidget);
  });

  testWidgets('đào sâu rồi bỏ dở: ghi nhanh vẫn nằm trong Hành trình', (
    tester,
  ) async {
    final e = ReflectionEpisode(
      id: 'q',
      userId: 'u1',
      humanMoment: HumanMoment.confusion,
      state: ExperienceState.reactivated,
      situationCode: 'C2-01',
      notes: quickCaptureNotes('Sếp ngắt lời mình', const []),
      openedAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    final entries = buildJourneyEntries(
      episodes: [e],
      events: const [],
      situationLabels: const {'C2-01': 'Tôi bị ngắt lời giữa chừng'},
      situations: const [_sit],
      stories: const [],
    );
    expect(entries.single.subtitle, 'Sếp ngắt lời mình');
  });

  testWidgets('mở bản nháp từ "Xem thêm": tấm đó đóng lại, không nằm chờ', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({wrCarryKey('u1'): 'Điều mang về'});
    final h = _H();
    h.episodes.seed([
      _ep('nhap', daysAgo: 0).copyWith(state: ExperienceState.exploring),
    ]);
    await _pump(tester, h.app('/home'));
    await _tap(tester, 'wr_home_more_notices');
    await _tap(tester, 'wr_home_unfinished_reflection');
    expect(find.byType(WrDetailScreen), findsOneWidget);

    GoRouter.of(tester.element(find.byType(WrDetailScreen))).go('/home');
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('wr_home_unfinished_reflection')),
      findsNothing,
    );
  });

  testWidgets('vỏ bốn tab thật: mở chủ đề trên tab Phát triển, lùi về đó', (
    tester,
  ) async {
    late GoRouter router;
    StatefulShellBranch tab(String path) => StatefulShellBranch(
      routes: [
        GoRoute(
          path: path,
          builder: (_, __) => Scaffold(body: Text('TAB $path')),
        ),
      ],
    );
    router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/wr/pattern',
          builder: (_, __) => const Scaffold(body: Text('PATTERN')),
        ),
        GoRoute(
          path: '/wr/growth/theme/:id',
          builder: (_, s) =>
              Scaffold(body: Text('THEME ${s.pathParameters['id']}')),
        ),
        StatefulShellRoute.indexedStack(
          builder: (_, __, shell) => shell,
          branches: [tab('/home'), tab('/wr/growth')],
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    for (final from in ['/home', '/wr/growth']) {
      router.go(from);
      await tester.pumpAndSettle();
      router.push('/wr/pattern');
      await tester.pumpAndSettle();
      openPracticeThemeInGrowth(router, 'u-1');
      await tester.pumpAndSettle();
      expect(find.text('THEME u-1'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('TAB /wr/growth'), findsOneWidget);
      expect(find.text('PATTERN'), findsNothing);
    }
  });

  testWidgets('Nhật ký: chủ đề chưa xong bước vẫn ghi được lần thử', (
    tester,
  ) async {
    resetMaintainGuardsForTest();
    final h = _H();
    final built = buildStoryPracticeTheme(
      themeId: 'u-1',
      userId: 'u1',
      episode: _ep('a'),
      situation: _sit,
      options: const [],
    );
    await h.intel.createUserTheme(
      userId: 'u1',
      theme: built.theme,
      steps: built.steps,
    );
    await _pump(tester, h.app('/test', home: const WrGrowthJourneyScreen()));
    if (find.text('Ghi nhận một lần thử').evaluate().isEmpty) {
      await tester.tap(find.text(built.theme.title).first);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Ghi nhận một lần thử'));
    await tester.pumpAndSettle();
    await fillPracticeTry(tester);
    await tester.pumpAndSettle();

    expect(
      h.content.insertMemoryEventCalls.where(
        (e) => e.behavior == kPracticeMaintainedBehavior,
      ),
      hasLength(1),
    );
    expect(find.text('✓ Đã ghi hôm nay'), findsOneWidget);
    expect(find.text('Ghi nhận một lần thử'), findsNothing);
  });

  testWidgets(
    'Nhật ký: mục practice_step_done không có ghi chú không lặp lại tên chủ đề',
    (tester) async {
      resetMaintainGuardsForTest();
      final h = _H();
      final built = buildStoryPracticeTheme(
        themeId: 'u-dedup',
        userId: 'u1',
        episode: _ep('a', action: 'Chủ động nêu ý'),
        situation: _sit,
        options: const [],
      );
      await h.intel.createUserTheme(
        userId: 'u1',
        theme: built.theme,
        steps: built.steps,
      );
      await h.content.insertMemoryEvent(
        CareerMemoryEvent(
          id: 'ev-step-1',
          userId: 'u1',
          behavior: 'practice_step_done',
          themeId: 'u-dedup',
          reflectionText:
              '${built.theme.title} · Nhận diện: Quan sát lúc muốn im lặng',
          createdAt: DateTime(2026, 12, 20),
        ),
      );
      await _pump(tester, h.app('/test', home: const WrGrowthJourneyScreen()));
      await tester.tap(find.text(built.theme.title).first);
      await tester.pumpAndSettle();

      // Dòng thử chỉ hiện phần hành động của bước, không lặp lại tên chủ đề.
      expect(find.text('Quan sát lúc muốn im lặng'), findsOneWidget);
      expect(
        find.text('${built.theme.title} · Nhận diện: Quan sát lúc muốn im lặng'),
        findsNothing,
      );
    },
  );
}
