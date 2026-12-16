// Những chặng đã đi qua — mở từ Hành trình (script `screenChapterList`).
//
// Chặng tính từ Episode thật (`wr_chapters.dart`), không còn ba chặng dữ liệu
// cứng của script.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_chapters.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_detail_scaffold.dart';
import '../../../core/widgets/wr_empty_card.dart';
import '../../../core/widgets/wr_hero_header.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../wr_providers.dart';

class WrChaptersScreen extends ConsumerWidget {
  const WrChaptersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final episodes =
        ref.watch(wrEpisodeHistoryProvider).valueOrNull ?? const [];
    final situations = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
    final labels = {for (final s in situations) s.code: s.text};
    final chapters = buildChapters(
      episodes,
      labels: labels,
      dimensions: chapterDimensions(situations),
      now: DateTime.now(),
    );
    final progress = chapterProgress(episodes, labels: labels);

    return WrDetailScaffold(
      art: WrHeroArt.grow,
      backLabel: tr('Hành trình', 'Journey'),
      eyebrow: tr('Hành trình', 'Journey'),
      title: tr('Các chặng của bạn', 'Your chapters'),
      children: [
        WrParagraph(
          tr(
            'Chặng đầu tiên hình thành khi bạn có $kChapterMinEntries lần nhìn '
                'lại trải trong ít nhất $kChapterMinWeeks tuần. Chặng mới chỉ '
                'bắt đầu khi điều bạn ghi lại nhiều nhất đổi sang một hướng '
                'khác và giữ như vậy qua $kChapterSwitchConsecutive lần liên '
                'tiếp. Hệ thống tự đọc, bạn chỉ cần mở ra xem.',
            'Your first chapter forms once you have $kChapterMinEntries '
                'look-backs spread over at least $kChapterMinWeeks weeks. A new '
                'chapter only begins when what you write down most shifts '
                'elsewhere and stays there for $kChapterSwitchConsecutive '
                'entries in a row. The system reads it for you; you only need '
                'to open it.',
          ),
          textAlign: TextAlign.start,
          style: TextStyle(
            fontSize: 15,
            color: WrTokens.textSecondary,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 18),
        if (chapters.isEmpty)
          WrEmptyCard(
            key: const Key('wr_chapters_empty'),
            body: tr(
              'Chặng đầu tiên sẽ hình thành khi bạn có $kChapterMinEntries '
                  'lần nhìn lại trải trong ít nhất $kChapterMinWeeks tuần. '
                  'Hiện bạn có ${progress.entries} lần, trong '
                  '${progress.weeks} tuần.',
              'Your first chapter forms once you have $kChapterMinEntries '
                  'look-backs over at least $kChapterMinWeeks weeks. So far '
                  'you have ${progress.entries}, over ${progress.weeks} '
                  'weeks.',
            ),
          ),
        // Mới nhất đứng đầu, đúng thứ tự `CHAPTERS` của script.
        for (final c in chapters.reversed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _ChapterCard(chapter: c),
          ),
      ],
    );
  }
}

class _ChapterCard extends StatelessWidget {
  const _ChapterCard({required this.chapter});

  final WrChapter chapter;

  @override
  Widget build(BuildContext context) {
    final c = chapter;
    return WrCard(
      key: Key('wr_chapters_card_${c.id}'),
      onTap: () => context.push('/wr/chapter/${c.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  wrKeepCompounds(c.label),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.textSecondary,
                  ),
                ),
              ),
              if (c.isLatest)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: WrTokens.accentCoralSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    wrKeepCompounds(tr('Đang mở', 'Open now')),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: WrTokens.accentCoral,
                    ),
                  ),
                )
              else
                Text(
                  wrKeepCompounds(tr('${c.entries} lần', '${c.entries} times')),
                  style: TextStyle(fontSize: 13, color: WrTokens.textMuted),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            wrKeepCompounds(c.range),
            style: TextStyle(
              fontFamily: 'Lora',
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 6),
          WrParagraph(
            c.lead,
            textAlign: TextAlign.start,
            style: TextStyle(
              fontSize: 15,
              color: WrTokens.textSecondary,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}
