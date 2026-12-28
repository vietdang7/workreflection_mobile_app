// Chi tiết một điểm lặp lại — màn riêng, mở từ Điểm lặp lại (ảnh 09).
//
// Ranh giới Free/Premium được giữ nguyên:
//   • Free thấy: đã gặp bao nhiêu lần, các ghi chép thuộc về nó, xác nhận phù hợp.
//   • Premium thấy thêm: diễn giải đứng sau sự lặp lại đó
//     (WrPremiumFeature.patternAdvanced), và chỉ khi đủ ngưỡng [kInsightThreshold].

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/wr_reading_feedback_repository.dart';
import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_entitlement.dart';
import '../../../core/logic/wr_flow_error.dart';
import '../../../core/logic/wr_repeated_situations.dart';
import '../../../core/logic/wr_thresholds.dart';
import '../../../core/models/wr_episode.dart';
import '../../../core/models/wr_intelligence.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/wr_app_background.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_hero_header.dart';
import '../../../core/widgets/wr_list_more.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_pill_back.dart';
import '../../../core/widgets/wr_premium_lock.dart';
import '../../../core/widgets/wr_profile_avatar.dart';
import '../label_providers.dart';
import '../story_practice_service.dart';
import '../wr_providers.dart';
import 'widgets/wr_fix_reading.dart';
import 'wr_discover_screen.dart' show kInsightThreshold, situationLabel;

String? _dayOf(ReflectionEpisode e) {
  final at = (e.closedAt ?? e.updatedAt ?? e.openedAt)?.toLocal();
  if (at == null) return null;
  return '${at.day.toString().padLeft(2, '0')}/'
      '${at.month.toString().padLeft(2, '0')}/${at.year}';
}

String _relativeOrDay(ReflectionEpisode e) {
  final at = (e.closedAt ?? e.updatedAt ?? e.openedAt)?.toLocal();
  if (at == null) return '';
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(at.year, at.month, at.day);
  final diff = today.difference(target).inDays;
  if (diff == 0) return tr('Hôm nay', 'Today');
  if (diff == 1) return tr('Hôm qua', 'Yesterday');
  if (diff > 1 && diff < 30) {
    return tr('$diff ngày trước', '$diff days ago');
  }
  return _dayOf(e) ?? '';
}

class WrPatternDetailScreen extends ConsumerWidget {
  const WrPatternDetailScreen({super.key, required this.situationCode});

  final String situationCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final situations = ref.watch(wrSituationsProvider).valueOrNull ?? const [];
    final episodes = ref.watch(wrValidNeedEpisodesProvider);
    final entitlement =
        ref.watch(wrEntitlementProvider).valueOrNull ??
        WrEntitlement(plan: WrPlan.free);
    final narratives =
        ref.watch(wrPatternNarrativesProvider).valueOrNull ?? const [];

    final label = situationLabel(situations, situationCode);
    // Danh sách và con số lấy cùng một tập. Không có lần nào trong 30 ngày thì
    // vẫn liệt kê những lần cũ hơn, nhưng không gọi chúng là "trong 30 ngày".
    final inWindow = [
      for (final e in episodesInRepeatWindow(episodes, now: DateTime.now()))
        if (e.situationCode == situationCode) e,
    ];
    final related = inWindow.isNotEmpty
        ? inWindow
        : episodesForSituation(episodes, situationCode);
    final count = related.length;
    final hasEnoughData = count >= kInsightThreshold;
    final canRead = entitlement.canUseFeature(WrPremiumFeature.patternAdvanced);
    final topPad = MediaQuery.paddingOf(context).top;

    final signalLine = switch (count) {
      0 => tr('Chưa có ghi nhận', 'No records yet'),
      _ when inWindow.isEmpty => tr('$count ghi nhận', '$count records'),
      1 => tr('Tín hiệu mới', 'New signal'),
      _ => tr(
        '$count lần trong $kWrRepeatWindowDays ngày qua',
        '$count times in the past $kWrRepeatWindowDays days',
      ),
    };

    return WrAppBackground(
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 140 + topPad,
            child: WrHeroBackdrop(
              asset: WrHeroArt.understand.asset,
              landscapeTint: true,
              compact: true,
            ),
          ),
          Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              scrolledUnderElevation: 0,
              elevation: 0,
              automaticallyImplyLeading: false,
              titleSpacing: 20,
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: WrPillBack(
                      label: tr('Điểm lặp lại', 'Patterns'),
                      onTap: () {
                        final router = GoRouter.maybeOf(context);
                        if (router != null && router.canPop()) {
                          router.pop();
                        } else if (router != null) {
                          router.go('/wr/patterns');
                        } else {
                          Navigator.of(context).maybePop();
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  const WrProfileAvatar(),
                ],
              ),
            ),
            body: SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                children: [
                  Text(
                    wrKeepCompounds(signalLine),
                    style: TextStyle(
                      fontSize: 13.5,
                      color: WrTokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  WrParagraph(
                    label,
                    style: TextStyle(
                      fontFamily: 'Lora',
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      color: WrTokens.textTitle,
                      height: 1.3,
                    ),
                    textAlign: TextAlign.start,
                  ),
                  const SizedBox(height: 18),

                  // ── Từ ghi chép của bạn ──────────────────────────────────
                  WrCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        WrEyebrow(tr('Từ ghi chép của bạn', 'From your notes')),
                        const SizedBox(height: 12),
                        if (related.isEmpty)
                          WrParagraph(
                            tr(
                              'Chưa có lần nhìn lại nào gắn với điều này.',
                              'No look-backs tied to this yet.',
                            ),
                            textAlign: TextAlign.start,
                            style: TextStyle(
                              fontSize: 15,
                              color: WrTokens.textSecondary,
                              height: 1.55,
                            ),
                          )
                        else
                          WrCappedList<ReflectionEpisode>(
                            items: related,
                            noun: tr('ghi nhận', 'notes'),
                            nounEn: 'notes',
                            maxVisible: kWrListMax,
                            gap: 10,
                            itemBuilder: (context, episode, idx) =>
                                _EpisodeNoteRow(
                                  episode: episode,
                                  showDivider: idx > 0,
                                ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  // ── Xác nhận phù hợp (ảnh 09) ────────────────────────────
                  if (count > 1)
                    _PatternConfirmBlock(
                      key: ValueKey('confirm_$situationCode'),
                      situationCode: situationCode,
                      episodes: related,
                    ),

                  const SizedBox(height: 22),

                  // ── Diễn giải (Premium, đủ ngưỡng) ───────────────────────
                  WrEyebrow(
                    tr(
                      'ĐIỀU ĐỨNG SAU SỰ LẶP LẠI',
                      'WHAT SITS BEHIND THE REPETITION',
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (!hasEnoughData)
                    WrCard(
                      color: WrTokens.bgSubtle,
                      child: WrParagraph(
                        tr(
                          'Cần thêm ${kInsightThreshold - count} lần nữa để hệ '
                              'thống đủ dữ liệu đọc ra điều đứng sau.',
                          '${kInsightThreshold - count} more and there is enough '
                              'to read what sits behind it.',
                        ),
                        key: const Key('wr_pattern_not_enough_data'),
                        textAlign: TextAlign.start,
                        style: TextStyle(
                          fontSize: 15,
                          color: WrTokens.textSecondary,
                          height: 1.55,
                        ),
                      ),
                    )
                  else if (!canRead)
                    WrPremiumLock(
                      key: const Key('wr_pattern_premium_lock'),
                      description: tr(
                        'Bản đầy đủ đọc ra nguyên nhân sâu đứng sau điều lặp lại '
                            'này, và điều gì đang dần thay đổi trong bạn.',
                        'The full version reads the deeper cause behind what '
                            'keeps coming back, and what is slowly changing in '
                            'you.',
                      ),
                      ctaLabel: tr('Mở phần diễn giải', 'Open the reading'),
                      paywallTrigger: 'pattern_advanced',
                    )
                  else
                    WrCard(
                      child: WrParagraph(
                        currentLocaleNarrative(narratives)?.narrative ??
                            tr(
                              'Hệ thống đang tổng hợp phần diễn giải cho điều này.',
                              'The reading for this is being put together.',
                            ),
                        key: const Key('wr_pattern_narrative'),
                        textAlign: TextAlign.start,
                        style: TextStyle(
                          fontSize: 15,
                          color: WrTokens.textPrimary,
                          height: 1.6,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EpisodeNoteRow extends StatelessWidget {
  const _EpisodeNoteRow({required this.episode, required this.showDivider});

  final ReflectionEpisode episode;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final note = episode.notes[ReflectionPattern.explore.dbValue]?.trim();
    final quoteText = (note != null && note.isNotEmpty)
        ? '“$note”'
        : episode.humanMoment.label;
    final day = _relativeOrDay(episode);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showDivider) ...[
          Divider(height: 1, color: WrTokens.divider),
          const SizedBox(height: 10),
        ],
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: episode.id == null
              ? null
              : () => context.push('/wr/episode/${episode.id}'),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (day.isNotEmpty) ...[
                        Text(
                          wrKeepCompounds(day),
                          style: TextStyle(
                            fontSize: 13,
                            color: WrTokens.textMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                      WrParagraph(
                        quoteText,
                        textAlign: TextAlign.start,
                        style: TextStyle(
                          fontSize: 15,
                          color: WrTokens.textPrimary,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (episode.id != null) ...[
                  const SizedBox(width: 10),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: WrTokens.textMuted,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// "Điều này có đúng với bạn không?" (bản mẫu v574 `repDetail`). Câu trả lời
/// được lưu lại. "Đúng với mình" mở lối đưa thành chủ đề thực hành; "Chưa hẳn
/// vậy" thì hỏi lại sau [kWrRereadAfterDisagree] lần ghi chép nữa.
class _PatternConfirmBlock extends ConsumerStatefulWidget {
  const _PatternConfirmBlock({
    super.key,
    required this.situationCode,
    required this.episodes,
  });

  final String situationCode;

  /// Các ghi nhận của điểm lặp lại này, mới nhất trước.
  final List<ReflectionEpisode> episodes;

  @override
  ConsumerState<_PatternConfirmBlock> createState() =>
      _PatternConfirmBlockState();
}

class _PatternConfirmBlockState extends ConsumerState<_PatternConfirmBlock> {
  /// Câu vừa bấm ở lượt này, hiện ngay không chờ máy chủ.
  bool? _answered;
  bool _busy = false;
  String? _error;

  Future<void> _answer(bool match) async {
    setState(() {
      _answered = match;
      _error = null;
    });
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    try {
      await ref
          .read(wrReadingFeedbackRepositoryProvider)
          .insert(
            userId: userId,
            kind: patternReadingKind(widget.situationCode),
            readingKey: widget.situationCode,
            reading: {'count': widget.episodes.length},
            match: match,
          );
      ref.invalidate(wrPatternFeedbackProvider(widget.situationCode));
    } catch (e, s) {
      logFlowError('patternFeedback', e, s);
      if (mounted) {
        setState(() {
          _answered = null;
          _error = tr('Chưa lưu được. Thử lại.', 'Could not save. Try again.');
        });
      }
    }
  }

  Future<void> _toPractice() async {
    if (_busy) return;
    final router = GoRouter.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Lần gần nhất có chọn phép thử thì mang theo phép thử đó.
      final from =
          widget.episodes
              .where((e) => e.tinyAction?.trim().isNotEmpty ?? false)
              .firstOrNull ??
          widget.episodes.first;
      final themeId = await startPracticeFromStory(ref, from);
      if (!mounted) return;
      if (themeId == null) {
        router.push('/wr/paywall?trigger=practice_limit');
      } else {
        openPracticeThemeInGrowth(router, themeId);
      }
    } catch (e, s) {
      logFlowError('patternToPractice', e, s);
      if (mounted) {
        setState(
          () => _error = tr(
            'Chưa đưa được vào thực hành. Bạn thử lại nhé.',
            'Could not add it to practice. Please try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool? _verdict() {
    if (_answered != null) return _answered;
    final fb = ref
        .watch(wrPatternFeedbackProvider(widget.situationCode))
        .valueOrNull;
    if (fb == null || fb.match) return fb?.match;
    final since = (ref.watch(wrEpisodeHistoryProvider).valueOrNull ?? const [])
        .where((e) => e.openedAt?.isAfter(fb.createdAt) ?? false)
        .length;
    return since < kWrRereadAfterDisagree ? false : null;
  }

  @override
  Widget build(BuildContext context) {
    final verdict = _verdict();
    final body = TextStyle(
      fontSize: 15,
      color: WrTokens.textSecondary,
      height: 1.55,
    );
    final error = _error == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              wrKeepCompounds(_error!),
              style: TextStyle(fontSize: 13, color: WrTokens.accentCoral),
            ),
          );

    if (verdict == true) {
      return WrCard(
        key: const Key('wr_pattern_agreed'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WrParagraph(
              tr(
                'Đây có thể là chỗ đáng thử một cách khác.',
                'This may be a place worth trying a different way.',
              ),
              textAlign: TextAlign.start,
              style: body,
            ),
            const SizedBox(height: 12),
            WrPillButton(
              key: const Key('wr_pattern_to_practice'),
              variant: WrPillVariant.coral,
              label: tr(
                'Đưa phép thử vào Phát triển',
                'Take the experiment to Develop',
              ),
              isLoading: _busy,
              onPressed: _toPractice,
            ),
            ?error,
          ],
        ),
      );
    }

    if (verdict == false) {
      return WrCard(
        key: const Key('wr_pattern_disagreed'),
        color: WrTokens.bgSubtle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WrParagraph(
              tr(
                'Đã ghi nhận góc nhìn của bạn. Quan sát này sẽ được đọc lại sau '
                    '$kWrRereadAfterDisagree lần nhìn lại nữa.',
                'Your view has been noted. This observation will be revisited '
                    'after $kWrRereadAfterDisagree more look-backs.',
              ),
              textAlign: TextAlign.start,
              style: body,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: const Key('wr_pattern_fix_reading'),
                onPressed: () => showWrFixReadingSheet(
                  context,
                  kind: patternReadingKind(widget.situationCode),
                ),
                child: Text(
                  wrKeepCompounds(
                    tr('Nói rõ chỗ chưa đúng', 'Say what felt off'),
                  ),
                  style: TextStyle(
                    fontSize: 14.5,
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          wrKeepCompounds(
            tr(
              'Điều này có đúng với bạn không?',
              'Does this ring true for you?',
            ),
          ),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: WrTokens.textTitle,
          ),
        ),
        const SizedBox(height: 12),
        WrPillButton(
          key: const Key('wr_pattern_agree'),
          variant: WrPillVariant.coral,
          label: tr('Đúng với mình', 'That is me'),
          onPressed: () => _answer(true),
        ),
        const SizedBox(height: 6),
        Center(
          child: TextButton(
            key: const Key('wr_pattern_disagree'),
            onPressed: () => _answer(false),
            child: Text(
              wrKeepCompounds(tr('Chưa hẳn vậy', 'Not quite')),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: WrTokens.accentNavy,
              ),
            ),
          ),
        ),
        ?error,
      ],
    );
  }
}
