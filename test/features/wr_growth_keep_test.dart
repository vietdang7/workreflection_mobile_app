// Script Sprint 2 — "Đang duy trì" ở tab Phát triển và màn Tâm thế & duy trì,
// thẻ Mở rộng (YouTube, Trà Chiều) lấy dữ liệu thật.
//
// Run: flutter test test/features/wr_growth_keep_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_skill_moment.dart'
    show resetMaintainGuardsForTest;
import 'package:go_router/go_router.dart';
import 'package:workreflection_mobile/core/data/workshop_repository.dart';
import 'package:workreflection_mobile/core/data/wr_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_episode_repository.dart';
import 'package:workreflection_mobile/core/data/wr_intelligence_repository.dart';
import 'package:workreflection_mobile/core/data/wr_learning_repository.dart';
import 'package:workreflection_mobile/core/logic/wr_career_memory_rules.dart';
import 'package:workreflection_mobile/core/logic/wr_skill_formation.dart';
import 'package:workreflection_mobile/core/models/workshop_models.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';
import 'package:workreflection_mobile/core/models/wr_intelligence.dart';
import 'package:workreflection_mobile/core/models/wr_learning_resource.dart';
import 'package:workreflection_mobile/core/models/wr_mood_content.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_growth_journey_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_growth_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_learning_library_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_practice_theme_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_stance_card.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_tra_chieu_screen.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';
import 'package:workreflection_mobile/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_workshop_repository.dart';
import '../support/fake_wr_content_repository.dart';
import '../support/fake_wr_episode_repository.dart';
import '../support/fake_wr_intelligence_repository.dart';
import '../support/practice_try.dart';

class _FakeLearning implements WrLearningRepository {
  _FakeLearning(this.items);

  final List<LearningResource> items;

  @override
  Future<List<LearningResource>> fetchActive() async => items;
}

Widget _wrap(
  Widget home, {
  required FakeWrIntelligenceRepository intel,
  FakeWrContentRepository? content,
  FakeWorkshopRepository? workshops,
  FakeWrEpisodeRepository? episodes,
  List<LearningResource> videos = const [],
}) {
  final router = GoRouter(
    initialLocation: '/test',
    routes: [
      GoRoute(path: '/test', builder: (_, __) => home),
      for (final p in [
        '/wr/growth/journey',
        '/wr/growth/expand',
        '/wr/tra-chieu',
        '/wr/learning-library',
        '/wr/learning-library/:id',
        '/wr/growth/theme/:id',
        '/wr/paywall',
        '/profile',
      ])
        GoRoute(
          path: p,
          builder: (_, s) => Scaffold(body: Text('ROUTE ${s.uri.path}')),
        ),
    ],
  );
  return ProviderScope(
    overrides: [
      wrIntelligenceRepositoryProvider.overrideWithValue(intel),
      wrContentRepositoryProvider.overrideWithValue(
        content ?? FakeWrContentRepository(),
      ),
      wrEpisodeRepositoryProvider.overrideWithValue(
        episodes ?? FakeWrEpisodeRepository(),
      ),
      workshopRepositoryProvider.overrideWithValue(
        workshops ?? FakeWorkshopRepository(),
      ),
      wrLearningRepositoryProvider.overrideWithValue(_FakeLearning(videos)),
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

Future<void> _pump(WidgetTester tester, Widget w) async {
  tester.view.physicalSize = const Size(1080, 6000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(w);
  await tester.pumpAndSettle();
}

FakeWrIntelligenceRepository _kept({
  List<String> themeIds = const ['pt-c2'],
  bool keptAll = true,
}) {
  final intel = FakeWrIntelligenceRepository()
    ..seedPracticeThemes(const [
      PracticeTheme(themeId: 'pt-c2', title: 'Dám lên tiếng'),
      PracticeTheme(themeId: 'pt-c1', title: 'Tin và được tin'),
      PracticeTheme(themeId: 'pt-s1', title: 'Rõ ràng về điều được kỳ vọng'),
      PracticeTheme(themeId: 'pt-s2', title: 'Ưu tiên đúng việc của mình'),
    ]);
  intel.seedEnrollments([
    for (var i = 0; i < themeIds.length; i++)
      PracticeEnrollment(
        userId: 'u1',
        themeId: themeIds[i],
        completedSteps: const [],
        completedAt: keptAll
            ? DateTime.now().subtract(Duration(days: 3 + i))
            : null,
      ),
  ]);
  return intel;
}

void main() {
  // Luật một ngày một lần có trí nhớ theo phiên; mỗi test là một phiên mới.
  setUp(resetMaintainGuardsForTest);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Tab Phát triển — Đang duy trì', () {
    // Máy thật 13/10: chủ đề xong đủ bốn bước nhưng chưa bấm "Đưa vào phần
    // duy trì" vẫn ghi "Bước 4 / 4", người dùng tưởng app không chuyển.
    testWidgets('xong đủ bước, chưa đưa vào duy trì: dòng mời "Hết một vòng"', (
      tester,
    ) async {
      PracticeStep step(int n) => PracticeStep(
        stepId: 'pt-s3-$n',
        themeId: 'pt-s3',
        stepOrder: n,
        title: 'Bước $n',
        isPremium: false,
      );
      final intel = FakeWrIntelligenceRepository()
        ..seedPracticeThemes(const [
          PracticeTheme(
            themeId: 'pt-s3',
            title: 'Vững vàng khi mọi thứ thay đổi',
          ),
          PracticeTheme(themeId: 'pt-s2', title: 'Ưu tiên đúng việc của mình'),
        ])
        ..seedPracticeSteps('pt-s3', [for (var n = 1; n <= 4; n++) step(n)])
        ..seedPracticeSteps('pt-s2', [
          for (var n = 1; n <= 4; n++)
            PracticeStep(
              stepId: 'pt-s2-$n',
              themeId: 'pt-s2',
              stepOrder: n,
              title: 'Bước $n',
              isPremium: false,
            ),
        ])
        ..seedEnrollments(const [
          PracticeEnrollment(
            userId: 'u1',
            themeId: 'pt-s3',
            completedSteps: ['pt-s3-1', 'pt-s3-2', 'pt-s3-3', 'pt-s3-4'],
          ),
          PracticeEnrollment(
            userId: 'u1',
            themeId: 'pt-s2',
            completedSteps: ['pt-s2-1'],
          ),
        ]);

      await _pump(tester, _wrap(const WrGrowthScreen(), intel: intel));

      expect(find.byKey(const Key('wr_growth_active_pt-s3')), findsOneWidget);
      expect(find.text('ĐANG THỰC HÀNH · BƯỚC 4 TRÊN 4'), findsOneWidget);
      // Chưa bấm thì chưa nằm ở "Đang duy trì".
      expect(find.byKey(const Key('wr_keep_row_pt-s3')), findsNothing);

      await tester.tap(find.byKey(const Key('wr_growth_continue_step')));
      await tester.pumpAndSettle();
      expect(find.text('ROUTE /wr/growth/theme/pt-s3'), findsOneWidget);

      await _pump(
        tester,
        _wrap(const WrPracticeThemeScreen(themeId: 'pt-s3'), intel: intel),
      );
      expect(find.byKey(const Key('wr_practice_round_done')), findsOneWidget);
      expect(find.text('HẾT MỘT VÒNG'), findsOneWidget);
      expect(find.text('Đưa vào phần duy trì'), findsOneWidget);
    });

    testWidgets('chưa có chủ đề nào được đưa vào duy trì thì ẩn cả khối', (
      tester,
    ) async {
      await _pump(
        tester,
        _wrap(const WrGrowthJourneyScreen(), intel: _kept(keptAll: false)),
      );

      expect(find.byKey(const Key('wr_stance_keep_list')), findsNothing);
      // Không còn dữ liệu mẫu của script.
      expect(find.text('Thoát khỏi vòng lặp phản ứng'), findsNothing);
      expect(find.text('Giữ năng lượng đường dài'), findsNothing);
      expect(find.textContaining('12 lần'), findsNothing);
    });

    testWidgets('chỉ chủ đề thật đã đưa vào duy trì, số lần và ngày thật', (
      tester,
    ) async {
      await _pump(tester, _wrap(const WrGrowthJourneyScreen(), intel: _kept()));

      final row = find.byKey(const Key('wr_keep_row_pt-c2'));
      expect(row, findsOneWidget);
      expect(
        find.descendant(
          of: row,
          matching: find.text('1 lần · gần nhất 3 ngày trước'),
        ),
        findsOneWidget,
      );
      expect(find.text('Rõ ràng về điều được kỳ vọng'), findsNothing);
    });

    testWidgets('Ghi nhận: một lần một ngày, không huỷ, ghi Career Memory', (
      tester,
    ) async {
      final content = FakeWrContentRepository();
      await _pump(
        tester,
        _wrap(const WrGrowthJourneyScreen(), intel: _kept(), content: content),
      );

      final mark = find.byKey(const Key('wr_keep_mark_pt-c2'));
      expect(
        find.descendant(of: mark, matching: find.text('Ghi nhận')),
        findsOneWidget,
      );
      await tester.tap(mark);
      await tester.pumpAndSettle();
      await fillPracticeTry(tester);
      await tester.pumpAndSettle();

      final logged = content.insertMemoryEventCalls
          .where((e) => e.behavior == kPracticeMaintainedBehavior)
          .toList();
      expect(logged, hasLength(1));
      expect(logged.single.themeId, 'pt-c2');
      expect(
        logged.single.reflectionText,
        'Duy trì: Dám lên tiếng · Có ích: Mình hỏi lại phạm vi',
      );
      expect(
        find.descendant(of: mark, matching: find.text('✓ Đã ghi hôm nay')),
        findsOneWidget,
      );
      expect(find.text('2 lần · gần nhất hôm nay'), findsOneWidget);

      // Bấm lại trong ngày: không huỷ, không cộng thêm.
      await tester.tap(mark);
      await tester.pumpAndSettle();
      expect(
        content.insertMemoryEventCalls.where(
          (e) => e.behavior == kPracticeMaintainedBehavior,
        ),
        hasLength(1),
      );
      expect(
        find.descendant(of: mark, matching: find.text('✓ Đã ghi hôm nay')),
        findsOneWidget,
      );
    });

    testWidgets('chưa viết gì thì nhắc, đóng tấm thì không ghi', (
      tester,
    ) async {
      final content = FakeWrContentRepository();
      await _pump(
        tester,
        _wrap(const WrGrowthJourneyScreen(), intel: _kept(), content: content),
      );
      final mark = find.byKey(const Key('wr_keep_mark_pt-c2'));
      await tester.tap(mark);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('wr_practice_try_1')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('wr_practice_try_need_note')),
        findsOneWidget,
      );
      await tester.tap(find.text('Đóng'));
      await tester.pumpAndSettle();
      expect(content.insertMemoryEventCalls, isEmpty);
      expect(
        find.descendant(of: mark, matching: find.text('Ghi nhận')),
        findsOneWidget,
      );
    });

    // Máy thật 16/10: bấm lần đầu không thấy gì (mạng chậm), bấm thêm vài lần
    // thì ghi nhiều dòng duy trì cùng lúc.
    testWidgets('mạng chậm: bấm liên tiếp chỉ ghi một lần, có vòng xoay ngay', (
      tester,
    ) async {
      final content = FakeWrContentRepository()
        ..insertDelay = const Duration(seconds: 2);
      await _pump(
        tester,
        _wrap(const WrGrowthJourneyScreen(), intel: _kept(), content: content),
      );

      final mark = find.byKey(const Key('wr_keep_mark_pt-c2'));
      await tester.tap(mark);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await fillPracticeTry(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      // Đang gửi: có phản hồi ngay.
      expect(find.byKey(const Key('wr_keep_mark_busy_pt-c2')), findsOneWidget);

      await tester.tap(mark, warnIfMissed: false);
      await tester.tap(mark, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle(const Duration(seconds: 3));

      expect(
        content.insertMemoryEventCalls.where(
          (e) => e.behavior == kPracticeMaintainedBehavior,
        ),
        hasLength(1),
      );
      expect(
        find.descendant(of: mark, matching: find.text('✓ Đã ghi hôm nay')),
        findsOneWidget,
      );
    });

    testWidgets('quá 5 chủ đề thì nút Xem thêm mở rộng danh sách', (
      tester,
    ) async {
      final intel = FakeWrIntelligenceRepository()
        ..seedPracticeThemes([
          for (var i = 1; i <= 6; i++)
            PracticeTheme(themeId: 'pt-k$i', title: 'Chủ đề duy trì $i'),
        ])
        ..seedEnrollments([
          for (var i = 1; i <= 6; i++)
            PracticeEnrollment(
              userId: 'u1',
              themeId: 'pt-k$i',
              completedSteps: const [],
              completedAt: DateTime.now().subtract(Duration(days: i)),
            ),
        ]);

      await _pump(tester, _wrap(const WrGrowthJourneyScreen(), intel: intel));

      expect(find.text('Xem thêm 1 chủ đề nữa'), findsOneWidget);
      await tester.tap(find.text('Xem thêm 1 chủ đề nữa'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wr_keep_row_pt-k6')), findsOneWidget);
    });
  });

  group('Tab Phát triển — Mở rộng', () {
    // v568: hai thẻ Mở rộng nằm ở WrExpandScreen (/wr/growth/expand), mở từ ô
    // "Mở rộng" trên tab Phát triển.
    testWidgets('hai thẻ cố định, hiện cả khi chưa có dữ liệu', (tester) async {
      await _pump(tester, _wrap(const WrExpandScreen(), intel: _kept()));

      final series = find.byKey(const Key('wr_expand_course_card'));
      final tea = find.byKey(const Key('wr_expand_workshop_card'));
      expect(series, findsOneWidget);
      expect(tea, findsOneWidget);
      for (final t in ['Khoá học', 'Đi làm, mình có lựa chọn']) {
        expect(
          find.descendant(of: series, matching: find.text(t)),
          findsWidgets,
          reason: t,
        );
      }
      for (final t in ['Workshop', 'Trà chiều nghề nghiệp']) {
        expect(
          find.descendant(of: tea, matching: find.text(t)),
          findsWidgets,
          reason: t,
        );
      }
      expect(find.textContaining('Tập 7'), findsNothing);
    });

    testWidgets('chạm thẻ Series mở Thư viện học tập', (tester) async {
      await _pump(tester, _wrap(const WrExpandScreen(), intel: _kept()));

      final series = find.byKey(const Key('wr_expand_course_card'));
      await tester.tap(series);
      await tester.pumpAndSettle();
      expect(find.text('ROUTE /wr/learning-library'), findsOneWidget);
    });
  });

  group('Nhật ký thực hành: tâm thế và duy trì', () {
    testWidgets('còn ít dữ liệu thì không có câu mẫu, nói rõ là còn trống', (
      tester,
    ) async {
      await _pump(tester, _wrap(const WrGrowthJourneyScreen(), intel: _kept()));

      expect(find.byKey(const Key('wr_stance_low_data')), findsOneWidget);
      expect(find.textContaining('chuyện chờ'), findsNothing);
      expect(find.byKey(const Key('wr_stance_agree')), findsNothing);
    });

    FakeWrContentRepository enoughData() =>
        FakeWrContentRepository()..seedMemoryEvents([
          for (final (i, id) in const ['pt-c2', 'pt-c2', 'pt-c1'].indexed)
            CareerMemoryEvent(
              id: 'e$i',
              userId: 'u1',
              behavior: kPracticeStepBehavior,
              themeId: id,
              createdAt: DateTime(2026, 10, 1 + i),
            ),
        ]);

    FakeWrIntelligenceRepository withNotes() {
      final intel = _kept();
      intel.upsertPracticeStepNote(
        PracticeStepNote(
          userId: 'u1',
          stepId: 'pt-c2-1',
          note: 'Mình gần như không nói gì.',
          createdAt: DateTime(2026, 10, 1),
        ),
      );
      intel.upsertPracticeStepNote(
        PracticeStepNote(
          userId: 'u1',
          stepId: 'pt-c1-1',
          note: 'Hôm nay mình hỏi lại một câu.',
          createdAt: DateTime(2026, 10, 3),
        ),
      );
      return intel;
    }

    // CT-2 (18/12/2026): khối này sinh bằng luật và mẫu câu, giữ ở bản miễn phí.
    testWidgets('bản miễn phí đọc được câu tâm thế, không có thẻ khoá', (
      tester,
    ) async {
      await _pump(
        tester,
        _wrap(
          const WrGrowthJourneyScreen(),
          intel: withNotes(),
          content: enoughData(),
        ),
      );
      expect(find.byKey(const Key('wr_stance_observation')), findsOneWidget);
      expect(find.byKey(const Key('wr_stance_agree')), findsOneWidget);
      expect(find.text('Mở khoá'), findsNothing);
    });

    testWidgets('Đúng với mình ghi một Cột mốc vào Career Memory', (
      tester,
    ) async {
      final content = enoughData();
      await _pump(
        tester,
        _wrap(
          const WrGrowthJourneyScreen(),
          intel: withNotes(),
          content: content,
        ),
      );

      expect(find.byKey(const Key('wr_stance_observation')), findsOneWidget);
      expect(
        find.textContaining('“Hôm nay mình hỏi lại một câu”'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('wr_stance_agree')));
      await tester.pumpAndSettle();

      final milestone = content.insertMemoryEventCalls.single;
      expect(milestone.behavior, kMilestoneBehavior);
      expect(
        milestone.reflectionText,
        'Bạn xác nhận một tâm thế đang hình thành',
      );
      expect(
        find.text('Đã ghi nhận. Những lần thử tới sẽ được đọc tiếp từ đây.'),
        findsOneWidget,
      );
    });

    testWidgets('Chưa đúng lắm: giữ bản đọc, đủ 3 lần nhìn lại thì hỏi lại', (
      tester,
    ) async {
      ReflectionEpisode ep(int i) => ReflectionEpisode(
        id: 'ep$i',
        userId: 'u1',
        humanMoment: HumanMoment.arrival,
        openedAt: DateTime(2026, 10, i),
        situationCode: 'a1-01',
      );
      final content = enoughData();
      await _pump(
        tester,
        _wrap(
          const WrGrowthJourneyScreen(),
          intel: withNotes(),
          content: content,
          episodes: FakeWrEpisodeRepository()..seed([ep(1)]),
        ),
      );
      await tester.tap(find.byKey(const Key('wr_stance_not_quite')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wr_stance_no')), findsOneWidget);
      expect(find.byKey(const Key('wr_stance_text')), findsOneWidget);
      expect(find.byKey(const Key('wr_stance_agree')), findsNothing);
      expect(content.insertMemoryEventCalls, isEmpty);

      Future<void> reopen(int episodes) async {
        await tester.pumpWidget(const SizedBox());
        await _pump(
          tester,
          _wrap(
            const WrGrowthJourneyScreen(),
            intel: withNotes(),
            content: enoughData(),
            episodes: FakeWrEpisodeRepository()
              ..seed([for (var i = 1; i <= episodes; i++) ep(i)]),
          ),
        );
      }

      await reopen(3);
      expect(find.byKey(const Key('wr_stance_no')), findsOneWidget);
      await reopen(4);
      expect(find.byKey(const Key('wr_stance_no')), findsNothing);
      expect(find.byKey(const Key('wr_stance_agree')), findsOneWidget);
    });

    testWidgets('tự gọi tên: Ghi lại ghi Cột mốc; Chưa gọi tên được thì dừng', (
      tester,
    ) async {
      final content = FakeWrContentRepository();
      await _pump(
        tester,
        _wrap(const WrGrowthJourneyScreen(), intel: _kept(), content: content),
      );

      // Đóng ô viết mà không ghi: không để lại gì.
      await tester.tap(find.byKey(const Key('wr_stance_name_now')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('wr_stance_own_skip')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wr_stance_low_data')), findsOneWidget);
      expect(content.insertMemoryEventCalls, isEmpty);

      await tester.tap(find.byKey(const Key('wr_stance_name_now')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('wr_stance_own_field')),
        'Mình bớt ngại khi chưa biết hết.',
      );
      await tester.tap(find.byKey(const Key('wr_stance_own_save')));
      await tester.pumpAndSettle();

      final milestone = content.insertMemoryEventCalls.single;
      expect(milestone.behavior, kMilestoneBehavior);
      expect(
        milestone.reflectionText,
        'Bạn tự gọi tên điều đang hình thành: “Mình bớt ngại khi chưa biết hết.”',
      );
      expect(find.byKey(const Key('wr_stance_own')), findsOneWidget);
    });

    testWidgets('danh sách duy trì: Xem thêm mỗi lần năm chủ đề', (
      tester,
    ) async {
      await _pump(
        tester,
        _wrap(
          const WrGrowthJourneyScreen(),
          intel: _kept(themeIds: const ['pt-c2', 'pt-c1']),
        ),
      );

      expect(find.byKey(const Key('wr_keep_row_pt-c2')), findsOneWidget);
      expect(find.byKey(const Key('wr_keep_row_pt-c1')), findsOneWidget);
      expect(find.textContaining('Xem thêm'), findsNothing);
      expect(find.text('Ghi nhận'), findsNWidgets(2));
    });

    testWidgets('onFixRequested được gọi khi bấm Chưa đúng lắm', (
      tester,
    ) async {
      var fixed = false;
      final intel = withNotes();
      final content = enoughData();
      await _pump(
        tester,
        _wrap(
          Scaffold(
            body: WrStanceCard(onFixRequested: () => fixed = true),
          ),
          intel: intel,
          content: content,
        ),
      );

      await tester.tap(find.byKey(const Key('wr_stance_not_quite')));
      await tester.pumpAndSettle();
      expect(fixed, isTrue);
    });
  });

  group('Màn Trà Chiều — chữ theo script', () {
    WorkshopDetail session() {
      final d = DateTime.now().add(const Duration(days: 4));
      return WorkshopDetail(
        id: 'tc1',
        title: 'Bận cả tuần',
        category: 'Trà chiều nghề nghiệp',
        date: d,
        price: 199000,
        currency: 'VND',
        currentParticipants: 0,
        status: 'published',
        isActive: true,
      );
    }

    testWidgets('buổi sắp tới, nghi thức, địa điểm chưa có', (tester) async {
      await _pump(
        tester,
        _wrap(
          const WrTraChieuScreen(),
          intel: _kept(),
          workshops: FakeWorkshopRepository()..seedWorkshops([session()]),
        ),
      );

      expect(find.byKey(const Key('wr_tra_chieu_session_tc1')), findsOneWidget);
      await tester.tap(find.byKey(const Key('wr_tra_chieu_session_tc1')));
      await tester.pumpAndSettle();
      expect(find.text('“Bận cả tuần”'), findsWidgets);
      expect(find.text('Nghi thức trà chiều'), findsOneWidget);
      expect(
        find.text('Gồm trà và bánh · TP.HCM, địa điểm sẽ thông báo sau'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('wr_tra_chieu_zalo_button')), findsOneWidget);
    });
  });
}
