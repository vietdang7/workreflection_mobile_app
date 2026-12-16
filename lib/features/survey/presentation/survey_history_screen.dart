import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/models/survey_models.dart';
import '../../../core/theme/wr_theme.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../l10n/app_localizations.dart';
import '../survey_providers.dart';
import 'package:workreflection_mobile/core/widgets/wr_paragraph.dart';
import 'package:workreflection_mobile/core/widgets/wr_back_circle.dart';

// ---------------------------------------------------------------------------
// Score-level badge color — mirrors ReportScreen._ScoreLevelBadge
// ---------------------------------------------------------------------------

(Color, Color) _levelColors(ScoreLevel level) => switch (level) {
  ScoreLevel.high => (WrTokens.accentAquaSoft, WrTokens.accentAquaText),
  ScoreLevel.good => (WrTokens.accentNavySoft, WrTokens.accentNavy),
  ScoreLevel.warning => (WrTokens.accentCoralSoft, WrTokens.accentCoral),
  ScoreLevel.critical => (
    WrTokens.destructive.withValues(alpha: 0.12),
    WrTokens.destructive,
  ),
};

String _levelLabel(ScoreLevel level, AppLocalizations l10n) => switch (level) {
  ScoreLevel.high => l10n.reportScoreLevelHigh,
  ScoreLevel.good => l10n.reportScoreLevelGood,
  ScoreLevel.warning => l10n.reportScoreLevelWarning,
  ScoreLevel.critical => l10n.reportScoreLevelCritical,
};

// ---------------------------------------------------------------------------
// Screen
// ---------------------------------------------------------------------------

class SurveyHistoryScreen extends ConsumerWidget {
  const SurveyHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final reportsAsync = ref.watch(myReportsProvider);

    return Scaffold(
      backgroundColor: WrTokens.bgApp,
      appBar: AppBar(
        backgroundColor: WrTokens.bgApp,
        elevation: 0,
        leading: IconButton(
          icon: const WrNavCircle.close(),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/understand');
            }
          },
        ),
        title: Text(wrKeepCompounds(l10n.surveyHistoryTitle), style: WrTextStyles.hMedium),
      ),
      body: reportsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) =>
            _ErrorState(onRetry: () => ref.invalidate(myReportsProvider)),
        data: (reports) {
          if (reports.isEmpty) {
            return _EmptyState();
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            itemCount: reports.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) => _ReportRow(
              report: reports[i],
              onTap: () => context.push('/survey/report/${reports[i].id}'),
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Report row
// ---------------------------------------------------------------------------

class _ReportRow extends StatelessWidget {
  const _ReportRow({required this.report, required this.onTap});

  final CcReportSummary report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    final dateStr = DateFormat(
      'dd/MM/yyyy',
      locale,
    ).format(report.createdAt.toLocal());
    final (badgeBg, badgeFg) = _levelColors(report.scoreLevel);
    final levelLabel = _levelLabel(report.scoreLevel, l10n);

    return GestureDetector(
      key: Key('survey_history_row_${report.id}'),
      onTap: onTap,
      child: WrCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Date
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    wrKeepCompounds(dateStr),
                    style: WrTextStyles.hMedium.copyWith(fontSize: 15.5),
                  ),
                  const SizedBox(height: 4),
                  // Free / Premium chip
                  _TypeChip(isPremium: report.isPremium, l10n: l10n),
                ],
              ),
            ),
            // Score
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    wrKeepCompounds(report.scoreTotal.toStringAsFixed(1)),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: WrTokens.textTitle,
                    ),
                  ),
                  Text(
                    wrKeepCompounds(l10n.surveyHistoryScoreLabel),
                    style: WrTextStyles.body.copyWith(fontSize: 12.5),
                  ),
                ],
              ),
            ),
            // Level badge
            Expanded(
              flex: 3,
              child: Align(
                alignment: Alignment.centerRight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        wrKeepCompounds(levelLabel),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: badgeFg,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: WrTokens.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Free / Premium chip
// ---------------------------------------------------------------------------

class _TypeChip extends StatelessWidget {
  const _TypeChip({required this.isPremium, required this.l10n});

  final bool isPremium;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final label = isPremium
        ? l10n.surveyHistoryTypePremium
        : l10n.surveyHistoryTypeFree;
    final bg = isPremium ? WrTokens.accentCoralSoft : WrTokens.bgSubtle;
    final fg = isPremium ? WrTokens.accentCoral : WrTokens.textMuted;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        wrKeepCompounds(label),
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: fg,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Empty state
// ---------------------------------------------------------------------------

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.bar_chart_rounded,
              size: 56,
              color: WrTokens.textMuted,
            ),
            const SizedBox(height: 20),
            Text(
              wrKeepCompounds(l10n.surveyHistoryEmptyTitle),
              style: WrTextStyles.hMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              wrKeepCompounds(l10n.surveyHistoryEmptyBody),
              style: WrTextStyles.body,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            WrPillButton(
              label: l10n.surveyHistoryEmptyCta,
              onPressed: () => context.push('/survey'),
              variant: WrPillVariant.coral,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Error state
// ---------------------------------------------------------------------------

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, color: WrTokens.accentCoral, size: 40),
          const SizedBox(height: 12),
          Text(wrKeepCompounds(l10n.homeErrorLoadData), style: WrTextStyles.body),
          const SizedBox(height: 12),
          TextButton(onPressed: onRetry, child: Text(wrKeepCompounds(l10n.homeRetry))),
        ],
      ),
    );
  }
}
