// Tab Phát triển sau khi dựng lại theo giao diện mẫu Sprint 2:
// màn chính liệt kê CHỦ ĐỀ, chuỗi bước nằm ở màn chủ đề riêng.
//
// Run: flutter test test/features/wr_practice_theme_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/logic/wr_gap_matrix.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:go_router/go_router.dart';
import 'package:workreflection_mobile/core/data/wr_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_intelligence_repository.dart';
import 'package:workreflection_mobile/core/models/wr_intelligence.dart';
import 'package:workreflection_mobile/core/widgets/wr_list_more.dart';
import 'package:workreflection_mobile/features/wr/growth_providers.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_growth_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_growth_themes_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_practice_theme_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_growth_journey_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_step_options_screen.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';
import 'package:workreflection_mobile/l10n/app_localizations.dart';

import '../support/fake_wr_content_repository.dart';
import '../support/fake_wr_intelligence_repository.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

final _practiceOptions = WrPracticeOptions.fromJson(
  cell1Json:
      jsonDecode(File('assets/spec/options-cell1.json').readAsStringSync())
          as Map<String, dynamic>,
  cell2Json:
      jsonDecode(File('assets/spec/options-cell2.json').readAsStringSync())
          as Map<String, dynamic>,
);

/// Router thật cho hai màn: bấm thẻ chủ đề phải mở đúng màn chủ đề, nên không
/// thay `/wr/growth/theme/:id` bằng màn giả.
Widget _wrap(
  Widget home, {
  FakeWrIntelligenceRepository? intel,
  FakeWrContentRepository? content,
}) {
  final intelRepo = intel ?? FakeWrIntelligenceRepository();
  final contentRepo = content ?? FakeWrContentRepository();

  final router = GoRouter(
    initialLocation: '/test',
    routes: [
      GoRoute(path: '/test', builder: (_, __) => home),
      GoRoute(
        path: '/wr/growth/theme/:id',
        builder: (_, state) =>
            WrPracticeThemeScreen(themeId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/wr/paywall',
        builder: (_, state) => Scaffold(
          body: Text('Paywall ${state.uri.queryParameters['trigger'] ?? '-'}'),
        ),
      ),
      GoRoute(
        path: '/wr/growth/journey',
        builder: (_, __) => const Scaffold(body: Text('StanceKeep')),
      ),
      GoRoute(
        path: '/wr/practice-options/:themeId',
        builder: (_, __) => const Scaffold(body: Text('StepOptions')),
      ),
      GoRoute(
        path: '/wr/growth/add-theme',
        builder: (_, __) => const Scaffold(body: Text('AddTheme')),
      ),
      GoRoute(
        path: '/wr/growth/themes',
        builder: (_, __) => const Scaffold(body: Text('Themes')),
      ),
      GoRoute(
        path: '/wr/growth/skills',
        builder: (_, __) => const Scaffold(body: Text('Skills')),
      ),
      GoRoute(
        path: '/wr/growth/journey',
        builder: (_, __) => const Scaffold(body: Text('GrowthJourney')),
      ),
      GoRoute(
        path: '/wr/story',
        builder: (_, __) => const Scaffold(body: Text('Story')),
      ),
      GoRoute(
        path: '/wr/discover',
        builder: (_, __) => const Scaffold(body: Text('Discover')),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, __) => const Scaffold(body: Text('Profile')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      wrIntelligenceRepositoryProvider.overrideWithValue(intelRepo),
      wrContentRepositoryProvider.overrideWithValue(contentRepo),
      wrPracticeOptionsProvider.overrideWith((ref) async => _practiceOptions),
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

Future<void> _pumpLarge(WidgetTester tester, Widget widget) async {
  tester.view.physicalSize = const Size(1080, 6000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(widget);
  await tester.pumpAndSettle();
}

/// Mọi nút "Mình đã thử bước này" trên màn chủ đề.
final Finder _stepDoneButtons = find.byWidgetPredicate(
  (w) =>
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('wr_practice_step_done_'),
);

PracticeTheme _theme(
  String id,
  String title, {
  ScaDimension? dim,
  String? pillar,
}) =>
    PracticeTheme(themeId: id, title: title, scaDimension: dim, pillar: pillar);

PracticeStep _step(
  String id,
  String themeId,
  int order,
  String title, {
  bool premium = false,
  String? content,
}) => PracticeStep(
  stepId: id,
  themeId: themeId,
  stepOrder: order,
  title: title,
  isPremium: premium,
  content: content,
);

PracticeEnrollment _enroll(
  String themeId, {
  List<String> done = const [],
  DateTime? completedAt,
  DateTime? startedAt,
  String? pendingChoice,
}) => PracticeEnrollment(
  userId: 'u1',
  themeId: themeId,
  completedSteps: done,
  completedAt: completedAt,
  startedAt: startedAt,
  pendingChoice: pendingChoice,
);

/// Hai chủ đề, mỗi chủ đề bốn bước, bước cuối Premium — đúng bộ 4 bước v47
/// (migration 20261006120000) với chữ của script Sprint 2.
FakeWrIntelligenceRepository _twoThemes() {
  final intel = FakeWrIntelligenceRepository();
  intel.seedPracticeThemes([
    _theme('pt-voice', 'Dám lên tiếng', dim: ScaDimension.c2),
    _theme('pt-rhythm', 'Nhịp làm việc ổn định', dim: ScaDimension.a2),
  ]);
  for (final t in ['pt-voice', 'pt-rhythm']) {
    intel.seedPracticeSteps(t, [
      _step(
        '$t-1',
        t,
        1,
        'Nhận diện: Quan sát lúc muốn im lặng',
        content: 'Quan sát một tuần.',
      ),
      _step(
        '$t-2',
        t,
        2,
        'Phần của tôi: Tách phần mình và phần bối cảnh',
        content: 'Điều gì thuộc quyền quyết định của bạn?',
      ),
      _step(
        '$t-3',
        t,
        3,
        'Chọn một cách: Chọn một cách rồi thử',
        content:
            'Mở phần gợi ý, chọn một cách, rồi thử trong một cuộc họp thật.',
      ),
      _step(
        '$t-4',
        t,
        4,
        'Câu hỏi cho lần sau: Điều bạn muốn hỏi lần tới',
        premium: true,
        content: 'Sau khi thử, bạn muốn mang theo câu hỏi nào cho lần sau?',
      ),
    ]);
  }
  return intel;
}

void main() {
  // ───────────────────────────────────────────────────────────────────────────
  // Tab Phát triển — danh sách chủ đề
  // ───────────────────────────────────────────────────────────────────────────

  group('Tab Phát triển — danh sách chủ đề', () {
    testWidgets('hiện đủ MỌI chủ đề đang thực hành, không riêng chủ đề đầu', (
      tester,
    ) async {
      final intel = _twoThemes();
      intel.seedEnrollments([
        _enroll('pt-voice', done: ['pt-voice-1']),
        _enroll('pt-rhythm'),
      ]);

      await _pumpLarge(
        tester,
        _wrap(const WrGrowthThemesScreen(), intel: intel),
      );

      expect(find.text('Đang làm quen'), findsNWidgets(2));
      expect(find.text('Dám lên tiếng'), findsOneWidget);
      expect(find.text('Nhịp làm việc ổn định'), findsOneWidget);
      expect(find.text('1/4 bước'), findsOneWidget);
      expect(find.text('0/4 bước'), findsOneWidget);
    });

    testWidgets('hai chủ đề trùng tên chỉ hiện một dòng', (tester) async {
      // Thư viện thật có `pt-voice` (đời đầu) và `pt-c2` cùng tên "Dám lên
      // tiếng". Ở tab Phát triển, thẻ đang thực hành lọc trùng theo tên.
      final intel = FakeWrIntelligenceRepository();
      intel.seedPracticeThemes([
        _theme('pt-voice', 'Dám lên tiếng'),
        _theme('pt-c2', 'Dám lên tiếng'),
      ]);
      for (final t in ['pt-voice', 'pt-c2']) {
        intel.seedPracticeSteps(t, [_step('$t-1', t, 1, 'Nhận diện')]);
      }
      intel.seedEnrollments([
        _enroll('pt-voice', startedAt: DateTime(2026, 7, 1)),
        _enroll('pt-c2', startedAt: DateTime(2026, 8, 1)),
      ]);

      await _pumpLarge(tester, _wrap(const WrGrowthScreen(), intel: intel));

      expect(find.text('Dám lên tiếng'), findsOneWidget);
      // Giữ chủ đề mới hơn — nội dung bước của nó là bản đang dùng.
      expect(find.byKey(const Key('wr_growth_active_pt-c2')), findsOneWidget);
      expect(find.byKey(const Key('wr_growth_active_pt-voice')), findsNothing);
    });

    // Script Sprint 2: hết bốn bước KHÔNG tự khép; chủ đề chỉ rời phần
    // đang làm quen khi người dùng bấm "Đưa vào phần duy trì" (completed_at).
    testWidgets('đi hết bốn bước mà chưa đưa vào duy trì thì vẫn ở Đang làm '
        'quen, có nút Đưa vào phần duy trì', (tester) async {
      final intel = _twoThemes();
      intel.seedEnrollments([
        _enroll(
          'pt-voice',
          done: ['pt-voice-1', 'pt-voice-2', 'pt-voice-3', 'pt-voice-4'],
        ),
      ]);

      await _pumpLarge(tester, _wrap(const WrGrowthScreen(), intel: intel));
      expect(
        find.byKey(const Key('wr_growth_active_pt-voice')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('wr_growth_continue_step')));
      await tester.pumpAndSettle();

      expect(find.text('Đưa vào phần duy trì'), findsOneWidget);
    });

    testWidgets('chủ đề đã đưa vào duy trì rời Đang làm quen, sang Đang duy '
        'trì', (tester) async {
      final intel = _twoThemes();
      intel.seedEnrollments([
        _enroll(
          'pt-voice',
          done: ['pt-voice-1', 'pt-voice-2', 'pt-voice-3', 'pt-voice-4'],
          completedAt: DateTime(2026, 7, 1),
        ),
        _enroll('pt-rhythm'),
      ]);

      await _pumpLarge(tester, _wrap(const WrGrowthScreen(), intel: intel));
      expect(find.byKey(const Key('wr_growth_active_pt-voice')), findsNothing);
      expect(
        find.byKey(const Key('wr_growth_active_pt-rhythm')),
        findsOneWidget,
      );

      await _pumpLarge(
        tester,
        _wrap(const WrGrowthThemesScreen(), intel: intel),
      );
      expect(find.text('Đang duy trì'), findsOneWidget);
      expect(find.text('Đang làm quen'), findsOneWidget);

      await _pumpLarge(
        tester,
        _wrap(const WrGrowthJourneyScreen(), intel: intel),
      );
      expect(find.byKey(const Key('wr_keep_row_pt-voice')), findsOneWidget);
    });

    // Yêu cầu khách 2026-08-04: hiện HẾT chủ đề, dài quá thì bỏ vào "Xem thêm",
    // chủ đề mới nhất nằm ở đầu.
    testWidgets('chủ đề mới nhất nằm trên cùng', (tester) async {
      final intel = _twoThemes();
      intel.seedEnrollments([
        _enroll('pt-voice', startedAt: DateTime(2026, 7, 1)),
        _enroll('pt-rhythm', startedAt: DateTime(2026, 8, 1)),
      ]);

      await _pumpLarge(
        tester,
        _wrap(const WrGrowthThemesScreen(), intel: intel),
      );

      final moiNhat = tester.getTopLeft(find.text('Nhịp làm việc ổn định'));
      final cuHon = tester.getTopLeft(find.text('Dám lên tiếng'));
      expect(moiNhat.dy, lessThan(cuHon.dy));
    });

    testWidgets('quá $kWrListMax chủ đề thì phần dôi nằm sau Xem thêm', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository();
      final ids = ['pt-1', 'pt-2', 'pt-3', 'pt-4', 'pt-5', 'pt-6'];
      intel.seedPracticeThemes([
        for (final id in ids) _theme(id, 'Chủ đề $id'),
      ]);
      for (final id in ids) {
        intel.seedPracticeSteps(id, [_step('$id-1', id, 1, 'Nhận diện')]);
      }
      // pt-6 mới nhất, pt-1 cũ nhất.
      intel.seedEnrollments([
        for (var i = 0; i < ids.length; i++)
          _enroll(ids[i], startedAt: DateTime(2026, 7, i + 1)),
      ]);

      await _pumpLarge(
        tester,
        _wrap(const WrGrowthThemesScreen(), intel: intel),
      );

      // 5 dòng mới nhất hiện sẵn, dòng cũ nhất nằm sau nút.
      expect(find.text('Chủ đề pt-6'), findsOneWidget);
      expect(find.text('Chủ đề pt-2'), findsOneWidget);
      expect(find.text('Chủ đề pt-1'), findsNothing);
      expect(find.text('Xem thêm 1 chủ đề nữa'), findsOneWidget);

      await tester.tap(find.byType(WrListMoreButton));
      await tester.pumpAndSettle();

      // Không có chủ đề nào bị cắt mất — bấm là ra đủ cả 6.
      for (final id in ids) {
        expect(
          find.text('Chủ đề $id'),
          findsOneWidget,
          reason: '$id phải hiện sau khi xổ',
        );
      }
      expect(find.text('Thu gọn'), findsOneWidget);
    });

    testWidgets('đúng $kWrListMax chủ đề thì không có nút Xem thêm', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository();
      final ids = ['pt-1', 'pt-2', 'pt-3', 'pt-4', 'pt-5'];
      intel.seedPracticeThemes([
        for (final id in ids) _theme(id, 'Chủ đề $id'),
      ]);
      for (final id in ids) {
        intel.seedPracticeSteps(id, [_step('$id-1', id, 1, 'Nhận diện')]);
      }
      intel.seedEnrollments([for (final id in ids) _enroll(id)]);

      await _pumpLarge(
        tester,
        _wrap(const WrGrowthThemesScreen(), intel: intel),
      );

      expect(find.text('Đang làm quen'), findsNWidgets(5));
      expect(find.byType(WrListMoreButton), findsNothing);
    });

    testWidgets('bấm dòng chủ đề mở màn chủ đề đó', (tester) async {
      final intel = _twoThemes();
      intel.seedEnrollments([_enroll('pt-rhythm')]);

      await _pumpLarge(
        tester,
        _wrap(const WrGrowthThemesScreen(), intel: intel),
      );

      await tester.tap(find.text('Nhịp làm việc ổn định'));
      await tester.pumpAndSettle();

      expect(find.byType(WrPracticeThemeScreen), findsOneWidget);
      expect(find.text('Nhịp làm việc ổn định'), findsWidgets);
      for (final id in [
        'pt-rhythm-1',
        'pt-rhythm-2',
        'pt-rhythm-3',
        'pt-rhythm-4',
      ]) {
        expect(find.byKey(Key('wr_practice_step_$id')), findsOneWidget);
      }
    });

    // Script Sprint 2 bỏ thẻ quota trên tab. Trần Free vẫn giữ: hết chỗ thì
    // lối "+ Tự thêm chủ đề" dẫn sang paywall thay vì màn thêm.
    testWidgets('Free hết 2/2 chỗ: dòng thêm chủ đề dẫn sang paywall', (
      tester,
    ) async {
      final intel = _twoThemes();
      intel.seedEnrollments([_enroll('pt-voice'), _enroll('pt-rhythm')]);

      await _pumpLarge(
        tester,
        _wrap(const WrGrowthThemesScreen(), intel: intel),
      );

      expect(find.text('+ Tự thêm chủ đề'), findsOneWidget);
      await tester.tap(find.byKey(const Key('wr_themes_add_button')));
      await tester.pumpAndSettle();
      expect(find.text('Paywall practice_limit'), findsOneWidget);
    });

    testWidgets('Free còn chỗ: dòng thêm chủ đề mở màn thêm', (tester) async {
      final intel = _twoThemes();
      intel.seedEnrollments([_enroll('pt-voice')]);

      await _pumpLarge(
        tester,
        _wrap(const WrGrowthThemesScreen(), intel: intel),
      );

      await tester.tap(find.byKey(const Key('wr_themes_add_button')));
      await tester.pumpAndSettle();
      expect(find.text('AddTheme'), findsOneWidget);
    });

    testWidgets('Premium không có trần: hai chủ đề vẫn mở màn thêm', (
      tester,
    ) async {
      final intel = _twoThemes();
      intel.seedEnrollments([_enroll('pt-voice'), _enroll('pt-rhythm')]);
      intel.seedEntitlement(
        WrEntitlementRecord(userId: 'u1', plan: WrPlan.premium),
      );

      await _pumpLarge(
        tester,
        _wrap(const WrGrowthThemesScreen(), intel: intel),
      );

      expect(find.textContaining('Free:'), findsNothing);
      await tester.tap(find.byKey(const Key('wr_themes_add_button')));
      await tester.pumpAndSettle();
      expect(find.text('AddTheme'), findsOneWidget);
    });

    // Đã theo chủ đề rồi thì màn này không mời thêm chủ đề thư viện, kể cả
    // premium: chủ đề mới do phần mềm tự thêm khi đã tổng hợp đủ dữ liệu
    // (khách 2026-08-04).
    testWidgets('đã theo chủ đề thì không bày chủ đề thư viện chưa ghi danh', (
      tester,
    ) async {
      final intel = _twoThemes();
      intel.seedEnrollments([_enroll('pt-voice')]);
      intel.seedEntitlement(
        WrEntitlementRecord(userId: 'u1', plan: WrPlan.premium),
      );

      await _pumpLarge(
        tester,
        _wrap(const WrGrowthThemesScreen(), intel: intel),
      );

      expect(find.text('Dám lên tiếng'), findsOneWidget);
      expect(find.byKey(const Key('wr_growth_theme_pt-rhythm')), findsNothing);
    });

    testWidgets('chưa ghi danh chủ đề nào: không mời chủ đề thư viện '
        '(khách 04/8, chủ đề do phần mềm tự thêm)', (tester) async {
      final intel = FakeWrIntelligenceRepository();
      final ids = ['pt-1', 'pt-2', 'pt-3', 'pt-4'];
      intel.seedPracticeThemes([
        for (final id in ids) _theme(id, 'Chủ đề $id'),
      ]);

      await _pumpLarge(tester, _wrap(const WrGrowthScreen(), intel: intel));

      expect(find.byKey(const Key('wr_growth_empty_active')), findsOneWidget);
      expect(find.text('Đang làm quen'), findsNothing);
      expect(find.byKey(const Key('wr_growth_learn_more')), findsNothing);
    });

    testWidgets('thư viện trống và chưa ghi danh thì không dựng khối rỗng', (
      tester,
    ) async {
      await _pumpLarge(
        tester,
        _wrap(const WrGrowthScreen(), intel: FakeWrIntelligenceRepository()),
      );

      expect(find.byKey(const Key('wr_growth_empty_active')), findsOneWidget);
      expect(find.text('Đang làm quen'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ghi danh trỏ tới chủ đề không còn trong thư viện thì bỏ qua', (
      tester,
    ) async {
      final intel = _twoThemes();
      intel.seedEnrollments([_enroll('pt-da-xoa')]);

      await _pumpLarge(tester, _wrap(const WrGrowthScreen(), intel: intel));

      expect(find.byKey(const Key('wr_growth_empty_active')), findsOneWidget);
      expect(find.text('Đang làm quen'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  // ───────────────────────────────────────────────────────────────────────────
  // Màn chủ đề
  // ───────────────────────────────────────────────────────────────────────────

  group('Màn chủ đề', () {
    Future<void> openTheme(
      WidgetTester tester,
      FakeWrIntelligenceRepository intel, {
      FakeWrContentRepository? content,
      String themeId = 'pt-voice',
    }) => _pumpLarge(
      tester,
      _wrap(
        WrPracticeThemeScreen(themeId: themeId),
        intel: intel,
        content: content,
      ),
    );

    Finder inStep(String stepId, Finder f) => find.descendant(
      of: find.byKey(Key('wr_practice_step_$stepId')),
      matching: f,
    );

    testWidgets('chỉ bước đang làm mở câu hỏi và nút', (tester) async {
      final intel = _twoThemes();
      intel.seedEnrollments([
        _enroll('pt-voice', done: ['pt-voice-1']),
      ]);
      await openTheme(tester, intel);

      expect(inStep('pt-voice-1', find.text('1. Nhận diện ✓')), findsOneWidget);
      expect(
        inStep(
          'pt-voice-2',
          find.text(
            'Điều gì thuộc quyền quyết định của bạn, điều gì thì chưa?',
          ),
        ),
        findsOneWidget,
      );
      expect(_stepDoneButtons, findsOneWidget);
      expect(
        inStep('pt-voice-3', find.byType(Text)),
        findsOneWidget,
        reason: 'bước chưa tới chỉ có tên',
      );
    });

    testWidgets(
      'bước 3 chưa chọn cách vẫn đánh dấu được, và mở được lựa chọn',
      (tester) async {
        final intel = _twoThemes();
        intel.seedEnrollments([
          _enroll('pt-voice', done: ['pt-voice-1', 'pt-voice-2']),
        ]);
        await openTheme(tester, intel);

        expect(_stepDoneButtons, findsOneWidget);
        await tester.tap(find.byKey(const Key('wr_practice_open_options')));
        await tester.pumpAndSettle();
        expect(find.text('StepOptions'), findsOneWidget);
      },
    );

    testWidgets('bước 3 đã chọn cách: ghi chú lưu kèm cách đó', (tester) async {
      final intel = _twoThemes();
      intel.seedEnrollments([
        _enroll(
          'pt-voice',
          done: ['pt-voice-1', 'pt-voice-2'],
          pendingChoice: 'c2-1',
        ),
      ]);
      await openTheme(tester, intel);

      await tester.enterText(
        find.byKey(const Key('wr_practice_note_field')),
        'Mình hỏi lại một câu.',
      );
      await tester.pumpAndSettle();
      await tester.tap(_stepDoneButtons);
      await tester.pumpAndSettle();

      expect(
        intel.upsertPracticeStepNoteCalls.single.choice,
        'Nêu một ý đã chuẩn bị',
      );
      expect(
        inStep('pt-voice-3', find.text('Mình hỏi lại một câu.')),
        findsOneWidget,
      );
    });

    testWidgets('đã đủ bốn bước từ bản cũ: một nút đưa vào duy trì', (
      tester,
    ) async {
      final intel = _twoThemes();
      final content = FakeWrContentRepository();
      intel.seedEnrollments([
        _enroll(
          'pt-voice',
          done: ['pt-voice-1', 'pt-voice-2', 'pt-voice-3', 'pt-voice-4'],
        ),
      ]);
      await openTheme(tester, intel, content: content);
      expect(intel.completeThemeCalls, isEmpty);

      await tester.tap(find.byKey(const Key('wr_practice_move_to_keep')));
      await tester.pumpAndSettle();

      expect(intel.completeThemeCalls, hasLength(1));
      final milestone = content.insertMemoryEventCalls.singleWhere(
        (e) => e.behavior == 'career_milestone',
      );
      expect(milestone.reflectionText, 'Đi hết bốn bước: Dám lên tiếng');
      expect(find.text('Một cột mốc mới'), findsOneWidget);
    });

    testWidgets('đang duy trì, đủ bốn bước: không còn gì để bấm', (
      tester,
    ) async {
      final intel = _twoThemes();
      intel.seedEnrollments([
        _enroll(
          'pt-voice',
          done: ['pt-voice-1', 'pt-voice-2', 'pt-voice-3', 'pt-voice-4'],
          completedAt: DateTime(2026, 7, 1),
        ),
      ]);
      await openTheme(tester, intel);

      expect(_stepDoneButtons, findsNothing);
      expect(find.byKey(const Key('wr_practice_move_to_keep')), findsNothing);
    });

    // Bản cũ khép chủ đề sau ba bước với tài khoản miễn phí.
    testWidgets('đã duy trì mà còn bước 4: làm nốt được, không thêm cột mốc', (
      tester,
    ) async {
      final intel = _twoThemes();
      final content = FakeWrContentRepository();
      intel.seedEnrollments([
        _enroll(
          'pt-voice',
          done: ['pt-voice-1', 'pt-voice-2', 'pt-voice-3'],
          completedAt: DateTime(2026, 7, 1),
        ),
      ]);
      await openTheme(tester, intel, content: content);

      await tester.tap(
        find.byKey(const Key('wr_practice_step_done_pt-voice-4')),
      );
      await tester.pumpAndSettle();

      expect(intel.completeThemeCalls, isEmpty);
      expect(
        content.insertMemoryEventCalls.map((e) => e.behavior),
        isNot(contains('career_milestone')),
      );
      expect(
        inStep('pt-voice-4', find.text('4. Câu hỏi cho lần sau ✓')),
        findsOneWidget,
      );
    });

    testWidgets('chưa ghi danh thì đọc được nhưng chưa bấm được', (
      tester,
    ) async {
      await openTheme(tester, _twoThemes());

      expect(
        inStep(
          'pt-voice-1',
          find.text('Quan sát một tình huống thật. Bạn để ý thấy gì?'),
        ),
        findsOneWidget,
      );
      expect(_stepDoneButtons, findsNothing);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('chủ đề không tồn tại thì báo rõ, không màn trắng', (
      tester,
    ) async {
      final intel = _twoThemes();
      await openTheme(tester, intel, themeId: 'khong-co');

      expect(find.byKey(const Key('wr_practice_theme_gone')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Màn Lựa chọn (OPT-1, OPT-2, OPT-3, D10)', () {
    testWidgets('chưa có chủ đề: trạng thái rỗng, không danh mục mẫu', (
      tester,
    ) async {
      await _pumpLarge(
        tester,
        _wrap(
          const WrStepOptionsScreen(),
          intel: FakeWrIntelligenceRepository(),
        ),
      );
      expect(find.byKey(const Key('wr_choices_empty')), findsOneWidget);
      expect(find.byKey(const Key('wr_choices_search')), findsNothing);
    });

    testWidgets(
      'chủ đề đã đủ 4 bước xuống cuối kèm nhãn; option.fit không lặp "Hợp khi"',
      (tester) async {
        final intel = FakeWrIntelligenceRepository()
          ..seedPracticeThemes([
            _theme('u-done', 'Chủ đề xong', dim: ScaDimension.s1),
            _theme('u-active', 'Chủ đề đang thử', dim: ScaDimension.c2),
            _theme('u-pillar', 'Chủ đề theo trụ', pillar: 'A'),
          ])
          ..seedEnrollments([
            _enroll(
              'u-done',
              done: ['1', '2', '3', '4'],
              startedAt: DateTime(2026, 12, 20),
            ),
            _enroll('u-active', startedAt: DateTime(2026, 12, 10)),
            _enroll('u-pillar', startedAt: DateTime(2026, 12, 5)),
          ]);

        await _pumpLarge(
          tester,
          _wrap(const WrStepOptionsScreen(), intel: intel),
        );

        expect(find.byKey(const Key('wr_choices_search')), findsNothing);
        expect(find.text('Đã đủ 4 bước'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('Chủ đề đang thử')).dy,
          lessThan(tester.getTopLeft(find.text('Chủ đề xong')).dy),
        );

        await tester.tap(find.text('Chủ đề đang thử'));
        await tester.pumpAndSettle();
        expect(find.text('Nêu một ý đã chuẩn bị'), findsOneWidget);
        expect(find.text('Bạn có quan sát và muốn góp tiếng.'), findsOneWidget);
        expect(find.textContaining('Hợp khi '), findsNothing);
        expect(find.textContaining('hợp khi hợp khi'), findsNothing);
        expect(find.text('Thử một thay đổi nhỏ nhất'), findsNothing);

        await tester.tap(find.text('Chủ đề theo trụ'));
        await tester.pumpAndSettle();
        expect(find.text('Hỏi phần việc nối vào đâu'), findsOneWidget);
      },
    );

    testWidgets('ô tìm kiếm chỉ hiện khi > 5 chủ đề', (tester) async {
      final intel5 = FakeWrIntelligenceRepository()
        ..seedPracticeThemes([
          for (var i = 1; i <= 5; i++) _theme('t-$i', 'Chủ đề $i'),
        ])
        ..seedEnrollments([for (var i = 1; i <= 5; i++) _enroll('t-$i')]);
      await _pumpLarge(
        tester,
        _wrap(const WrStepOptionsScreen(), intel: intel5),
      );
      expect(find.byKey(const Key('wr_choices_search')), findsNothing);

      final intel6 = FakeWrIntelligenceRepository()
        ..seedPracticeThemes([
          for (var i = 1; i <= 6; i++) _theme('t-$i', 'Chủ đề $i'),
        ])
        ..seedEnrollments([for (var i = 1; i <= 6; i++) _enroll('t-$i')]);
      await _pumpLarge(
        tester,
        _wrap(const WrStepOptionsScreen(), intel: intel6),
      );
      expect(find.byKey(const Key('wr_choices_search')), findsOneWidget);
    });

    testWidgets(
      'bước 3 của chủ đề cũ có bộ chung đời cũ hiện options-cell1.json',
      (tester) async {
        final intel = FakeWrIntelligenceRepository()
          ..seedPracticeThemes([
            const PracticeTheme(
              themeId: 'u-legacy',
              title: 'Chủ đề cũ',
              scaDimension: ScaDimension.c2,
              source: PracticeThemeSource.user,
              ownerId: 'u1',
              mentorOptions: [
                PracticeMentorOption(
                  id: 'small',
                  title: 'Thử một thay đổi nhỏ nhất',
                  fit: 'f',
                  tradeoff: 't',
                ),
                PracticeMentorOption(
                  id: 'observe',
                  title: 'Quan sát thêm một lần',
                  fit: 'f',
                  tradeoff: 't',
                ),
                PracticeMentorOption(
                  id: 'talk',
                  title: 'Đưa người khác vào cuộc',
                  fit: 'f',
                  tradeoff: 't',
                ),
              ],
            ),
          ])
          ..seedEnrollments([_enroll('u-legacy')]);

        await _pumpLarge(
          tester,
          _wrap(const WrStepOptionsScreen(themeId: 'u-legacy'), intel: intel),
        );

        expect(find.text('Nêu một ý đã chuẩn bị'), findsOneWidget);
        expect(find.text('Gửi ý qua kênh riêng'), findsOneWidget);
        expect(find.text('Chưa nói lần này'), findsOneWidget);
        expect(find.text('Thử một thay đổi nhỏ nhất'), findsNothing);
        expect(find.text('Quan sát thêm một lần'), findsNothing);
        expect(find.text('Đưa người khác vào cuộc'), findsNothing);
      },
    );
  });
}
