import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workreflection_mobile/core/data/wr_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_episode_repository.dart';
import 'package:workreflection_mobile/core/data/wr_intelligence_repository.dart';
import 'package:workreflection_mobile/core/data/wr_reading_feedback_repository.dart';
import 'package:workreflection_mobile/core/logic/wr_gap_matrix.dart';
import 'package:workreflection_mobile/core/logic/wr_insight_rules.dart';
import 'package:workreflection_mobile/core/logic/wr_self_check_questions.dart';
import 'package:workreflection_mobile/core/logic/wr_thresholds.dart';
import 'package:workreflection_mobile/core/logic/wr_ui_copy.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';
import 'package:workreflection_mobile/core/models/wr_intelligence.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/core/theme/wr_tokens.dart';
import 'package:workreflection_mobile/features/wr/insight_providers.dart';
import 'package:workreflection_mobile/features/wr/presentation/widgets/wr_fix_reading.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_insights_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_pattern_detail_screen.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';

import '../support/fake_reading_feedback_repository.dart';
import '../support/fake_wr_content_repository.dart';
import '../support/fake_wr_episode_repository.dart';
import '../support/fake_wr_intelligence_repository.dart';

WrInsightItem _insight(int i) => WrInsightItem(
  id: 'ins-$i',
  dim: kWrMatrixDimensions[i % kWrMatrixDimensions.length],
  cell: GapCell.realGap,
  band: WrConditionBand.canTro,
  templateId: 'o1/S1',
  title: 'Nhận định số $i.',
  body: 'Nội dung chi tiết số $i.',
  evidenceEpisodeIds: const ['e1', 'e2'],
  ruleVersion: kWrInsightRuleVersion,
  generatedAt: DateTime(2026, 12, 28),
);

Widget _wrap(
  Widget child, {
  FakeReadingFeedbackRepository? feedback,
  FakeWrContentRepository? content,
  FakeWrEpisodeRepository? episodes,
  List<Override> extraOverrides = const [],
}) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => child),
      GoRoute(
        path: '/wr/self-check',
        builder: (_, _) => const Scaffold(body: Text('SURVEY_SCREEN')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      currentUserIdProvider.overrideWithValue('u1'),
      wrReadingFeedbackRepositoryProvider.overrideWithValue(
        feedback ?? FakeReadingFeedbackRepository(),
      ),
      wrContentRepositoryProvider.overrideWithValue(
        content ?? FakeWrContentRepository(),
      ),
      wrEpisodeRepositoryProvider.overrideWithValue(
        episodes ?? FakeWrEpisodeRepository(),
      ),
      wrIntelligenceRepositoryProvider.overrideWithValue(
        FakeWrIntelligenceRepository(),
      ),
      ...extraOverrides,
    ],
    child: MaterialApp.router(
      builder: wrTextScaleBuilder,
      routerConfig: router,
    ),
  );
}

Future<void> _pump(WidgetTester tester, Widget app) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    WrTokens.setBrightness(Brightness.light);
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('WrInsightsScreen cắt tối đa list_max=5 và mở rộng độc lập', (
    tester,
  ) async {
    final fakeResult = WrInsightGenerationResult(
      insights: [for (var i = 0; i < 7; i++) _insight(i)],
      skipped: const [],
      newLogEntries: const [],
    );

    await _pump(
      tester,
      _wrap(
        const WrInsightsScreen(),
        extraOverrides: [
          wrInsightsProvider.overrideWith((ref) async => fakeResult),
        ],
      ),
    );

    expect(find.byKey(const Key('wr_insight_row_ins-0')), findsOneWidget);
    expect(find.byKey(const Key('wr_insight_row_ins-4')), findsOneWidget);
    expect(find.byKey(const Key('wr_insight_row_ins-5')), findsNothing);
    expect(find.text('Xem thêm 2 điều nhận ra nữa'), findsOneWidget);

    await tester.tap(find.text('Xem thêm 2 điều nhận ra nữa'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('wr_insight_row_ins-5')), findsOneWidget);
    expect(find.byKey(const Key('wr_insight_row_ins-6')), findsOneWidget);
    expect(find.text('Thu gọn'), findsOneWidget);
  });

  testWidgets('WrInsightsScreen hiện trạng thái trống khi thiếu khảo sát', (
    tester,
  ) async {
    const emptyResult = WrInsightGenerationResult(
      insights: [],
      skipped: [
        WrInsightSkip(
          dim: ScaDimension.s1,
          reason: 'chưa có kết quả khảo sát điều kiện',
          isMissingSurvey: true,
        ),
      ],
      newLogEntries: [],
      surveyMissing: true,
    );

    await _pump(
      tester,
      _wrap(
        const WrInsightsScreen(),
        extraOverrides: [
          wrInsightsProvider.overrideWith((ref) async => emptyResult),
        ],
      ),
    );

    expect(find.byKey(const Key('wr_insights_empty')), findsOneWidget);
    expect(find.byKey(const Key('wr_insights_take_survey')), findsOneWidget);
  });

  testWidgets('đã làm bộ 15 câu cũ: không báo là chưa có khảo sát', (
    tester,
  ) async {
    const emptyResult = WrInsightGenerationResult(
      insights: [],
      skipped: [
        WrInsightSkip(
          dim: ScaDimension.s1,
          reason: 'chưa có kết quả khảo sát điều kiện',
          isMissingSurvey: true,
        ),
      ],
      newLogEntries: [],
      surveyMissing: true,
    );
    final old = ScaSelfCheckResponse(
      userId: 'u1',
      answers: {for (final q in kLegacySelfCheckQuestions) q.id: 4},
      structureScore: 4,
      cultureScore: 4,
      activityScore: 4,
      takenAt: DateTime(2026, 10, 10),
    );

    await _pump(
      tester,
      _wrap(
        const WrInsightsScreen(),
        extraOverrides: [
          wrInsightsProvider.overrideWith((ref) async => emptyResult),
          wrSelfCheckHistoryProvider.overrideWith((ref) async => [old]),
        ],
      ),
    );

    expect(find.textContaining('chưa có kết quả khảo sát'), findsNothing);
    expect(
      find.textContaining('Bộ khảo sát điều kiện đã đổi sang 20 câu.'),
      findsOneWidget,
    );
    expect(find.text('Làm khảo sát 20 câu'), findsOneWidget);
  });

  testWidgets(
    'WrFixReadingSheet đủ 3 đường sửa kWrFixWhat và lưu missing note',
    (tester) async {
      final feedback = FakeReadingFeedbackRepository();
      WrFixReadingResult? result;

      await _pump(
        tester,
        _wrap(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  key: const Key('open_fix'),
                  onPressed: () async {
                    result = await showWrFixReadingSheet(
                      context,
                      kind: patternReadingKind('C2-01'),
                    );
                  },
                  child: const Text('Mở'),
                ),
              ),
            ),
          ),
          feedback: feedback,
        ),
      );

      await tester.tap(find.byKey(const Key('open_fix')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('wr_fix_sheet_menu')), findsOneWidget);
      for (final entry in kWrFixWhat.entries) {
        expect(find.text(entry.value.title), findsOneWidget);
      }
      expect(
        find.textContaining('$kWrRereadAfterDisagree lần nhìn lại nữa'),
        findsOneWidget,
      );

      // Chọn nhánh "missing", kiểm validate rỗng rồi lưu ghi chú.
      await tester.tap(find.byKey(const Key('wr_fix_path_missing')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('wr_fix_missing_save')));
      await tester.pumpAndSettle();
      expect(find.text('Viết một dòng ngắn là đủ.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('wr_fix_missing_field')),
        'Bối cảnh nhóm vừa đổi lãnh đạo',
      );
      await tester.tap(find.byKey(const Key('wr_fix_missing_save')));
      await tester.pumpAndSettle();

      expect(result?.path, 'missing');
      expect(result?.note, 'Bối cảnh nhóm vừa đổi lãnh đạo');
      expect(feedback.rows, hasLength(1));
      expect(feedback.rows.single.kind, 'fix:pattern:C2-01');
      expect(feedback.rows.single.fb.readingKey, 'missing');
    },
  );

  testWidgets('WrPatternDetailScreen mở sheet sửa sau khi bấm Chưa hẳn vậy', (
    tester,
  ) async {
    final now = DateTime.now();
    final content = FakeWrContentRepository()
      ..seedSituations([
        const WrSituation(
          code: 'S1-01',
          text: 'Tôi được giao việc mới nhưng không rõ phạm vi',
          scaDimension: ScaDimension.s1,
          wave: 1,
        ),
      ]);
    final episodes = FakeWrEpisodeRepository()
      ..seed([
        ReflectionEpisode(
          id: 'e1',
          userId: 'u1',
          humanMoment: HumanMoment.confusion,
          situationCode: 'S1-01',
          openedAt: now.subtract(const Duration(days: 2)),
        ),
        ReflectionEpisode(
          id: 'e2',
          userId: 'u1',
          humanMoment: HumanMoment.confusion,
          situationCode: 'S1-01',
          openedAt: now.subtract(const Duration(days: 1)),
        ),
      ]);

    await _pump(
      tester,
      _wrap(
        const WrPatternDetailScreen(situationCode: 'S1-01'),
        content: content,
        episodes: episodes,
      ),
    );

    await tester.tap(find.byKey(const Key('wr_pattern_disagree')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('wr_pattern_fix_reading')), findsOneWidget);
    await tester.tap(find.byKey(const Key('wr_pattern_fix_reading')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('wr_fix_sheet_menu')), findsOneWidget);
  });
}
