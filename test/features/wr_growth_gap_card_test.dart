// Thẻ "Từ khoảng trống" ở tab Phát triển chạy theo ma trận 4 ô.
//
// Run: flutter test test/features/wr_growth_gap_card_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workreflection_mobile/core/data/workshop_repository.dart';
import 'package:workreflection_mobile/core/data/wr_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_episode_repository.dart';
import 'package:workreflection_mobile/core/data/wr_intelligence_repository.dart';
import 'package:workreflection_mobile/core/logic/wr_career_memory_rules.dart'
    show kThemeBehavior;
import 'package:workreflection_mobile/core/logic/wr_gap_matrix.dart';
import 'package:workreflection_mobile/core/logic/wr_story_practice.dart';
import 'package:workreflection_mobile/core/logic/wr_ui_copy.dart' show kWrDimNoun;
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';
import 'package:workreflection_mobile/core/models/wr_intelligence.dart';
import 'package:workreflection_mobile/core/models/wr_jd_flag.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/features/wr/growth_providers.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_growth_screen.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';
import 'package:workreflection_mobile/l10n/app_localizations.dart';

import '../support/fake_workshop_repository.dart';
import '../support/fake_wr_content_repository.dart';
import '../support/fake_wr_episode_repository.dart';
import '../support/fake_wr_intelligence_repository.dart';

const _cell1 = [
  GapReading(dimension: ScaDimension.s1, need: 3, condition: 2.0),
  GapReading(dimension: ScaDimension.a2, need: 0, condition: 4.5),
];
const _cell2 = [
  GapReading(dimension: ScaDimension.s1, need: 3, condition: 4.5),
];

final _options = WrPracticeOptions.fromJson(
  cell1Json:
      jsonDecode(File('assets/spec/options-cell1.json').readAsStringSync())
          as Map<String, dynamic>,
  cell2Json:
      jsonDecode(File('assets/spec/options-cell2.json').readAsStringSync())
          as Map<String, dynamic>,
);

FakeWrIntelligenceRepository _intel({bool premium = true}) =>
    FakeWrIntelligenceRepository()..seedEntitlement(
      premium ? WrEntitlementRecord(userId: 'u1', plan: WrPlan.premium) : null,
    );

Widget _wrap(
  FakeWrIntelligenceRepository intel,
  List<GapReading> readings, {
  FakeWrContentRepository? content,
}) {
  final router = GoRouter(
    initialLocation: '/test',
    routes: [
      GoRoute(path: '/test', builder: (_, __) => const WrGrowthScreen()),
      for (final p in [
        '/wr/growth/theme/:id',
        '/wr/paywall',
        '/wr/self-check',
        '/profile',
      ])
        GoRoute(
          path: p,
          builder: (_, s) => Scaffold(body: Text('ROUTE ${s.uri}')),
        ),
    ],
  );
  return ProviderScope(
    overrides: [
      wrIntelligenceRepositoryProvider.overrideWithValue(intel),
      wrContentRepositoryProvider.overrideWithValue(
        content ?? FakeWrContentRepository(),
      ),
      wrEpisodeRepositoryProvider.overrideWithValue(FakeWrEpisodeRepository()),
      workshopRepositoryProvider.overrideWithValue(FakeWorkshopRepository()),
      currentUserIdProvider.overrideWithValue('u1'),
      wrGapMatrixProvider.overrideWithValue(readings),
      wrPracticeOptionsProvider.overrideWith((ref) async => _options),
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

Future<void> _pump(WidgetTester tester, Widget w) async {
  tester.view.physicalSize = const Size(1080, 6000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(w);
  // Bộ phép thử nạp từ asset: chờ thật một nhịp.
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  final f = find.byKey(Key(key));
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('bản miễn phí chỉ thấy lời mời mở khoá', (tester) async {
    await _pump(tester, _wrap(_intel(premium: false), _cell1));
    expect(find.byKey(const Key('wr_growth_gap_paywall')), findsOneWidget);
    expect(find.byKey(const Key('wr_growth_gap_title')), findsNothing);
  });

  testWidgets('chưa có khảo sát 20 câu thì mời làm khảo sát', (tester) async {
    await _pump(
      tester,
      _wrap(_intel(), const [
        GapReading(dimension: ScaDimension.s1, need: 5, condition: null),
      ]),
    );
    expect(find.byKey(const Key('wr_growth_gap_survey')), findsOneWidget);
    expect(find.byKey(const Key('wr_growth_gap_title')), findsNothing);
  });

  testWidgets('ô 1: tên câu hỏi của khách, hai phép thử, bấm là tạo chủ đề', (
    tester,
  ) async {
    final intel = _intel();
    final content = FakeWrContentRepository();
    await _pump(tester, _wrap(intel, _cell1, content: content));

    expect(find.text('TỪ KHOẢNG TRỐNG · KHOẢNG TRỐNG THỰC SỰ'), findsOneWidget);
    expect(find.text('Ai làm gì, đến đâu thì xong?'), findsOneWidget);
    expect(find.textContaining('S1'), findsNothing);
    expect(find.text('Hỏi ai là người chốt'), findsOneWidget);
    expect(find.text('Hỏi thế nào là xong'), findsOneWidget);
    expect(find.text('Chọn điểm cần làm rõ'), findsNothing);

    await _tap(tester, 'wr_growth_gap_option_0');

    final created = intel.createUserThemeCalls.single.theme;
    expect(created.title, 'Hỏi ai là người chốt');
    expect(created.title, isNot(startsWith('Thử khác đi: ')));
    expect(created.title, isNot(startsWith('Bắt đầu thực hành: ')));
    expect(created.scaDimension, ScaDimension.s1);
    expect(created.pillar, 'S');
    expect(created.mentorOptions.first.title, 'Hỏi ai là người chốt');
    expect(created.toUserInsert()['sca_dimension'], 'S1');
    final ev = content.insertMemoryEventCalls.single;
    expect(ev.behavior, kThemeBehavior);
    expect(ev.themeId, created.themeId);
    expect(ev.scaDimension, ScaDimension.s1);
    expect(ev.reflectionText, startsWith('Bắt đầu thực hành · '));
    expect(ev.reflectionText, contains(kWrDimNoun['S1']!));
    expect(ev.reflectionText, isNot(contains('Ai làm gì, đến đâu thì xong?')));
    expect(find.textContaining('ROUTE /wr/growth/theme/u-'), findsOneWidget);
  });

  testWidgets('ô 2: hỏi ba nhánh rồi mới gợi ý, đưa vào thực hành', (
    tester,
  ) async {
    final intel = _intel();
    final content = FakeWrContentRepository();
    await _pump(tester, _wrap(intel, _cell2, content: content));

    expect(
      find.text('TỪ KHOẢNG TRỐNG · KHOẢNG TRỐNG KHAI THÁC'),
      findsOneWidget,
    );
    expect(find.text('Tôi chưa biết là có'), findsOneWidget);
    expect(find.byKey(const Key('wr_growth_gap_start')), findsNothing);

    await _tap(tester, 'wr_growth_gap_branch_accessibility');
    expect(find.text('Xin quyền xem phân công'), findsOneWidget);

    await _tap(tester, 'wr_growth_gap_start');
    final created = intel.createUserThemeCalls.single.theme;
    expect(created.title, 'Xin quyền xem phân công');
    expect(created.pillar, 'S');
    expect(created.intake!.goal, startsWith('Lần tới khi nhận một đầu việc'));
    final ev = content.insertMemoryEventCalls.single;
    expect(ev.behavior, kThemeBehavior);
    expect(ev.themeId, created.themeId);
    expect(ev.scaDimension, ScaDimension.s1);
    expect(ev.reflectionText, startsWith('Bắt đầu thực hành · '));
    expect(ev.reflectionText, contains(kWrDimNoun['S1']!));
    expect(ev.reflectionText, isNot(contains('Ai làm gì, đến đâu thì xong?')));
  });

  test('themeName & storyThemeTitle không còn tiền tố cấm; story ghi THEME', () {
    const sit = WrSituation(
      code: 'C2-04',
      scaDimension: ScaDimension.c2,
      pillarCode: 'C',
      wave: 1,
      text: 'Tôi vừa bị ngắt lời giữa cuộc họp',
      ptitle: 'Nói trọn ý trong cuộc họp',
    );
    final ep = ReflectionEpisode(
      id: 'ep1',
      userId: 'u1',
      humanMoment: HumanMoment.arrival,
      situationCode: 'C2-04',
      scaDimension: ScaDimension.c2,
      openedAt: DateTime(2026, 12, 20),
    );
    expect(storyThemeTitle(ep, sit), 'Nói trọn ý trong cuộc họp');
    expect(
      storyThemeTitle(ep.copyWith(tinyAction: 'Hẹn nói riêng sau họp'), sit),
      'Hẹn nói riêng sau họp',
    );
    expect(
      themeName(
        chosenDirection: null,
        situation: sit,
        episodeTitle: 'Tiêu đề ghi nhận',
      ),
      'Nói trọn ý trong cuộc họp',
    );
    final built = buildStoryPracticeTheme(
      themeId: 'u-story1',
      userId: 'u1',
      episode: ep,
      situation: sit,
      options: const [],
    );
    expect(built.theme.title, isNot(startsWith('Thử khác đi: ')));
    expect(built.theme.title, isNot(startsWith('Bắt đầu thực hành: ')));
    expect(built.theme.scaDimension, ScaDimension.c2);
    expect(built.theme.pillar, 'C');
    final ev = buildStoryThemeMemoryEvent(
      userId: 'u1',
      theme: built.theme,
      episode: ep,
      situation: sit,
    );
    expect(ev.behavior, kThemeBehavior);
    expect(ev.themeId, 'u-story1');
    expect(ev.scaDimension, ScaDimension.c2);
    expect(ev.reflectionText, startsWith('Bắt đầu thực hành · '));
  });

  testWidgets('cờ JD chỉ thêm một dòng, ô và phép thử giữ nguyên', (
    tester,
  ) async {
    await _pump(
      tester,
      _wrap(_intel(), const [
        GapReading(
          dimension: ScaDimension.s1,
          need: 3,
          condition: 2.0,
          jdFlag: JdFlag.khongCoTrongJd,
        ),
      ]),
    );
    expect(find.text('TỪ KHOẢNG TRỐNG · KHOẢNG TRỐNG THỰC SỰ'), findsOneWidget);
    expect(find.text('JD của bạn chưa nói tới điều này.'), findsOneWidget);
    expect(find.text('Hỏi ai là người chốt'), findsOneWidget);
  });

  testWidgets('không có JD thì không nhắc gì tới JD', (tester) async {
    await _pump(tester, _wrap(_intel(), _cell1));
    expect(find.byKey(const Key('wr_growth_gap_jd')), findsNothing);
  });
}
