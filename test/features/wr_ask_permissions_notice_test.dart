import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workreflection_mobile/core/data/wr_chat_repository.dart';
import 'package:workreflection_mobile/core/data/wr_episode_repository.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/features/wr/ai_consent_providers.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_ask_screen.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';

import '../support/fake_wr_chat_repository.dart';
import '../support/fake_wr_episode_repository.dart';

Future<void> _pumpAsk(
  WidgetTester tester, {
  required FakeWrEpisodeRepository episodeRepo,
}) async {
  tester.view.physicalSize = const Size(430, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/wr/ask',
    routes: [
      GoRoute(path: '/wr/ask', builder: (_, __) => const WrAskScreen()),
      GoRoute(
        path: '/wr/ai-permissions',
        builder: (_, __) => const Scaffold(
          key: Key('route_ai_permissions'),
          body: Text('Permissions'),
        ),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserIdProvider.overrideWithValue('u1'),
        wrChatRepositoryProvider.overrideWithValue(FakeWrChatRepository()),
        wrEpisodeRepositoryProvider.overrideWithValue(episodeRepo),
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
  testWidgets('lần đầu mở khi shared=0 hiện thông báo quyền đọc và nút header', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final episodeRepo = FakeWrEpisodeRepository()
      ..seed([
        ReflectionEpisode(
          id: 'ep-1',
          userId: 'u1',
          humanMoment: HumanMoment.arrival,
          aiShared: false,
          openedAt: DateTime.now(),
        ),
      ]);

    await _pumpAsk(tester, episodeRepo: episodeRepo);

    expect(find.byKey(const Key('wr_ask_permissions_btn')), findsOneWidget);
    expect(find.textContaining('Quyền đọc (0/1)'), findsOneWidget);
    expect(
      find.byKey(const Key('wr_ask_first_time_permissions_notice')),
      findsOneWidget,
    );
    expect(find.textContaining('chưa đọc ghi nhận nào'), findsOneWidget);

    await tester.tap(find.byKey(const Key('wr_ask_permissions_notice_cta')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('route_ai_permissions')), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(kWrCompanionPermissionsNoticeSeenKey), isTrue);
  });

  testWidgets('bấm Để sau lưu SharedPreferences và ẩn thông báo ở lần mở sau', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final episodeRepo = FakeWrEpisodeRepository()
      ..seed([
        ReflectionEpisode(
          id: 'ep-1',
          userId: 'u1',
          humanMoment: HumanMoment.arrival,
          aiShared: false,
          openedAt: DateTime.now(),
        ),
      ]);

    await _pumpAsk(tester, episodeRepo: episodeRepo);
    expect(
      find.byKey(const Key('wr_ask_first_time_permissions_notice')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('wr_ask_permissions_notice_dismiss')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('wr_ask_first_time_permissions_notice')),
      findsNothing,
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(kWrCompanionPermissionsNoticeSeenKey), isTrue);

    // Mở lại màn: thông báo vẫn ẩn.
    await _pumpAsk(tester, episodeRepo: episodeRepo);
    expect(
      find.byKey(const Key('wr_ask_first_time_permissions_notice')),
      findsNothing,
    );
  });

  testWidgets('khi đã có ghi nhận chia sẻ (shared > 0) thì không hiện thông báo lần đầu', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final episodeRepo = FakeWrEpisodeRepository()
      ..seed([
        ReflectionEpisode(
          id: 'ep-1',
          userId: 'u1',
          humanMoment: HumanMoment.arrival,
          aiShared: true,
          openedAt: DateTime.now(),
        ),
      ]);

    await _pumpAsk(tester, episodeRepo: episodeRepo);
    expect(find.textContaining('Quyền đọc (1/1)'), findsOneWidget);
    expect(
      find.byKey(const Key('wr_ask_first_time_permissions_notice')),
      findsNothing,
    );
  });
}
