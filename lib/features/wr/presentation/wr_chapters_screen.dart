// Nhìn lại dòng thời gian, theo chặng — mở từ Hành trình (mockup v574
// `chapterBody`).
//
// Khách chốt 21/12/2026: thẻ "Hành trình theo chặng" và thẻ "Nhìn lại dòng thời
// gian" cùng nói một việc nên gộp làm một màn. Chặng tính từ Episode thật
// (`wr_chapters.dart`), đủ bốn trạng thái của `rules/chapters.json`: chưa có ghi
// nhận, đang tích luỹ, một chặng, nhiều chặng.
//
// Khách chốt 22/12/2026: cả màn này là Premium (thay cho changelog 21/12 của gói
// đặc tả). Bản miễn phí thấy thẻ khoá; chưa đủ ghi nhận thì thấy thêm tiến độ.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_career_memory_rules.dart'
    show isRejectedLabelEpisode;
import '../../../core/logic/wr_chapters.dart';
import '../../../core/logic/wr_entitlement.dart';
import '../../../core/logic/wr_gap_matrix.dart' show kWrDimensionQuestion;
import '../../../core/logic/wr_thresholds.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_detail_scaffold.dart';
import '../../../core/widgets/wr_empty_card.dart';
import '../../../core/widgets/wr_hero_header.dart';
import '../../../core/widgets/wr_list_more.dart';
import '../../../core/widgets/wr_motif.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_premium_lock.dart' show WrPremiumBadge;
import '../../../core/widgets/wr_small_button.dart';
import '../label_providers.dart';
import '../wr_providers.dart';

class WrChaptersScreen extends ConsumerWidget {
  const WrChaptersScreen({super.key, this.onFixRequested});

  /// Gọi khi người dùng bấm "Chưa đúng lắm" để mở tấm sửa đầu vào dùng chung.
  final VoidCallback? onFixRequested;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rawEpisodes =
        ref.watch(wrEpisodeHistoryProvider).valueOrNull ?? const [];
    final rejectedIds = ref.watch(wrLabelStateProvider).rejectedIds;
    final episodes = [
      for (final e in rawEpisodes)
        if (!isRejectedLabelEpisode(e, rejectedIds: rejectedIds)) e,
    ];
    final situations = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
    final labels = {for (final s in situations) s.code: s.text};
    final chapters = buildChapters(
      episodes,
      labels: labels,
      dimensions: chapterDimensions(situations),
      now: DateTime.now(),
    );
    final progress = chapterProgress(episodes, labels: labels);
    // Đang tải quyền thì chưa hiện bản đọc lẫn thẻ khoá, để người đã mua không
    // thấy thẻ khoá nháy lên. Tải lỗi thì coi như bản miễn phí.
    final entitlement = ref.watch(wrEntitlementProvider);
    final premium =
        entitlement.valueOrNull?.canUseFeature(
          WrPremiumFeature.selfCheckDeepDive,
        ) ??
        false;
    final locked = !premium && (entitlement.hasValue || entitlement.hasError);

    return WrDetailScaffold(
      art: WrHeroArt.grow,
      backLabel: tr('Hành trình', 'Journey'),
      eyebrow: '',
      title: tr('Nhìn lại dòng thời gian', 'Looking back along the timeline'),
      children: [
        Text(
          wrKeepCompounds(
            tr(
              'Những điều bạn chú ý đang dịch chuyển qua từng chặng.',
              'How what you notice shifts from chapter to chapter.',
            ),
          ),
          style: _para,
        ),
        const SizedBox(height: 18),
        if (locked) ...[
          const _LockedCard(key: Key('wr_chapters_locked')),
        ] else if (premium && chapters.isNotEmpty) ...[
          Text(
            wrKeepCompounds(
              chapters.length > 1
                  ? tr(
                      'Những gì bạn ghi lại đã đổi chỗ so với chặng trước. Dưới đây là chỗ đổi rõ nhất.',
                      'What you write down has shifted since the last chapter. Here is where it shows most.',
                    )
                  : tr(
                      'Đây là chặng đầu tiên, tính từ ghi nhận đầu tiên của bạn.',
                      'This is your first chapter, counted from your first entry.',
                    ),
            ),
            key: const Key('wr_chapters_lead'),
            style: _title,
          ),
          const SizedBox(height: 14),
          // Mới nhất đứng đầu, tối đa 5 thẻ.
          WrCappedList<WrChapter>(
            items: chapters.reversed.toList(),
            noun: 'chặng',
            nounEn: 'chapters',
            itemBuilder: (context, c, _) => _ChapterCard(
              chapter: c,
              topSituation: chapterTopSituation(c, labels),
            ),
          ),
          const SizedBox(height: 18),
          _TimelineFeedback(
            chapters: chapters.length,
            looked: episodes.length,
            onFixRequested: onFixRequested,
          ),
        ] else if (premium && chapters.isEmpty && progress.entries == 0) ...[
          WrEmptyCard(
            key: const Key('wr_chapters_empty'),
            eyebrow: tr('Chưa có chặng nào', 'No chapter yet'),
            body: tr(
              'Chặng hình thành từ chính những lần bạn nhìn lại. Khi đã đủ ghi nhận trải qua một quãng thời gian, phần này mở ra để bạn thấy điều bạn chú ý đã đổi hướng ra sao.',
              'Chapters form from your own look-backs. Once there are enough entries across a stretch of time, this part opens to show how what you notice has changed direction.',
            ),
          ),
          const SizedBox(height: 14),
          WrSmallButton(
            key: const Key('wr_chapters_record'),
            kind: WrSmallButtonKind.primary,
            label: tr('Ghi lại một điều hôm nay', 'Record something today'),
            onTap: () => context.go('/home'),
          ),
        ] else if (premium && chapters.isEmpty)
          _AccumulatingCard(entries: progress.entries, weeks: progress.weeks),
        if (chapters.isNotEmpty && premium) ...[
          const SizedBox(height: 16),
          Text(
            wrKeepCompounds(
              tr(
                'Chặng mở khi bạn có $kChapterMinEntries ghi nhận hợp lệ trải tối thiểu $kChapterMinWeeks tuần. Chặng chuyển khi nhóm điều kiện bạn chú ý nhiều nhất đổi hướng và giữ như vậy qua $kChapterSwitchConsecutive ghi nhận liên tiếp.',
                'A chapter opens once you have $kChapterMinEntries valid entries spread over at least $kChapterMinWeeks weeks. It changes when the group you notice most shifts and stays that way for $kChapterSwitchConsecutive entries in a row.',
              ),
            ),
            key: const Key('wr_chapters_rule_note'),
            style: _tiny,
          ),
        ],
        if (episodes.isNotEmpty && premium) ...[
          const SizedBox(height: 14),
          WrSmallButton(
            key: const Key('wr_chapters_narrative'),
            kind: WrSmallButtonKind.ghost,
            label: tr('Đọc bài diễn giải gần đây', 'Read the recent narrative'),
            onTap: () => context.push('/wr/journey/narrative'),
          ),
        ],
      ],
    );
  }
}

TextStyle get _para =>
    TextStyle(fontSize: 15, color: WrTokens.textSecondary, height: 1.55);

TextStyle get _tiny =>
    TextStyle(fontSize: 13, color: WrTokens.textMuted, height: 1.55);

/// Bản miễn phí: nói phần này làm gì và lối mở khoá (bản mẫu v586
/// `chapterBody`).
class _LockedCard extends StatelessWidget {
  const _LockedCard({super.key});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return Container(
      decoration: BoxDecoration(
        color: WrTokens.bgCard,
        borderRadius: radius,
        border: Border.all(color: WrTokens.borderControl),
        boxShadow: WrTokens.shadowCard,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            const WrMotif(small: true),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: WrEyebrow(tr('Chưa mở khoá', 'Locked'))),
                      const WrPremiumBadge(),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(right: 56),
                    child: Text(
                      wrKeepCompounds(
                        tr(
                          'Phần này chia hành trình của bạn thành từng chặng, chỉ ra điều mới nổi lên và điều đã thôi quay lại giữa các chặng, rồi đọc cả chặng thành một đoạn liền mạch.',
                          'This splits your journey into chapters, points out what has surfaced and what has stopped coming back between chapters, and reads each chapter as a single thread.',
                        ),
                      ),
                      style: _para,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    wrKeepCompounds(
                      tr(
                        'Những ghi nhận của bạn vẫn được giữ đầy đủ. Mở khoá lúc nào thì đọc được từ ghi nhận đầu tiên.',
                        'Your entries are all kept. Whenever you unlock, you can read from the very first one.',
                      ),
                    ),
                    style: _tiny,
                  ),
                  const SizedBox(height: 14),
                  WrSmallButton(
                    key: const Key('wr_chapters_unlock'),
                    label: tr('Mở khoá Premium', 'Unlock Premium'),
                    onTap: () => context.push('/wr/paywall?trigger=sca_deep'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Đang tích luỹ: hai thanh tiến độ, cần đủ cả hai.
class _AccumulatingCard extends StatelessWidget {
  const _AccumulatingCard({required this.entries, required this.weeks});

  final int entries;
  final int weeks;

  @override
  Widget build(BuildContext context) {
    final needE = kChapterMinEntries - entries;
    final needW = kChapterMinWeeks - weeks;

    Widget bar(String label, int have, int need, String text) => Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  wrKeepCompounds(label),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.textTitle,
                  ),
                ),
              ),
              Text(wrKeepCompounds(text), style: _tiny),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (have / need).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: WrTokens.bgSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(WrTokens.accentNavy),
            ),
          ),
        ],
      ),
    );

    return WrCard(
      key: const Key('wr_chapters_accumulating'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WrEyebrow(tr('Đang tích luỹ', 'Building up')),
          const SizedBox(height: 6),
          Text(
            wrKeepCompounds(
              tr(
                'Chặng đầu tiên chưa mở',
                'Your first chapter is not open yet',
              ),
            ),
            style: _title,
          ),
          const SizedBox(height: 6),
          Text(
            wrKeepCompounds(
              tr(
                'Bạn đã có ghi nhận, nhưng chưa đủ để đọc thành một chặng. Hai điều kiện dưới đây cần đủ cả hai.',
                'You have entries, but not enough to read as a chapter. Both conditions below need to be met.',
              ),
            ),
            style: _para,
          ),
          bar(
            tr('Ghi nhận hợp lệ', 'Valid entries'),
            entries,
            kChapterMinEntries,
            tr(
              '$entries trên $kChapterMinEntries',
              '$entries of $kChapterMinEntries',
            ),
          ),
          bar(
            tr('Quãng thời gian', 'Time span'),
            weeks,
            kChapterMinWeeks,
            tr(
              '$weeks tuần trên $kChapterMinWeeks tuần',
              '$weeks weeks of $kChapterMinWeeks weeks',
            ),
          ),
          if (needE > 0 || needW > 0) ...[
            const SizedBox(height: 12),
            Text(
              wrKeepCompounds(
                [
                  if (needE > 0)
                    tr('Còn $needE ghi nhận nữa.', '$needE entries to go.'),
                  if (needW > 0)
                    tr('Còn $needW tuần nữa.', '$needW weeks to go.'),
                ].join(' '),
              ),
              style: _tiny,
            ),
          ],
        ],
      ),
    );
  }
}

TextStyle get _title => TextStyle(
  fontFamily: 'Lora',
  fontSize: 17,
  fontWeight: FontWeight.w600,
  color: WrTokens.textTitle,
  height: 1.35,
);

/// Một chặng: nói chặng của người dùng là gì, không giải thích cơ chế (L-44).
class _ChapterCard extends StatelessWidget {
  const _ChapterCard({required this.chapter, required this.topSituation});

  final WrChapter chapter;
  final String? topSituation;

  @override
  Widget build(BuildContext context) {
    final c = chapter;
    final group = chapterGroupName(c);
    return WrCard(
      key: Key('wr_chapters_card_${c.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: WrEyebrow(
                  c.isLatest
                      ? tr(
                          '${c.label} · đang ở đây',
                          '${c.label} · you are here',
                        )
                      : c.label,
                ),
              ),
              Text(
                wrKeepCompounds(
                  tr('${c.entries} ghi nhận', '${c.entries} entries'),
                ),
                style: _tiny,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(wrKeepCompounds(group ?? c.range), style: _title),
          if (group != null) ...[
            const SizedBox(height: 2),
            Text(wrKeepCompounds(c.range), style: _tiny),
          ],
          if (kWrDimensionQuestion[c.dominant] case final q?) ...[
            const SizedBox(height: 10),
            Text(wrKeepCompounds(q), style: _para),
          ],
          if (topSituation != null) ...[
            const SizedBox(height: 2),
            Text(
              wrKeepCompounds(
                tr(
                  'Quay lại nhiều nhất: “$topSituation”',
                  'Comes back most: “$topSituation”',
                ),
              ),
              key: Key('wr_chapters_top_${c.id}'),
              style: _para,
            ),
          ],
          if (c.rose case final r?)
            _ShiftLine(
              key: Key('wr_chapters_rose_${c.id}'),
              label: tr('Mới nổi lên', 'Newly surfaced'),
              text: switch (r.previousCount) {
                null => tr(
                  '${r.title} · ${r.count} lần',
                  '${r.title} · ${r.count} times',
                ),
                0 => tr(
                  '${r.title} · ${r.count} lần, chặng trước chưa có',
                  '${r.title} · ${r.count} times, none in the last chapter',
                ),
                final was => tr(
                  '${r.title} · ${r.count} lần, chặng trước $was lần',
                  '${r.title} · ${r.count} times, $was in the last chapter',
                ),
              },
            ),
          if (c.faded case final f?)
            _ShiftLine(
              key: Key('wr_chapters_faded_${c.id}'),
              label: tr('Thôi quay lại', 'Stopped returning'),
              text: f.count > 0
                  ? tr(
                      '${f.title} · còn ${f.count} lần, chặng trước ${f.previousCount} lần',
                      '${f.title} · ${f.count} times, ${f.previousCount} in the last chapter',
                    )
                  : tr(
                      '${f.title} · chặng này chưa nhắc lại, chặng trước ${f.previousCount} lần',
                      '${f.title} · not mentioned here, ${f.previousCount} in the last chapter',
                    ),
            ),
          if (c.steady case final s?)
            _ShiftLine(
              key: Key('wr_chapters_steady_${c.id}'),
              label: tr('Vẫn giữ', 'Still there'),
              text: s.count == s.previousCount
                  ? tr(
                      '${s.title} · ${s.count} lần ở cả hai chặng',
                      '${s.title} · ${s.count} times in both chapters',
                    )
                  : tr(
                      '${s.title} · ${s.count} lần, chặng trước ${s.previousCount} lần',
                      '${s.title} · ${s.count} times, ${s.previousCount} in the last chapter',
                    ),
            ),
          if (c.faded != null) ...[
            const SizedBox(height: 10),
            Text(
              wrKeepCompounds(
                tr(
                  'Ít nhắc tới hơn chưa chắc là chuyện đã xong. Có thể nhịp việc đã đổi, hoặc dạo này bạn ít để tâm tới nó hơn.',
                  'Coming up less does not mean it is settled. Work may have shifted, or you may be paying it less attention lately.',
                ),
              ),
              style: _tiny,
            ),
          ],
        ],
      ),
    );
  }
}

/// Một dòng so với chặng trước: nhãn đậm, dưới là chuyện kèm số lần.
class _ShiftLine extends StatelessWidget {
  const _ShiftLine({super.key, required this.label, required this.text});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          wrKeepCompounds(label),
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: WrTokens.textTitle,
          ),
        ),
        const SizedBox(height: 2),
        Text(wrKeepCompounds(text), style: _para),
      ],
    ),
  );
}

/// Câu hỏi cuối màn. Trả lời nhớ theo số chặng: có chặng mới thì hỏi lại.
/// "Chưa đúng lắm" thì hỏi lại sau [kWrRereadAfterDisagree] lần nhìn lại.
class _TimelineFeedback extends ConsumerStatefulWidget {
  const _TimelineFeedback({
    required this.chapters,
    required this.looked,
    this.onFixRequested,
  });

  final int chapters;
  final int looked;
  final VoidCallback? onFixRequested;

  @override
  ConsumerState<_TimelineFeedback> createState() => _TimelineFeedbackState();
}

class _TimelineFeedbackState extends ConsumerState<_TimelineFeedback> {
  String? _answer;

  String get _key =>
      'wr_timeline_feedback_${ref.read(currentUserIdProvider)}_${widget.chapters}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_TimelineFeedback old) {
    super.didUpdateWidget(old);
    if (old.chapters != widget.chapters || old.looked != widget.looked) _load();
  }

  Future<void> _load() async {
    final sp = await SharedPreferences.getInstance();
    final v = sp.getString(_key);
    final at = sp.getInt('${_key}_at') ?? widget.looked;
    final again = v == 'no' && widget.looked - at >= kWrRereadAfterDisagree;
    if (mounted) setState(() => _answer = again ? null : v);
  }

  Future<void> _save(String v) async {
    setState(() => _answer = v);
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_key, v);
    await sp.setInt('${_key}_at', widget.looked);
  }

  @override
  Widget build(BuildContext context) {
    final a = _answer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          wrKeepCompounds(
            tr(
              'Những dịch chuyển này có phản ánh đúng cách bạn đang nhìn nhận công việc không?',
              'Do these shifts reflect how you see your work right now?',
            ),
          ),
          style: _para,
        ),
        const SizedBox(height: 12),
        if (a != null)
          Container(
            key: Key('wr_chapters_feedback_$a'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: WrTokens.bgSubtle,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              wrKeepCompounds(
                a == 'yes'
                    ? tr(
                        'Đã ghi nhận. Lần đọc sau sẽ bắt đầu từ đây.',
                        'Noted. The next reading will start from here.',
                      )
                    : tr(
                        'Đã ghi nhận. Bản đọc này được giữ nguyên và đọc lại sau $kWrRereadAfterDisagree lần nhìn lại nữa.',
                        'Noted. This reading is kept as is and read again after $kWrRereadAfterDisagree more look-backs.',
                      ),
              ),
              style: _para,
            ),
          )
        else
          Row(
            children: [
              Expanded(
                child: WrSmallButton(
                  key: const Key('wr_chapters_agree'),
                  kind: WrSmallButtonKind.ghost,
                  label: tr('Đúng với mình', 'Fits me'),
                  onTap: () => _save('yes'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: WrSmallButton(
                  key: const Key('wr_chapters_not_quite'),
                  kind: WrSmallButtonKind.ghost,
                  label: tr('Chưa đúng lắm', 'Not quite'),
                  onTap: () {
                    _save('no');
                    widget.onFixRequested?.call();
                  },
                ),
              ),
            ],
          ),
      ],
    );
  }
}
