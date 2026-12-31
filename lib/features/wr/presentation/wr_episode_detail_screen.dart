// Chi tiết một ghi nhận (bản mẫu v586 `openEntry`), mở từ tab Hành trình.
//
// Tên ghi nhận → chữ người dùng viết → "Góc nhìn bạn giữ lại" → phép thử đã
// chọn → những chủ đề nó dẫn tới → "Mang về Hôm nay". Màn ĐỌC, không có ô nhập;
// việc sửa đổi duy nhất là "Xoá ghi nhận" trong dấu "•••".

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/data/wr_episode_repository.dart';
import '../../../core/logic/wr_experience_state.dart';
import '../../../core/logic/wr_flow_error.dart';
import '../../../core/logic/wr_relative_day.dart';
import '../../../core/logic/wr_reflect_v47.dart'
    show ReflectNextOption, reflectionNextOptions, relocaliseEpisodeInsight;
import '../../../core/logic/wr_situation_picker.dart' show resolveStoryFor;
import '../../../core/logic/wr_story_practice.dart'
    show storyText, storyTitle, themeEvidence;
import '../../../core/models/wr_content.dart';
import '../../../core/models/wr_episode.dart';
import '../../../core/models/wr_intelligence.dart';
import '../../../core/theme/wr_text.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/wr_empty_card.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../../core/widgets/wr_small_button.dart';
import '../carry_provider.dart';
import '../episode_flow_controller.dart';
import '../growth_providers.dart';
import '../wr_providers.dart';
import 'widgets/wr_episode_note_row.dart';
import 'wr_journey_screen.dart' show carryToToday;

class WrEpisodeDetailScreen extends ConsumerWidget {
  const WrEpisodeDetailScreen({super.key, required this.episodeId});

  final String episodeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: WrEpisodeDetailSheetContent(episodeId: episodeId),
    );
  }
}

/// Nội dung tấm trượt chi tiết một lần nhìn lại (ảnh 32), dùng lại được cả khi
/// mở qua route `/wr/episode/:id` lẫn `showWrSheet`.
class WrEpisodeDetailSheetContent extends ConsumerStatefulWidget {
  const WrEpisodeDetailSheetContent({super.key, required this.episodeId});

  final String episodeId;

  @override
  ConsumerState<WrEpisodeDetailSheetContent> createState() =>
      _WrEpisodeDetailSheetContentState();
}

class _WrEpisodeDetailSheetContentState
    extends ConsumerState<WrEpisodeDetailSheetContent> {
  bool _menuOpen = false;

  /// Đã chạm "Xoá ghi nhận" một lần: chạm nữa mới xoá thật.
  bool _confirmDelete = false;
  bool _deleting = false;

  Future<void> _delete(ReflectionEpisode episode, String title) async {
    if (_deleting) return;
    if (!_confirmDelete) {
      setState(() => _confirmDelete = true);
      return;
    }
    setState(() => _deleting = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    void say(String text) =>
        messenger?.showSnackBar(SnackBar(content: Text(wrKeepCompounds(text))));
    try {
      await ref.read(wrEpisodeRepositoryProvider).deleteEpisode(episode);
    } catch (e, s) {
      logFlowError('deleteEpisode', e, s);
      if (mounted) {
        setState(() {
          _deleting = false;
          _confirmDelete = false;
        });
      }
      say(
        flowErrorMessage(
          tr(
            'Chưa xoá được ghi nhận. Thử lại.',
            'Could not delete it. Try again.',
          ),
          e,
        ),
      );
      return;
    }
    if (!mounted) return;
    // Thẻ "Mang về Hôm nay" đang giữ đúng ghi nhận này thì cất luôn.
    if (ref.read(wrCarryProvider).valueOrNull == title) {
      await ref.read(wrCarryProvider.notifier).clear();
    }
    if (!mounted) return;
    ref.invalidate(wrEpisodeHistoryProvider);
    ref.invalidate(wrOpenEpisodeProvider);
    ref.invalidate(wrMemoryEventsProvider);
    context.pop();
    say(tr('Đã xoá khỏi Ký ức nghề nghiệp', 'Removed from your Career memory'));
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(wrEpisodeByIdProvider(widget.episodeId));
    final episode = async.valueOrNull;

    if (episode == null) {
      return WrSheetFrame(
        avoidKeyboard: true,
        label: tr('Một lần nhìn lại', 'One look back'),
        closeLabel: tr('Đóng', 'Close'),
        onClose: () => context.pop(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              wrKeepCompounds(
                tr(
                  'Không mở được lần nhìn lại này',
                  'Could not open this look back',
                ),
              ),
              style: TextStyle(
                fontFamily: 'Lora',
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: WrTokens.textTitle,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
            WrEmptyCard(
              key: const Key('wr_episode_detail_missing'),
              body: tr(
                'Có thể nó đã bị xoá, hoặc thiết bị đang mất kết nối.',
                'It may have been deleted, or the device is offline.',
              ),
            ),
          ],
        ),
      );
    }

    final at = episode.closedAt ?? episode.updatedAt ?? episode.openedAt;
    final kind = tr('Câu chuyện', 'Story');
    final situations =
        ref.watch(wrSituationsProvider).valueOrNull ?? const <WrSituation>[];
    final situation = situations
        .where((s) => s.code == episode.situationCode)
        .firstOrNull;
    final title = storyTitle(episode, situation);
    final body = storyText(episode);
    final insight = episode.draftMeaning?.trim() ?? '';
    final action = _chosenTitle(ref, episode);
    // Lượt cũ có thêm chữ ở các bước khác: chữ người dùng đã viết thì vẫn hiện.
    // Câu tình huống đã chọn đứng ở tên rồi, không nhắc lại.
    final titles = {title, situation?.textVi.trim(), situation?.textEn?.trim()};
    final others = [
      for (final p in ReflectionPattern.values)
        if (p != ReflectionPattern.explore)
          if (episode.notes[p.dbValue]?.trim() case final note?
              when note.isNotEmpty && !titles.contains(note))
            (pattern: p, note: note),
    ];
    final themes = _themesFrom(ref, episode, situations);

    return WrSheetFrame(
      avoidKeyboard: true,
      label: at == null ? kind : '$kind · ${wrRelativeDay(at)}',
      closeLabel: tr('Đóng', 'Close'),
      onClose: () => context.pop(),
      action: IconButton(
        key: const Key('wr_episode_menu'),
        tooltip: tr('Thêm', 'More'),
        onPressed: () => setState(() {
          _menuOpen = !_menuOpen;
          _confirmDelete = false;
        }),
        icon: Icon(
          Icons.more_horiz_rounded,
          size: 22,
          color: WrTokens.accentNavy,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_menuOpen)
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton(
                key: const Key('wr_episode_delete'),
                onPressed: _deleting ? null : () => _delete(episode, title),
                style: OutlinedButton.styleFrom(
                  foregroundColor: WrTokens.destructive,
                  backgroundColor: WrTokens.bgCard,
                  minimumSize: const Size(0, 44),
                  side: BorderSide(color: WrTokens.borderControl),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  wrKeepCompounds(
                    _confirmDelete
                        ? tr('Chạm lần nữa để xoá', 'Tap again to delete')
                        : tr('Xoá ghi nhận', 'Delete entry'),
                  ),
                  style: const TextStyle(fontSize: 15),
                ),
              ),
            ),
          const SizedBox(height: 6),
          Text(
            wrKeepCompounds(title),
            style: TextStyle(
              fontFamily: 'Lora',
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
              height: 1.35,
            ),
          ),
          if (body.isNotEmpty && body != title) ...[
            const SizedBox(height: 12),
            WrParagraph(
              body,
              key: const Key('wr_episode_detail_body'),
              textAlign: TextAlign.start,
              style: _subStyle,
            ),
          ],
          if (others.isNotEmpty) ...[
            const SizedBox(height: 16),
            for (final o in others)
              WrEpisodeNoteRow(
                prompt: promptFor(episode.humanMoment, o.pattern),
                note: o.note,
              ),
          ],
          if (insight.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: WrTokens.bgSubtle,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: WrTokens.borderControl),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    wrKeepCompounds(
                      tr('Góc nhìn bạn giữ lại', 'The view you kept'),
                    ),
                    style: _tinyStyle,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    wrKeepCompounds(
                      // Câu Insight lưu bằng ngôn ngữ lúc bấm giữ; dựng lại theo
                      // ngôn ngữ đang bật. Câu người dùng tự viết thì giữ nguyên.
                      relocaliseEpisodeInsight(
                        insight,
                        episode: episode,
                        situations: situations,
                        stories:
                            ref.watch(wrStoriesProvider).valueOrNull ??
                            const [],
                      ).trim(),
                    ),
                    key: const Key('wr_episode_detail_meaning'),
                    style: WrText.serifQuote(
                      fontSize: 17,
                      color: WrTokens.textTitle,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: 12),
            Text(
              wrKeepCompounds(tr('Phép thử: $action', 'What to try: $action')),
              key: const Key('wr_episode_detail_action'),
              style: _tinyStyle,
            ),
          ],
          if (themes.isNotEmpty) ...[
            const SizedBox(height: 28),
            Text(wrKeepCompounds(tr('Dẫn tới', 'Led to')), style: _tinyStyle),
            const SizedBox(height: 8),
            for (final t in themes)
              InkWell(
                key: Key('wr_episode_theme_${t.themeId}'),
                onTap: () => context.push('/wr/growth/theme/${t.themeId}'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: WrTokens.divider)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          wrKeepCompounds(t.title),
                          style: TextStyle(
                            fontSize: 15,
                            color: WrTokens.accentNavy,
                            height: 1.4,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: WrTokens.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
          ],
          const SizedBox(height: 28),
          // Lượt còn dở thì làm tiếp được từ đây (WXS Inv.7). Ghi nhận đã khép
          // không có nút này trong bản mẫu.
          if (episode.state != ExperienceState.integrated &&
              canTransition(episode.state, ExperienceState.reactivated)) ...[
            _ReopenButton(episode: episode),
            const SizedBox(height: 8),
          ],
          WrSmallButton(
            key: const Key('wr_episode_carry'),
            label: tr('Mang về Hôm nay', 'Carry to Today'),
            onTap: () => carryToToday(context, ref, title),
          ),
          const SizedBox(height: 4),
          Center(
            child: TextButton(
              key: const Key('wr_episode_ask'),
              onPressed: () {
                final router = GoRouter.of(context);
                router.pop();
                router.push('/wr/ask', extra: body.isEmpty ? title : body);
              },
              child: Text(
                wrKeepCompounds(tr('Hỏi Người đồng hành', 'Ask Companion')),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: WrTokens.accentNavy,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

TextStyle get _subStyle =>
    TextStyle(fontSize: 15, color: WrTokens.textSecondary, height: 1.55);

TextStyle get _tinyStyle =>
    TextStyle(fontSize: 13, color: WrTokens.textMuted, height: 1.55);

/// Chủ đề người dùng đang theo có dựa trên ghi nhận [e].
List<PracticeTheme> _themesFrom(
  WidgetRef ref,
  ReflectionEpisode e,
  List<WrSituation> situations,
) {
  final enrolled = {
    for (final x
        in ref.watch(practiceEnrollmentsProvider).valueOrNull ??
            const <PracticeEnrollment>[])
      x.themeId,
  };
  return [
    for (final t
        in ref.watch(practiceThemesProvider).valueOrNull ??
            const <PracticeTheme>[])
      if (enrolled.contains(t.themeId) &&
          themeEvidence(
            theme: t,
            episodes: [e],
            situations: situations,
          ).isNotEmpty)
        t,
  ];
}

class _ReopenButton extends ConsumerWidget {
  const _ReopenButton({required this.episode});

  final ReflectionEpisode episode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return WrPillButton(
      key: const Key('wr_episode_reopen'),
      variant: WrPillVariant.coral,
      label: tr('Hiểu lại chuyện này', 'Look at this again'),
      onPressed: () async {
        final reopened = await ref
            .read(episodeFlowProvider.notifier)
            .reopen(episode);
        if (!context.mounted || reopened == null) return;
        context.go('/wr/flow/step');
      },
    );
  }
}

/// Tên phép thử người dùng đã chọn ở bước cuối, theo ngôn ngữ ĐANG bật.
///
/// `tiny_action` chỉ lưu TÊN thẻ ("Thử một bước nhỏ"), bằng ngôn ngữ lúc bấm
/// lưu, nên dựng lại bộ thẻ của tình huống đó ở cả hai ngôn ngữ rồi khớp theo
/// tên. Câu tự viết không khớp thẻ nào thì giữ nguyên chữ của họ.
String? _chosenTitle(WidgetRef ref, ReflectionEpisode e) {
  final action = e.tinyAction?.trim();
  if (action == null || action.isEmpty) return null;
  final situations = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
  final stories = ref.watch(wrStoriesProvider).valueOrNull ?? const [];
  final situation = situations
      .where((s) => s.code == e.situationCode)
      .firstOrNull;
  final story = situation == null ? null : resolveStoryFor(situation, stories);
  // Getter `tr` / `practiceAction` đọc `wrEnglish` lúc gọi, nên dựng trong hàm.
  List<ReflectNextOption> build() => reflectionNextOptions(
    code: e.situationCode,
    practice: story?.practiceAction,
  );

  final current = build();
  final was = wrEnglish;
  wrEnglish = !was;
  final List<ReflectNextOption> other;
  try {
    other = build();
  } finally {
    wrEnglish = was;
  }
  for (final o in [...current, ...other]) {
    if (o.title == action) {
      return current.where((c) => c.id == o.id).firstOrNull?.title ?? action;
    }
  }
  return action;
}
