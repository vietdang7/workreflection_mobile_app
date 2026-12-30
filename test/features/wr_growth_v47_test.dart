// Tab Phát triển, màn chủ đề và hai màn mới theo mockup v47 (06/10/2026):
// "Tự thêm" một chủ đề, "Ghi nhận một điều", và tấm Thực hành 4 bước theo bản
// mẫu v586 (30/12/2026).
//
// Run: flutter test test/features/wr_growth_v47_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workreflection_mobile/core/data/wr_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_episode_repository.dart';
import 'package:workreflection_mobile/core/data/wr_intelligence_repository.dart';
import 'package:workreflection_mobile/core/logic/wr_career_memory_rules.dart';
import 'package:workreflection_mobile/core/logic/wr_gap_matrix.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_intelligence.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/features/wr/growth_providers.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_add_practice_theme_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_growth_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_growth_themes_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_learning_capture_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_practice_theme_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_step_options_screen.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';
import 'package:workreflection_mobile/l10n/app_localizations.dart';

import '../support/fake_wr_content_repository.dart';
import '../support/fake_wr_episode_repository.dart';
import '../support/fake_wr_intelligence_repository.dart';
import '../support/legacy_mentor_options.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Khung test
// ─────────────────────────────────────────────────────────────────────────────

/// Router thật cho các màn v47; những đích còn lại là màn giả chỉ in tên, đủ
/// để biết bấm có dẫn đúng chỗ không.
GoRouter _router(String initial) => GoRouter(
  initialLocation: initial,
  routes: [
    GoRoute(
      path: '/base',
      builder: (_, __) => const Scaffold(body: Text('BASE')),
    ),
    GoRoute(path: '/wr/growth', builder: (_, __) => const WrGrowthScreen()),
    GoRoute(
      path: '/wr/growth/themes',
      builder: (_, __) => const WrGrowthThemesScreen(),
    ),
    GoRoute(
      path: '/wr/growth/theme/:id',
      builder: (_, state) =>
          WrPracticeThemeScreen(themeId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/wr/growth/add-theme',
      builder: (_, __) => const WrAddPracticeThemeScreen(),
    ),
    GoRoute(
      path: '/wr/growth/learning',
      builder: (_, __) => const WrLearningCaptureScreen(),
    ),
    GoRoute(
      path: '/wr/practice-options/:themeId',
      builder: (_, state) =>
          WrStepOptionsScreen(themeId: state.pathParameters['themeId']!),
    ),
    GoRoute(
      path: '/wr/growth/stance-keep',
      builder: (_, __) => const Scaffold(body: Text('STANCE_KEEP')),
    ),
    GoRoute(
      path: '/wr/paywall',
      builder: (_, state) => Scaffold(
        body: Text('PAYWALL ${state.uri.queryParameters['trigger'] ?? '-'}'),
      ),
    ),
    GoRoute(
      path: '/wr/growth/skills',
      builder: (_, __) => const Scaffold(body: Text('SKILLS')),
    ),
    GoRoute(
      path: '/wr/context-docs',
      builder: (_, __) => const Scaffold(body: Text('CONTEXT_DOCS')),
    ),
    GoRoute(
      path: '/wr/job-context',
      builder: (_, __) => const Scaffold(body: Text('CONTEXT_DOCS')),
    ),
    GoRoute(
      path: '/wr/tra-chieu',
      builder: (_, __) => const Scaffold(body: Text('TRA_CHIEU')),
    ),
    GoRoute(
      path: '/wr/self-check',
      builder: (_, __) => const Scaffold(body: Text('SELF_CHECK')),
    ),
    GoRoute(
      path: '/wr/career-memory',
      builder: (_, state) => Scaffold(
        body: Text('MEMORY ${state.uri.queryParameters['type'] ?? '-'}'),
      ),
    ),
  ],
);

final _practiceOptions = WrPracticeOptions.fromJson(
  cell1Json:
      jsonDecode(File('assets/spec/options-cell1.json').readAsStringSync())
          as Map<String, dynamic>,
  cell2Json:
      jsonDecode(File('assets/spec/options-cell2.json').readAsStringSync())
          as Map<String, dynamic>,
);

Widget _wrap(
  GoRouter router, {
  FakeWrIntelligenceRepository? intel,
  FakeWrContentRepository? content,
  FakeWrEpisodeRepository? episodes,
}) {
  return ProviderScope(
    overrides: [
      wrPracticeOptionsProvider.overrideWith((ref) async => _practiceOptions),
      wrIntelligenceRepositoryProvider.overrideWithValue(
        intel ?? FakeWrIntelligenceRepository(),
      ),
      wrContentRepositoryProvider.overrideWithValue(
        content ?? FakeWrContentRepository(),
      ),
      wrEpisodeRepositoryProvider.overrideWithValue(
        episodes ?? FakeWrEpisodeRepository(),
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

/// Khung cao để ListView dựng hết, khỏi phải cuộn trước mỗi lần bấm.
Future<void> _pumpTall(WidgetTester tester, Widget w) async {
  tester.view.physicalSize = const Size(1080, 6000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(w);
  await tester.pumpAndSettle();
}

/// Bấm rồi chờ — kèm kiểm cú bấm có trúng không (bấm trượt mà test vẫn xanh
/// là test sai).
Future<void> _tap(WidgetTester tester, Finder f) async {
  expect(f, findsOneWidget);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Bốn bước kiểu thư viện mới (migration 20261006120000): bước 4 Premium.
List<PracticeStep> _libSteps(String themeId) => [
  PracticeStep(
    stepId: '$themeId-1',
    themeId: themeId,
    stepOrder: 1,
    title: 'Nhận diện: Quan sát lúc muốn im lặng',
    content: 'Để ý xem lúc nào bạn định nói rồi thôi.',
    isPremium: false,
  ),
  PracticeStep(
    stepId: '$themeId-2',
    themeId: themeId,
    stepOrder: 2,
    title: 'Phần của tôi: Điều gì giữ bạn lại',
    isPremium: false,
  ),
  PracticeStep(
    stepId: '$themeId-3',
    themeId: themeId,
    stepOrder: 3,
    title: 'Chọn một cách: Nói một câu',
    content: 'Mở phần gợi ý, chọn một cách, rồi thử trong một cuộc họp thật.',
    isPremium: false,
  ),
  PracticeStep(
    stepId: '$themeId-4',
    themeId: themeId,
    stepOrder: 4,
    title: 'Câu hỏi cho lần sau: Điều bạn muốn hỏi lần tới',
    isPremium: true,
  ),
];

PracticeEnrollment _enroll(
  String themeId, {
  List<String> done = const [],
  String? pendingChoice,
  DateTime? startedAt,
}) => PracticeEnrollment(
  userId: 'u1',
  themeId: themeId,
  completedSteps: done,
  pendingChoice: pendingChoice,
  startedAt: startedAt,
);

Future<PracticeEnrollment> _enrollmentOf(
  FakeWrIntelligenceRepository intel,
  String themeId,
) async => (await intel.fetchEnrollments(
  'u1',
)).firstWhere((e) => e.themeId == themeId);

void main() {
  // ───────────────────────────────────────────────────────────────────────────
  // Tab Phát triển
  // ───────────────────────────────────────────────────────────────────────────

  // Script Sprint 2 (PR #48) bỏ thẻ cầu nối "Điều bạn từng viết" khỏi tab
  // Phát triển cùng toàn bộ logic chọn Insight của nó; năm test của thẻ đó đã
  // xoá theo.

  group('Tab Phát triển — Tự thêm, Ghi nhận, quota, lối rẽ', () {
    FakeWrIntelligenceRepository twoActive({bool premium = false}) {
      final intel = FakeWrIntelligenceRepository()
        ..seedPracticeThemes(const [
          PracticeTheme(themeId: 'pt-1', title: 'Chủ đề một'),
          PracticeTheme(themeId: 'pt-2', title: 'Chủ đề hai'),
        ])
        ..seedPracticeSteps('pt-1', _libSteps('pt-1'))
        ..seedPracticeSteps('pt-2', _libSteps('pt-2'))
        ..seedEnrollments([_enroll('pt-1'), _enroll('pt-2')]);
      if (premium) {
        intel.seedEntitlement(
          WrEntitlementRecord(userId: 'u1', plan: WrPlan.premium),
        );
      }
      return intel;
    }

    testWidgets('Free hết 2 chỗ: thẻ Tự thêm dẫn sang paywall practice_limit', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(_router('/wr/growth/themes'), intel: twoActive()),
      );

      await _tap(tester, find.byKey(const Key('wr_themes_add_button')));
      expect(find.text('PAYWALL practice_limit'), findsOneWidget);
      expect(find.byType(WrAddPracticeThemeScreen), findsNothing);
    });

    testWidgets('Free còn chỗ: thẻ Tự thêm mở form tự thêm', (tester) async {
      final intel = FakeWrIntelligenceRepository()
        ..seedPracticeThemes(const [
          PracticeTheme(themeId: 'pt-1', title: 'Chủ đề một'),
        ])
        ..seedPracticeSteps('pt-1', _libSteps('pt-1'))
        ..seedEnrollments([_enroll('pt-1')]);

      await _pumpTall(
        tester,
        _wrap(_router('/wr/growth/themes'), intel: intel),
      );

      await _tap(tester, find.byKey(const Key('wr_themes_add_button')));
      expect(find.byType(WrAddPracticeThemeScreen), findsOneWidget);
    });

    testWidgets('Premium không có trần: Tự thêm mở form, không thẻ quota', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(_router('/wr/growth/themes'), intel: twoActive(premium: true)),
      );

      expect(find.byKey(const Key('wr_growth_quota_card')), findsNothing);
      expect(find.text('Premium: không giới hạn'), findsNothing);

      await _tap(tester, find.byKey(const Key('wr_themes_add_button')));
      expect(find.byType(WrAddPracticeThemeScreen), findsOneWidget);
    });

    // Script Sprint 2 bỏ dòng quota trên tab; trần Free vẫn chặn ở dòng thêm
    // chủ đề (test "Free hết 2 chỗ" ở trên).
    testWidgets('không còn dòng quota, badge x/y hay tiêu đề CHỦ ĐỀ CỦA BẠN', (
      tester,
    ) async {
      await _pumpTall(tester, _wrap(_router('/wr/growth'), intel: twoActive()));

      expect(find.textContaining('Free: tối đa'), findsNothing);
      expect(find.text('2/2'), findsNothing);
      expect(find.text('CHỦ ĐỀ CỦA BẠN'), findsNothing);
      expect(find.byKey(const Key('wr_growth_active_pt-1')), findsOneWidget);
    });

    testWidgets('chủ đề tự thêm trùng tên chủ đề thư viện vẫn có thẻ riêng', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository()
        ..seedPracticeThemes(const [
          PracticeTheme(themeId: 'pt-c2', title: 'Dám lên tiếng'),
          PracticeTheme(
            themeId: 'u-1',
            title: 'Dám lên tiếng',
            source: PracticeThemeSource.user,
            ownerId: 'u1',
          ),
        ])
        ..seedPracticeSteps('pt-c2', _libSteps('pt-c2'))
        ..seedPracticeSteps('u-1', _libSteps('u-1'))
        ..seedEnrollments([_enroll('pt-c2'), _enroll('u-1')]);

      await _pumpTall(
        tester,
        _wrap(_router('/wr/growth/themes'), intel: intel),
      );

      expect(find.text('Dám lên tiếng'), findsNWidgets(2));
    });

    testWidgets('họp 08/10 + script: bỏ "Ghi nhận một điều", dòng thêm chủ '
        'đề theo chữ script', (tester) async {
      await _pumpTall(tester, _wrap(_router('/wr/growth/themes')));

      expect(find.byKey(const Key('wr_growth_learning_card')), findsNothing);
      expect(find.text('GHI NHẬN MỘT ĐIỀU'), findsNothing);
      expect(find.text('TỰ THÊM'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('wr_themes_add_button')),
          matching: find.text('+ Tự thêm chủ đề'),
        ),
        findsOneWidget,
      );
    });

    // Script Sprint 2: khối "Đang làm quen" mở sẵn, không còn dòng xổ "Điều
    // bạn đang thực hành" của họp 08/10.
    testWidgets('"Đang làm quen" hiện sẵn chủ đề, không còn dòng xổ', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository()
        ..seedPracticeThemes(const [
          PracticeTheme(themeId: 'pt-1', title: 'Chủ đề một'),
        ])
        ..seedPracticeSteps('pt-1', _libSteps('pt-1'))
        ..seedEnrollments([_enroll('pt-1')]);

      await _pumpTall(
        tester,
        _wrap(_router('/wr/growth/themes'), intel: intel),
      );

      expect(find.byKey(const Key('wr_growth_themes_toggle')), findsNothing);
      expect(find.text('Điều bạn đang thực hành'), findsNothing);
      expect(find.text('Chủ đề một'), findsOneWidget);
      expect(find.text('Đang làm quen'), findsOneWidget);
    });

    testWidgets('dòng Bối cảnh công việc mở màn JD/CV', (tester) async {
      await _pumpTall(tester, _wrap(_router('/wr/growth/themes')));

      expect(find.text('Tải JD lên'), findsOneWidget);
      await _tap(tester, find.text('Tải JD lên'));
      expect(find.text('CONTEXT_DOCS'), findsOneWidget);
    });

    // Dòng "Kỹ năng của bạn" đã rời tab theo script Sprint 2 (PR #48); script
    // không có lối nào sang màn đó nên test lối vào đã xoá.
  });

  // ───────────────────────────────────────────────────────────────────────────
  // Tự thêm chủ đề
  // ───────────────────────────────────────────────────────────────────────────

  group('WrAddPracticeThemeScreen', () {
    Future<void> create(WidgetTester tester, String name, String pillar) async {
      await tester.enterText(find.byKey(const Key('wr_add_theme_name')), name);
      await tester.pump();
      await _tap(tester, find.byKey(Key('wr_add_theme_pillar_$pillar')));
    }

    testWidgets('một ô tên, ba nhóm; chưa đặt tên thì nhắc và không tạo', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository();
      await _pumpTall(
        tester,
        _wrap(_router('/wr/growth/add-theme'), intel: intel),
      );

      expect(find.text('Bạn muốn điều gì khác đi?'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      for (final p in ['S', 'C', 'A']) {
        expect(find.byKey(Key('wr_add_theme_pillar_$p')), findsOneWidget);
      }

      // Toàn khoảng trắng không tính là đã đặt tên.
      await create(tester, '   ', 'C');
      expect(find.text('Đặt tên chủ đề trước nhé'), findsOneWidget);
      expect(intel.createUserThemeCalls, isEmpty);
    });

    testWidgets('vào thẳng form khi Free đã hết 2 chỗ: dẫn sang paywall', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository()
        ..seedPracticeThemes(const [
          PracticeTheme(themeId: 'pt-1', title: 'Chủ đề một'),
          PracticeTheme(themeId: 'pt-2', title: 'Chủ đề hai'),
        ])
        ..seedEnrollments([_enroll('pt-1'), _enroll('pt-2')]);
      final router = _router('/base');
      await _pumpTall(tester, _wrap(router, intel: intel));
      router.push('/wr/growth/add-theme');
      await tester.pumpAndSettle();

      await create(tester, 'Phản hồi hiệu quả', 'S');

      expect(find.text('PAYWALL practice_limit'), findsOneWidget);
      expect(intel.createUserThemeCalls, isEmpty);
    });

    testWidgets('chạm một nhóm: ghi chủ đề, 4 bước, bộ cách rồi mở chủ đề', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository();
      final content = FakeWrContentRepository();
      final router = _router('/base');
      await _pumpTall(tester, _wrap(router, intel: intel, content: content));
      router.push('/wr/growth/add-theme');
      await tester.pumpAndSettle();

      await create(tester, '  Phản hồi hiệu quả ', 'C');

      final call = intel.createUserThemeCalls.single;
      final theme = call.theme;
      final id = theme.themeId;
      expect(id, startsWith('u-'));
      expect(theme.title, 'Phản hồi hiệu quả');
      expect(theme.scaDimension, isNull);
      expect(theme.pillar, 'C');
      expect(theme.isUserAdded, isTrue);
      expect(theme.ownerId, 'u1');
      // Bộ đã duyệt của tiểu cấu phần đầu tiên trong nhóm.
      expect(theme.mentorOptions.map((o) => o.id), ['c1-1', 'c1-2', 'c1-3']);
      final themeEv = content.insertMemoryEventCalls
          .where((e) => e.behavior == kThemeBehavior)
          .single;
      expect(themeEv.themeId, id);
      expect(themeEv.reflectionText, 'Bắt đầu thực hành · Chủ đề bạn tự thêm');
      expect(call.steps.map((s) => s.stepId), [
        '$id-1',
        '$id-2',
        '$id-3',
        '$id-4',
      ]);
      expect(call.steps.any((s) => s.isPremium), isFalse);

      // pushReplacement: mở màn chủ đề, form không còn trong ngăn xếp.
      expect(router.state.uri.path, '/wr/growth/theme/$id');
      expect(find.byType(WrAddPracticeThemeScreen), findsNothing);
      expect(find.text('Phản hồi hiệu quả'), findsOneWidget);
      await _tap(tester, find.byKey(const Key('wr_sheet_close')));
      expect(find.text('BASE'), findsOneWidget);
    });
  });

  // ───────────────────────────────────────────────────────────────────────────
  // Ghi nhận một điều
  // ───────────────────────────────────────────────────────────────────────────

  group('WrLearningCaptureScreen', () {
    testWidgets('Lưu bài học ghi một Cột mốc P-08 rồi cho quay lại', (
      tester,
    ) async {
      final content = FakeWrContentRepository();
      final router = _router('/base');
      await _pumpTall(tester, _wrap(router, content: content));
      router.push('/wr/growth/learning');
      await tester.pumpAndSettle();

      FilledButton save() => tester.widget<FilledButton>(
        find.byKey(const Key('wr_learning_save')),
      );
      expect(save().onPressed, isNull);

      await tester.enterText(find.byKey(const Key('wr_learning_field')), '   ');
      await tester.pump();
      expect(save().onPressed, isNull);

      await tester.enterText(
        find.byKey(const Key('wr_learning_field')),
        ' Gửi brief sớm giúp ít phải sửa lại. ',
      );
      await tester.pump();
      expect(save().onPressed, isNotNull);

      await _tap(tester, find.byKey(const Key('wr_learning_save')));

      expect(content.insertMemoryEventCalls, hasLength(1));
      final event = content.insertMemoryEventCalls.single;
      expect(event.behavior, kLearningBehavior);
      expect(event.situationCode, kLearningSituationCode);
      expect(event.situationCode, 'P-08');
      expect(event.userId, 'u1');
      expect(event.reflectionText, 'Gửi brief sớm giúp ít phải sửa lại.');

      expect(find.byKey(const Key('wr_learning_saved')), findsOneWidget);
      expect(find.byKey(const Key('wr_learning_memory')), findsOneWidget);
      expect(find.text('Gửi brief sớm giúp ít phải sửa lại.'), findsOneWidget);

      await _tap(tester, find.byKey(const Key('wr_learning_done')));
      expect(find.text('BASE'), findsOneWidget);
      expect(find.byType(WrLearningCaptureScreen), findsNothing);
    });
  });

  // ───────────────────────────────────────────────────────────────────────────
  // Màn chủ đề — chọn cách, lưu, thử, ghi chú
  // ───────────────────────────────────────────────────────────────────────────

  group('Màn chủ đề v47', () {
    FakeWrIntelligenceRepository library({
      String? pendingChoice,
      List<String> done = const [],
    }) => FakeWrIntelligenceRepository()
      ..seedPracticeThemes(const [
        PracticeTheme(
          themeId: 'pt-c2',
          title: 'Dám lên tiếng',
          scaDimension: ScaDimension.c2,
          description: 'Bạn từng im lặng trong cuộc họp.',
        ),
      ])
      ..seedPracticeSteps('pt-c2', _libSteps('pt-c2'))
      ..seedEnrollments([
        _enroll(
          'pt-c2',
          done: done,
          startedAt: DateTime(2026, 10, 2),
          pendingChoice: pendingChoice,
        ),
      ]);

    Finder inStep(String id, String text) => find.descendant(
      of: find.byKey(Key('wr_practice_step_$id')),
      matching: find.text(text),
    );

    testWidgets('bốn thẻ bước: chỉ bước đang làm mở câu hỏi và ô ghi', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(_router('/wr/growth/theme/pt-c2'), intel: library()),
      );

      expect(find.text('Dám lên tiếng'), findsOneWidget);
      expect(inStep('pt-c2-1', '1. Nhận diện'), findsOneWidget);
      expect(
        inStep('pt-c2-1', 'Quan sát một tình huống thật. Bạn để ý thấy gì?'),
        findsOneWidget,
      );
      expect(inStep('pt-c2-2', '2. Phần của tôi'), findsOneWidget);
      expect(inStep('pt-c2-3', '3. Chọn một cách'), findsOneWidget);
      expect(inStep('pt-c2-4', '4. Câu hỏi cho lần sau'), findsOneWidget);
      expect(find.byKey(const Key('wr_practice_note_field')), findsOneWidget);
      expect(find.text('Mình đã thử bước này'), findsOneWidget);
      // Bước chưa tới chỉ có tên.
      expect(find.byKey(const Key('wr_practice_choice')), findsNothing);
    });

    testWidgets('ghi chú hiện lại ở bước đã xong; để trống thì "Đã thử"', (
      tester,
    ) async {
      final intel = library();
      final content = FakeWrContentRepository();
      await _pumpTall(
        tester,
        _wrap(
          _router('/wr/growth/theme/pt-c2'),
          intel: intel,
          content: content,
        ),
      );

      await tester.enterText(
        find.byKey(const Key('wr_practice_note_field')),
        'Đã thấy rõ lúc muốn nói.',
      );
      await tester.pump();
      await _tap(
        tester,
        find.byKey(const Key('wr_practice_step_done_pt-c2-1')),
      );

      expect(intel.updateEnrollmentStepsCalls.single.completedSteps, [
        'pt-c2-1',
      ]);
      expect(inStep('pt-c2-1', '1. Nhận diện ✓'), findsOneWidget);
      expect(inStep('pt-c2-1', 'Đã thấy rõ lúc muốn nói.'), findsOneWidget);
      Iterable<CareerMemoryEvent> milestones() => content.insertMemoryEventCalls
          .where((e) => e.behavior == kMilestoneBehavior);
      expect(milestones().single.themeId, 'pt-c2');

      // Bước hai, chỉ đánh dấu: ô ghi đã trống lại, không thêm Cột mốc.
      await _tap(
        tester,
        find.byKey(const Key('wr_practice_step_done_pt-c2-2')),
      );
      expect(inStep('pt-c2-2', 'Đã thử'), findsOneWidget);
      expect(milestones(), hasLength(1));
    });

    testWidgets('bước 3: Xem lựa chọn → chọn → cách đã chọn hiện ở bước', (
      tester,
    ) async {
      final intel = library(done: ['pt-c2-1', 'pt-c2-2']);
      await _pumpTall(
        tester,
        _wrap(_router('/wr/growth/theme/pt-c2'), intel: intel),
      );
      expect(inStep('pt-c2-3', 'Cách đã chọn: chưa chọn · '), findsOneWidget);

      await _tap(tester, find.byKey(const Key('wr_practice_open_options')));
      expect(find.byType(WrStepOptionsScreen), findsOneWidget);
      await _tap(tester, find.byKey(const Key('wr_step_option_c2-2')));

      expect((await _enrollmentOf(intel, 'pt-c2')).pendingChoice, 'c2-2');
      expect(
        inStep('pt-c2-3', 'Cách đã chọn: Gửi ý qua kênh riêng · '),
        findsOneWidget,
      );
    });

    testWidgets('cách đã lưu từ trước (bản cũ lưu tên) vẫn nhận ra', (
      tester,
    ) async {
      await _pumpTall(
        tester,
        _wrap(
          _router('/wr/growth/theme/pt-c2'),
          intel: library(
            done: ['pt-c2-1', 'pt-c2-2'],
            pendingChoice: 'Chưa nói lần này',
          ),
        ),
      );
      expect(
        inStep('pt-c2-3', 'Cách đã chọn: Chưa nói lần này · '),
        findsOneWidget,
      );
    });

    testWidgets(
      'miễn phí làm được bước 4; xong thì sang duy trì và có cột mốc',
      (tester) async {
        final intel = library(done: ['pt-c2-1', 'pt-c2-2', 'pt-c2-3']);
        final content = FakeWrContentRepository();
        await _pumpTall(
          tester,
          _wrap(
            _router('/wr/growth/theme/pt-c2'),
            intel: intel,
            content: content,
          ),
        );

        await _tap(
          tester,
          find.byKey(const Key('wr_practice_step_done_pt-c2-4')),
        );

        expect((await _enrollmentOf(intel, 'pt-c2')).completedAt, isNotNull);
        expect(
          content.insertMemoryEventCalls.map((e) => e.reflectionText),
          contains('Đi hết bốn bước: Dám lên tiếng'),
        );
        expect(find.text('Một cột mốc mới'), findsOneWidget);
        await _tap(tester, find.byKey(const Key('wr_practice_open_milestone')));
        expect(find.text('MEMORY milestone'), findsOneWidget);
      },
    );

    testWidgets(
      'chủ đề tự thêm của bản cũ (bước 4 lưu Premium) không bị khoá',
      (tester) async {
        final intel = FakeWrIntelligenceRepository()
          ..seedPracticeThemes(const [
            PracticeTheme(
              themeId: 'u-1',
              title: 'Phản hồi hiệu quả',
              source: PracticeThemeSource.user,
              ownerId: 'u1',
              mentorOptions: kLegacyMentorOptions,
            ),
          ])
          ..seedPracticeSteps('u-1', _libSteps('u-1'))
          ..seedEnrollments([
            _enroll('u-1', done: ['u-1-1', 'u-1-2', 'u-1-3']),
          ]);
        await _pumpTall(
          tester,
          _wrap(_router('/wr/growth/theme/u-1'), intel: intel),
        );
        expect(
          find.byKey(const Key('wr_practice_step_done_u-1-4')),
          findsOneWidget,
        );
        expect(find.textContaining('Premium'), findsNothing);
      },
    );
  });
}
