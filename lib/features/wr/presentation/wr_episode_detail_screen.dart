// Một lần nhìn lại — màn đọc riêng, mở từ tab Hành trình.
//
// Đây là màn ĐỌC: dựng lại đúng những gì người dùng đã viết trong Episode,
// theo thứ tự Pattern đã đi qua (HXA §3). Không có ô nhập ở đây — muốn ghi
// thêm thì bắt đầu một lần nhìn lại mới.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_experience_state.dart';
import '../../../core/logic/wr_reflect_v47.dart'
    show
        kMomentTitle,
        kPickStoryTitle,
        ReflectNextOption,
        reflectionNextOptions,
        relocaliseEpisodeInsight;
import '../../../core/logic/wr_situation_picker.dart' show resolveStoryFor;
import '../../../core/logic/wr_story_practice.dart' show storyText, storyTitle;
import '../../../core/models/wr_episode.dart';
import '../../../core/theme/wr_text.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/section_divider.dart';
import '../../../core/widgets/wr_empty_card.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../../core/widgets/wr_small_button.dart';
import '../episode_flow_controller.dart';
import '../wr_providers.dart';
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
class WrEpisodeDetailSheetContent extends ConsumerWidget {
  const WrEpisodeDetailSheetContent({super.key, required this.episodeId});

  final String episodeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(wrEpisodeByIdProvider(episodeId));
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

    final at = (episode.closedAt ?? episode.updatedAt ?? episode.openedAt)
        ?.toLocal();
    final dateStr = at == null
        ? ''
        : '${at.day.toString().padLeft(2, '0')}/'
              '${at.month.toString().padLeft(2, '0')}/${at.year}';
    final sheetLabel = dateStr.isNotEmpty
        ? '${tr('Câu chuyện', 'Story')} · $dateStr'
        : tr('Một lần nhìn lại', 'One look back');

    final chosen = _chosenOption(ref, episode);
    // Ghi nhanh chỉ có chữ, không đi qua bước nào, nên không chỉ dựa vào
    // `patternsDone`: có chữ là phải hiện.
    final written = [
      ...episode.patternsDone,
      for (final p in ReflectionPattern.values)
        if (!episode.patternsDone.contains(p) &&
            (episode.notes[p.dbValue]?.trim().isNotEmpty ?? false))
          p,
    ];
    final title = storyTitle(
      episode,
      (ref.watch(wrSituationsProvider).valueOrNull ?? const [])
          .where((s) => s.code == episode.situationCode)
          .firstOrNull,
    );

    return WrSheetFrame(
      avoidKeyboard: true,
      label: sheetLabel,
      closeLabel: tr('Đóng', 'Close'),
      onClose: () => context.pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 6),
          Text(
            wrKeepCompounds(episode.humanMoment.label),
            style: TextStyle(
              fontFamily: 'Lora',
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),

          // ── Điều bạn nhận ra ─────────────────────────────────────────────
          if (episode.draftMeaning?.trim().isNotEmpty == true) ...[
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
                    wrKeepCompounds(tr('Điều bạn nhận ra', 'What you noticed')),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: WrTokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    wrKeepCompounds(
                      // Câu Insight lưu bằng ngôn ngữ lúc bấm giữ; dựng lại theo ngôn
                      // ngữ đang bật. Câu người dùng tự viết thì giữ nguyên.
                      relocaliseEpisodeInsight(
                        episode.draftMeaning!,
                        episode: episode,
                        situations:
                            ref.watch(wrSituationsProvider).valueOrNull ??
                            const [],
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
            const SizedBox(height: 20),
            const WrSectionDivider(),
            const SizedBox(height: 16),
          ],

          // ── Từng bước đã đi qua ──────────────────────────────────────────
          _Label(tr('BẠN ĐÃ VIẾT', 'WHAT YOU WROTE')),
          if (written.isEmpty)
            Text(
              wrKeepCompounds(
                tr(
                  'Lần này bạn chưa ghi lại gì.',
                  'You did not write anything that time.',
                ),
              ),
              style: TextStyle(
                fontSize: 15,
                color: WrTokens.textSecondary,
                height: 1.55,
              ),
            )
          else
            ...written.map((p) {
              final note = episode.notes[p.dbValue];
              if (note == null || note.trim().isEmpty) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wrKeepCompounds(_promptOf(episode, p)),
                      style: TextStyle(
                        fontSize: 14,
                        color: WrTokens.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    WrParagraph(
                      note.trim(),
                      style: TextStyle(
                        fontSize: 15.5,
                        color: WrTokens.textPrimary,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              );
            }),

          // ── Bước nhỏ ─────────────────────────────────────────────────────
          if (episode.tinyAction?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 4),
            const WrSectionDivider(),
            const SizedBox(height: 16),
            _Label(tr('BƯỚC NHỎ BẠN CHỌN', 'THE SMALL STEP YOU CHOSE')),
            Text(
              wrKeepCompounds(chosen?.title ?? episode.tinyAction!.trim()),
              key: const Key('wr_episode_detail_action'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: WrTokens.textTitle,
                height: 1.5,
              ),
            ),
            if (chosen != null) ...[
              const SizedBox(height: 4),
              WrParagraph(
                chosen.desc,
                key: const Key('wr_episode_detail_action_desc'),
                style: TextStyle(
                  fontSize: 15,
                  color: WrTokens.textSecondary,
                  height: 1.55,
                ),
              ),
            ],
          ],

          // ── Mở lại & Hỏi Người đồng hành ─────────────────────────────────
          // WPA Inv.4 · WXS Inv.7: không có trạng thái khoá vĩnh viễn. Hiểu lại
          // một chuyện cũ là quyền của người dùng, không phải ngoại lệ.
          const SizedBox(height: 24),
          if (canTransition(episode.state, ExperienceState.reactivated)) ...[
            _ReopenButton(episode: episode),
            const SizedBox(height: 8),
          ],
          WrSmallButton(
            key: const Key('wr_episode_carry'),
            kind: WrSmallButtonKind.ghost,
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
                router.push(
                  '/wr/ask',
                  extra: storyText(episode).isEmpty
                      ? title
                      : storyText(episode),
                );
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

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        wrKeepCompounds(text),
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: WrTokens.textSecondary,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

/// Câu hỏi của bước [p] đúng như lúc người dùng trả lời.
///
/// Lượt v47 (không có ghi chú bước reframe) đi bốn bước: chọn một câu kể rồi
/// viết khoảnh khắc. [promptFor] là câu hỏi của luồng năm bước cũ ("Điều gì
/// đang làm bạn mất năng lượng?"), đặt cạnh câu trả lời v47 là lệch nghĩa.
String _promptOf(ReflectionEpisode e, ReflectionPattern p) {
  final isV47 =
      e.notes[ReflectionPattern.reframe.dbValue]?.trim().isNotEmpty != true;
  if (isV47) {
    if (p == ReflectionPattern.notice) return kPickStoryTitle;
    if (p == ReflectionPattern.explore) return kMomentTitle;
  }
  return promptFor(e.humanMoment, p);
}

/// Thẻ phép thử người dùng đã chọn ở bước cuối, theo ngôn ngữ ĐANG bật.
///
/// `tiny_action` chỉ lưu TÊN thẻ ("Thử một bước nhỏ"), bằng ngôn ngữ lúc bấm
/// lưu, nên dựng lại bộ thẻ của tình huống đó ở cả hai ngôn ngữ rồi khớp theo
/// tên. Câu tự viết không khớp thẻ nào thì trả null, giữ nguyên chữ của họ.
ReflectNextOption? _chosenOption(WidgetRef ref, ReflectionEpisode e) {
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
      return current.where((c) => c.id == o.id).firstOrNull;
    }
  }
  return null;
}
