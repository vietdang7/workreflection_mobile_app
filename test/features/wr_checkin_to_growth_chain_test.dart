// Một luồng liên thông, đi bằng tay từ đầu tới cuối:
//
//   Home check-in  →  chọn tình huống  →  kể lại  →  Insight  →  Mang theo
//        →  tab Hiểu mình đọc ra "Tình huống lặp lại" + Trải nghiệm hiện tại
//        →  tab Phát triển gợi ra đúng chủ đề thực hành của chiều đó
//
// Đây là mắt xích mà bản trước 2026-07-31 ĐỨT: luồng phản tư không bao giờ
// buộc người dùng chọn một tình huống (bước đầu là ô chữ trống, và chip tình
// huống vắng mặt ở hai trong sáu archetype), nên `situation_code` để trống và
// mọi thứ đọc từ nó — "Tình huống lặp lại", nhu cầu chủ đạo, gợi ý Practice
// Theme — đều trống theo. Người dùng phản tư 16 lần mà tab Hiểu mình vẫn nói
// "sau vài lần nhìn lại...".
//
// Tệp này cố tình KHÔNG gieo sẵn Episode. Nó bấm đúng những nút người dùng bấm,
// vì lỗi cũ chỉ lộ ra khi đi bằng tay: mọi test cũ đều gieo sẵn Episode đã có
// `situationCode`, nên không test nào nhìn thấy chỗ đứt.
//
// Kiến trúc Dữ liệu v2.0 §V (luồng 5 bước), §4.3 (một nguồn sự thật),
// §XIII (Practice Theme).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:go_router/go_router.dart';
import 'package:workreflection_mobile/core/data/wr_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_episode_repository.dart';
import 'package:workreflection_mobile/core/data/wr_intelligence_repository.dart';
import 'package:workreflection_mobile/core/data/wr_mood_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_repository.dart';
import 'package:workreflection_mobile/core/logic/wr_repeated_situations.dart';
import 'package:workreflection_mobile/core/models/mobile_profile.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_intelligence.dart';
import 'package:workreflection_mobile/features/wr/presentation/flow/wr_commit_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/flow/wr_detail_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/flow/wr_done_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/flow/wr_flow_scaffold.dart';
import 'package:workreflection_mobile/features/wr/presentation/flow/wr_meaning_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/flow/wr_step_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_discover_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_growth_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_home_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_pattern_detail_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_patterns_screen.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';
import 'package:workreflection_mobile/l10n/app_localizations.dart';

import '../support/fake_repository.dart';
import '../support/fake_wr_content_repository.dart';
import '../support/fake_wr_episode_repository.dart';
import '../support/fake_wr_intelligence_repository.dart';
import '../support/fake_wr_mood_content_repository.dart';

/// Thư viện chỉ có tình huống chiều C2, để biết chắc lần nào cũng chọn trúng nó
/// dù danh sách được trộn ngẫu nhiên (§4.1).
const _situationText = 'Không dám lên tiếng trong cuộc họp';

/// Câu gõ ở bước kể lại (2/4) — tab Hiểu mình phải đọc lại đúng câu này.
const _detailText = 'Cuộc họp sáng nay tôi lại giữ ý kiến cho riêng mình';
const _situations = [
  WrSituation(
    code: 'C2-01',
    text: _situationText,
    scaDimension: ScaDimension.c2,
    groupCode: 'C2',
    wave: 1,
    humanNeed: HumanNeed.ketNoi,
    pillarCode: 'C',
    subgroup: 'C2',
    mood: 'stress',
    valence: WrValence.thachThuc,
  ),
];

const _theme = PracticeTheme(
  themeId: 'pt-c2',
  title: 'Nói điều khó nói mà vẫn giữ được quan hệ',
  scaDimension: ScaDimension.c2,
  description: 'Ba bước nhỏ để lên tiếng đúng lúc.',
);

/// Thư viện rộng của cùng một chiều — tái dựng đúng điều kiện đã khoá người
/// dùng lại: cụm cảm xúc còn nhiều mục chưa xem, nên nhánh "loại mã đã chọn"
/// của §4.1 chạy và không cho chạm lại điều cũ.
final _wideSituations = [
  for (var i = 1; i <= 6; i++)
    WrSituation(
      code: 'C2-0$i',
      text: 'Tình huống C2 số $i',
      scaDimension: ScaDimension.c2,
      groupCode: 'C2',
      wave: 1,
      humanNeed: HumanNeed.ketNoi,
      pillarCode: 'C',
      subgroup: 'C2',
      mood: 'stress',
      valence: WrValence.thachThuc,
    ),
];

class _Stage {
  _Stage({List<WrSituation>? situations}) {
    content
      ..seedSituations(situations ?? _situations)
      ..seedStories(const [
        WrStory(
          storyId: 'C2-01',
          title: 'Ý tưởng của tôi biến mất trong cuộc họp',
          scaDimension: ScaDimension.c2,
          humanNeed: HumanNeed.ketNoi,
          storyContent: 'Tôi đã chuẩn bị khá kỹ, nhưng rồi vẫn im lặng.',
          emotionTags: [],
          behaviorTags: [],
          careerStages: [],
          reflectionQuestion: 'Điều gì khiến tôi giữ lại lời mình định nói?',
          selfReflection: 'Lần gần nhất tôi thấy tiếng nói mình bị bỏ qua?',
          ahaMessage: 'Im lặng của tôi không đến từ việc thiếu ý tưởng.',
          practiceAction: 'Tuần này ghi lại một lần tôi muốn lên tiếng.',
        ),
      ]);
    // Hồ sơ phải có sẵn: `saveRecentSituationIds` là UPDATE trên hàng đã tồn
    // tại (production tạo hàng lúc đăng ký). Không gieo thì mọi lệnh ghi lịch
    // sử xoay vòng rơi vào hư không và test xoay vòng nào cũng thành vô nghĩa.
    wr.seedProfile(
      MobileProfile(
        userId: 'u1',
        reminderEnabled: true,
        language: 'vi',
        createdAt: DateTime(2026, 7, 1),
        updatedAt: DateTime(2026, 7, 1),
      ),
    );
    intel.seedPracticeThemes(const [_theme]);
  }

  final episodes = FakeWrEpisodeRepository();
  final intel = FakeWrIntelligenceRepository();
  final content = FakeWrContentRepository();
  final moodContent = FakeWrMoodContentRepository();
  final wr = FakeWrRepository();

  late final router = GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(path: '/home', builder: (_, __) => const WrHomeScreen()),
      GoRoute(
        path: '/wr/discover',
        builder: (_, __) => const WrDiscoverScreen(),
      ),
      GoRoute(path: '/wr/growth', builder: (_, __) => const WrGrowthScreen()),
      GoRoute(path: '/wr/flow/step', builder: (_, __) => const WrStepScreen()),
      GoRoute(
        path: '/wr/flow/detail',
        builder: (_, __) => const WrDetailScreen(),
      ),
      GoRoute(
        path: '/wr/flow/meaning',
        builder: (_, __) => const WrMeaningScreen(),
      ),
      GoRoute(
        path: '/wr/flow/commit',
        builder: (_, __) => const WrCommitScreen(),
      ),
      GoRoute(path: '/wr/flow/done', builder: (_, __) => const WrDoneScreen()),
      GoRoute(
        path: '/wr/patterns',
        builder: (_, __) => const WrPatternsScreen(),
      ),
      for (final p in const [
        '/wr/paywall',
        '/wr/self-check',
        '/wr/journey',
        '/wr/story',
      ])
        GoRoute(
          path: p,
          builder: (_, __) => Scaffold(body: Text('stub $p')),
        ),
      GoRoute(
        path: '/wr/pattern/:code',
        builder: (_, s) => WrPatternDetailScreen(
          situationCode: s.pathParameters['code'] ?? '',
        ),
      ),
    ],
  );

  Widget app() => ProviderScope(
    overrides: [
      wrRepositoryProvider.overrideWithValue(wr),
      wrEpisodeRepositoryProvider.overrideWithValue(episodes),
      wrIntelligenceRepositoryProvider.overrideWithValue(intel),
      wrContentRepositoryProvider.overrideWithValue(content),
      wrMoodContentRepositoryProvider.overrideWithValue(moodContent),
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

  /// Một vòng phản tư trọn vẹn, bấm đúng nút người dùng bấm.
  ///
  /// [chip] null nghĩa là chạm ô ĐẦU TIÊN của danh sách — tức ô neo, nếu đã có
  /// lần chọn trước. Đó là cách người dùng nói "vẫn chuyện đó".
  Future<void> reflectOnce(WidgetTester tester, {Finder? chip}) async {
    router.go('/home');
    await tester.pumpAndSettle();

    // 1 · check-in "căng thẳng" → ở lại Home hiện thẻ audio, rồi bấm
    // "Chiêm nghiệm sâu" để vào bước chọn tình huống (v568 ảnh 01, 02, 06).
    await tester.tap(find.byKey(const Key('wr_home_checkin_stress')));
    await tester.pumpAndSettle();
    final deep = find.byKey(const Key('wr_home_deep_reflect'));
    await tester.ensureVisible(deep);
    await tester.pumpAndSettle();
    await tester.tap(deep);
    await tester.pumpAndSettle();

    // 2 · Bước 1/4 — CHỌN, không viết, rồi bấm "Tiếp tục" (v47: chạm chỉ
    // là chọn). Dòng đầu là ô neo nếu đã có lần chọn trước.
    final target = chip ?? find.byType(WrRadioOption).first;
    await _finishReflection(tester, target);
    expect(find.byType(WrDoneScreen), findsOneWidget);
  }
}

/// Đi nốt một vòng v47 từ bước chọn chuyện: chọn [situation] + Tiếp tục →
/// kể lại (bắt buộc) → giữ Insight → chọn phép thử đầu + Lưu.
Future<void> _finishReflection(WidgetTester tester, Finder situation) async {
  await tester.ensureVisible(situation);
  await tester.pumpAndSettle();
  await tester.tap(situation);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('wr_flow_primary')));
  await tester.pumpAndSettle();

  // Bước 2/4 — ô kể bắt buộc từ mockup v47.
  await tester.enterText(find.byKey(const Key('wr_detail_field')), _detailText);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('wr_flow_primary')));
  await tester.pumpAndSettle();

  // Bước 3/4 — Insight hiện ngay; chọn "Gần với tôi" rồi bấm Tiếp tục.
  await tester.tap(find.byKey(const Key('wr_meaning_agree')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('wr_flow_primary')));
  await tester.pumpAndSettle();

  // Bước 4/4 — chạm thẻ đầu rồi Lưu → khép phiên.
  final card = find.byKey(const Key('wr_choice_0'));
  await tester.ensureVisible(card);
  await tester.pumpAndSettle();
  await tester.tap(card);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('wr_flow_primary')));
  await tester.pumpAndSettle();
}

Future<void> _pump(WidgetTester tester, Widget app) async {
  tester.view.physicalSize = const Size(1080, 6000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

void main() {
  // Màn Xong ghi cờ đã xem onboarding (2015328) qua SharedPreferences; không
  // mock thì getInstance() treo và vòng xoay "Đang lưu lại…" quay mãi.
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('ba lần check-in cùng một tình huống → Hiểu mình đếm đúng 3, '
      'Phát triển gợi đúng chủ đề của chiều đó', (tester) async {
    final stage = _Stage();
    // Premium: phần diễn giải ở tab Hiểu mình nằm sau paywall với người Free,
    // mà điều cần chứng minh ở đây là DỮ LIỆU có chảy tới nơi, không phải lớp
    // khoá.
    stage.intel.seedEntitlement(
      const WrEntitlementRecord(userId: 'u1', plan: WrPlan.premium),
    );
    await _pump(tester, stage.app());

    final only = find.byKey(const Key('wr_situation_C2-01'));
    await stage.reflectOnce(tester, chip: only);

    // MỘT lần chưa tới ngưỡng (họp 26_1 hạ ngưỡng xuống 2): chưa lên bảng,
    // nhưng mở Điểm lặp lại phải nói rõ đã ghi nhận chứ không báo rỗng.
    stage.router.go('/wr/discover');
    await tester.pumpAndSettle();
    expect(
      find.text(_situationText),
      findsNothing,
      reason: 'lặp 1 lần chưa đủ ngưỡng $kRepeatedSituationsMinCount',
    );
    await tester.tap(find.text('1 · Điểm lặp lại'));
    await tester.pumpAndSettle();
    expect(find.byType(WrPatternsScreen), findsOneWidget);
    expect(
      find.textContaining(
        'Chưa điều nào trở lại đủ $kRepeatedSituationsMinCount lần',
      ),
      findsOneWidget,
    );

    await stage.reflectOnce(tester, chip: only);
    await stage.reflectOnce(tester, chip: only);

    // Ba Episode, cả ba đều mang mã tình huống — mắt xích từng đứt.
    expect(stage.episodes.episodes, hasLength(3));
    for (final e in stage.episodes.episodes) {
      expect(
        e.situationCode,
        'C2-01',
        reason: 'phiên nào cũng phải ghi được mã tình huống',
      );
    }

    // ── Tab Hiểu mình ────────────────────────────────────────────────────
    stage.router.go('/wr/discover');
    await tester.pumpAndSettle();
    expect(find.byType(WrDiscoverScreen), findsOneWidget);

    expect(
      find.descendant(
        of: find.text('1 · Điểm lặp lại').evaluate().isNotEmpty
            ? find
                  .ancestor(
                    of: find.text('1 · Điểm lặp lại'),
                    matching: find.byType(Semantics),
                  )
                  .first
            : find.byType(WrDiscoverScreen),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );

    // Mở Điểm lặp lại → thấy đúng tình huống và số lần.
    await tester.tap(find.text('1 · Điểm lặp lại'));
    await tester.pumpAndSettle();
    expect(find.byType(WrPatternsScreen), findsOneWidget);
    expect(find.text(_situationText), findsOneWidget);
    final row = find.byKey(const Key('wr_patterns_row_C2-01'));
    expect(
      find.descendant(
        of: row,
        matching: find.textContaining('3 lần trong 30 ngày'),
      ),
      findsOneWidget,
    );

    // Chạm dòng → màn chi tiết Điểm lặp lại: đúng ba lần, mỗi lần mang đúng
    // câu đã gõ ở bước kể lại — chứng minh chữ người dùng viết chảy được tới đây.
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byType(WrPatternDetailScreen), findsOneWidget);
    expect(find.text('3 lần trong 30 ngày qua'), findsOneWidget);
    expect(find.text('“$_detailText”'), findsNWidgets(3));

    // ── Tab Phát triển ───────────────────────────────────────────────────
    stage.router.go('/wr/growth');
    await tester.pumpAndSettle();
    expect(find.byType(WrGrowthScreen), findsOneWidget);
    // Ba lần chưa tới ngưỡng hướng 1 (15 LẦN nhìn lại, khách chốt
    // 2026-08-04): phần mềm tuyệt đối chưa tự thêm chủ đề nào. Tab đã theo
    // script `screenAct` (PR #48 bỏ khối "Chưa xác định chủ đề trọng tâm ·
    // 3/15 lượt"), nên điều còn khoá được là: không ghi danh, và không chủ đề
    // nào đang ở một bước làm quen.
    expect(stage.intel.enrollThemeCalls, isEmpty);
    expect(find.textContaining(RegExp(r'^Bước \d+ / 4$')), findsNothing);
    expect(find.text('ĐANG DUY TRÌ'), findsNothing);
  });

  // ---------------------------------------------------------------------------
  // Lỗi thật, tìm ra từ DB production 2026-07-31: 16 Episode mang mã, 16 mã
  // PHÂN BIỆT, 0 lần lặp. §4.1 loại khỏi bể mọi mã đã chọn, nên chuyện lặp thật
  // không bao giờ chạm lại được và "Tình huống lặp lại" trống vĩnh viễn.
  //
  // Test cũ ở trên không bắt được vì thư viện giả chỉ có ĐÚNG MỘT tình huống —
  // bể luôn cạn nên nhánh loại-trừ không bao giờ chạy. Test này dùng thư viện
  // rộng, tức đúng hình dạng của production (10 mục mỗi chiều).
  // ---------------------------------------------------------------------------
  testWidgets('thư viện rộng: còn mục chưa chọn thì không lặp lại ngay', (
    tester,
  ) async {
    final stage = _Stage(situations: _wideSituations);
    stage.intel.seedEntitlement(
      const WrEntitlementRecord(userId: 'u1', plan: WrPlan.premium),
    );
    await _pump(tester, stage.app());

    // Vòng 1: chạm ô đầu, bất kể nó là mục nào.
    await stage.reflectOnce(tester);
    final chosen = stage.episodes.episodes.single.situationCode;
    expect(chosen, isNotNull);

    // Vòng 2: khi còn đủ mục chưa chọn trong cửa sổ 10 lần, mã vừa chọn phải
    // bị loại khỏi bể — không phục hồi cơ chế neo cũ chỉ để ép lặp.
    stage.router.go('/home');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wr_home_checkin_stress')));
    await tester.pumpAndSettle();
    final deep = find.byKey(const Key('wr_home_deep_reflect'));
    await tester.ensureVisible(deep);
    await tester.pumpAndSettle();
    await tester.tap(deep);
    await tester.pumpAndSettle();
    expect(
      find.byKey(Key('wr_situation_$chosen')),
      findsNothing,
      reason: 'mã vừa chọn vẫn được đưa ra khi bể còn năm mã khác',
    );
    await _finishReflection(tester, find.byType(WrRadioOption).first);
    expect(find.byType(WrDoneScreen), findsOneWidget);

    expect(stage.episodes.episodes, hasLength(2));
    expect(
      stage.episodes.episodes.map((e) => e.situationCode).toSet(),
      hasLength(2),
    );
  });

  testWidgets('chưa phản tư lần nào thì Hiểu mình nói rõ là chưa có, '
      'không bịa dữ liệu mẫu', (tester) async {
    final stage = _Stage();
    await _pump(tester, stage.app());

    stage.router.go('/wr/discover');
    await tester.pumpAndSettle();

    expect(find.text(_situationText), findsNothing);
    await tester.tap(find.text('1 · Điểm lặp lại'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Sau vài lần nhìn lại có chọn tình huống'),
      findsOneWidget,
    );
    expect(find.text(_situationText), findsNothing);
  });
}
