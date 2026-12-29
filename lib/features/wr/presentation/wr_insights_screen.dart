// Màn hình Tầng 2 "Điều nhận ra" (miễn phí, sinh bằng luật + 22 mẫu viết tay,
// KHÔNG gọi AI). Giới hạn danh sách `list_max = 5` qua [WrCappedList].

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_insight_rules.dart';
import '../../../core/logic/wr_self_check_questions.dart';
import '../../../core/logic/wr_thresholds.dart';
import '../../../core/theme/wr_text.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_detail_scaffold.dart';
import '../../../core/widgets/wr_hero_header.dart';
import '../../../core/widgets/wr_list_more.dart';
import '../../../core/widgets/wr_motif.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_profile_avatar.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../insight_providers.dart';
import '../wr_providers.dart' show wrSelfCheckHistoryProvider;
import 'widgets/wr_fix_reading.dart';

class WrInsightsScreen extends ConsumerWidget {
  const WrInsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncResult = ref.watch(wrInsightsProvider);
    final statuses = ref.watch(wrInsightStatusesProvider);

    return WrDetailScaffold(
      art: WrHeroArt.understand,
      backLabel: tr('Hiểu mình', 'Understand'),
      eyebrow: tr('Hiểu mình', 'Understand'),
      title: tr('Điều nhận ra', 'Insights'),
      trailing: const WrProfileAvatar(),
      children: [
        Text(
          wrKeepCompounds(
            tr(
              'Giả thuyết chờ bạn xác nhận.',
              'Hypotheses waiting for you to confirm.',
            ),
          ),
          style: TextStyle(
            fontSize: 14.5,
            color: WrTokens.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 16),
        asyncResult.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => WrCard(
            color: WrTokens.bgSubtle,
            child: WrParagraph(
              kWrInsightFallbackText,
              textAlign: TextAlign.start,
              style: TextStyle(
                fontSize: 15,
                color: WrTokens.textSecondary,
                height: 1.55,
              ),
            ),
          ),
          data: (result) {
            if (result.insights.isEmpty) {
              final checks =
                  ref.watch(wrSelfCheckHistoryProvider).valueOrNull ?? const [];
              return _EmptyInsightsCard(
                result: result,
                legacySurvey:
                    checks.isNotEmpty && isLegacySurvey(checks.first.answers),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WrCappedList<WrInsightItem>(
                  key: const Key('wr_insights_list'),
                  items: result.insights,
                  noun: tr('điều nhận ra', 'insights'),
                  nounEn: 'insights',
                  maxVisible: kWrListMax,
                  gap: 12,
                  itemBuilder: (context, item, _) {
                    final status = statuses[item.id];
                    return WrCard(
                      key: Key('wr_insight_row_${item.id}'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 16,
                      ),
                      onTap: () => _openDetail(context, ref, item, status),
                      child: Row(
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: status == null
                                  ? WrTokens.accentCoral
                                  : status == 'yes'
                                  ? WrTokens.accentAquaText
                                  : WrTokens.textMuted,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  wrKeepCompounds(item.title),
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w600,
                                    color: WrTokens.textTitle,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  wrKeepCompounds(_statusLabel(status)),
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: WrTokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                            color: WrTokens.textMuted,
                          ),
                        ],
                      ),
                    );
                  },
                ),
                if (result.skipped.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    wrKeepCompounds(
                      tr(
                        'Còn ${result.skipped.length} khía cạnh khác chưa nói được, vì ${result.skipped.first.reason}.',
                        '${result.skipped.length} more aspects cannot be read yet because: ${result.skipped.first.reason}.',
                      ),
                    ),
                    key: const Key('wr_insights_skip_note'),
                    style: TextStyle(
                      fontSize: 13,
                      color: WrTokens.textMuted,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  static String _statusLabel(String? status) => switch (status) {
    'yes' => tr('Đã giữ lại', 'Kept'),
    'no' => tr('Chưa hẳn vậy', 'Not quite'),
    _ => tr('Chờ bạn xác nhận', 'Waiting for you'),
  };

  void _openDetail(
    BuildContext context,
    WidgetRef ref,
    WrInsightItem item,
    String? currentStatus,
  ) {
    showWrSheet<void>(
      context: context,
      label: tr('Điều nhận ra', 'Insight'),
      closeLabel: tr('Đóng', 'Close'),
      builder: (sheetCtx) => _InsightDetailBody(
        item: item,
        initialStatus: currentStatus,
        onStatusChanged: (status) => ref
            .read(wrInsightStatusesProvider.notifier)
            .setStatus(item.id, status),
        onFix: () {
          Navigator.of(sheetCtx).pop();
          showWrFixReadingSheet(context, kind: 'insight:${item.id}');
        },
      ),
    );
  }
}

class _EmptyInsightsCard extends StatelessWidget {
  const _EmptyInsightsCard({required this.result, required this.legacySurvey});

  final WrInsightGenerationResult result;

  /// Đã làm bộ 15 câu cũ: nói đúng lý do, đừng báo là chưa có khảo sát.
  final bool legacySurvey;

  @override
  Widget build(BuildContext context) {
    final needSurvey = result.surveyMissing || result.surveyStale;
    return WrCard(
      key: const Key('wr_insights_empty'),
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          const WrMotif(kind: WrMotifKind.arcs, small: true),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WrEyebrow(
                  tr('Chưa nói được gì ở đây', 'Nothing to say here yet'),
                ),
                const SizedBox(height: 8),
                // Chừa chỗ cho vòng cung góc phải, không để chạm vào chữ.
                Padding(
                  padding: const EdgeInsets.only(right: 44),
                  child: WrParagraph(
                    legacySurvey
                        ? '${tr('Phần này đọc từ hai nguồn cùng lúc: những lần bạn nhìn lại, và khảo sát điều kiện làm việc.', 'This part reads from two sources together: your look-backs and the conditions survey.')} $kSurveySetChangedNote'
                        : tr(
                            'Phần này đọc từ hai nguồn cùng lúc: những lần bạn nhìn lại, và '
                                'khảo sát điều kiện làm việc. Hiện ${result.emptyStateReason}.',
                            'This part reads from two sources together: your look-backs and '
                                'the conditions survey. Right now: ${result.emptyStateReason}.',
                          ),
                    textAlign: TextAlign.start,
                    style: TextStyle(
                      fontSize: 15,
                      color: WrTokens.textSecondary,
                      height: 1.55,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  wrKeepCompounds(
                    tr(
                      'Những ghi nhận của bạn vẫn được giữ đầy đủ. Khi đủ dữ liệu thì '
                          'phần này tự hiện ra.',
                      'All your notes are kept safely. This will appear once there '
                          'is enough data.',
                    ),
                  ),
                  style: TextStyle(
                    fontSize: 13,
                    color: WrTokens.textMuted,
                    height: 1.5,
                  ),
                ),
                if (needSurvey) ...[
                  const SizedBox(height: 14),
                  WrPillButton(
                    key: const Key('wr_insights_take_survey'),
                    variant: WrPillVariant.coral,
                    label: legacySurvey
                        ? kSurveyTakeNewSet
                        : tr(
                            'Làm khảo sát điều kiện',
                            'Take the conditions survey',
                          ),
                    onPressed: () {
                      final router = GoRouter.maybeOf(context);
                      router?.push('/wr/self-check');
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightDetailBody extends StatefulWidget {
  const _InsightDetailBody({
    required this.item,
    required this.initialStatus,
    required this.onStatusChanged,
    required this.onFix,
  });

  final WrInsightItem item;
  final String? initialStatus;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback onFix;

  @override
  State<_InsightDetailBody> createState() => _InsightDetailBodyState();
}

class _InsightDetailBodyState extends State<_InsightDetailBody> {
  late String? _status = widget.initialStatus;

  @override
  Widget build(BuildContext context) {
    final evidenceCount = widget.item.evidenceEpisodeIds.length;
    return Column(
      key: Key('wr_insight_detail_${widget.item.id}'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          wrKeepCompounds(widget.item.title),
          style: TextStyle(
            fontFamily: WrText.serifFamily,
            fontSize: 21,
            fontWeight: FontWeight.w600,
            color: WrTokens.textTitle,
            height: 1.35,
          ),
        ),
        if (widget.item.body.isNotEmpty) ...[
          const SizedBox(height: 10),
          WrParagraph(
            widget.item.body,
            textAlign: TextAlign.start,
            style: TextStyle(
              fontSize: 15,
              color: WrTokens.textSecondary,
              height: 1.6,
            ),
          ),
        ],
        if (evidenceCount > 0) ...[
          const SizedBox(height: 14),
          WrCard(
            color: WrTokens.bgSubtle,
            child: Text(
              wrKeepCompounds(
                tr(
                  'Dựa trên $evidenceCount ghi nhận hợp lệ trong $kWrRepeatWindowDays ngày qua.',
                  'Based on $evidenceCount valid notes in the past $kWrRepeatWindowDays days.',
                ),
              ),
              style: TextStyle(fontSize: 13.5, color: WrTokens.textSecondary),
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (_status == null) ...[
          WrPillButton(
            key: const Key('wr_insight_keep'),
            variant: WrPillVariant.coral,
            label: tr('Giữ vào Hành trình', 'Keep in Journey'),
            onPressed: () {
              setState(() => _status = 'yes');
              widget.onStatusChanged('yes');
            },
          ),
          const SizedBox(height: 6),
          Center(
            child: TextButton(
              key: const Key('wr_insight_disagree'),
              onPressed: () {
                setState(() => _status = 'no');
                widget.onStatusChanged('no');
                widget.onFix();
              },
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
        ] else if (_status == 'yes') ...[
          WrCard(
            color: WrTokens.accentAquaSoft,
            child: Text(
              wrKeepCompounds(
                tr('Đã lưu vào Hành trình.', 'Saved to your Journey.'),
              ),
              style: TextStyle(
                fontSize: 14.5,
                color: WrTokens.textTitle,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ] else ...[
          WrCard(
            color: WrTokens.bgSubtle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  wrKeepCompounds(
                    tr(
                      'Đã ghi nhận. Đọc lại sau $kWrRereadAfterDisagree lần nhìn lại nữa.',
                      'Noted. This will be revisited after $kWrRereadAfterDisagree more look-backs.',
                    ),
                  ),
                  style: TextStyle(
                    fontSize: 14,
                    color: WrTokens.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: widget.onFix,
                    child: Text(
                      wrKeepCompounds(
                        tr('Nói rõ chỗ chưa đúng', 'Say what felt off'),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
