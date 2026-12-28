import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workreflection_mobile/core/data/wr_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_episode_repository.dart';
import 'package:workreflection_mobile/core/data/wr_intelligence_repository.dart';
import 'package:workreflection_mobile/core/data/wr_mood_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_repository.dart';
import 'package:workreflection_mobile/core/data/wr_user_action_repository.dart';
import 'package:workreflection_mobile/core/logic/wr_label_guess.dart';
import 'package:workreflection_mobile/core/logic/wr_quick_capture.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/features/wr/presentation/widgets/wr_label_card.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_home_screen.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';
import 'package:workreflection_mobile/l10n/app_localizations.dart';

import '../support/fake_repository.dart';
import '../support/fake_wr_content_repository.dart';
import '../support/fake_wr_episode_repository.dart';
import '../support/fake_wr_intelligence_repository.dart';
import '../support/fake_wr_mood_content_repository.dart';
import '../support/fake_wr_user_action_repository.dart';

// Ghi nhanh / Lưu lại khoảnh khắc + Tầng 1 TF-IDF+margin (3 nhánh ngưỡng).

WrSituation _sit(
  String code,
  String text, {
  ScaDimension dim = ScaDimension.c1,
  WrValence? valence,
}) => WrSituation(
  code: code,
  text: text,
  scaDimension: dim,
  wave: 1,
  valence: valence,
);

final _situations = [
  _sit('C2-01', 'Tôi bị ngắt lời giữa chừng'),
  _sit(
    'S1-04',
    'Tôi được giao việc mới nhưng không rõ phạm vi',
    dim: ScaDimension.s1,
  ),
  _sit('A1-02', 'Tôi bị dồn hạn chót vào phút cuối', dim: ScaDimension.a1),
  _sit(
    'P-01',
    'Tôi vừa hoàn thành một việc khó hơn mong đợi',
    valence: WrValence.tichCuc,
  ),
];

Widget _wrap({
  FakeWrContentRepository? content,
  FakeWrIntelligenceRepository? intel,
  FakeWrMoodContentRepository? moodContent,
  FakeWrRepository? repo,
  FakeWrEpisodeRepository? episodes,
  FakeWrUserActionRepository? userActions,
}) {
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(path: '/home', builder: (_, _) => const WrHomeScreen()),
      GoRoute(
        path: '/wr/pattern/:code',
        builder: (_, s) =>
            Scaffold(body: Text('PATTERN ${s.pathParameters['code']}')),
      ),
      GoRoute(
        path: '/wr/mood-library',
        builder: (_, _) => const Scaffold(body: Text('THƯ VIỆN')),
      ),
      GoRoute(
        path: '/wr/mood-content/:id',
        builder: (_, s) =>
            Scaffold(body: Text('ĐỌC ${s.pathParameters['id']}')),
      ),
      GoRoute(
        path: '/wr/flow/moment',
        builder: (_, _) => const Scaffold(body: Text('MOMENT')),
      ),
      GoRoute(
        path: '/wr/growth',
        builder: (_, _) => const Scaffold(body: Text('PHÁT TRIỂN')),
      ),
      GoRoute(path: '/profile', builder: (_, _) => const Scaffold()),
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

Future<void> _openAndWrite(WidgetTester tester, String text) async {
  await tester.tap(find.byKey(const Key('wr_home_save_moment')));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('wr_quick_capture_field')), text);
  await tester.tap(find.byKey(const Key('wr_quick_capture_submit')));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('rankQuickSituations', () {
    test('từ chung với câu người dùng viết đứng đầu', () {
      final r = rankQuickSituations(
        text: 'Sáng nay sếp ngắt lời mình giữa chừng trong cuộc họp',
        tags: const [],
        situations: _situations,
      );
      expect(r.first.code, 'C2-01');
    });

    test('chip đẩy tình huống có từ khoá lên', () {
      final r = rankQuickSituations(
        text: 'Hôm nay hơi mệt',
        tags: const [QuickTag.deadline],
        situations: _situations,
      );
      expect(r.first.code, 'A1-02');
    });

    test('chip "Việc làm được" đẩy tình huống tích cực lên', () {
      final r = rankQuickSituations(
        text: 'Xong rồi',
        tags: const [QuickTag.win],
        situations: _situations,
      );
      expect(r.first.code, 'P-01');
    });

    test('bỏ tình huống tự mô tả, cùng dữ liệu luôn cùng thứ tự', () {
      final input = [..._situations, WrSituation.customOption];
      final a = rankQuickSituations(
        text: 'abc',
        tags: const [],
        situations: input,
      );
      final b = rankQuickSituations(
        text: 'abc',
        tags: const [],
        situations: input,
      );
      expect(a.map((s) => s.code), isNot(contains('other')));
      expect(a.map((s) => s.code).toList(), b.map((s) => s.code).toList());
    });
  });

  test('notes của ghi nhanh: chữ ở khoá explore, chip ở khoá riêng', () {
    final notes = quickCaptureNotes('  Bị ngắt lời  ', const [
      QuickTag.meeting,
      QuickTag.people,
    ]);
    final e = ReflectionEpisode(
      userId: 'u1',
      humanMoment: HumanMoment.arrival,
      notes: notes,
    );
    expect(isQuickCapture(e), isTrue);
    expect(quickCaptureText(e), 'Bị ngắt lời');
    expect(quickCaptureTags(e), [QuickTag.meeting, QuickTag.people]);
    expect(unlabeledQuickCaptures([e]), [e]);
    expect(
      unlabeledQuickCaptures([e.copyWith(situationCode: 'C2-01')]),
      isEmpty,
    );
  });

  testWidgets('chưa viết gì thì chưa sang bước xác nhận', (tester) async {
    final content = FakeWrContentRepository()..seedSituations(_situations);
    await _pump(tester, _wrap(content: content));
    await _openAndWrite(tester, '   ');
    expect(find.byKey(const Key('wr_quick_capture_error')), findsOneWidget);
    expect(find.byKey(const Key('wr_quick_capture_pick')), findsNothing);
  });

  testWidgets('nhánh >= 0.85: xác nhận Đúng rồi lưu có mã tình huống', (
    tester,
  ) async {
    final content = FakeWrContentRepository()..seedSituations(_situations);
    final episodes = FakeWrEpisodeRepository();
    final intel = FakeWrIntelligenceRepository();
    await _pump(
      tester,
      _wrap(content: content, episodes: episodes, intel: intel),
    );

    await _openAndWrite(tester, 'Tôi bị ngắt lời giữa chừng');
    expect(find.byKey(const Key('wr_label_card_ask')), findsOneWidget);
    expect(find.byKey(const Key('wr_label_suggested_C2-01')), findsOneWidget);

    await tester.tap(find.byKey(const Key('wr_label_confirm_yes')));
    await tester.pumpAndSettle();

    expect(episodes.quickCaptureCalls, hasLength(1));
    final saved = episodes.episodes.single;
    expect(saved.situationCode, 'C2-01');
    expect(saved.scaDimension, ScaDimension.c1);
    expect(saved.state, ExperienceState.integrated);
    expect(saved.closedAt, isNotNull);
    expect(intel.recordSituationOccurrenceCalls, hasLength(1));
    expect(find.byKey(const Key('wr_quick_capture_saved')), findsOneWidget);
    expect(find.byKey(const Key('wr_home_quick_queue')), findsNothing);
  });

  testWidgets(
    'nhánh >= 0.85: bấm Không phải mở 2 ứng viên + Không phải điều nào ở trên',
    (tester) async {
      final content = FakeWrContentRepository()..seedSituations(_situations);
      final episodes = FakeWrEpisodeRepository();
      final intel = FakeWrIntelligenceRepository();
      await _pump(
        tester,
        _wrap(content: content, episodes: episodes, intel: intel),
      );

      await _openAndWrite(tester, 'Tôi bị ngắt lời giữa chừng');
      await tester.tap(find.byKey(const Key('wr_label_confirm_no')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('wr_label_card_alternatives')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('wr_label_none')), findsOneWidget);

      await tester.tap(find.byKey(const Key('wr_label_none')));
      await tester.pumpAndSettle();

      final saved = episodes.episodes.single;
      expect(saved.situationCode, isNull);
      expect(isLabelRejected(saved), isTrue);
      expect(intel.recordSituationOccurrenceCalls, isEmpty);
      expect(find.byKey(const Key('wr_home_quick_queue')), findsNothing);
    },
  );

  testWidgets('nhánh < 0.60: lưu không nhãn, không làm phiền người dùng', (
    tester,
  ) async {
    final content = FakeWrContentRepository()..seedSituations(_situations);
    final episodes = FakeWrEpisodeRepository();
    final intel = FakeWrIntelligenceRepository();
    await _pump(
      tester,
      _wrap(content: content, episodes: episodes, intel: intel),
    );

    await _openAndWrite(tester, 'Hôm nay trời mưa khá lớn trên đường về');
    expect(find.byKey(const Key('wr_label_card_ask')), findsNothing);
    expect(find.byKey(const Key('wr_label_card_pending')), findsNothing);
    expect(episodes.episodes.single.situationCode, isNull);
    expect(
      quickLabelStatusOf(episodes.episodes.single),
      QuickLabelStatus.unlabeled,
    );
    expect(intel.recordSituationOccurrenceCalls, isEmpty);
  });

  testWidgets('WrLabelCard nhánh 0.60..0.85 hiện dòng chưa đủ chắc', (
    tester,
  ) async {
    final byCode = {for (final s in _situations) s.code: s};
    await _pump(
      tester,
      MaterialApp(
        builder: wrTextScaleBuilder,
        home: Scaffold(
          body: WrLabelCard(
            candidates: const [
              WrLabelCandidate(
                situationId: 'S1-04',
                cosine: 0.42,
                confidence: 0.72,
              ),
            ],
            situationsByCode: byCode,
            onConfirm: (_) {},
            onRejectAll: () {},
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('wr_label_card_pending')), findsOneWidget);
    expect(find.textContaining('Chưa đủ chắc'), findsOneWidget);
  });
}
