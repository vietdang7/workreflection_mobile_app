// Thẻ nhắc điền hồ sơ trên màn Hôm nay + trạng thái rỗng của "Insight gần nhất"
// — mockup Sprint 2 bản (4), `showProfileNudge`.
//
// Điều đáng canh nhất là NGƯỠNG: thẻ này không được hỏi người mới. Ba điều kiện
// của mockup phải cùng đúng thì mới hiện, và mỗi điều kiện có một test riêng —
// một điều kiện hỏng mà hai điều kiện kia che đi thì không ai thấy.
//
// Run: flutter test test/features/wr_home_profile_nudge_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workreflection_mobile/core/data/wr_intelligence_repository.dart';
import 'package:workreflection_mobile/core/data/wr_mood_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_repository.dart';
import 'package:workreflection_mobile/core/models/insight.dart';
import 'package:workreflection_mobile/core/models/wr_intelligence.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/core/theme/wr_tokens.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_home_screen.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';
import 'package:workreflection_mobile/l10n/app_localizations.dart';

import '../support/fake_repository.dart';
import '../support/fake_wr_intelligence_repository.dart';
import '../support/fake_wr_mood_content_repository.dart';

/// Insight ĐẾM ĐƯỢC — `wr_insights`, cùng nguồn với con số "Insight lưu" ở màn
/// Hồ sơ. Ngưỡng của thẻ nhắc đọc từ đây, không đọc từ kho intelligence: con số
/// người dùng nhìn thấy và con số quyết định có hỏi hay không phải là một.
List<Insight> _insights(int n) => [
  for (var i = 0; i < n; i++)
    Insight(
      id: 'i$i',
      userId: 'u1',
      content: 'Insight số $i',
      savedAt: DateTime(2026, 6, 20).add(Duration(days: i)),
    ),
];

Widget _wrap(
  FakeWrRepository repo, {
  FakeWrIntelligenceRepository? intel,
  Widget home = const WrHomeScreen(),
}) {
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(path: '/home', builder: (_, __) => home),
      GoRoute(
        path: '/profile/my-info',
        builder: (_, __) => const Scaffold(body: Text('THÔNG TIN CỦA BẠN')),
      ),
      GoRoute(path: '/profile', builder: (_, __) => const Scaffold()),
    ],
  );
  return ProviderScope(
    overrides: [
      wrRepositoryProvider.overrideWithValue(repo),
      wrIntelligenceRepositoryProvider.overrideWithValue(
        intel ?? FakeWrIntelligenceRepository(),
      ),
      wrMoodContentRepositoryProvider.overrideWithValue(
        FakeWrMoodContentRepository(),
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

Future<void> _pump(
  WidgetTester tester,
  FakeWrRepository repo, {
  FakeWrIntelligenceRepository? intel,
  Widget home = const WrHomeScreen(),
}) async {
  tester.view.physicalSize = const Size(1080, 3000);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_wrap(repo, intel: intel, home: home));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    WrTokens.setBrightness(Brightness.light);
    SharedPreferences.setMockInitialValues({});
  });

  final nudge = find.byKey(const Key('wr_home_profile_nudge'));

  // Mockup Sprint 2 (bản hiện hành) không đặt thẻ này trên Home nữa, nên các
  // test dựng thẳng widget để giữ logic ngưỡng, không khẳng định nó ở Home.
  const nudgeHost = Scaffold(body: WrProfileNudgeCard());

  group('thẻ nhắc điền hồ sơ', () {
    testWidgets('người mới KHÔNG bị hỏi — dưới ba Insight thì im', (
      tester,
    ) async {
      final repo = FakeWrRepository()
        ..seedInsights(_insights(2))
        ..seedCcProfile({});
      await _pump(tester, repo, home: nudgeHost);
      expect(nudge, findsNothing);
    });

    testWidgets('đủ ba Insight và chưa khai kinh nghiệm thì hiện', (
      tester,
    ) async {
      final repo = FakeWrRepository()
        ..seedInsights(_insights(kProfileNudgeInsightThreshold))
        ..seedCcProfile({});
      await _pump(tester, repo, home: nudgeHost);
      expect(nudge, findsOneWidget);
      expect(
        find.text(
          'Cho mình biết bạn đi làm được bao lâu để những gợi ý sát hơn nhé',
        ),
        findsOneWidget,
      );
    });

    testWidgets('đã khai kinh nghiệm rồi thì không hỏi lại', (tester) async {
      final repo = FakeWrRepository()
        ..seedInsights(_insights(9))
        ..seedCcProfile({'total_work_experience': '5_10'});
      await _pump(tester, repo, home: nudgeHost);
      expect(nudge, findsNothing);
    });

    testWidgets('đã khai mã kinh nghiệm v588 mới cũng không hỏi lại', (
      tester,
    ) async {
      final repo = FakeWrRepository()
        ..seedInsights(_insights(9))
        ..seedCcProfile({'total_work_experience': '4_7'});
      await _pump(tester, repo, home: nudgeHost);
      expect(nudge, findsNothing);
    });

    testWidgets('chuỗi trắng trong cột kinh nghiệm vẫn tính là chưa khai', (
      tester,
    ) async {
      final repo = FakeWrRepository()
        ..seedInsights(_insights(5))
        ..seedCcProfile({'total_work_experience': '  '});
      await _pump(tester, repo, home: nudgeHost);
      expect(nudge, findsOneWidget);
    });

    testWidgets('"Điền ngay" mở màn Thông tin của bạn', (tester) async {
      final repo = FakeWrRepository()
        ..seedInsights(_insights(4))
        ..seedCcProfile({});
      await _pump(tester, repo, home: nudgeHost);

      await tester.tap(find.byKey(const Key('wr_home_profile_nudge_fill')));
      await tester.pumpAndSettle();
      expect(find.text('THÔNG TIN CỦA BẠN'), findsOneWidget);
    });

    testWidgets('"Bỏ qua" ẩn thẻ ngay và nhớ lại ở máy', (tester) async {
      final repo = FakeWrRepository()
        ..seedInsights(_insights(4))
        ..seedCcProfile({});
      await _pump(tester, repo, home: nudgeHost);

      await tester.tap(find.byKey(const Key('wr_home_profile_nudge_dismiss')));
      await tester.pumpAndSettle();
      expect(nudge, findsNothing);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('wr_profile_nudge_dismissed'), isTrue);
    });

    testWidgets('đã bỏ qua từ lần mở trước thì không hiện lại', (tester) async {
      SharedPreferences.setMockInitialValues({
        'wr_profile_nudge_dismissed': true,
      });
      final repo = FakeWrRepository()
        ..seedInsights(_insights(9))
        ..seedCcProfile({});
      await _pump(tester, repo, home: nudgeHost);
      expect(nudge, findsNothing);
    });
  });

  // Bản mẫu v568 ảnh 01: lưới 3×2 ô cảm xúc nằm trực tiếp trên nền, mỗi ô
  // là thẻ bgCard viền borderControl, không tô coral đặc.
  group('khối check-in', () {
    testWidgets('lưới 3×2 đặt trực tiếp với từng ô bgCard viền mảnh', (
      tester,
    ) async {
      final repo = FakeWrRepository()..seedCcProfile({});
      await _pump(tester, repo);

      final tile = tester.widget<AnimatedContainer>(
        find
            .descendant(
              of: find.byKey(const Key('wr_home_checkin_ok')),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      final d = tile.decoration! as BoxDecoration;
      expect(d.color, WrTokens.bgCard);
      expect(d.border, Border.all(color: WrTokens.borderControl));
    });

    testWidgets('ô chưa chọn là nền bgCard, không tô ctaBg', (tester) async {
      final repo = FakeWrRepository()..seedCcProfile({});
      await _pump(tester, repo);

      final tile = tester.widget<AnimatedContainer>(
        find
            .descendant(
              of: find.byKey(const Key('wr_home_checkin_ok')),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      final d = tile.decoration! as BoxDecoration;
      expect(d.color, WrTokens.bgCard);
      expect(d.color, isNot(WrTokens.ctaBg));
    });
  });

  // Mockup Sprint 2: khối dưới lưới là "Lần gần nhất bạn thấy như vậy", chỉ
  // hiện sau check-in và đọc chữ người dùng viết, không đọc Insight đã lưu.
  // Không còn thẻ "Insight gần nhất" lẫn lời mời rỗng của nó.
  group('Insight gần nhất', () {
    testWidgets('không còn thẻ Insight gần nhất, kể cả lời mời rỗng', (
      tester,
    ) async {
      final repo = FakeWrRepository()..seedCcProfile({});
      final intel = FakeWrIntelligenceRepository()
        ..seedInsights([
          WrInsight(
            userId: 'u1',
            content: 'Tôi thường im lặng vì sợ phán xét.',
            createdAt: DateTime(2026, 6, 20),
          ),
        ]);
      await _pump(tester, repo, intel: intel);

      expect(
        find.byKey(const Key('wr_home_latest_insight_empty')),
        findsNothing,
      );
      expect(find.byKey(const Key('wr_home_latest_insight')), findsNothing);
      expect(find.text('INSIGHT GẦN NHẤT'), findsNothing);
    });
  });
}
