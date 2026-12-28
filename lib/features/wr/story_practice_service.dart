// "Đưa phép thử vào Phát triển": từ một ghi nhận sang chủ đề thực hành bốn bước
// (bản mẫu v574 `themeFrom`).

import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/data/wr_content_repository.dart';
import '../../core/data/wr_intelligence_repository.dart';
import '../../core/logic/wr_gap_matrix.dart' show WrPracticeOptions;
import '../../core/logic/wr_practice_v47.dart';
import '../../core/logic/wr_situation_picker.dart' show resolveStoryFor;
import '../../core/logic/wr_reflect_v47.dart' show reflectionNextOptions;
import '../../core/logic/wr_story_practice.dart';
import '../../core/models/wr_episode.dart';
import 'growth_providers.dart';
import 'wr_providers.dart';

/// Mã chủ đề của người dùng. Máy chủ chỉ nhận mã bắt đầu bằng `u-` (luật
/// `wr_practice_themes_owner_insert`).
String newUserThemeId() {
  final r = Random();
  final tail = List.generate(6, (_) => r.nextInt(36).toRadixString(36)).join();
  return 'u-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}$tail';
}

/// Tạo chủ đề từ ghi nhận [episode], hoặc dùng lại chủ đề đang mở của cùng tình
/// huống. Trả về mã chủ đề, null khi bản miễn phí đã đủ số chủ đề. Ném lỗi khi
/// không lưu được.
Future<String?> startPracticeFromStory(
  WidgetRef ref,
  ReflectionEpisode episode,
) async {
  final userId = ref.read(currentUserIdProvider);
  if (userId == null) throw StateError('Chưa đăng nhập');
  final repo = ref.read(wrIntelligenceRepositoryProvider);
  final situations = await ref.read(wrSituationsProvider.future);
  final stories = await ref.read(wrStoriesProvider.future);
  final enrollments = await ref.read(practiceEnrollmentsProvider.future);
  final themes = await ref.read(practiceThemesProvider.future);
  final entitlement = await ref.read(wrEntitlementProvider.future);

  final situation = situations
      .where((s) => s.code == episode.situationCode)
      .firstOrNull;
  final action = episode.tinyAction?.trim() ?? '';
  final open = {
    for (final e in enrollments)
      if (e.completedAt == null) e.themeId: e,
  };

  WrPracticeOptions? practiceOptions;
  try {
    practiceOptions = await ref.read(wrPracticeOptionsProvider.future);
  } catch (_) {
    // Chưa nạp được asset thì chỉ dựa trên lựa chọn đã lưu của chủ đề.
  }

  final existing = themes
      .where(
        (t) =>
            open.containsKey(t.themeId) &&
            (situation != null && !situation.custom
                ? themeIsAbout(t, situation)
                : t.isUserAdded &&
                      storyText(episode).isNotEmpty &&
                      t.intake?.situation.trim() == storyText(episode)),
      )
      .firstOrNull;
  if (existing != null) {
    final way = findPracticeOption(
      step3OptionsFor(existing, practiceOptions: practiceOptions),
      action,
    );
    // Bước 3 đã thử rồi thì giữ nguyên cách đã dùng ở đó.
    final tried = open[existing.themeId]!.completedSteps.contains(
      '${existing.themeId}-3',
    );
    if (way != null && !tried) {
      await repo.setPendingChoice(
        userId: userId,
        themeId: existing.themeId,
        choice: way.id,
      );
      ref.invalidate(practiceEnrollmentsProvider);
    }
    return existing.themeId;
  }

  if (!entitlement.canEnrollPracticeTheme(tryingThemeCount(enrollments))) {
    return null;
  }

  final story = situation == null ? null : resolveStoryFor(situation, stories);
  final themeId = newUserThemeId();
  final built = buildStoryPracticeTheme(
    themeId: themeId,
    userId: userId,
    episode: episode,
    situation: situation,
    options: [
      for (final o in reflectionNextOptions(
        code: episode.situationCode,
        practice: story?.practiceAction,
      ))
        (title: o.title, detail: o.desc),
    ],
  );
  await repo.createUserTheme(
    userId: userId,
    theme: built.theme,
    steps: built.steps,
  );
  try {
    await ref
        .read(wrContentRepositoryProvider)
        .insertMemoryEvent(
          buildStoryThemeMemoryEvent(
            userId: userId,
            theme: built.theme,
            episode: episode,
            situation: situation,
          ),
        );
  } catch (_) {
    // Chủ đề đã tạo; ghi Hành trình hỏng không được nuốt chủ đề vừa tạo.
  }
  if (action.isNotEmpty) {
    try {
      await repo.setPendingChoice(
        userId: userId,
        themeId: themeId,
        choice: '$themeId-o1',
      );
    } catch (_) {
      // Chủ đề đã tạo; chưa ghi được cách đã chọn thì chọn lại ở bước 3.
    }
  }
  ref.invalidate(practiceThemesProvider);
  ref.invalidate(practiceEnrollmentsProvider);
  ref.invalidate(allPracticeStepsProvider);
  ref.invalidate(practiceMemoryEventsProvider);
  ref.invalidate(wrMemoryEventsProvider);
  return themeId;
}

/// Về tab Phát triển rồi mở chủ đề [themeId] trên đó. `push` phải đợi `go`
/// xong, nếu không chủ đề sẽ nằm đè lên màn cũ.
void openPracticeThemeInGrowth(GoRouter router, String themeId) {
  final delegate = router.routerDelegate;
  late void Function() onRoute;
  onRoute = () {
    delegate.removeListener(onRoute);
    if (delegate.currentConfiguration.uri.path != '/wr/growth') return;
    scheduleMicrotask(() => router.push('/wr/growth/theme/$themeId'));
  };
  delegate.addListener(onRoute);
  router.go('/wr/growth');
}
