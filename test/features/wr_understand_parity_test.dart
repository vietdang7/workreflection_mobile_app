// Tab Hiểu — các màn tầng trong đối chiếu script Sprint 2 (13/10/2026):
// Diễn giải trải nghiệm, Chặng, Danh sách lặp lại.
//
// Run: flutter test test/features/wr_understand_parity_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workreflection_mobile/core/logic/wr_ai_disclosure.dart';
import 'package:workreflection_mobile/core/data/wr_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_ai_consent_repository.dart';
import 'package:workreflection_mobile/core/data/wr_episode_repository.dart';
import 'package:workreflection_mobile/core/data/wr_experience_read_repository.dart';
import 'package:workreflection_mobile/core/data/wr_intelligence_repository.dart';
import 'package:workreflection_mobile/core/data/wr_reading_feedback_repository.dart';
import 'package:workreflection_mobile/core/logic/wr_experience_reading.dart';
import 'package:workreflection_mobile/core/logic/wr_self_check_questions.dart';
import 'package:workreflection_mobile/core/logic/wr_gap_matrix.dart';
import 'package:workreflection_mobile/core/logic/wr_overview_reading.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';
import 'package:workreflection_mobile/core/models/wr_intelligence.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/core/theme/wr_tokens.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_chapters_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_experience_interpret_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_pattern_detail_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_patterns_screen.dart';
import 'package:workreflection_mobile/features/wr/ai_consent_providers.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';
import 'package:workreflection_mobile/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_wr_content_repository.dart';
import '../support/fake_wr_episode_repository.dart';
import '../support/fake_wr_intelligence_repository.dart';

const _situations = <WrSituation>[
  WrSituation(
    code: 'S1-01',
    text: 'Vai trò chưa rõ',
    scaDimension: ScaDimension.s1,
    groupCode: 'S1',
    wave: 1,
    pillarCode: 'S',
    subgroup: 'S1',
    mood: 'foggy',
    valence: WrValence.thachThuc,
  ),
  WrSituation(
    code: 'C2-01',
    text: 'Không dám nói',
    scaDimension: ScaDimension.c2,
    groupCode: 'C2',
    wave: 1,
    pillarCode: 'C',
    subgroup: 'C2',
    mood: 'stress',
    valence: WrValence.thachThuc,
  ),
  WrSituation(
    code: 'C2-02',
    text: 'Ý kiến bị bỏ qua',
    scaDimension: ScaDimension.c2,
    groupCode: 'C2',
    wave: 1,
    pillarCode: 'C',
    subgroup: 'C2',
    mood: 'stress',
    valence: WrValence.thachThuc,
  ),
];

ReflectionEpisode _ep(String code, DateTime at, {String? note}) =>
    ReflectionEpisode(
      userId: 'u1',
      humanMoment: HumanMoment.confusion,
      situationCode: code,
      openedAt: at,
      notes: {if (note != null) ReflectionPattern.explore.dbValue: note},
    );

ScaSelfCheckResponse _check(DateTime at, {Map<String, int>? answers}) =>
    ScaSelfCheckResponse(
      userId: 'u1',
      answers: answers ?? {for (final id in _ids) id: 3},
      takenAt: at,
      structureScore: 3,
      cultureScore: 3,
      activityScore: 3,
    );

final _ids = [
  for (var i = 1; i <= 15; i++) 'scq-${i.toString().padLeft(2, '0')}',
];

/// Bộ trả lời mẫu của mockup v77 (`scaAnswers`), trên thang 1–5.
final _demoAnswers = {
  for (final e in const [4, 3, 3, 4, 3, 3, 3, 4, 3, 3, 2, 2, 3, 2, 3].indexed)
    _ids[e.$1]: e.$2,
};

/// 15 lần Mối quan hệ + 1 lần Sự rõ ràng: đủ ngưỡng 15, dom = C.
List<ReflectionEpisode> _cHeavy(DateTime now) => [
  for (var i = 0; i < 15; i++) _ep('C2-01', now.subtract(Duration(minutes: i))),
  _ep('S1-01', now.subtract(const Duration(minutes: 30))),
];

class _FakeReadingFeedback implements WrReadingFeedbackRepository {
  ReadingFeedback? latest;
  final inserted = <ReadingFeedback>[];

  @override
  Future<ReadingFeedback?> fetchLatest(String userId, String kind) async =>
      latest;

  @override
  Future<void> insert({
    required String userId,
    required String kind,
    required String readingKey,
    required Map<String, dynamic> reading,
    required bool match,
  }) async {
    inserted.add(
      ReadingFeedback(
        match: match,
        readingKey: readingKey,
        reading: reading,
        createdAt: DateTime.now(),
      ),
    );
  }
}

class _FakeExperienceRead implements WrExperienceReadRepository {
  _FakeExperienceRead(this.reading);

  final ExperienceAiReading reading;
  final calls = <List<Map<String, dynamic>>>[];

  @override
  Future<ExperienceAiReading> read(List<Map<String, dynamic>> pillars) async {
    calls.add(pillars);
    return reading;
  }
}

const _aiC = ExperienceAiReading(
  locale: 'vi',
  pillars: {
    SelfCheckPillar.c: DifficultyReading(
      shape:
          'Hai chuyện quay lại nhiều nhất trong nhóm này đều nằm ở cùng một '
          'chỗ: lúc cần lên tiếng.',
      detail:
          'Điều bạn ghi lại không phải việc thiếu ý. Phần khó là ý nói ra mà '
          'không đến nơi.',
      hardPart: 'việc nói ra mà không đến nơi',
    ),
  },
);

final _granted = WrAiConsent(version: 99, grantedAt: DateTime.utc(2026, 9, 1));

class _Harness {
  _Harness({
    required bool premium,
    List<ReflectionEpisode> episodes = const [],
    List<ScaSelfCheckResponse> history = const [],
    this.consent = WrAiConsent.unknown,
    ExperienceAiReading ai = const ExperienceAiReading.none(),
  }) : read = _FakeExperienceRead(ai),
       intel = FakeWrIntelligenceRepository()
         ..seedSelfCheckHistory(history)
         ..seedEntitlement(
           WrEntitlementRecord(
             userId: 'u1',
             plan: premium ? WrPlan.premium : WrPlan.free,
             validUntil: DateTime.now().add(const Duration(days: 30)),
           ),
         ),
       content = FakeWrContentRepository()..seedSituations(_situations),
       eps = FakeWrEpisodeRepository()..seed(episodes);

  final feedback = _FakeReadingFeedback();
  final WrAiConsent consent;
  final _FakeExperienceRead read;
  final FakeWrIntelligenceRepository intel;
  final FakeWrContentRepository content;
  final FakeWrEpisodeRepository eps;

  Widget app(String initial) {
    final router = GoRouter(
      initialLocation: initial,
      routes: [
        GoRoute(
          path: '/wr/experience-interpret',
          builder: (_, s) => WrExperienceInterpretScreen(
            initialTab: int.tryParse(s.uri.queryParameters['tab'] ?? '') ?? 0,
            pillar: SelfCheckPillar.values
                .where((p) => p.name == s.uri.queryParameters['pillar'])
                .firstOrNull,
          ),
        ),
        GoRoute(
          path: '/wr/chapters',
          builder: (_, __) => const WrChaptersScreen(),
        ),
        GoRoute(
          path: '/wr/patterns',
          builder: (_, __) => const WrPatternsScreen(),
        ),
        GoRoute(
          path: '/wr/pattern/:code',
          builder: (_, s) => WrPatternDetailScreen(
            situationCode: s.pathParameters['code'] ?? '',
          ),
        ),
        GoRoute(
          path: '/wr/paywall',
          builder: (_, __) => const Scaffold(body: Text('PAYWALL')),
        ),
        GoRoute(
          path: '/wr/self-check',
          builder: (_, __) => const Scaffold(body: Text('SELF-CHECK')),
        ),
        GoRoute(
          path: '/wr/growth',
          builder: (_, __) => const Scaffold(body: Text('GROWTH')),
        ),
        GoRoute(
          path: '/wr/sca-deep-dive',
          builder: (_, __) => const Scaffold(body: Text('DEEP DIVE')),
        ),
      ],
    );
    return ProviderScope(
      overrides: [
        wrIntelligenceRepositoryProvider.overrideWithValue(intel),
        wrContentRepositoryProvider.overrideWithValue(content),
        wrEpisodeRepositoryProvider.overrideWithValue(eps),
        currentUserIdProvider.overrideWithValue('u1'),
        wrReadingFeedbackRepositoryProvider.overrideWithValue(feedback),
        wrAiConsentProvider.overrideWith((ref) async => consent),
        wrExperienceReadRepositoryProvider.overrideWithValue(read),
      ],
      child: MaterialApp.router(
        builder: wrTextScaleBuilder,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('vi'),
        routerConfig: router,
      ),
    );
  }
}

String _textOf(WidgetTester tester, String key) => tester
    .widget<Text>(
      find.descendant(
        of: find.byKey(Key(key)),
        matching: find.byType(Text),
        matchRoot: true,
      ),
    )
    .data!;

/// Hai chặng khép xong: chặng 1 ba tháng trước, chặng 2 vừa khép.
List<ReflectionEpisode> _twoChapters(DateTime now) {
  final t0 = now.subtract(const Duration(days: 100));
  DateTime d(int i) => t0.add(Duration(days: i));
  return [
    for (var i = 0; i < 6; i++) _ep('S1-01', d(i)),
    for (var i = 0; i < 2; i++) _ep('C2-01', d(6 + i)),
    for (var i = 0; i < 8; i++) _ep('C2-01', d(43 + i)),
    _ep('S1-01', d(52)),
  ];
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.devicePixelRatio = 1.0;
    view.physicalSize = const Size(420, 2400);
  });

  tearDown(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.resetDevicePixelRatio();
    view.resetPhysicalSize();
  });

  group('Góc nhìn tổng thể', () {
    testWidgets('chưa có gì: ba thẻ như v586, phần đọc đứng cuối', (
      tester,
    ) async {
      final h = _Harness(premium: false);
      await tester.pumpWidget(h.app('/wr/experience-interpret'));
      await tester.pumpAndSettle();

      expect(find.text('Góc nhìn tổng thể'), findsOneWidget);
      expect(find.text('Chưa có lần nhìn lại nào để đọc.'), findsOneWidget);
      expect(find.text('20 câu hỏi nhanh, khoảng 4 phút.'), findsOneWidget);
      expect(find.text('Bắt đầu ngay'), findsOneWidget);
      expect(find.textContaining('Bạn đã làm 0/20 câu.'), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const Key('wr_overall_both_sides'))).dy,
        greaterThan(
          tester.getTopLeft(find.byKey(const Key('wr_overall_conditions'))).dy,
        ),
      );
    });

    testWidgets('đếm theo nhóm, nhóm chưa có chuyện thì nói ở dòng cuối', (
      tester,
    ) async {
      final now = DateTime.now();
      final h = _Harness(
        premium: false,
        episodes: [
          for (var i = 0; i < 2; i++)
            _ep('C2-01', now.subtract(Duration(days: i))),
          _ep('S1-01', now),
        ],
      );
      await tester.pumpWidget(h.app('/wr/experience-interpret'));
      await tester.pumpAndSettle();

      expect(find.textContaining('2 trên 3 lần nhìn lại.'), findsOneWidget);
      expect(find.text('2 / 3 ›'), findsOneWidget);
      expect(find.text('1 / 3 ›'), findsOneWidget);
      expect(find.byKey(const Key('wr_overall_row_a')), findsNothing);
      expect(find.textContaining('Chưa có câu chuyện nào ở'), findsOneWidget);
    });

    testWidgets('màn con không lặp tên ở nút quay lại và nhãn (NT-3)', (
      tester,
    ) async {
      final h = _Harness(premium: false);
      await tester.pumpWidget(h.app('/wr/experience-interpret?tab=1'));
      await tester.pumpAndSettle();

      expect(find.text('TRẢI NGHIỆM CỦA BẠN'), findsNothing);
      expect(find.text('Góc nhìn tổng thể'), findsOneWidget);
      expect(find.text('Từ những lần bạn nhìn lại'), findsOneWidget);
    });

    // CT-1, 18/12/2026: vào một nhóm phải thấy cả hai phía.
    testWidgets('chi tiết một nhóm có Phía 1 và Phía 2', (tester) async {
      final h = _Harness(
        premium: false,
        history: [_check(DateTime(2026, 9, 20, 10), answers: _demoAnswers)],
      );
      await tester.pumpWidget(h.app('/wr/experience-interpret?tab=2&pillar=c'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('wr_exp_pillar_side1')), findsOneWidget);
      expect(find.byKey(const Key('wr_exp_pillar_side2')), findsOneWidget);
      expect(find.byKey(const Key('wr_exp_pillar_source')), findsOneWidget);
    });

    testWidgets('đã làm bộ 15 câu cũ: giữ kết quả và mời làm bộ 20 câu', (
      tester,
    ) async {
      final h = _Harness(
        premium: false,
        history: [_check(DateTime(2026, 9, 20, 10), answers: _demoAnswers)],
      );
      await tester.pumpWidget(h.app('/wr/experience-interpret'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Bạn đã trả lời đủ 15 câu'), findsOneWidget);
      expect(find.text('Làm khảo sát 20 câu'), findsOneWidget);
      expect(
        find.byKey(const Key('wr_overall_conditions_open')),
        findsOneWidget,
      );
    });
  });

  group('Từ những lần bạn nhìn lại', () {
    testWidgets('chưa đủ 15 lần: nói còn thiếu bao nhiêu, ba trụ S · C · A', (
      tester,
    ) async {
      final now = DateTime.now();
      final h = _Harness(
        premium: false,
        episodes: [
          for (var i = 0; i < 5; i++)
            _ep('C2-01', now.subtract(Duration(days: i))),
          _ep('S1-01', now),
        ],
      );
      await tester.pumpWidget(h.app('/wr/experience-interpret?tab=1'));
      await tester.pumpAndSettle();

      expect(_textOf(tester, 'wr_exp_reflect_lead'), contains('còn 9 lần nữa'));
      final ys = [
        for (final p in ['s', 'c', 'a'])
          tester.getTopLeft(find.byKey(Key('wr_exp_reflect_row_$p'))).dy,
      ];
      expect(ys[0] < ys[1] && ys[1] < ys[2], isTrue);
      expect(find.text('5 / 6'), findsOneWidget);
    });

    testWidgets('đủ 15 lần: chủ ngữ là người dùng, không có câu rút lại', (
      tester,
    ) async {
      final h = _Harness(premium: false, episodes: _cHeavy(DateTime.now()));
      await tester.pumpWidget(h.app('/wr/experience-interpret?tab=1'));
      await tester.pumpAndSettle();

      expect(
        _textOf(tester, 'wr_exp_reflect_lead'),
        'Trong 16 lần nhìn lại, bạn dừng lại ở Mối quan hệ nhiều hơn hai nhóm '
        'còn lại: 15 lần.',
      );
      expect(find.textContaining('chưa nói nhóm đó'), findsNothing);
    });

    /// 16 lần: Mối quan hệ có hai chuyện quay lại (đủ ngưỡng §2), Sự rõ ràng
    /// một lần.
    List<ReflectionEpisode> twoStories(DateTime now) => [
      for (var i = 0; i < 9; i++)
        _ep(
          'C2-01',
          now.subtract(Duration(days: i + 1)),
          note: i == 0
              ? 'Họp xong mới nghĩ ra'
              : (i == 4 ? 'Nói mà không ai nghe' : null),
        ),
      for (var i = 0; i < 6; i++)
        _ep('C2-02', now.subtract(Duration(days: i + 20))),
      _ep('S1-01', now.subtract(const Duration(days: 40))),
    ];

    testWidgets(
      'đã cho phép AI: khối "khó ở chỗ nào" + hai trích dẫn',
      skip: !kWrExperienceReadAiEnabled,
      (tester) async {
        final h = _Harness(
          premium: false,
          episodes: twoStories(DateTime.now()),
          consent: _granted,
          ai: _aiC,
        );
        await tester.pumpWidget(h.app('/wr/experience-interpret?tab=1'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('wr_exp_reflect_difficulty')),
          findsOneWidget,
        );
        expect(find.text('BẠN ĐANG KHÓ Ở CHỖ NÀO'), findsOneWidget);
        expect(find.textContaining('lúc cần lên tiếng'), findsOneWidget);
        expect(find.text('“Họp xong mới nghĩ ra”'), findsOneWidget);
        expect(find.text('“Nói mà không ai nghe”'), findsOneWidget);
        // Chỉ gửi nhóm đủ ngưỡng: Sự rõ ràng một lần thì không gửi.
        expect(h.read.calls.single.map((r) => r['pillar']), ['c']);
      },
    );

    testWidgets('chưa trả lời xin phép: mời bấm, không gửi gì đi', (
      tester,
    ) async {
      final h = _Harness(premium: false, episodes: twoStories(DateTime.now()));
      await tester.pumpWidget(h.app('/wr/experience-interpret?tab=1'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('wr_exp_reflect_difficulty')), findsNothing);
      expect(find.byKey(const Key('wr_exp_reflect_ai_invite')), findsOneWidget);
      expect(h.read.calls, isEmpty);
    });

    testWidgets('đồng ý bản công bố CŨ: mời lại, không gửi gì đi', (
      tester,
    ) async {
      final h = _Harness(
        premium: false,
        episodes: twoStories(DateTime.now()),
        consent: WrAiConsent(
          version: kWrAiDisclosureVersion - 1,
          grantedAt: DateTime.utc(2026, 9, 12),
        ),
      );
      await tester.pumpWidget(h.app('/wr/experience-interpret?tab=1&pillar=c'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('wr_exp_reflect_ai_invite')), findsOneWidget);
      expect(h.read.calls, isEmpty);
    });

    testWidgets('đã từ chối: không mời lại, chỉ hiện số đếm', (tester) async {
      final h = _Harness(
        premium: false,
        episodes: twoStories(DateTime.now()),
        consent: WrAiConsent(version: 99, revokedAt: DateTime.utc(2026, 9, 1)),
      );
      await tester.pumpWidget(h.app('/wr/experience-interpret?tab=1'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('wr_exp_reflect_ai_invite')), findsNothing);
      expect(find.byKey(const Key('wr_exp_reflect_difficulty')), findsNothing);
      expect(find.text('15 / 16'), findsOneWidget);
    });

    testWidgets(
      'bấm một nhóm: từng chuyện, toàn bộ dòng tự viết, số lần đánh '
      'dấu',
      skip: !kWrExperienceReadAiEnabled,
      (tester) async {
        final h = _Harness(
          premium: false,
          episodes: twoStories(DateTime.now()),
          consent: _granted,
          ai: _aiC,
        );
        await tester.pumpWidget(h.app('/wr/experience-interpret?tab=1'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('wr_exp_reflect_row_c')));
        await tester.pumpAndSettle();

        expect(find.text('15 trong 16 lần nhìn lại'), findsOneWidget);
        expect(
          _textOf(tester, 'wr_exp_pillar_reflect_shape'),
          contains('lúc cần lên tiếng'),
        );
        expect(find.text('9 lần'), findsOneWidget);
        expect(find.text('6 lần'), findsOneWidget);
        expect(find.text('Và 7 lần bạn chỉ đánh dấu.'), findsOneWidget);
        expect(
          find.text('Những lần này bạn chỉ đánh dấu, chưa viết thêm dòng nào.'),
          findsOneWidget,
        );

        await tester.ensureVisible(
          find.byKey(const Key('wr_exp_pillar_reflect_grow')),
        );
        await tester.tap(find.byKey(const Key('wr_exp_pillar_reflect_grow')));
        await tester.pumpAndSettle();
        expect(find.text('GROWTH'), findsOneWidget);
      },
    );

    testWidgets('nhóm chưa có chuyện quay lại: nói chưa đủ để đọc hình dạng', (
      tester,
    ) async {
      final h = _Harness(
        premium: false,
        episodes: twoStories(DateTime.now()),
        consent: _granted,
        ai: _aiC,
      );
      await tester.pumpWidget(h.app('/wr/experience-interpret?tab=1&pillar=s'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('wr_exp_pillar_reflect_thin')),
        findsOneWidget,
      );
      expect(find.text('NHỮNG CHUYỆN ĐANG QUAY LẠI'), findsNothing);
    });
  });

  group('Từ điều kiện quanh bạn', () {
    testWidgets('đọc từng câu: nhãn đếm số điều, dòng phụ gọi tên', (
      tester,
    ) async {
      // Ngày tương đối: khảo sát quá ba tháng thì app hiện dòng nhắc cũ.
      final taken = DateTime.now().subtract(const Duration(days: 30));
      String two(int n) => n.toString().padLeft(2, '0');
      final h = _Harness(
        premium: false,
        history: [_check(taken, answers: _demoAnswers)],
      );
      await tester.pumpWidget(h.app('/wr/experience-interpret?tab=2'));
      await tester.pumpAndSettle();

      expect(
        _textOf(tester, 'wr_exp_survey_lead'),
        'Trong 15 điều kiện quanh bạn, 3 điều đang cản trở và 3 điều '
        'đang nâng đỡ. Phần đang cản trở tập trung ở Cách làm việc.',
      );
      expect(
        _textOf(tester, 'wr_exp_survey_date'),
        contains(
          'Nguồn là 15 câu bạn đã trả lời, lần gần nhất ngày '
          '${two(taken.day)}/${two(taken.month)}/${taken.year}.',
        ),
      );
      expect(
        _textOf(tester, 'wr_exp_survey_label_s'),
        'Nâng đỡ nhưng chưa đều',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const Key('wr_exp_survey_label_s')))
            .style
            ?.color,
        WrTokens.amber,
      );
      expect(_textOf(tester, 'wr_exp_survey_label_a'), 'Ba điều đang cản trở');
      expect(
        _textOf(tester, 'wr_exp_survey_sub_a'),
        'Chưa thấy việc mình gắn với mục tiêu chung · Mục tiêu '
        'đổi mà biết muộn · và 1 điều nữa',
      );
      expect(
        _textOf(tester, 'wr_exp_survey_sub_s'),
        'Trách nhiệm được làm rõ từ đầu · Thông tin đi đúng kênh '
        '· còn 3 điều chưa đều',
      );
      expect(find.textContaining('dư địa'), findsNothing);
      expect(find.byKey(const Key('wr_exp_survey_stale')), findsNothing);
    });

    testWidgets('bấm một nhóm: câu nối chuỗi + ba khối mức', (tester) async {
      final h = _Harness(
        premium: false,
        history: [_check(DateTime.now(), answers: _demoAnswers)],
      );
      await tester.pumpWidget(h.app('/wr/experience-interpret?tab=2'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('wr_exp_survey_row_a')));
      await tester.pumpAndSettle();

      expect(find.text('CÁCH LÀM VIỆC'), findsOneWidget);
      expect(
        _textOf(tester, 'wr_exp_pillar_lead'),
        startsWith('Ba điều đang cản trở ở nhóm này nối thành một chuỗi'),
      );
      expect(find.byKey(const Key('wr_exp_pillar_group_down')), findsOneWidget);
      expect(find.byKey(const Key('wr_exp_pillar_group_mid')), findsOneWidget);
      expect(find.byKey(const Key('wr_exp_pillar_group_up')), findsNothing);
      expect(find.text('Thiếu lúc để nhìn lại'), findsOneWidget);
      expect(find.text('Nhịp phối hợp của nhóm'), findsOneWidget);
    });

    testWidgets('khảo sát quá ba tháng: thêm dòng nhắc, không khoá', (
      tester,
    ) async {
      final h = _Harness(
        premium: false,
        history: [
          _check(
            DateTime.now().subtract(const Duration(days: 120)),
            answers: _demoAnswers,
          ),
        ],
      );
      await tester.pumpWidget(h.app('/wr/experience-interpret?tab=2'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('wr_exp_survey_stale')), findsOneWidget);
      expect(find.byKey(const Key('wr_exp_survey_lead')), findsOneWidget);
    });
  });

  group('Tổng quan (Premium)', () {
    testWidgets('chưa Premium: khoá, hai phần trước vẫn miễn phí', (
      tester,
    ) async {
      final h = _Harness(premium: false, episodes: _cHeavy(DateTime.now()));
      await tester.pumpWidget(h.app('/wr/experience-interpret?tab=3'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('wr_exp_synthesis_locked')), findsOneWidget);
    });

    // D4 (gói đặc tả 13/12): không còn câu mở ở mức 3 trụ. Chưa đọc ra chỗ
    // nào thì cũng không hỏi phản hồi.
    testWidgets('không có câu mở mức 3 trụ, chỉ đọc ma trận tiểu cấu phần', (
      tester,
    ) async {
      final now = DateTime.now();
      final h = _Harness(
        premium: true,
        // Ghi từ hơn 30 ngày trước: chưa tiểu cấu phần nào đạt ngưỡng nhu cầu.
        episodes: _cHeavy(now.subtract(const Duration(days: 60))),
        history: [
          _check(now, answers: {for (final q in kSelfCheckQuestions) q.id: 4}),
        ],
      );
      await tester.pumpWidget(h.app('/wr/experience-interpret?tab=3'));
      await tester.pumpAndSettle();

      for (final k in [
        'wr_exp_overview_diverged',
        'wr_exp_overview_aligned',
        'wr_exp_overview_noBlock',
        'wr_exp_overview_body',
        'wr_exp_overview_link',
        'wr_exp_overview_off',
        'wr_exp_overview_match',
      ]) {
        expect(find.byKey(Key(k)), findsNothing, reason: k);
      }
      // Khảo sát đủ 20 câu nhưng chưa có gì lặp lại trong 30 ngày: vẫn vào
      // được, thẻ nói rõ là chưa đủ dữ liệu, không đoán, không tự khoá.
      expect(
        find.byKey(const Key('wr_exp_overview_start_empty')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('wr_exp_synthesis_trend')), findsOneWidget);
      expect(h.feedback.inserted, isEmpty);
    });

    testWidgets('chỗ đáng bắt đầu trước đọc từ ma trận 4 ô (khảo sát 20 câu)', (
      tester,
    ) async {
      final now = DateTime.now();
      final h = _Harness(
        premium: true,
        episodes: _cHeavy(now),
        history: [
          _check(
            now,
            answers: {
              for (final q in kSelfCheckQuestions)
                q.id: q.dim == ScaDimension.c2 ? 1 : 4,
            },
          ),
        ],
      );
      await tester.pumpWidget(h.app('/wr/experience-interpret?tab=3'));
      await tester.pumpAndSettle();

      expect(
        find.text('CHỖ ĐÁNG BẮT ĐẦU TRƯỚC · KHOẢNG TRỐNG THỰC SỰ'),
        findsOneWidget,
      );
      expect(
        _textOf(tester, 'wr_exp_overview_start_pillar'),
        'chỗ để bạn là chính mình',
      );
      expect(
        _textOf(tester, 'wr_exp_overview_start_reason'),
        'Bạn để tâm tới điều này, mà điều kiện quanh nó chưa đỡ được. Bạn đã '
        'nhìn lại 15 lần quanh điều này, và điều kiện ở đây đang gây trở ngại. '
        'Một điều cụ thể: Nhận sai thường kéo theo phán xét.',
      );
      expect(find.textContaining('C2'), findsNothing);
    });

    // Mọi bản đọc của hệ thống đều phản hồi được (thresholds.json →
    // reread_after_disagree). Bản đọc ở đây là chỗ đứng đầu ma trận.
    Map<String, int> survey(ScaDimension weak) => {
      for (final q in kSelfCheckQuestions) q.id: q.dim == weak ? 1 : 4,
    };

    testWidgets('"Chưa đúng lắm": ghi nhật ký, giữ bản cũ', (tester) async {
      final now = DateTime.now();
      final h = _Harness(
        premium: true,
        episodes: _cHeavy(now),
        history: [_check(now, answers: survey(ScaDimension.c2))],
      );
      await tester.pumpWidget(h.app('/wr/experience-interpret?tab=3'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('wr_exp_overview_off')));
      await tester.tap(find.byKey(const Key('wr_exp_overview_off')));
      await tester.pumpAndSettle();

      final row = h.feedback.inserted.single;
      expect(row.match, isFalse);
      expect(row.readingKey, 'gap:C2:1');
      expect(OverviewReading.fromJson(row.reading)!.key, 'gap:C2:1');
      expect(find.byKey(const Key('wr_exp_overview_held')), findsOneWidget);
      expect(find.textContaining('đọc lại sau 3 lần'), findsOneWidget);
    });

    for (final (extra, held) in [(1, true), (3, false)]) {
      testWidgets(
        'thêm $extra lần nhìn lại: ${held ? 'giữ bản cũ' : 'đọc lại, hỏi lại'}',
        (tester) async {
          final now = DateTime.now();
          final h = _Harness(
            premium: true,
            episodes: [
              ..._cHeavy(now.subtract(const Duration(days: 2))),
              for (var i = 0; i < extra; i++) _ep('C2-01', now),
            ],
            // Khảo sát mới: C2 hết yếu, chuyển sang ô 2.
            history: [_check(now, answers: survey(ScaDimension.a1))],
          );
          h.feedback.latest = ReadingFeedback(
            match: false,
            readingKey: 'gap:C2:1',
            reading: OverviewReading(
              gaps: const [
                GapReading(dimension: ScaDimension.c2, need: 15, condition: 1),
              ],
              answers: survey(ScaDimension.c2),
            ).toJson(),
            createdAt: now.subtract(const Duration(days: 1)),
          );
          await tester.pumpWidget(h.app('/wr/experience-interpret?tab=3'));
          await tester.pumpAndSettle();

          expect(
            find.textContaining(
              held ? 'KHOẢNG TRỐNG THỰC SỰ' : 'KHOẢNG TRỐNG KHAI THÁC',
            ),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('wr_exp_overview_off')),
            held ? findsNothing : findsOneWidget,
          );
          if (held) {
            expect(find.textContaining('đọc lại sau 2 lần'), findsOneWidget);
          }
        },
      );
    }

    test('phản hồi cũ ở mức 3 trụ không dựng lại được thì bỏ qua', () {
      expect(OverviewReading.fromJson({'dom': 'c', 'answers': {}}), isNull);
    });

    testWidgets('chưa khảo sát: mời "Làm khảo sát"', (tester) async {
      final h = _Harness(premium: true, episodes: _cHeavy(DateTime.now()));
      await tester.pumpWidget(h.app('/wr/experience-interpret?tab=3'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('wr_exp_synthesis_need_survey')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('wr_exp_synthesis_take_survey')));
      await tester.pumpAndSettle();
      expect(find.text('SELF-CHECK'), findsOneWidget);
    });

    // ai-layers.json → Tổng quan: "khảo sát đủ 20 câu VÀ ít nhất 1 tiểu cấu
    // phần đạt ngưỡng nhu cầu". Không còn đòi 15 lần nhìn lại.
    testWidgets('khảo sát 15 câu cũ: mời làm bộ 20 câu', (tester) async {
      final now = DateTime.now();
      final h = _Harness(
        premium: true,
        episodes: _cHeavy(now),
        history: [_check(now, answers: _demoAnswers)],
      );
      await tester.pumpWidget(h.app('/wr/experience-interpret?tab=3'));
      await tester.pumpAndSettle();

      expect(
        _textOf(tester, 'wr_exp_synthesis_need_survey'),
        contains('đã đổi sang 20 câu'),
      );
      expect(find.text('Làm khảo sát 20 câu'), findsOneWidget);
      expect(find.byKey(const Key('wr_exp_overview_start')), findsNothing);
    });

    testWidgets('khảo sát 20 câu, mới 2 lần nhìn lại cùng chỗ: mở được', (
      tester,
    ) async {
      final now = DateTime.now();
      final h = _Harness(
        premium: true,
        episodes: [_ep('C2-01', now), _ep('C2-01', now)],
        history: [_check(now, answers: survey(ScaDimension.c2))],
      );
      await tester.pumpWidget(h.app('/wr/experience-interpret?tab=3'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('wr_exp_synthesis_need_survey')),
        findsNothing,
      );
      expect(
        _textOf(tester, 'wr_exp_overview_start_pillar'),
        'chỗ để bạn là chính mình',
      );
    });
  });

  group('Chặng', () {
    // Khách chốt 22/12/2026: "Nhìn lại dòng thời gian" là Premium.
    testWidgets('bản miễn phí gặp thẻ khoá, không thấy chỗ đổi', (
      tester,
    ) async {
      final h = _Harness(
        premium: false,
        episodes: _twoChapters(DateTime.now()),
      );
      await tester.pumpWidget(h.app('/wr/chapters'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('wr_chapters_locked')), findsOneWidget);
      expect(find.byKey(const Key('wr_chapters_faded_ch2')), findsNothing);
      expect(find.text('Thôi quay lại'), findsNothing);
    });

    testWidgets('Premium đọc được chỗ đổi giữa hai chặng', (tester) async {
      final now = DateTime.now();
      final h = _Harness(premium: true, episodes: _twoChapters(now));
      await tester.pumpWidget(h.app('/wr/chapters'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('wr_chapters_faded_ch2')), findsOneWidget);
      expect(find.text('Thôi quay lại'), findsOneWidget);
      expect(find.text('Premium'), findsNothing);
    });

    testWidgets('Chưa đúng lắm: giữ bản đọc, đủ 3 lần nhìn lại thì hỏi lại', (
      tester,
    ) async {
      final now = DateTime.now();
      final eps = _twoChapters(now);
      await tester.pumpWidget(
        _Harness(premium: true, episodes: eps).app('/wr/chapters'),
      );
      await tester.pumpAndSettle();
      final no = find.byKey(const Key('wr_chapters_not_quite'));
      await tester.ensureVisible(no);
      await tester.tap(no);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wr_chapters_feedback_no')), findsOneWidget);

      // Cùng tình huống với ghi nhận mới nhất nên không mở thêm chặng.
      final last = eps.reduce(
        (a, b) => a.openedAt!.isAfter(b.openedAt!) ? a : b,
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        _Harness(
          premium: true,
          episodes: [
            ...eps,
            for (var i = 0; i < 3; i++) _ep(last.situationCode!, now),
          ],
        ).app('/wr/chapters'),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wr_chapters_feedback_no')), findsNothing);
      expect(no, findsOneWidget);
    });
  });

  group('Danh sách lặp lại', () {
    testWidgets('xổ ra đúng những lần đứng sau con số "n lần"', (tester) async {
      final now = DateTime.now();
      final h = _Harness(
        premium: false,
        episodes: [
          // 30 lần gần nhất: C2-01 ba lần, S1-01 27 lần.
          for (var i = 0; i < 3; i++)
            _ep('C2-01', now.subtract(Duration(days: i)), note: 'gần $i'),
          for (var i = 0; i < 27; i++)
            _ep('S1-01', now.subtract(Duration(days: 3 + i))),
          // Ngoài cửa sổ 30: không được xổ ra.
          _ep('C2-01', now.subtract(const Duration(days: 90)), note: 'cũ'),
        ],
      );
      await tester.pumpWidget(h.app('/wr/patterns'));
      await tester.pumpAndSettle();

      expect(
        find.text('Điều đang quay lại trong 30 ngày qua.'),
        findsOneWidget,
      );
      expect(find.textContaining('3 lần trong 30 ngày'), findsOneWidget);
      await tester.tap(find.text('Không dám nói'));
      await tester.pumpAndSettle();

      expect(find.text('“gần 0”'), findsOneWidget);
      expect(find.text('“gần 2”'), findsOneWidget);
      expect(find.text('“cũ”'), findsNothing);
    });

    testWidgets('không có Episode thì không có dữ liệu mẫu nào', (
      tester,
    ) async {
      final h = _Harness(premium: false);
      await tester.pumpWidget(h.app('/wr/patterns'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Anh T nhắc lại'), findsNothing);
      expect(find.textContaining('lần nhìn lại gần đây'), findsNothing);
    });
  });
}
