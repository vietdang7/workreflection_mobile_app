import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:workreflection_mobile/core/data/wr_ai_consent_repository.dart';
import 'package:workreflection_mobile/core/data/wr_episode_repository.dart';
import 'package:workreflection_mobile/core/logic/wr_ai_disclosure.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_ai_permissions_screen.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';

import '../support/fake_wr_episode_repository.dart';

class _FakeConsentRepo implements WrAiConsentRepository {
  _FakeConsentRepo([this.current = WrAiConsent.unknown]);

  WrAiConsent current;
  final List<String> calls = [];

  @override
  Future<WrAiConsent> fetch() async => current;

  @override
  Future<void> grant() async {
    calls.add('grant');
    current = WrAiConsent(
      version: kWrAiDisclosureVersion,
      grantedAt: DateTime.now(),
    );
  }

  @override
  Future<void> revoke() async {
    calls.add('revoke');
    current = WrAiConsent(
      version: kWrAiDisclosureVersion,
      grantedAt: current.grantedAt,
      revokedAt: DateTime.now(),
    );
  }
}

WrAiConsent _granted() => WrAiConsent(
  version: kWrAiDisclosureVersion,
  grantedAt: DateTime(2026, 12, 1),
);

List<ReflectionEpisode> _seedEpisodes() {
  final now = DateTime.now();
  return [
    // Cũ (>7 ngày), đã chốt (Câu chuyện).
    ReflectionEpisode(
      id: 'ep-story-old',
      userId: 'u1',
      humanMoment: HumanMoment.confusion,
      state: ExperienceState.integrated,
      situationCode: 'S1',
      draftMeaning: 'Ý nghĩa cũ',
      openedAt: now.subtract(const Duration(days: 15)),
      aiShared: false,
    ),
    // Gần đây (<7 ngày), đang mở (không phải Câu chuyện).
    ReflectionEpisode(
      id: 'ep-recent-open',
      userId: 'u1',
      humanMoment: HumanMoment.decision,
      state: ExperienceState.exploring,
      draftMeaning: 'Đang cân nhắc chuyển dự án',
      openedAt: now.subtract(const Duration(days: 2)),
      aiShared: false,
    ),
    // Gần đây (<7 ngày), đã chốt (vừa 7 ngày vừa Câu chuyện).
    ReflectionEpisode(
      id: 'ep-recent-story',
      userId: 'u1',
      humanMoment: HumanMoment.growth,
      state: ExperienceState.committed,
      openedAt: now.subtract(const Duration(days: 1)),
      aiShared: true,
    ),
  ];
}

Future<void> _pumpScreen(
  WidgetTester tester, {
  required _FakeConsentRepo consentRepo,
  required FakeWrEpisodeRepository episodeRepo,
  List<WrSituation> situations = const [],
}) async {
  tester.view.physicalSize = const Size(430, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/wr/ai-permissions',
    routes: [
      GoRoute(
        path: '/wr/ai-permissions',
        builder: (_, __) => const WrAiPermissionsScreen(),
      ),
      GoRoute(
        path: kWrAiRevokePath,
        builder: (_, __) => const Scaffold(
          key: Key('route_ai_consent'),
          body: Text('Disclosure Screen'),
        ),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserIdProvider.overrideWithValue('u1'),
        wrAiConsentRepositoryProvider.overrideWithValue(consentRepo),
        wrEpisodeRepositoryProvider.overrideWithValue(episodeRepo),
        wrSituationsProvider.overrideWith((ref) async => situations),
      ],
      child: MaterialApp.router(
        builder: wrTextScaleBuilder,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('hiển thị đầy đủ header, scope note (Điểm #4), bộ đếm và link công bố', (
    tester,
  ) async {
    final consentRepo = _FakeConsentRepo(_granted());
    final episodeRepo = FakeWrEpisodeRepository()..seed(_seedEpisodes());

    await _pumpScreen(
      tester,
      consentRepo: consentRepo,
      episodeRepo: episodeRepo,
      situations: const [
        WrSituation(
          code: 'S1',
          scaDimension: ScaDimension.c1,
          wave: 1,
          text: 'Im lặng trong cuộc họp',
        ),
      ],
    );

    expect(find.text('Người đồng hành được đọc gì'), findsOneWidget);
    expect(find.text('Xong'), findsOneWidget);
    expect(find.text('Quyền đọc của Người đồng hành'), findsOneWidget);
    expect(find.text('Đang bật'), findsOneWidget);

    final scopeText = tester
        .widgetList<RichText>(
          find.descendant(
            of: find.byKey(const Key('wr_ai_permissions_scope_note')),
            matching: find.byType(RichText),
          ),
        )
        .map((r) => r.text.toPlainText().replaceAll(String.fromCharCode(160), ' '))
        .join(' ');
    expect(scopeText, contains('chỉ áp dụng cho Người đồng hành'));
    expect(scopeText, contains('Mục Diễn biến vẫn hoạt động theo công tắc AI chung'));

    expect(
      tester
          .widget<Text>(find.byKey(const Key('wr_ai_permissions_counter')))
          .data
          ?.replaceAll(String.fromCharCode(160), ' '),
      contains('Đang chia sẻ 1/3'),
    );

    // Fallback tiêu đề: situation label, draft meaning, humanMoment label.
    expect(find.textContaining('Im lặng trong cuộc họp'), findsOneWidget);
    expect(find.textContaining('Đang cân nhắc chuyển dự án'), findsOneWidget);
    expect(find.textContaining(HumanMoment.growth.label), findsOneWidget);

    // Link tới /wr/ai-consent.
    await tester.scrollUntilVisible(
      find.byKey(const Key('wr_ai_permissions_disclosure_link')),
      200,
    );
    await tester.tap(find.byKey(const Key('wr_ai_permissions_disclosure_link')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('route_ai_consent')), findsOneWidget);
  });

  testWidgets('bật công tắc chung khi chưa trả lời sẽ mở sheet Apple 5.1.1(i)', (
    tester,
  ) async {
    final consentRepo = _FakeConsentRepo(WrAiConsent.unknown);
    final episodeRepo = FakeWrEpisodeRepository()..seed(_seedEpisodes());

    await _pumpScreen(
      tester,
      consentRepo: consentRepo,
      episodeRepo: episodeRepo,
    );

    expect(find.text('Đang tắt'), findsOneWidget);
    await tester.tap(find.byKey(const Key('wr_ai_permissions_master_switch')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('wr_ai_consent_title')), findsOneWidget);
    await tester.tap(find.byKey(const Key('wr_ai_consent_accept')));
    await tester.pumpAndSettle();

    expect(consentRepo.calls, ['grant']);
    expect(find.text('Đang bật'), findsOneWidget);
  });

  testWidgets('bật/tắt từng ghi nhận cập nhật bộ đếm X/Y', (tester) async {
    final consentRepo = _FakeConsentRepo(_granted());
    final episodeRepo = FakeWrEpisodeRepository()..seed(_seedEpisodes());

    await _pumpScreen(
      tester,
      consentRepo: consentRepo,
      episodeRepo: episodeRepo,
    );

    expect(find.textContaining('1/3'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('wr_ai_permissions_ep_ep-recent-open')),
        matching: find.byType(Checkbox),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('2/3'), findsOneWidget);
    expect(
      episodeRepo.episodes.firstWhere((e) => e.id == 'ep-recent-open').aiShared,
      isTrue,
    );
  });

  testWidgets('nút nhóm 7 ngày gần đây và Câu chuyện bật/tắt cả nhóm', (
    tester,
  ) async {
    final consentRepo = _FakeConsentRepo(_granted());
    final episodeRepo = FakeWrEpisodeRepository()..seed(_seedEpisodes());

    await _pumpScreen(
      tester,
      consentRepo: consentRepo,
      episodeRepo: episodeRepo,
    );

    expect(find.textContaining('7 ngày gần đây (2)'), findsOneWidget);
    expect(find.textContaining('Câu chuyện (2)'), findsOneWidget);

    // Bật nhóm 7 ngày gần đây (ep-recent-open + ep-recent-story).
    await tester.tap(find.byKey(const Key('wr_ai_permissions_group_7d')));
    await tester.pumpAndSettle();
    expect(find.textContaining('2/3'), findsOneWidget);
    expect(
      episodeRepo.episodes.firstWhere((e) => e.id == 'ep-recent-open').aiShared,
      isTrue,
    );
    expect(
      episodeRepo.episodes.firstWhere((e) => e.id == 'ep-recent-story').aiShared,
      isTrue,
    );

    // Nhấn lại để tắt cả nhóm 7 ngày.
    await tester.tap(find.byKey(const Key('wr_ai_permissions_group_7d')));
    await tester.pumpAndSettle();
    expect(find.textContaining('0/3'), findsOneWidget);

    // Bật nhóm Câu chuyện (ep-story-old + ep-recent-story).
    await tester.tap(find.byKey(const Key('wr_ai_permissions_group_story')));
    await tester.pumpAndSettle();
    expect(find.textContaining('2/3'), findsOneWidget);
    expect(
      episodeRepo.episodes.firstWhere((e) => e.id == 'ep-story-old').aiShared,
      isTrue,
    );
    expect(
      episodeRepo.episodes.firstWhere((e) => e.id == 'ep-recent-story').aiShared,
      isTrue,
    );
  });

  testWidgets('Thu hồi toàn bộ quyền tắt mọi ai_shared, tắt consent và hiện SnackBar', (
    tester,
  ) async {
    final consentRepo = _FakeConsentRepo(_granted());
    final episodeRepo = FakeWrEpisodeRepository()..seed(_seedEpisodes());

    await _pumpScreen(
      tester,
      consentRepo: consentRepo,
      episodeRepo: episodeRepo,
    );

    await tester.tap(find.byKey(const Key('wr_ai_permissions_revoke_all')));
    await tester.pumpAndSettle();

    expect(episodeRepo.revokeAllAiSharedCalls, ['u1']);
    expect(episodeRepo.episodes.every((e) => !e.aiShared), isTrue);
    expect(consentRepo.calls, ['revoke']);
    expect(find.textContaining('0/3'), findsOneWidget);
    expect(find.text('Đang tắt'), findsOneWidget);
    expect(find.textContaining('Đã thu hồi toàn bộ quyền đọc'), findsOneWidget);
  });
}
